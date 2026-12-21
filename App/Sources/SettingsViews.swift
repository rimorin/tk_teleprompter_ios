import SpeechEngines
import SwiftUI
import TeleprompterCore

struct PresenterSettings: View {
    let model: PresenterModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var settings = model.settings
        NavigationStack {
            Form {
                Section {
                    EngineList(selection: $settings.engine)
                } header: {
                    Text("Voice")
                } footer: {
                    Text(model.active ? "Applies the next time you start the microphone." : "Speech is recognized on this iPhone. Audio and your script never leave it.")
                }
                DisplaySection(display: $settings.display)
                Section {
                    ForEach(SimScenario.allCases) { scenario in
                        Button(scenario.label) {
                            dismiss()
                            Task { await model.simulate(scenario) }
                        }
                        .disabled(model.active)
                    }
                } header: {
                    Text("Practice without a microphone")
                } footer: {
                    Text("A simulated speaker reads from where you are, so you can see how following looks.")
                }
                Section {
                    Toggle("Show diagnostics", isOn: $settings.diagnostics)
                } footer: {
                    Text("Live transcript and matcher decisions, on screen only.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
        }
    }
}

struct DisplaySection: View {
    @Binding var display: DisplaySettings

    var body: some View {
        Section("Display") {
            LabeledSlider("Text size", value: $display.fontSize, in: DisplaySettings.fontSizeRange, step: 2) { "\(Int($0)) pt" }
            LabeledSlider("Line spacing", value: $display.lineHeight, in: DisplaySettings.lineHeightRange, step: 0.1) {
                String(format: "%.1f", $0)
            }
            LabeledSlider("Reading line", value: $display.readingZone, in: DisplaySettings.readingZoneRange, step: 0.05) {
                "\(Int(($0 * 100).rounded()))% down"
            }
            LabeledSlider("Column width", value: $display.columnWidth, in: DisplaySettings.columnWidthRange, step: 2) {
                "\(Int($0)) em"
            }
            Picker("Typeface", selection: $display.typeface) {
                ForEach(Typeface.allCases) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented)
            Picker("Theme", selection: $display.theme) {
                ForEach(Theme.allCases) { Text($0.label).tag($0) }
            }
            Toggle(isOn: $display.mirrored) {
                VStack(alignment: .leading) {
                    Text("Mirror text")
                    Text("For beam-splitter teleprompter glass").font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }
}

private struct LabeledSlider: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let format: (Double) -> String

    init(
        _ title: String, value: Binding<Double>, in range: ClosedRange<Double>, step: Double,
        format: @escaping (Double) -> String
    ) {
        (self.title, _value, self.range, self.step, self.format) = (title, value, range, step, format)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title)
                Spacer()
                Text(format(value)).foregroundStyle(.secondary).monospacedDigit()
            }
            Slider(value: $value, in: range, step: step) { Text(title) }
        }
    }
}

/// The engines, whether each is on the phone, and a download button for those that are not.
struct EngineList: View {
    @Binding var selection: EngineKind
    @State private var installed: [EngineKind: Bool] = [:]
    @State private var progress: [EngineKind: Double] = [:]
    @State private var failure: [EngineKind: String] = [:]

    var body: some View {
        ForEach(EngineKind.allCases) { kind in
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: selection == kind ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(selection == kind ? Color.accentColor : .secondary)
                    .font(.title3)
                VStack(alignment: .leading, spacing: 3) {
                    Text(kind.name)
                    Text(kind.summary).font(.caption).foregroundStyle(.secondary)
                    if let failure = failure[kind] {
                        Text(failure).font(.caption).foregroundStyle(.red)
                    }
                    if let p = progress[kind] {
                        ProgressView(value: p).accessibilityLabel("Downloading \(kind.name)")
                    }
                }
                Spacer(minLength: 0)
                status(kind)
            }
            .contentShape(.rect)
            .onTapGesture { selection = kind }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(selection == kind ? [.isButton, .isSelected] : .isButton)
        }
        .task {
            for kind in EngineKind.allCases { installed[kind] = await makeEngine(kind).isInstalled() }
        }
    }

    @ViewBuilder private func status(_ kind: EngineKind) -> some View {
        switch installed[kind] {
        case nil: ProgressView()
        case true?: Text("On iPhone").font(.caption).foregroundStyle(.secondary)
        case false?:
            if progress[kind] == nil {
                Button("Download") { download(kind) }
                    .buttonStyle(.bordered)
                    .accessibilityLabel("Download \(kind.name), \(kind.downloadSize)")
                    .overlay(alignment: .bottom) {
                        Text(kind.downloadSize).font(.caption2).foregroundStyle(.secondary).fixedSize().offset(y: 18)
                    }
            }
        }
    }

    private func download(_ kind: EngineKind) {
        progress[kind] = 0
        failure[kind] = nil
        Task {
            do {
                try await makeEngine(kind).prepare { p in Task { @MainActor in progress[kind] = p } }
                installed[kind] = true
                selection = kind
            } catch {
                failure[kind] = "Download failed: \(error.localizedDescription)"
            }
            progress[kind] = nil
        }
    }
}
