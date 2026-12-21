@preconcurrency import AVFoundation
import Foundation
import MoonshineVoice
import TeleprompterCore

/// Moonshine v2 Small Streaming on the CPU (ONNX Runtime). Each line it hears is one utterance whose
/// text it may revise until the line completes. The same model runs on Android.
public actor MoonshineEngine: SpeechEngine {
    public nonisolated let kind = EngineKind.moonshine
    private let keyterms: [String]
    private var transcriber: Transcriber?

    private static let arch = ModelArch.smallStreaming
    private static let spec = ModelSpec.stt(language: "en", modelArch: arch)

    init(keyterms: [String]) {
        // The bias list is comma-delimited inside the library.
        self.keyterms = keyterms.filter { !$0.contains(",") }
    }

    public func isInstalled() async -> Bool {
        guard let root = try? ModelCache.directory(for: Self.spec) else { return false }
        return AssetDownloader().isModelPresent(root: root, spec: Self.spec)
    }

    public func prepare(progress: @escaping @Sendable (Double) -> Void) async throws {
        if transcriber == nil {
            let loaded = try await Transcriber.load(language: "en", modelArch: Self.arch) { p in
                guard p.totalFiles > 0 else { return }
                let file = p.bytesTotal > 0 ? Double(p.bytesDownloaded) / Double(p.bytesTotal) : 0
                progress((Double(p.fileIndex - 1) + file) / Double(p.totalFiles))
            }
            if !keyterms.isEmpty { try loaded.setKeyterms(keyterms) }
            transcriber = loaded
        }
        progress(1)
    }

    public func transcribe(
        _ audio: AsyncStream<AVAudioPCMBuffer>,
        emit: @escaping @Sendable (UtteranceHypothesis) async -> Void
    ) async throws {
        try await prepare { _ in }
        let stream = try transcriber!.createStream(updateInterval: 0.25)
        defer { stream.close() }

        let (lines, post) = AsyncStream<TranscriptLine>.makeStream()
        stream.addListener { event in
            switch event {
            case let e as LineStarted: post.yield(e.line)
            case let e as LineTextChanged: post.yield(e.line)
            case let e as LineCompleted: post.yield(e.line)
            default: break
            }
        }
        let relay = Task {
            var utterances: [UInt64: Int] = [:]
            for await line in lines {
                let utterance = utterances[line.lineId] ?? utterances.count
                // A late update to an earlier line would restart the core's utterance from scratch.
                guard utterance == utterances.count - 1 || utterances[line.lineId] == nil else { continue }
                utterances[line.lineId] = utterance
                await emit(UtteranceHypothesis(utterance: utterance, text: line.text, ended: line.isComplete))
            }
        }
        do {
            defer { post.finish() }
            try stream.start()
            for await buffer in audio {
                try Task.checkCancellation()
                let samples = UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength))
                try stream.addAudio(Array(samples), sampleRate: 16_000)
            }
            try stream.stop()
        }
        await relay.value
    }
}
