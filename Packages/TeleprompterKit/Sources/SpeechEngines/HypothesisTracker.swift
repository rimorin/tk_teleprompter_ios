import TeleprompterCore

/// Builds the utterance hypotheses the core expects from engines that send two kinds of text:
/// final words that never change, and a tentative tail that each update replaces. Finals and the
/// tail form one growing utterance, so the core's stable-words rule can confirm tail words before
/// the engine finalizes them (at a pause). It mirrors that rule to know which words the core has
/// confirmed, and starts a new utterance only when the engine's finals cover all of them:
/// otherwise the next tail would repeat words already confirmed.
public struct HypothesisTracker: Sendable {
    public let stableAfterWords: Int
    public private(set) var utterance = 0
    private var finals: [TranscriptWord] = []
    /// Words of the current utterance the core treats as final, as content keys.
    private var committed: [String] = []

    public init(stableAfterWords: Int) {
        self.stableAfterWords = stableAfterWords
    }

    /// The engine's tentative words after its finals, replacing the previous tail.
    public mutating func tentative(_ words: [TranscriptWord]) -> UtteranceHypothesis {
        let all = finals + words
        let keys = all.map { contentKey($0.text) }
        committed = Array(keys.prefix(max(sentEnd(committed, keys), all.count - stableAfterWords)))
        return UtteranceHypothesis(utterance: utterance, words: all, ended: false)
    }

    /// Words the engine finalized: they follow its earlier finals and replace the tentative tail.
    /// The engine may rewrite words on the way ("set up" becomes "setup"), so coverage is checked
    /// by content, not by count.
    public mutating func final(_ words: [TranscriptWord]) -> UtteranceHypothesis {
        finals += words
        guard sentEnd(finals.map { contentKey($0.text) }, committed) == committed.count else {
            return UtteranceHypothesis(utterance: utterance, words: finals, ended: false)
        }
        let hypothesis = UtteranceHypothesis(utterance: utterance, words: finals, ended: true)
        utterance += 1
        finals = []
        committed = []
        return hypothesis
    }
}

/// Letters and digits only, so "set up" and "setup" compare by what was said.
func contentKey(_ text: String) -> String {
    String(text.lowercased().filter { $0.isLetter || $0.isNumber })
}

/// Where the words `sent` end within `words`: the core's `sentEnd` (stableWords.ts). Merging two
/// words into one or splitting one in two costs nothing; a changed, missing or extra word costs
/// one. Ties go to the longer prefix.
func sentEnd(_ sent: [String], _ words: [String]) -> Int {
    var same = 0
    while same < sent.count, same < words.count, sent[same] == words[same] { same += 1 }
    if same == sent.count { return same }
    let a = Array(sent[same...]), b = Array(words[same...])
    var cost = Array(repeating: Array(repeating: Int.max / 2, count: b.count + 1), count: a.count + 1)
    cost[0][0] = 0
    for i in 0...a.count {
        for j in 0...b.count where i > 0 || j > 0 {
            var c = Int.max / 2
            if i > 0 { c = min(c, cost[i - 1][j] + 1) }
            if j > 0 { c = min(c, cost[i][j - 1] + 1) }
            if i > 0, j > 0 { c = min(c, cost[i - 1][j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1)) }
            if i > 1, j > 0, a[i - 2] + a[i - 1] == b[j - 1] { c = min(c, cost[i - 2][j - 1]) }
            if i > 0, j > 1, a[i - 1] == b[j - 2] + b[j - 1] { c = min(c, cost[i - 1][j - 2]) }
            cost[i][j] = c
        }
    }
    var best = 0
    for j in stride(from: 1, through: b.count, by: 1) where cost[a.count][j] <= cost[a.count][best] { best = j }
    return same + best
}
