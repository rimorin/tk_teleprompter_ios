import AVFoundation
import SpeechEngines
import SwiftUI
import TeleprompterCore

/// One script on stage: where the speaker is, what is listening, and the controls. The matcher's
/// rules hold here as on the web: only final words move the confirmed cursor forward, and only the
/// speaker (a tap, a button) ever moves it back.
@MainActor @Observable final class PresenterModel {
    enum Source { case none, microphone, simulation }

    let script: ParsedScript
    let formatting: Formatting?
    let sections: [ScriptSection]
    let settings: AppSettings
    private(set) var snapshot = TrackingSnapshot.initial {
        didSet { if snapshot.status != oldValue.status { noticeLostPlace() } }
    }
    /// The place has been lost for a moment. A misheard rare word often loses it for under a
    /// second, and saying so each time would only distract the speaker.
    private(set) var lost = false
    private(set) var source = Source.none
    /// The microphone or the model is starting up.
    private(set) var starting = false
    /// Voice loudness above the room's noise, 0–1, for the mic ring.
    private(set) var level = 0.0
    /// When listening started, for the talk timer; nil while stopped.
    private(set) var startedAt: Date?
    var notice: String?
    var error: String?

    private let core: CoreSession
    private let scriptTerms: [String]
    private var engine: (any SpeechEngine)?
    private var capture: AudioCapture?
    private var run: Task<Void, Never>?
    private var lostLater: Task<Void, Never>?
    private var meter = VoiceLevel()
    private var observers: [NSObjectProtocol] = []
    let log = SessionLog()

    init(source text: String, formatting: Formatting?, settings: AppSettings) throws {
        core = try CoreSession(source: text)
        script = core.script
        self.formatting = formatting
        sections = script.sections(bullets: core.bullets)
        self.settings = settings
        scriptTerms = Self.rareWords(script)
        observe()
        log.listening = { [weak self] in self?.source == .microphone }
        log.start(engine: settings.engine)
        warmUp()
    }

    var active: Bool { source != .none }
    var focus: Int? { script.focusTokenId(snapshot) }
    var section: Int? { script.currentSection(sections, snapshot) }
    var progress: Double {
        script.tokens.isEmpty ? 0 : Double((snapshot.confirmed ?? -1) + 1) / Double(script.tokens.count)
    }
    /// The words a jump suggestion quotes, and where it goes.
    var jumpSnippet: (range: ClosedRange<Int>, text: String)? {
        guard let jump = snapshot.jump else { return nil }
        let start = script.jumpSnippetStart(jump)
        return (start...jump, script.text(from: start, through: jump))
    }
    /// Tapping a word moves there, except while the voice is being followed: a stray tap mid-talk
    /// must not throw the place away. Once the place is lost, a tap is how the speaker finds it.
    var tapMovesCursor: Bool {
        switch snapshot.status {
        case .tracking: !active
        case .uncertain: !active || lost
        default: true
        }
    }

    private func noticeLostPlace() {
        lostLater?.cancel()
        lost = false
        guard snapshot.status == .uncertain else { return }
        lostLater = Task {
            try? await Task.sleep(for: .seconds(2))
            if !Task.isCancelled { lost = true }
        }
    }

    // MARK: Moving by hand

    func goTo(_ tokenId: Int) {
        guard script.tokens.indices.contains(tokenId) else { return }
        apply { try await $0.reposition(to: tokenId) }
    }

    func step(_ delta: Int) {
        if let target = script.sectionStepTarget(sections, snapshot, delta: delta) { goTo(target) }
    }

    func togglePause() {
        apply { core in
            try await core.snapshot.status == .paused ? core.start() : core.pause()
        }
    }

    private func apply(_ change: @escaping (CoreSession) async throws -> TrackingSnapshot) {
        Task {
            do { snapshot = try await change(core) } catch { self.error = error.localizedDescription }
        }
    }

    // MARK: Listening

    func startMicrophone() async {
        guard !active, !starting else { return }
        starting = true
        defer { starting = false }
        do {
            guard await AVAudioApplication.requestRecordPermission() else {
                error = "Microphone access is off. Turn it on in Settings › Spoken, or keep using the buttons."
                return
            }
            let engine = currentEngine()
            if !(await engine.isInstalled()) {
                guard engine.kind.downloadSize == nil else {
                    error = "\(engine.kind.name) is not downloaded yet. Download it in Settings › Voice."
                    return
                }
                notice = "Getting \(engine.kind.name) from Apple. This happens once."
            }
            try await engine.prepare { _ in }
            notice = nil
            try configureAudioSession()
            let capture = AudioCapture()
            meter = VoiceLevel()
            let audio = try capture.start { [weak self] db in
                Task { @MainActor in self?.heard(db) }
            }
            self.capture = capture
            try await core.start()
            snapshot = try await core.beginStream(stableAfterWords: engine.kind.stableAfterWords)
            source = .microphone
            startedAt = Date()
            let core = core
            run = Task {
                do {
                    try await engine.transcribe(audio) { hypothesis in
                        guard let s = try? await core.hear(hypothesis) else { return }
                        await MainActor.run { self.snapshot = s }
                    }
                } catch is CancellationError {
                } catch {
                    self.error = "Listening stopped: \(error.localizedDescription)"
                }
                if capture.lostMicrophone {
                    self.notice = "Listening stopped: the microphone was disconnected. Tap the mic to start again."
                }
                await self.finishListening()
            }
        } catch {
            capture?.stop()
            capture = nil
            notice = nil
            self.error = error.localizedDescription
        }
    }

    private func heard(_ db: Float) {
        guard source == .microphone else { return }
        level = meter.next(db)
    }

    /// Stops the microphone or the simulation. The engine finishes the words it heard first.
    func stop() async {
        switch source {
        case .microphone: capture?.stop()
        case .simulation: run?.cancel()
        case .none: return
        }
        await run?.value
    }

    private func finishListening() async {
        capture = nil
        run = nil
        level = 0
        source = .none
        startedAt = nil
        if let s = try? await core.stop() { snapshot = s }
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    func simulate(_ scenario: SimScenario) async {
        guard !active else { return }
        do {
            try await core.start()
            let events = try await core.simulate(scenario, from: focus ?? 0, seed: Int.random(in: 1...10_000))
            source = .simulation
            startedAt = Date()
            let core = core
            run = Task {
                let clock = ContinuousClock()
                let start = clock.now
                for event in events {
                    do { try await clock.sleep(until: start + .milliseconds(event.atMs)) } catch { break }
                    if let s = try? await core.replay(eventJSON: event.eventJSON) { snapshot = s }
                }
                await finishListening()
            }
        } catch {
            self.error = error.localizedDescription
        }
    }

    /// Leaves the presenter: everything stops and the session log is saved.
    func close() async {
        await stop()
        observers.forEach(NotificationCenter.default.removeObserver)
        log.finish()
    }

    // MARK: Engine

    private func currentEngine() -> any SpeechEngine {
        if let engine, engine.kind == settings.engine { return engine }
        let engine = makeEngine(settings.engine, scriptTerms: scriptTerms)
        self.engine = engine
        log.engine = engine.kind
        return engine
    }

    /// Loads an installed model while the speaker gets ready, so the mic starts at once.
    private func warmUp() {
        let engine = currentEngine()
        Task.detached(priority: .utility) {
            if await engine.isInstalled() { try? await engine.prepare { _ in } }
        }
    }

    /// Longer words that appear at most twice: names and terms an engine may not expect.
    private static func rareWords(_ script: ParsedScript) -> [String] {
        var counts: [String: (Int, String)] = [:]
        for token in script.tokens where token.normalized.count >= 7 {
            let word = token.displayText.trimmingCharacters(in: .punctuationCharacters)
            counts[token.normalized, default: (0, word)].0 += 1
        }
        return counts.values.filter { $0.0 <= 2 }.map(\.1).sorted().prefix(100).map { $0 }
    }

    private func configureAudioSession() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(
            .playAndRecord, mode: .default,
            options: [.allowBluetoothHFP, .bluetoothHighQualityRecording, .defaultToSpeaker])
        try session.setActive(true)
    }

    // MARK: Things that stop listening

    private func observe() {
        let center = NotificationCenter.default
        observers = [
            center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { note in
                let began = (note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt)
                    == AVAudioSession.InterruptionType.began.rawValue
                guard began else { return }
                Task { @MainActor in
                    guard self.source == .microphone else { return }
                    await self.stop()
                    self.notice = "Listening stopped: another app took the microphone. Tap the mic to start again."
                }
            },
            center.addObserver(forName: ProcessInfo.thermalStateDidChangeNotification, object: nil, queue: .main) { _ in
                Task { @MainActor in self.thermalChanged(ProcessInfo.processInfo.thermalState) }
            },
        ]
    }

    private func thermalChanged(_ state: ProcessInfo.ThermalState) {
        log.mark("thermal \(state.name)")
        switch state {
        case .serious where source == .microphone:
            notice = "The phone is getting hot. Voice following may lag; the buttons always work."
        case .critical where source == .microphone:
            Task { await stop() }
            notice = "The phone is too hot, so listening stopped. Keep going with the buttons."
        default: break
        }
    }

    /// The app is foreground-only: leaving it stops the microphone.
    func scenePhaseChanged(_ phase: ScenePhase) {
        guard phase == .background, source == .microphone else { return }
        Task { await stop() }
        notice = "Listening stopped when you left the app. Tap the mic to start again."
    }
}

/// Turns loudness readings into a 0–1 voice level, relative to the room (ported from the web app's
/// `voiceLevel.ts`). Readings come about 12 times a second.
struct VoiceLevel {
    private static let floorReadings = 30
    private static let marginDB: Float = 9
    private static let rangeDB: Float = 24
    private var recent: [Float] = []
    private var level: Float = 0

    mutating func next(_ db: Float) -> Double {
        recent.append(db)
        if recent.count > Self.floorReadings { recent.removeFirst() }
        let target = min(1, max(0, (db - recent.min()! - Self.marginDB) / Self.rangeDB))
        level += (target - level) * (target > level ? 0.85 : 0.35)
        return Double(level)
    }
}

extension ProcessInfo.ThermalState {
    var name: String {
        switch self {
        case .nominal: "nominal"
        case .fair: "fair"
        case .serious: "serious"
        case .critical: "critical"
        @unknown default: "unknown"
        }
    }
}
