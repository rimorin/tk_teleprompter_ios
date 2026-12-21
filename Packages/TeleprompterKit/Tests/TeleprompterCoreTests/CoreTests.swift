import Foundation
import Testing

@testable import TeleprompterCore

/// Golden fixtures written by the web repo's `build-native.ts`: scripts, the tokens they parse into,
/// transcript events, and the tracking state after each event under Node. The bundle must behave
/// identically in JavaScriptCore.
struct Fixture: Decodable {
    struct State: Decodable {
        let confirmed: Int?
        let tentative: Int?
        let status: String
        let decision: String?
        let jump: Int?
    }

    let name: String
    let script: String
    let tokens: [[TokenField]]
    let events: [AnyJSON]
    let states: [State]

    enum TokenField: Decodable, Equatable {
        case int(Int), string(String)
        init(from decoder: Decoder) throws {
            let c = try decoder.singleValueContainer()
            if let i = try? c.decode(Int.self) { self = .int(i) } else { self = .string(try c.decode(String.self)) }
        }
    }

    /// An event kept as raw JSON, to replay it unchanged.
    struct AnyJSON: Decodable {
        let json: String
        init(from decoder: Decoder) throws {
            let value = try decoder.singleValueContainer().decode(JSONValue.self)
            json = String(decoding: try JSONEncoder().encode(value), as: UTF8.self)
        }
    }

    indirect enum JSONValue: Codable {
        case null, bool(Bool), number(Double), string(String), array([JSONValue]), object([String: JSONValue])
        init(from decoder: Decoder) throws {
            let c = try decoder.singleValueContainer()
            if c.decodeNil() { self = .null }
            else if let b = try? c.decode(Bool.self) { self = .bool(b) }
            else if let n = try? c.decode(Double.self) { self = .number(n) }
            else if let s = try? c.decode(String.self) { self = .string(s) }
            else if let a = try? c.decode([JSONValue].self) { self = .array(a) }
            else { self = .object(try c.decode([String: JSONValue].self)) }
        }
        func encode(to encoder: Encoder) throws {
            var c = encoder.singleValueContainer()
            switch self {
            case .null: try c.encodeNil()
            case .bool(let b): try c.encode(b)
            case .number(let n): try c.encode(n)
            case .string(let s): try c.encode(s)
            case .array(let a): try c.encode(a)
            case .object(let o): try c.encode(o)
            }
        }
    }

    static let all: [Fixture] = {
        let url = Bundle.module.url(forResource: "fixtures", withExtension: "json")!
        return try! JSONDecoder().decode([Fixture].self, from: Data(contentsOf: url))
    }()
}

@Suite struct GoldenFixtures {
    @Test(arguments: Fixture.all.map(\.name))
    func replaysLikeNode(_ name: String) async throws {
        let fixture = Fixture.all.first { $0.name == name }!
        let session = try CoreSession(source: fixture.script)
        let tokens = session.script.tokens.map { [Fixture.TokenField.int($0.startOffset), .int($0.endOffset), .string($0.normalized)] }
        #expect(tokens == fixture.tokens)
        try await session.start()
        for (event, expected) in zip(fixture.events, fixture.states) {
            let s = try await session.replay(eventJSON: event.json)
            #expect(s.confirmed == expected.confirmed && s.tentative == expected.tentative)
            #expect(s.status.rawValue == expected.status && s.jump == expected.jump)
            #expect(s.decision?.kind == expected.decision)
        }
    }

    @Test func utf16OffsetsSliceTheSource() throws {
        let fixture = Fixture.all.first { $0.name.hasPrefix("unicode") }!
        let script = try CoreSession(source: fixture.script).script
        #expect(script.text(from: 0, through: 0) == "Café")
        let family = script.tokens.firstIndex { $0.displayText == "👩‍👩‍👧" }!
        #expect(script.text(from: family, through: family) == "👩‍👩‍👧")
    }
}

@Suite struct Session {
    @Test func followsAGrowingUtterance() async throws {
        let session = try CoreSession(source: "Good morning and thank you very much for coming today.")
        try await session.start()
        try await session.beginStream(stableAfterWords: 1)
        var snapshot = TrackingSnapshot.initial
        for text in ["good", "good morning", "good morning and thank you very"] {
            snapshot = try await session.hear(UtteranceHypothesis(utterance: 0, text: text, ended: false))
        }
        #expect(snapshot.confirmed == 4)  // "you": one word waits
        #expect(snapshot.tentative == 5)
        snapshot = try await session.hear(UtteranceHypothesis(utterance: 0, text: "good morning and thank you very", ended: true))
        #expect(snapshot.confirmed == 5)
    }

    @Test func simulatesPractice() async throws {
        let session = try CoreSession(source: "One two three four five six seven eight nine ten.")
        try await session.start()
        let events = try await session.simulate(.clean, from: 0, seed: 1)
        #expect(events.count > 2)
        #expect(events.map(\.atMs) == events.map(\.atMs).sorted())
        var snapshot = TrackingSnapshot.initial
        for e in events { snapshot = try await session.replay(eventJSON: e.eventJSON) }
        #expect(snapshot.confirmed == session.script.tokens.count - 1)
    }

    @Test func countsWordsAndPoints() async throws {
        let stats = try await ScriptStatsCounter.shared.stats(for: "Hello there, world.\n\n- one\n- two")
        #expect(stats == ScriptStats(words: 5, points: 2))
    }
}

@Suite struct Cursor {
    let script = try! CoreSession(source: "one two three\n\nfour five\n\nsix").script
    func at(_ confirmed: Int?, _ tentative: Int? = nil) -> TrackingSnapshot {
        var s = TrackingSnapshot.initial
        s.confirmed = confirmed
        s.tentative = tentative
        return s
    }

    @Test func focusesTheNextTokenToRead() {
        #expect(script.focusTokenId(at(nil)) == 0)
        #expect(script.focusTokenId(at(1)) == 2)
        #expect(script.focusTokenId(at(1, 3)) == 4)
        #expect(script.focusTokenId(at(5)) == 5)
        #expect(ParsedScript.empty.focusTokenId(at(nil)) == nil)
    }

    @Test func stepsByParagraph() {
        let secs = script.sections(bullets: [])
        #expect(secs.count == 3)
        #expect(script.sectionStepTarget(secs, at(nil), delta: 1) == 3)
        #expect(script.currentSection(secs, at(2)) == 1)
        #expect(script.sectionStepTarget(secs, at(2), delta: -1) == 0)
        #expect(script.sectionStepTarget(secs, at(3), delta: -1) == 3)
        #expect(script.sectionStepTarget(secs, at(4), delta: 1) == nil)
        #expect(script.sectionStepTarget(secs, at(nil), delta: -1) == nil)
    }

    @Test func stepsThroughOutlinePoints() throws {
        let session = try CoreSession(source: "Intro words here.\n- Alpha point\n- Beta point\n\nClosing words.")
        let mixed = session.script
        let secs = mixed.sections(bullets: session.bullets)
        #expect(secs.map(\.bullet) == [false, true, true, false])
        let (alpha, beta, closing) = (secs[1], secs[2], secs[3])
        #expect(mixed.tokens[alpha.firstTokenId].displayText == "-")
        #expect(mixed.sectionStepTarget(secs, at(nil), delta: 1) == alpha.firstTokenId)
        #expect(mixed.currentSection(secs, at(alpha.firstTokenId - 1)) == 1)
        #expect(mixed.sectionStepTarget(secs, at(alpha.firstTokenId - 1), delta: 1) == beta.firstTokenId)
        #expect(mixed.sectionStepTarget(secs, at(beta.firstTokenId - 1), delta: 1) == closing.firstTokenId)
        #expect(mixed.sectionStepTarget(secs, at(beta.firstTokenId - 1), delta: -1) == alpha.firstTokenId)
    }
}
