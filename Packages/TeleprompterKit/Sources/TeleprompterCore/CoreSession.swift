import Foundation
import JavaScriptCore

public enum CoreError: Error, LocalizedError {
    case javascript(String)

    public var errorDescription: String? {
        switch self {
        case .javascript(let message): "Script engine error: \(message)"
        }
    }
}

/// The web app's TypeScript core (tokenizer, matcher, stable-words rule, simulator), bundled by the
/// web repo and run in JavaScriptCore, so both apps share one matcher. Each context is used only by
/// the actor that owns it.
enum CoreRuntime {
    static let bundle: String = {
        let url = Bundle.module.url(forResource: "teleprompter-core", withExtension: "js")!
        return try! String(contentsOf: url, encoding: .utf8)
    }()

    /// The web commit the bundle was built from.
    static let source: String = {
        let url = Bundle.module.url(forResource: "SOURCE", withExtension: nil)!
        return (try? String(contentsOf: url, encoding: .utf8))?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "?"
    }()

    static func makeContext() -> (JSContext, JSValue) {
        let context = JSContext()!
        #if DEBUG
            context.isInspectable = true
        #endif
        context.evaluateScript(bundle)
        return (context, context.objectForKeyedSubscript("TeleprompterCore"))
    }

    static func call(_ object: JSValue, _ method: String, _ arguments: [Any] = []) throws -> String {
        let result = object.invokeMethod(method, withArguments: arguments)
        if let exception = object.context.exception {
            object.context.exception = nil
            throw CoreError.javascript(exception.toString())
        }
        return result?.toString() ?? ""
    }

    static func decode<T: Decodable>(_ type: T.Type, _ json: String) throws -> T {
        try JSONDecoder().decode(type, from: Data(json.utf8))
    }
}

/// One script being presented: its parsed tokens, the matcher state and the stable-words rule.
public actor CoreSession {
    public nonisolated let script: ParsedScript
    public nonisolated let bullets: [OutlineBullet]
    private let context: JSContext
    private let session: JSValue
    private var lastSnapshot = TrackingSnapshot.initial

    /// The web commit the shared core was built from, for diagnostics.
    public static var coreVersion: String { CoreRuntime.source }

    public init(source: String) throws {
        let (context, core) = CoreRuntime.makeContext()
        let session = core.invokeMethod("createSession", withArguments: [source])!
        if let exception = context.exception { throw CoreError.javascript(exception.toString()) }
        self.context = context
        self.session = session
        script = try CoreRuntime.decode(ParsedScript.self, session.objectForKeyedSubscript("script").toString())
        bullets = try CoreRuntime.decode([OutlineBullet].self, session.objectForKeyedSubscript("bullets").toString())
    }

    public var snapshot: TrackingSnapshot { lastSnapshot }

    private func run(_ method: String, _ arguments: [Any] = []) throws -> TrackingSnapshot {
        lastSnapshot = try CoreRuntime.decode(TrackingSnapshot.self, CoreRuntime.call(session, method, arguments))
        return lastSnapshot
    }

    @discardableResult public func start() throws -> TrackingSnapshot { try run("start") }
    @discardableResult public func pause() throws -> TrackingSnapshot { try run("pause") }
    @discardableResult public func stop() throws -> TrackingSnapshot { try run("stop") }
    @discardableResult public func disconnect() throws -> TrackingSnapshot { try run("disconnect") }

    /// A manual move: the only way the confirmed cursor ever goes back.
    @discardableResult public func reposition(to tokenId: Int) throws -> TrackingSnapshot {
        try run("reposition", [tokenId])
    }

    /// Start of a new engine stream: a fresh transcript, finalizing words once `stableAfterWords`
    /// newer words follow them.
    @discardableResult public func beginStream(stableAfterWords: Int) throws -> TrackingSnapshot {
        try run("beginStream", [stableAfterWords])
    }

    @discardableResult public func hear(_ hypothesis: UtteranceHypothesis) throws -> TrackingSnapshot {
        let json = String(decoding: try JSONEncoder().encode(hypothesis), as: UTF8.self)
        return try run("hear", [json])
    }

    @discardableResult public func replay(eventJSON: String) throws -> TrackingSnapshot {
        try run("replay", [eventJSON])
    }

    public func simulate(_ scenario: SimScenario, from tokenId: Int, seed: Int) throws -> [SimulatedEvent] {
        let json = try CoreRuntime.call(session, "simulate", [scenario.rawValue, tokenId, seed])
        let events = try JSONSerialization.jsonObject(with: Data(json.utf8)) as! [[String: Any]]
        return try events.map {
            let event = try JSONSerialization.data(withJSONObject: $0["event"]!)
            return SimulatedEvent(atMs: $0["atMs"] as! Double, eventJSON: String(decoding: event, as: UTF8.self))
        }
    }
}

/// Word and point counts for the script editor, from one long-lived context.
public actor ScriptStatsCounter {
    public static let shared = ScriptStatsCounter()
    private let core: JSValue

    private init() {
        core = CoreRuntime.makeContext().1
    }

    public func stats(for source: String) throws -> ScriptStats {
        try CoreRuntime.decode(ScriptStats.self, CoreRuntime.call(core, "scriptStats", [source]))
    }
}
