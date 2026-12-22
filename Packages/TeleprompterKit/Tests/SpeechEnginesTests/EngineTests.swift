import Testing

@testable import SpeechEngines
@testable import TeleprompterBench
@testable import TeleprompterCore

@Suite struct Tracking {
    @Test func confirmsTentativeWordsAcrossAnEngineFinal() {
        var t = HypothesisTracker(stableAfterWords: 2)
        #expect(t.tentative(.init(text: "good morning and thank")).words.count == 4)
        // The core confirmed "good morning"; the engine finalizes only "good": the utterance goes on.
        let partial = t.final(.init(text: "good"))
        #expect(partial.ended == false && partial.utterance == 0)
        #expect(t.tentative(.init(text: "morning and thank you")).words.map(\.text).joined(separator: " ")
            == "good morning and thank you")
        let done = t.final(.init(text: "morning and thank you"))
        #expect(done.ended && done.utterance == 0 && done.words.count == 5)
        #expect(t.tentative(.init(text: "all")).utterance == 1)
    }

    @Test func endsTheUtteranceWhenTheEngineMergesWordsItFinalizes() {
        var t = HypothesisTracker(stableAfterWords: 2)
        // The core confirmed "we also set up the"; the engine finalizes it as "we also setup the".
        _ = t.tentative(.init(text: "we also set up the four screens"))
        let done = t.final(.init(text: "we also setup the"))
        #expect(done.ended && done.utterance == 0)
        #expect(t.tentative(.init(text: "four screens")).utterance == 1)
    }

    @Test func cutsAGrowingTranscriptIntoUtterances() {
        var t = RunningTranscript()
        #expect(t.update("good morn") == [UtteranceHypothesis(utterance: 0, text: "good morn", ended: false)])
        #expect(t.update("good morning all", ended: true) == [UtteranceHypothesis(utterance: 0, text: "good morning all", ended: true)])
        #expect(t.update("good morning all thank") == [UtteranceHypothesis(utterance: 1, text: "thank", ended: false)])

        let long = (1...45).map { "w\($0)" }.joined(separator: " ")
        let cut = t.update("good morning all \(long)")
        #expect(cut.count == 2 && cut[0].ended && cut[0].words.count == 44 && cut[1].utterance == 2)
        #expect(t.update("good morning all \(long) w46")[0].words.map(\.text) == ["w45", "w46"])
    }

    @Test func scoresWordErrors() {
        #expect(Bench.wordErrorRate(["Hello,", "world"], reference: ["hello", "world"]) == 0)
        #expect(Bench.wordErrorRate(["hello"], reference: ["hello", "there", "world", "now"]) == 0.75)
        #expect(Bench.wordErrorRate(["hi", "world"], reference: ["hello", "world"]) == 0.5)
    }
}
