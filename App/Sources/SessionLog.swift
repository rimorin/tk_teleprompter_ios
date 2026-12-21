import SpeechEngines
import UIKit

/// Heat and battery through a presenting session, every 10 seconds, to judge how each engine wears
/// on the phone over a long talk. Holds numbers only: never audio, words or the script.
@MainActor final class SessionLog {
    struct Sample: Codable {
        let seconds: Int
        let thermal: String
        /// 0–1, or nil where the battery is not reported (the simulator).
        let battery: Float?
        let listening: Bool
        let engine: EngineKind
        let note: String?
    }

    struct Session: Codable, Identifiable {
        let started: Date
        let samples: [Sample]
        var id: Date { started }
        var minutes: Double { Double(samples.last?.seconds ?? 0) / 60 }
        /// Battery used, in percentage points.
        var batteryUsed: Float? {
            guard let first = samples.first?.battery, let last = samples.last?.battery else { return nil }
            return (first - last) * 100
        }
        var hottest: String {
            let order = ["nominal", "fair", "serious", "critical"]
            return samples.map(\.thermal).max { order.firstIndex(of: $0)! < order.firstIndex(of: $1)! } ?? "nominal"
        }
    }

    private static let folder = URL.applicationSupportDirectory.appending(path: "Sessions", directoryHint: .isDirectory)
    private static let keep = 20

    var engine = EngineKind.appleSpeech
    /// Whether the microphone is on, read at each sample.
    var listening: () -> Bool = { false }
    private let started = Date()
    private var samples: [Sample] = []
    private var timer: Timer?

    func start(engine: EngineKind) {
        self.engine = engine
        UIDevice.current.isBatteryMonitoringEnabled = true
        sample(note: "start")
        timer = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { _ in
            Task { @MainActor in self.sample(note: nil) }
        }
    }

    func mark(_ note: String) { sample(note: note) }

    func finish() {
        timer?.invalidate()
        sample(note: "end")
        guard samples.count > 2 else { return }
        try? FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
        let url = Self.folder.appending(path: "\(Int(started.timeIntervalSince1970)).json")
        try? JSONEncoder().encode(Session(started: started, samples: samples)).write(to: url)
        for old in Self.files().dropFirst(Self.keep) { try? FileManager.default.removeItem(at: old) }
    }

    private func sample(note: String?) {
        let battery = UIDevice.current.batteryLevel
        samples.append(Sample(
            seconds: Int(Date().timeIntervalSince(started)), thermal: ProcessInfo.processInfo.thermalState.name,
            battery: battery < 0 ? nil : battery, listening: listening(), engine: engine, note: note))
    }

    private static func files() -> [URL] {
        let urls = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return urls.sorted { $0.lastPathComponent > $1.lastPathComponent }
    }

    /// Saved sessions, newest first.
    static func saved() -> [Session] {
        files().compactMap { try? JSONDecoder().decode(Session.self, from: Data(contentsOf: $0)) }
    }
}
