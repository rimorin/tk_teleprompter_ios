import SpeechEngines
import SwiftUI
import TeleprompterBench

/// Runs each downloaded engine over a bundled recording of a talk and shows how well and how fast
/// it followed, measured on this phone.
struct BenchView: View {
    @State private var realTime = false
    @State private var running: EngineKind?
    @State private var results: [EngineKind: Result<BenchResult, Error>] = [:]

    private static let audio = Bundle.main.url(forResource: "bench", withExtension: "m4a")!
    private static let script = try! String(contentsOf: Bundle.main.url(forResource: "bench", withExtension: "txt")!, encoding: .utf8)

    var body: some View {
        Form {
            Section {
                Toggle("At speaking speed", isOn: $realTime)
                Button(running == nil ? "Run downloaded engines" : "Running \(running!.name)…") { Task { await runAll() } }
                    .disabled(running != nil)
            } footer: {
                Text("An 84-second synthetic talk. At speaking speed shows lag as a speaker would feel it; otherwise it shows how much faster than real time each engine is.")
            }
            ForEach(EngineKind.allCases) { kind in
                if let result = results[kind] {
                    Section(kind.name) {
                        switch result {
                        case .success(let r):
                            LabeledContent("Word error rate", value: r.wer.formatted(.percent.precision(.fractionLength(1))))
                            LabeledContent("Script followed", value: r.coverage.formatted(.percent.precision(.fractionLength(0))))
                            LabeledContent("Time per audio second", value: String(format: "%.3f", r.realTimeFactor))
                            LabeledContent("First word", value: r.firstWordSeconds.map { String(format: "%.2f s", $0) } ?? "–")
                            LabeledContent("Last word confirmed after", value: String(format: "%.2f s", r.finishLagSeconds))
                            if !r.monotonic { Text("The cursor moved back.").foregroundStyle(.red) }
                        case .failure(let error):
                            Text(error.localizedDescription).foregroundStyle(.red)
                        }
                    }
                }
            }
            Section { LabeledContent("Phone heat", value: ProcessInfo.processInfo.thermalState.name) }
        }
        .navigationTitle("Engine bench")
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private func runAll() async {
        results = [:]
        for kind in EngineKind.allCases {
            let engine = makeEngine(kind)
            guard await engine.isInstalled() else { continue }
            running = kind
            do {
                results[kind] = .success(try await Bench.run(engine, script: Self.script, audio: Self.audio, realTime: realTime))
            } catch {
                results[kind] = .failure(error)
            }
        }
        running = nil
    }
}

struct SessionsView: View {
    @State private var sessions = SessionLog.saved()

    var body: some View {
        List(sessions) { session in
            VStack(alignment: .leading, spacing: 4) {
                Text(session.started, format: .dateTime.day().month().hour().minute()).font(.headline)
                Text(summary(session)).font(.subheadline).foregroundStyle(.secondary)
                Text(engines(session)).font(.caption).foregroundStyle(.tertiary)
            }
        }
        .overlay {
            if sessions.isEmpty {
                ContentUnavailableView(
                    "No sessions yet", systemImage: "thermometer.medium",
                    description: Text("Each time you present, heat and battery are noted every 10 seconds."))
            }
        }
        .navigationTitle("Heat and battery")
    }

    private func summary(_ s: SessionLog.Session) -> String {
        var parts = [String(format: "%.0f min", s.minutes), "hottest: \(s.hottest)"]
        if let used = s.batteryUsed { parts.append(String(format: "battery −%.0f%%", used)) }
        let listening = s.samples.filter(\.listening).count * 10
        parts.append("listening \(listening / 60) min")
        return parts.joined(separator: " · ")
    }

    private func engines(_ s: SessionLog.Session) -> String {
        Set(s.samples.filter(\.listening).map(\.engine.name)).sorted().joined(separator: ", ")
    }
}
