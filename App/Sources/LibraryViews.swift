import SwiftUI
import TeleprompterCore
import UniformTypeIdentifiers

struct LibraryView: View {
    @Environment(ScriptLibrary.self) private var library
    @Binding var path: [Script.ID]
    @State private var importing = false
    @State private var importError: String?
    @State private var showSettings = false

    var body: some View {
        List {
            ForEach(library.scripts) { script in
                NavigationLink(value: script.id) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(script.displayTitle).font(.headline).lineLimit(1)
                        Text(script.text.prefix(140).replacingOccurrences(of: "\n", with: " "))
                            .font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
                        Text(script.modified, format: .relative(presentation: .named))
                            .font(.caption).foregroundStyle(.tertiary)
                    }
                    .padding(.vertical, 4)
                }
            }
            .onDelete { library.delete($0.map { library.scripts[$0].id }) }
        }
        .overlay {
            if library.scripts.isEmpty {
                ContentUnavailableView(
                    "No scripts", systemImage: "text.alignleft",
                    description: Text("Write one, paste one, or import a text file."))
            }
        }
        .navigationTitle("Scripts")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Settings", systemImage: "gearshape") { showSettings = true }
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button("Import", systemImage: "square.and.arrow.down") { importing = true }
                Button("New script", systemImage: "square.and.pencil") { path.append(library.add().id) }
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: Self.importTypes) { result in
            do {
                let url = try result.get()
                let text = try Self.read(url)
                path.append(library.add(title: url.deletingPathExtension().lastPathComponent, text: text).id)
            } catch {
                importError = error.localizedDescription
            }
        }
        .alert("Couldn't import", isPresented: .constant(importError != nil)) {
            Button("OK") { importError = nil }
        } message: {
            Text(importError ?? "")
        }
        .sheet(isPresented: $showSettings) { AppSettingsView() }
    }

    static let importTypes: [UTType] = [.plainText, .rtf, UTType("net.daringfireball.markdown") ?? .plainText]

    static func read(_ url: URL) throws -> String {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        if UTType(filenameExtension: url.pathExtension)?.conforms(to: .rtf) == true {
            return try NSAttributedString(url: url, options: [.documentType: NSAttributedString.DocumentType.rtf], documentAttributes: nil).string
        }
        return try String(contentsOf: url, encoding: .utf8)
    }
}

struct EditorView: View {
    @Environment(ScriptLibrary.self) private var library
    @State var script: Script
    let present: (Script) -> Void
    @State private var stats: ScriptStats?
    @FocusState private var editing: Bool

    /// Speaking pace for the time estimate, as on the web.
    private static let wordsPerMinute = 140.0

    var body: some View {
        VStack(spacing: 0) {
            TextField("Title", text: $script.title)
                .font(.title2.weight(.semibold))
                .padding(.horizontal)
                .padding(.vertical, 10)
            Divider()
            TextEditor(text: $script.text)
                .font(.body)
                .focused($editing)
                .scrollDismissesKeyboard(.interactively)
                .padding(.horizontal, 12)
                .overlay(alignment: .topLeading) {
                    if script.text.isEmpty {
                        Text("Write or paste your script. Blank lines separate paragraphs; lines starting with - or 1. are outline points.")
                            .foregroundStyle(.tertiary).padding(.horizontal, 17).padding(.top, 8).allowsHitTesting(false)
                    }
                }
        }
        .safeAreaInset(edge: .bottom) {
            HStack {
                if let stats, stats.words > 0 {
                    Text(summary(stats)).font(.footnote).foregroundStyle(.secondary).monospacedDigit()
                }
                Spacer()
                Button {
                    editing = false
                    library.update(script)
                    present(script)
                } label: {
                    Label("Present", systemImage: "play.fill").frame(minHeight: 36)
                }
                .buttonStyle(.borderedProminent)
                .disabled(stats?.words ?? 0 == 0)
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(.bar)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if editing { Button("Done") { editing = false } }
        }
        .task(id: script.text) {
            try? await Task.sleep(for: .milliseconds(250))
            stats = try? await ScriptStatsCounter.shared.stats(for: script.text)
        }
        .onChange(of: script) { library.update($1) }
    }

    private func summary(_ stats: ScriptStats) -> String {
        let minutes = max(1, Int((Double(stats.words) / Self.wordsPerMinute).rounded()))
        var parts = ["\(stats.words) words", "~\(minutes) min"]
        if stats.points > 0 { parts.append("\(stats.points) outline points") }
        if script.text.count >= ScriptLibrary.maxCharacters { parts.append("at the length limit") }
        return parts.joined(separator: " · ")
    }
}

struct AppSettingsView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var settings = settings
        NavigationStack {
            Form {
                Section {
                    EngineList(selection: $settings.engine)
                } header: {
                    Text("Voice")
                } footer: {
                    Text("Speech is recognized on this iPhone. Audio and your scripts never leave it.")
                }
                DisplaySection(display: $settings.display)
                Section("Diagnostics") {
                    Toggle("Show diagnostics while presenting", isOn: $settings.diagnostics)
                    NavigationLink("Engine bench") { BenchView() }
                    NavigationLink("Session heat and battery") { SessionsView() }
                }
                Section {
                    LabeledContent("Matcher", value: CoreSession.coreVersion)
                    NavigationLink("Acknowledgements") {
                        ScrollView {
                            Text(try! String(contentsOf: Bundle.main.url(forResource: "Acknowledgements", withExtension: "txt")!, encoding: .utf8))
                                .font(.footnote)
                                .textSelection(.enabled)
                                .padding()
                        }
                        .navigationTitle("Acknowledgements")
                    }
                    Link("Privacy policy", destination: URL(string: "https://rimorin.github.io/tk_teleprompter/privacy/")!)
                    Link("Support", destination: URL(string: "https://rimorin.github.io/tk_teleprompter/support/")!)
                } footer: {
                    Text("The web app's matcher, running in JavaScriptCore.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
        }
    }
}
