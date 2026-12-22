import SpeechEngines
import SwiftUI
import TeleprompterCore

struct PresenterView: View {
    let model: PresenterModel
    let title: String
    let onLeave: () -> Void

    @Environment(\.scenePhase) private var scenePhase
    @State private var showSettings = false
    @State private var confirmLeave = false
    @State private var holdHint: String?
    @State private var micHint = true

    private var settings: AppSettings { model.settings }
    @Environment(\.colorScheme) private var scheme
    private var palette: Palette { settings.display.theme.presenting(dark: scheme == .dark) }

    var body: some View {
        ZStack {
            Color(palette.bg).ignoresSafeArea()
            ScriptView(
                script: model.script, formatting: model.formatting, sections: model.sections, snapshot: model.snapshot, lost: model.lost,
                jumpRange: model.jumpSnippet?.range, display: settings.display, palette: palette,
                onTap: model.tapMovesCursor ? { model.goTo($0) } : nil
            )
            .mask {
                VStack(spacing: 0) {
                    LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).frame(height: 40)
                    Color.black
                }
            }
            .accessibilityLabel("Script")
            .accessibilityHint(model.tapMovesCursor ? "Tap a word to continue from there." : "")
        }
        .safeAreaInset(edge: .top, spacing: 0) { topBar }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 10) {
                toasts
                dock
            }
            .padding(.bottom, 8)
        }
        #if DEBUG
        .overlay(alignment: .topTrailing) {
            if settings.diagnostics { DiagnosticsPanel(model: model).padding(.top, 64).padding(.trailing, 12) }
        }
        #endif
        .environment(\.colorScheme, palette.isDark ? .dark : .light)
        .tint(Color(palette.accent))
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .sheet(isPresented: $showSettings) {
            PresenterSettings(model: model)
                .presentationDetents([.medium, .large])
                .preferredColorScheme(palette.isDark ? .dark : .light)
        }
        .alert("Stop and leave?", isPresented: $confirmLeave) {
            Button("Stop and leave", role: .destructive) { onLeave() }
            Button("Keep going", role: .cancel) {}
        } message: {
            Text("This stops following your voice. Your place is kept.")
        }
        .onChange(of: scenePhase) { model.scenePhaseChanged($1) }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    // MARK: Top bar

    private var topBar: some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                Button {
                    if model.active { confirmLeave = true } else { onLeave() }
                } label: {
                    Image(systemName: "chevron.left").font(.body.weight(.semibold)).frame(width: 44, height: 44)
                }
                .glassEffect(.regular.interactive(), in: .circle)
                .accessibilityLabel("Back to scripts")
                Text(title).font(.subheadline.weight(.semibold)).lineLimit(1)
                Spacer(minLength: 4)
                HStack(spacing: 12) {
                    StatusPill(model: model)
                    if let start = model.startedAt {
                        TimelineView(.periodic(from: start, by: 1)) { context in
                            Text(Duration.seconds(context.date.timeIntervalSince(start).rounded(.down))
                                .formatted(.time(pattern: .minuteSecond)))
                        }
                        .font(.footnote.weight(.medium).monospacedDigit())
                        .accessibilityLabel("Time speaking")
                    }
                    if let section = model.section, model.sections.count > 1 {
                        Text("\(section + 1)/\(model.sections.count)")
                            .font(.footnote.weight(.medium).monospacedDigit()).foregroundStyle(.secondary)
                            .accessibilityLabel("Section \(section + 1) of \(model.sections.count)")
                    }
                }
                .padding(.horizontal, 14)
                .frame(minHeight: 44)
                .glassEffect(.regular, in: .capsule)
                .layoutPriority(1)
            }
            ProgressView(value: model.progress).progressViewStyle(.linear).tint(Color(palette.accent))
                .accessibilityLabel("Progress through the script")
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 4)
        .foregroundStyle(Color(palette.fg))
    }

    // MARK: Toasts

    @ViewBuilder private var toasts: some View {
        if let error = model.error {
            Toast(text: error, systemImage: "exclamationmark.triangle") { model.error = nil }
        } else if let notice = model.notice {
            Toast(text: notice, systemImage: "info.circle") { model.notice = nil }
        } else if let jump = model.jumpSnippet, let target = model.snapshot.jump {
            Button {
                model.goTo(target + 1)
            } label: {
                Label {
                    Text("Jump to “…\(jump.text)”").lineLimit(1)
                } icon: {
                    Image(systemName: "arrow.uturn.down")
                }
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.interactive(), in: .capsule)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        } else if let holdHint {
            Toast(text: holdHint, systemImage: "hand.tap") { self.holdHint = nil }
                .task(id: holdHint) {
                    try? await Task.sleep(for: .seconds(2.5))
                    self.holdHint = nil
                }
        } else if micHint && !model.active {
            Toast(text: "Tap the mic and start speaking. The script follows your voice.", systemImage: "mic") {
                micHint = false
            }
        }
    }

    // MARK: Dock

    private var dock: some View {
        HStack(spacing: 6) {
            let paused = model.snapshot.status == .paused
            DockButton(
                "Previous section", "go to the previous section", systemImage: "backward.end", hold: model.active,
                holdHint: $holdHint
            ) { model.step(-1) }
            DockButton(
                paused ? "Resume following" : "Pause following", paused ? "resume following" : "pause following",
                systemImage: paused ? "play" : "pause", hold: model.active, holdHint: $holdHint
            ) { model.togglePause() }
            .disabled(model.snapshot.status == .idle)
            MicButton(model: model, holdHint: $holdHint).padding(.horizontal, 6)
            DockButton(
                "Next section", "go to the next section", systemImage: "forward.end", hold: model.active,
                holdHint: $holdHint
            ) { model.step(1) }
            DockButton("Settings", "open settings", systemImage: "gearshape", hold: model.active, holdHint: $holdHint) {
                showSettings = true
            }
        }
        .padding(6)
        .glassEffect(.regular, in: .capsule)
        .foregroundStyle(Color(palette.fg))
    }
}

/// Acts on a tap while the presenter is idle. While it follows a voice, a stray tap only shows a hint
/// and acting takes a 0.6 s hold, like the mic.
private struct DockButton: View {
    let label: String
    let verb: String
    let systemImage: String
    let hold: Bool
    @Binding var holdHint: String?
    let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled

    init(
        _ label: String, _ verb: String, systemImage: String, hold: Bool, holdHint: Binding<String?>,
        action: @escaping () -> Void
    ) {
        (self.label, self.verb, self.systemImage, self.hold, _holdHint, self.action) =
            (label, verb, systemImage, hold, holdHint, action)
    }

    var body: some View {
        Image(systemName: systemImage).font(.title3).frame(width: 48, height: 48)
            .opacity(isEnabled ? 1 : 0.35)
            .contentShape(.rect)
            .onTapGesture { if hold { holdHint = "Hold to \(verb)." } else { action() } }
            .onLongPressGesture(minimumDuration: 0.6, perform: action)
            .accessibilityElement()
            .accessibilityLabel(label)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { action() }
    }
}

/// Tap to start; once on, a stray tap only shows a hint, and stopping takes a 0.6 s hold.
private struct MicButton: View {
    let model: PresenterModel
    @Binding var holdHint: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let on = model.active
        ZStack {
            Circle().fill(on ? AnyShapeStyle(.tint) : AnyShapeStyle(Color.primary.opacity(0.12)))
            Circle()
                .stroke(.tint.opacity(0.5), lineWidth: 3)
                .scaleEffect(reduceMotion ? 1 : 1 + 0.35 * model.level)
                .opacity(model.source == .microphone ? 0.3 + 0.7 * model.level : 0)
                .animation(.easeOut(duration: 0.12), value: model.level)
            if model.starting {
                ProgressView()
            } else {
                Image(systemName: model.source == .simulation ? "waveform" : on ? "mic.fill" : "mic")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(on ? Color(uiColor: .systemBackground) : .primary)
            }
        }
        .frame(width: 60, height: 60)
        .contentShape(.circle)
        .onTapGesture {
            if on { holdHint = "Hold the button to stop." } else { Task { await model.startMicrophone() } }
        }
        .onLongPressGesture(minimumDuration: 0.6) {
            if on { Task { await model.stop() } }
        }
        .accessibilityElement()
        .accessibilityLabel(
            model.source == .simulation ? "Stop simulation" : on ? "Stop microphone" : "Start microphone")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            Task { if on { await model.stop() } else { await model.startMicrophone() } }
        }
    }
}

struct StatusPill: View {
    let model: PresenterModel

    var body: some View {
        let (label, color) = describe
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label).font(.footnote.weight(.medium)).lineLimit(1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityHint(hint ?? "")
    }

    private var describe: (String, Color) {
        if model.starting { return ("Starting…", .yellow) }
        switch model.snapshot.status {
        case .idle: return ("Mic off", .gray)
        case .uncertain where model.lost: return ("Finding your place", .yellow)
        case .tracking, .uncertain:
            switch model.source {
            case .simulation: return ("Following (simulated)", .green)
            case .microphone: return ("Listening", .green)
            case .none: return ("Following", .green)
            }
        case .paused: return ("Paused", .orange)
        case .disconnected: return ("Disconnected", .red)
        }
    }

    private var hint: String? {
        switch model.snapshot.status {
        case .uncertain where model.lost: "Back on script, it finds you. Or tap where you are."
        case .paused: "Paused. Resume, or move through the script yourself."
        default: nil
        }
    }
}

private struct Toast: View {
    let text: String
    let systemImage: String
    let dismiss: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Image(systemName: systemImage)
                Text(text).font(.subheadline).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 12)
            Spacer(minLength: 0)
            Button(action: dismiss) {
                Image(systemName: "xmark").font(.footnote.weight(.bold)).frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dismiss")
        }
        .padding(.leading, 16)
        .padding(.trailing, 4)
        .frame(maxWidth: 520)
        .glassEffect(.regular, in: .rect(cornerRadius: 22))
        .padding(.horizontal, 12)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

/// The matcher's view of things, for checking what an engine hears. Words stay on screen only.
private struct DiagnosticsPanel: View {
    let model: PresenterModel

    var body: some View {
        let s = model.snapshot
        VStack(alignment: .leading, spacing: 3) {
            Text("status \(s.status.rawValue) · confirmed \(s.confirmed.map(String.init) ?? "–") · tentative \(s.tentative.map(String.init) ?? "–")")
            if let d = s.decision {
                Text("\(d.kind) → \(d.tokenId.map(String.init) ?? "–") score \(d.score.map { String(format: "%.2f", $0) } ?? "–") idf \(d.distinctiveness.map { String(format: "%.1f", $0) } ?? "–")")
                Text("phrase: \(d.phrase.joined(separator: " "))").lineLimit(1)
            }
            Text("misses \(s.misses)\(s.jump.map { " · pending jump \($0)" } ?? "")")
            Text("heard: \(s.heard)").lineLimit(2)
            Text("interim: \(s.interim)").lineLimit(1).foregroundStyle(.secondary)
        }
        .font(.caption2.monospaced())
        .padding(10)
        .frame(maxWidth: 340, alignment: .leading)
        .background(.ultraThinMaterial, in: .rect(cornerRadius: 12))
        .allowsHitTesting(false)
    }
}
