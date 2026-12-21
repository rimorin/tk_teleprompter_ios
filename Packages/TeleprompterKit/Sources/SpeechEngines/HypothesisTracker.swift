import TeleprompterCore

/// Builds the utterance hypotheses the core expects from engines that send two kinds of text:
/// final words that never change, and a tentative tail that each update replaces. Finals and the
/// tail form one growing utterance, so the core's stable-words rule can confirm tail words before
/// the engine finalizes them (at a pause). It mirrors that rule to know which words the core has
/// confirmed, and starts a new utterance only when none of them lie past the engine's finals:
/// otherwise the next tail would repeat words already confirmed.
public struct HypothesisTracker: Sendable {
    public let stableAfterWords: Int
    public private(set) var utterance = 0
    private var finals: [TranscriptWord] = []
    /// Words of the current utterance the core treats as final.
    private var committed = 0

    public init(stableAfterWords: Int) {
        self.stableAfterWords = stableAfterWords
    }

    /// The engine's tentative words after its finals, replacing the previous tail.
    public mutating func tentative(_ words: [TranscriptWord]) -> UtteranceHypothesis {
        let all = finals + words
        committed = max(committed, all.count - stableAfterWords)
        return UtteranceHypothesis(utterance: utterance, words: all, ended: false)
    }

    /// Words the engine finalized: they follow its earlier finals and replace the tentative tail.
    public mutating func final(_ words: [TranscriptWord]) -> UtteranceHypothesis {
        finals += words
        guard committed <= finals.count else {
            return UtteranceHypothesis(utterance: utterance, words: finals, ended: false)
        }
        let hypothesis = UtteranceHypothesis(utterance: utterance, words: finals, ended: true)
        utterance += 1
        finals = []
        committed = 0
        return hypothesis
    }
}
