import TeleprompterCore

/// Cuts a transcript that only ever grows (a greedy streaming decoder's whole output so far) into
/// utterances, so each update sends the core a short hypothesis, not the whole talk. Every word but
/// the last is fixed (the decoder only appends), so a long utterance can end safely before its last
/// word.
public struct RunningTranscript: Sendable {
    /// Longest utterance sent before ending it early.
    static let maxWords = 40

    private var utterance = 0
    /// Words of the transcript already sent in ended utterances.
    private var consumed = 0

    public init() {}

    /// The decoder's whole transcript so far. With `ended`, every word in it is final.
    public mutating func update(_ transcript: String, ended: Bool = false) -> [UtteranceHypothesis] {
        let live = Array([TranscriptWord](text: transcript).dropFirst(consumed))
        if ended { return live.isEmpty ? [] : [end(live)] }
        if live.count > Self.maxWords {
            return [end(Array(live.dropLast())), UtteranceHypothesis(utterance: utterance, words: [live.last!], ended: false)]
        }
        return [UtteranceHypothesis(utterance: utterance, words: live, ended: false)]
    }

    private mutating func end(_ words: [TranscriptWord]) -> UtteranceHypothesis {
        defer {
            utterance += 1
            consumed += words.count
        }
        return UtteranceHypothesis(utterance: utterance, words: words, ended: true)
    }
}
