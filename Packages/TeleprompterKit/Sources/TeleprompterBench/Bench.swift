@preconcurrency import AVFoundation
import Foundation
import SpeechEngines
import TeleprompterCore

/// One engine reading one recording of a script, followed by the shared matcher.
public struct BenchResult: Codable, Sendable {
    public let engine: EngineKind
    public let audioSeconds: Double
    /// Wall time from the first audio to the last update.
    public let wallSeconds: Double
    /// Seconds after the start before the first word showed.
    public let firstWordSeconds: Double?
    /// Seconds after the audio ended before the last word was confirmed.
    public let finishLagSeconds: Double
    /// Word error rate of the engine's transcript against the script.
    public let wer: Double
    /// Share of the script the confirmed cursor reached.
    public let coverage: Double
    /// The confirmed cursor never moved back and never passed the words heard so far.
    public let monotonic: Bool
    public let updates: Int
    public let transcript: String

    /// Processing time per second of audio (below 1 is faster than real time).
    public var realTimeFactor: Double { wallSeconds / audioSeconds }
}

public enum Bench {
    /// Runs `engine` over `audio` (in real time, as a speaker would, or as fast as it can) and
    /// follows `script` with the matcher. The clock starts once the model is loaded.
    public static func run(
        _ engine: any SpeechEngine, script: String, audio: URL, realTime: Bool
    ) async throws -> BenchResult {
        try await engine.prepare { _ in }
        let session = try CoreSession(source: script)
        try await session.start()
        try await session.beginStream(stableAfterWords: engine.kind.stableAfterWords)
        let (buffers, seconds) = try AudioFile.buffers(audio, realTime: realTime)
        let log = Log()
        let clock = ContinuousClock()
        let start = clock.now
        try await engine.transcribe(buffers) { hypothesis in
            let snapshot = try? await session.hear(hypothesis)
            await log.record(hypothesis, snapshot, at: clock.now - start)
        }
        let wall = (clock.now - start).seconds
        let tokens = session.script.tokens
        let words = await log.transcript
        let confirmed = await session.snapshot.confirmed ?? -1
        return BenchResult(
            engine: engine.kind, audioSeconds: seconds, wallSeconds: wall,
            firstWordSeconds: await log.firstWord?.seconds,
            finishLagSeconds: max(0, ((await log.lastConfirm)?.seconds ?? wall) - (realTime ? seconds : 0)),
            wer: wordErrorRate(words, reference: tokens.map(\.normalized).filter { !$0.isEmpty }),
            coverage: tokens.isEmpty ? 0 : Double(confirmed + 1) / Double(tokens.count),
            monotonic: await log.monotonic, updates: await log.updates, transcript: words.joined(separator: " "))
    }

    /// Edit distance between word lists, per reference word. Words compare after the same
    /// lowercase-and-strip normalization the matcher uses.
    static func wordErrorRate(_ words: [String], reference: [String]) -> Double {
        let hypothesis = words.map(normalize).filter { !$0.isEmpty }
        guard !reference.isEmpty else { return hypothesis.isEmpty ? 0 : 1 }
        var previous = Array(0...hypothesis.count)
        for (i, r) in reference.enumerated() {
            var row = [i + 1] + Array(repeating: 0, count: hypothesis.count)
            for (j, h) in hypothesis.enumerated() {
                row[j + 1] = min(previous[j] + (r == h ? 0 : 1), previous[j + 1] + 1, row[j] + 1)
            }
            previous = row
        }
        return Double(previous[hypothesis.count]) / Double(reference.count)
    }

    static func normalize(_ word: String) -> String {
        word.lowercased().trimmingCharacters(in: .alphanumerics.inverted).replacingOccurrences(of: "’", with: "'")
    }
}

private actor Log {
    /// Each utterance's latest words.
    private var utterances: [Int: [String]] = [:]
    private var confirmed: Int?
    private(set) var monotonic = true
    private(set) var updates = 0
    private(set) var firstWord: Duration?
    private(set) var lastConfirm: Duration?

    func record(_ hypothesis: UtteranceHypothesis, _ snapshot: TrackingSnapshot?, at time: Duration) {
        updates += 1
        utterances[hypothesis.utterance] = hypothesis.words.map(\.text)
        if firstWord == nil, !hypothesis.words.isEmpty { firstWord = time }
        guard let snapshot else { return }
        if (snapshot.confirmed ?? -1) < (confirmed ?? -1) { monotonic = false }
        if snapshot.confirmed != confirmed { lastConfirm = time }
        confirmed = snapshot.confirmed
    }

    var transcript: [String] { utterances.keys.sorted().flatMap { utterances[$0]! } }
}

extension Duration {
    var seconds: Double { Double(components.seconds) + Double(components.attoseconds) / 1e18 }
}
