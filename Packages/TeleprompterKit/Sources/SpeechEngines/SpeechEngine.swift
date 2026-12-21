import AVFoundation
import TeleprompterCore

/// The on-device speech engines the app can follow a speaker with.
public enum EngineKind: String, CaseIterable, Codable, Sendable, Identifiable {
    case appleSpeech, parakeet, moonshine, nemotron, appleDictation

    public var id: String { rawValue }

    public var name: String {
        switch self {
        case .appleSpeech: "Apple Speech"
        case .parakeet: "Parakeet"
        case .moonshine: "Moonshine"
        case .nemotron: "Nemotron"
        case .appleDictation: "Apple Dictation"
        }
    }

    public var summary: String {
        switch self {
        case .appleSpeech: "Built into iOS. No download inside the app."
        case .parakeet: "NVIDIA Parakeet 120M on the Neural Engine. Confirms words as you speak."
        case .moonshine: "Moonshine v2 Small on the CPU. Also runs on Android."
        case .nemotron: "NVIDIA Nemotron 0.6B. Most accurate, heaviest."
        case .appleDictation: "Older Apple model that listens for your script's rare words."
        }
    }

    /// Approximate one-time download, for the settings screen.
    public var downloadSize: String {
        switch self {
        case .appleSpeech, .appleDictation: "Managed by iOS"
        case .parakeet: "~250 MB"
        case .moonshine: "~250 MB"
        case .nemotron: "~700 MB"
        }
    }

    /// Words a guess must be behind the newest one before it counts as heard for sure. Parakeet and
    /// Nemotron decode greedily and never revise a word once a newer one follows; the others can.
    public var stableAfterWords: Int {
        switch self {
        case .parakeet, .nemotron: 1
        case .appleSpeech, .appleDictation, .moonshine: 2
        }
    }
}

/// An engine turns 16 kHz mono audio into hypotheses for the current utterance. It never sees the
/// script, except for the optional list of rare words some engines can listen for.
public protocol SpeechEngine: Actor {
    nonisolated var kind: EngineKind { get }
    /// Whether its model is on the device, so it can start without a download.
    func isInstalled() async -> Bool
    /// Downloads the model if needed and loads it, so `transcribe` starts at once. `progress` runs
    /// from 0 to 1 during a download.
    func prepare(progress: @escaping @Sendable (Double) -> Void) async throws
    /// Transcribes `audio` until the stream ends and everything heard is final. Prepares first if
    /// `prepare` has not run.
    func transcribe(
        _ audio: AsyncStream<AVAudioPCMBuffer>,
        emit: @escaping @Sendable (UtteranceHypothesis) async -> Void
    ) async throws
}

/// Audio buffers pass from the microphone to one engine and are never touched again by the sender.
extension AVAudioPCMBuffer: @retroactive @unchecked Sendable {}

public enum SpeechAudio {
    /// What every engine is fed: 16 kHz mono Float32.
    public static let format = AVAudioFormat(
        commonFormat: .pcmFormatFloat32, sampleRate: 16_000, channels: 1, interleaved: false)!
}

public enum EngineError: Error, LocalizedError {
    case unavailable(String)

    public var errorDescription: String? {
        switch self {
        case .unavailable(let reason): reason
        }
    }
}

public func makeEngine(_ kind: EngineKind, scriptTerms: [String] = []) -> any SpeechEngine {
    switch kind {
    case .appleSpeech: AppleSpeechEngine(dictation: false, contextualStrings: [])
    case .appleDictation: AppleSpeechEngine(dictation: true, contextualStrings: scriptTerms)
    case .parakeet: FluidStreamingEngine(model: .parakeet)
    case .nemotron: FluidStreamingEngine(model: .nemotron)
    case .moonshine: MoonshineEngine(keyterms: scriptTerms)
    }
}
