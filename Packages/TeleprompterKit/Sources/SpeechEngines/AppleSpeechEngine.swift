@preconcurrency import AVFoundation
import Speech
import TeleprompterCore

/// Apple's on-device recognizers through SpeechAnalyzer. `SpeechTranscriber` is the newer, more
/// accurate model; `DictationTranscriber` is the older one, which alone takes contextual strings
/// (the script's rare words). Both send volatile text that each update replaces, and final text
/// for stretches of audio they are done with.
public actor AppleSpeechEngine: SpeechEngine {
    public nonisolated let kind: EngineKind
    private let dictation: Bool
    private let contextualStrings: [String]

    init(dictation: Bool, contextualStrings: [String]) {
        kind = dictation ? .appleDictation : .appleSpeech
        self.dictation = dictation
        self.contextualStrings = contextualStrings
    }

    private func makeModule() async throws -> any SpeechModule {
        let locale = Locale.current
        if dictation {
            guard let supported = await DictationTranscriber.supportedLocale(equivalentTo: locale) else {
                throw EngineError.unavailable("Apple Dictation does not support \(locale.identifier).")
            }
            return DictationTranscriber(
                locale: supported, contentHints: [], transcriptionOptions: [],
                reportingOptions: [.volatileResults, .frequentFinalization], attributeOptions: [.audioTimeRange])
        }
        guard SpeechTranscriber.isAvailable,
            let supported = await SpeechTranscriber.supportedLocale(equivalentTo: locale)
        else {
            throw EngineError.unavailable("Apple Speech is not available for \(locale.identifier) on this device.")
        }
        return SpeechTranscriber(
            locale: supported, transcriptionOptions: [], reportingOptions: [.volatileResults, .fastResults],
            attributeOptions: [.audioTimeRange])
    }

    public func isInstalled() async -> Bool {
        guard let module = try? await makeModule() else { return false }
        return await AssetInventory.status(forModules: [module]) == .installed
    }

    public func prepare(progress: @escaping @Sendable (Double) -> Void) async throws {
        let module = try await makeModule()
        if let request = try await AssetInventory.assetInstallationRequest(supporting: [module]) {
            let observation = request.progress.observe(\.fractionCompleted) { p, _ in progress(p.fractionCompleted) }
            defer { observation.invalidate() }
            try await request.downloadAndInstall()
        }
        progress(1)
    }

    public func transcribe(
        _ audio: AsyncStream<AVAudioPCMBuffer>,
        emit: @escaping @Sendable (UtteranceHypothesis) async -> Void
    ) async throws {
        let module = try await makeModule()
        let analyzer = SpeechAnalyzer(
            modules: [module], options: .init(priority: .userInitiated, modelRetention: .lingering))
        if !contextualStrings.isEmpty {
            let context = AnalysisContext()
            context.contextualStrings[.general] = contextualStrings
            try await analyzer.setContext(context)
        }
        let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [module]) ?? SpeechAudio.format
        try await analyzer.prepareToAnalyze(in: format)

        let (inputs, feed) = AsyncStream<AnalyzerInput>.makeStream()
        let feeding = Task {
            let converter = AVAudioConverter(from: SpeechAudio.format, to: format)!
            for await buffer in audio {
                if let converted = converter.convertBuffer(buffer) { feed.yield(AnalyzerInput(buffer: converted)) }
            }
            feed.finish()
        }
        try await analyzer.start(inputSequence: inputs)

        let results = Task {
            var tracker = HypothesisTracker(stableAfterWords: kind.stableAfterWords)
            func handle(_ text: AttributedString, isFinal: Bool) async {
                let words = [TranscriptWord](text: String(text.characters))
                await emit(isFinal ? tracker.final(words) : tracker.tentative(words))
            }
            if let transcriber = module as? SpeechTranscriber {
                for try await r in transcriber.results { await handle(r.text, isFinal: r.isFinal) }
            } else if let transcriber = module as? DictationTranscriber {
                for try await r in transcriber.results { await handle(r.text, isFinal: r.isFinal) }
            }
        }
        try await withTaskCancellationHandler {
            try await feeding.value
            try await analyzer.finalizeAndFinishThroughEndOfInput()
            try await results.value
        } onCancel: {
            feeding.cancel()
            results.cancel()
        }
    }
}

