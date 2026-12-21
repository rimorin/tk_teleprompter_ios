@preconcurrency import AVFoundation
import FluidAudio
import Foundation
import TeleprompterCore

/// NVIDIA's cache-aware streaming models, converted to Core ML by FluidAudio and run on the Neural
/// Engine. Parakeet EOU also detects the end of each utterance; Nemotron is larger and more
/// accurate, without that signal.
public actor FluidStreamingEngine: SpeechEngine {
    public enum Model: Sendable { case parakeet, nemotron }

    public nonisolated let kind: EngineKind
    private let model: Model
    private var parakeet: StreamingEouAsrManager?
    private var nemotron: StreamingNemotronAsrManager?

    init(model: Model) {
        self.model = model
        kind = model == .parakeet ? .parakeet : .nemotron
    }

    /// Parakeet at 320 ms chunks: 160 ms costs twice the compute for little gain on a script.
    private static let parakeetChunk = StreamingChunkSize.ms320
    private static let nemotronChunk = NemotronChunkSize.ms560

    private static let modelsRoot = URL.applicationSupportDirectory.appending(
        path: "FluidAudio/Models", directoryHint: .isDirectory)
    private static let parakeetRoot = modelsRoot.appending(path: "parakeet-eou-streaming", directoryHint: .isDirectory)

    public func isInstalled() async -> Bool {
        let folder =
            switch model {
            case .parakeet: Self.parakeetRoot.appending(path: Repo.parakeetEou320.folderName)
            case .nemotron: Self.modelsRoot.appending(path: Self.nemotronChunk.repo.folderName)
            }
        return FileManager.default.fileExists(atPath: folder.path)
    }

    public func prepare(progress: @escaping @Sendable (Double) -> Void) async throws {
        let handler: ProgressHandler = { progress($0.fractionCompleted) }
        switch model {
        case .parakeet where parakeet == nil:
            let manager = StreamingEouAsrManager(chunkSize: Self.parakeetChunk)
            try await manager.loadModels(to: Self.parakeetRoot, progressHandler: handler)
            parakeet = manager
        case .nemotron where nemotron == nil:
            let manager = StreamingNemotronAsrManager(requestedChunkSize: Self.nemotronChunk)
            try await manager.loadModels(to: Self.modelsRoot, progressHandler: handler)
            nemotron = manager
        default: break
        }
        progress(1)
    }

    public func transcribe(
        _ audio: AsyncStream<AVAudioPCMBuffer>,
        emit: @escaping @Sendable (UtteranceHypothesis) async -> Void
    ) async throws {
        try await prepare { _ in }
        // Decoder callbacks arrive on the manager's actor: queue them so they reach the core in order.
        let (updates, post) = AsyncStream<(String, Bool)>.makeStream()
        let relay = Task {
            var transcript = RunningTranscript()
            for await (text, ended) in updates {
                for hypothesis in transcript.update(text, ended: ended) { await emit(hypothesis) }
            }
        }
        do {
            defer { post.finish() }
            if let manager = parakeet {
                await manager.reset()
                await manager.setPartialCallback { post.yield(($0, false)) }
                await manager.setEouCallback { text in
                    post.yield((text, true))
                    Task { try? await manager.rearm(keepTranscript: true) }
                }
                try await feed(audio, to: manager)
                post.yield((try await manager.finish(), true))
            } else if let manager = nemotron {
                await manager.reset()
                await manager.setPartialCallback { post.yield(($0, false)) }
                try await feed(audio, to: manager)
                post.yield((try await manager.finish(), true))
            }
        }
        await relay.value
    }

    /// Feeds the audio, then a moment of silence: the decoder needs audio after the last word to
    /// finish it, and the speaker may stop the mic mid-word.
    private func feed(_ audio: AsyncStream<AVAudioPCMBuffer>, to manager: some StreamingAsrManager) async throws {
        for await buffer in audio {
            try Task.checkCancellation()
            try await manager.appendAudio(buffer)
            try await manager.processBufferedAudio()
        }
        let silence = AVAudioPCMBuffer(pcmFormat: SpeechAudio.format, frameCapacity: 10_240)!
        silence.frameLength = silence.frameCapacity
        try await manager.appendAudio(silence)
        try await manager.processBufferedAudio()
    }
}
