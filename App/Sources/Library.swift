import Foundation
import Observation

struct Script: Codable, Identifiable, Hashable {
    var id = UUID()
    var title: String
    var text: String
    var formatting: Formatting?
    var modified = Date()

    /// The title, or the script's first line when it has none.
    var displayTitle: String {
        if !title.trimmingCharacters(in: .whitespaces).isEmpty { return title }
        let first = text.split(whereSeparator: \.isNewline).first.map(String.init) ?? ""
        return first.isEmpty ? "Untitled" : String(first.prefix(60))
    }
}

/// The user's scripts, kept on the device only, in one JSON file.
@MainActor @Observable final class ScriptLibrary {
    static let maxCharacters = 100_000

    private(set) var scripts: [Script] = []
    private let url = URL.applicationSupportDirectory.appending(path: "scripts.json")

    init() {
        if let data = try? Data(contentsOf: url), let saved = try? JSONDecoder().decode([Script].self, from: data) {
            scripts = saved
        } else {
            scripts = [Script(title: "Sample talk", text: sampleScript)]
        }
    }

    func script(_ id: Script.ID) -> Script? { scripts.first { $0.id == id } }

    @discardableResult func add(title: String = "", text: String = "", formatting: Formatting? = nil) -> Script {
        let script = Script(title: title, text: String(text.prefix(Self.maxCharacters)), formatting: formatting)
        scripts.insert(script, at: 0)
        save()
        return script
    }

    func update(_ script: Script) {
        guard let i = scripts.firstIndex(where: { $0.id == script.id }), scripts[i] != script else { return }
        var changed = script
        changed.text = String(changed.text.prefix(Self.maxCharacters))
        changed.modified = Date()
        scripts.remove(at: i)
        scripts.insert(changed, at: 0)
        save()
    }

    func delete(_ ids: some Sequence<Script.ID>) {
        let ids = Set(ids)
        scripts.removeAll { ids.contains($0.id) }
        save()
    }

    private func save() {
        try? FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
        try? JSONEncoder().encode(scripts).write(to: url, options: [.atomic, .completeFileProtection])
    }
}

let sampleScript = """
    Good morning, everyone, and thank you for being here today.

    I want to talk about something that affects every team in this building: how we decide what to build next. Over the last year, we shipped twenty-three features. Some of them changed how our customers work. Others were barely used.

    So what separated the two? It was not the size of the team, and it was not the budget. The features that mattered started with a conversation with a real customer, before a single line of code was written.

    Here is the plan for the next quarter. First, every project starts with five customer interviews. Second, we publish what we learn in a shared notebook that anyone can read. Third, we review the results together at the end of each month.

    None of this is complicated. But it does require discipline, and it requires all of us to be comfortable hearing that our favorite idea is not what customers need.

    Thank you. I am happy to take your questions.
    """
