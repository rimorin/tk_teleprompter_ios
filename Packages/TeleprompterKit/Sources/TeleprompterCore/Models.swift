import Foundation

/// One display token of the script. Offsets count UTF-16 code units into `ParsedScript.source`.
public struct ScriptToken: Codable, Sendable, Hashable {
    public let id: Int
    public let paragraphId: Int
    public let displayText: String
    /// Lowercased, edge-punctuation-stripped form used for matching; empty for pure punctuation.
    public let normalized: String
    public let startOffset: Int
    public let endOffset: Int
}

public struct Paragraph: Codable, Sendable, Hashable {
    public let id: Int
    public let startOffset: Int
    public let endOffset: Int
    public let firstTokenId: Int
    public let lastTokenId: Int
}

public struct ParsedScript: Codable, Sendable {
    public let source: String
    public let paragraphs: [Paragraph]
    public let tokens: [ScriptToken]

    public static let empty = ParsedScript(source: "", paragraphs: [], tokens: [])

    /// The source text from the start of one token to the end of another, as written.
    public func text(from first: Int, through last: Int) -> String {
        let utf16 = source.utf16
        let start = utf16.index(utf16.startIndex, offsetBy: tokens[first].startOffset)
        let end = utf16.index(utf16.startIndex, offsetBy: tokens[last].endOffset)
        return String(source[start..<end])
    }
}

/// One top-level outline bullet; its sub-bullets are folded into its token range.
public struct OutlineBullet: Codable, Sendable, Hashable {
    /// First token of the bullet's line: its marker ("-", "1.").
    public let startTokenId: Int
    public let firstTokenId: Int
    public let lastTokenId: Int
}

public enum TrackingStatus: String, Codable, Sendable {
    case idle, tracking, paused, uncertain, disconnected
}

public struct MatchDecision: Codable, Sendable, Equatable {
    /// local · hold · far-pending · far · none · outline
    public let kind: String
    public let phrase: [String]
    public let tokenId: Int?
    public let score: Double?
    public let distinctiveness: Double?
}

/// What the presenter shows of the matcher state after each event.
public struct TrackingSnapshot: Codable, Sendable, Equatable {
    /// Last script token confirmed as spoken (nil = before the start). Never moves back on its own.
    public var confirmed: Int?
    /// Last token tentatively spoken per the current interim. Always after `confirmed`.
    public var tentative: Int?
    public var status: TrackingStatus
    /// A distant place the speaker seems to have skipped to; only ever offered, never applied.
    public var jump: Int?
    public var decision: MatchDecision?
    public var misses: Int
    public var heard: String
    public var interim: String

    public static let initial = TrackingSnapshot(
        confirmed: nil, tentative: nil, status: .idle, jump: nil, decision: nil, misses: 0, heard: "",
        interim: "")
}

public struct TranscriptWord: Codable, Sendable, Equatable {
    public var text: String
    public var startMs: Int?
    public var endMs: Int?
    public var confidence: Double?

    public init(text: String, startMs: Int? = nil, endMs: Int? = nil, confidence: Double? = nil) {
        self.text = text
        self.startMs = startMs
        self.endMs = endMs
        self.confidence = confidence
    }
}

/// An engine's whole hypothesis for the current utterance so far. The core's stable-words rule
/// turns it into final words (those far enough from the end) and an interim tail.
public struct UtteranceHypothesis: Codable, Sendable, Equatable {
    /// Increases with each new utterance.
    public var utterance: Int
    public var words: [TranscriptWord]
    /// The engine finalized the utterance: every word in it is final.
    public var ended: Bool

    public init(utterance: Int, words: [TranscriptWord], ended: Bool) {
        self.utterance = utterance
        self.words = words
        self.ended = ended
    }

    public init(utterance: Int, text: String, ended: Bool) {
        self.init(utterance: utterance, words: [TranscriptWord](text: text), ended: ended)
    }
}

extension [TranscriptWord] {
    /// Plain words, split at whitespace, without timing.
    public init(text: String) {
        self = text.split(whereSeparator: \.isWhitespace).map { TranscriptWord(text: String($0)) }
    }
}

/// Practice runs without a microphone, as in the web app.
public enum SimScenario: String, CaseIterable, Sendable, Identifiable {
    case clean, noisy, detours

    public var id: String { rawValue }
    public var label: String {
        switch self {
        case .clean: "Clean read"
        case .noisy: "Noisy recognition"
        case .detours: "Ad-lib, pause & skip"
        }
    }
}

/// A simulated transcript event, due `atMs` after the run starts.
public struct SimulatedEvent: Sendable {
    public let atMs: Double
    /// The event as JSON, replayed into the session unchanged.
    public let eventJSON: String
}

public struct ScriptStats: Codable, Sendable, Equatable {
    public let words: Int
    /// Outline bullets, followed point by point instead of word by word.
    public let points: Int
}
