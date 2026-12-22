import SwiftUI
import TeleprompterCore

@main
struct TeleprompterApp: App {
    @UIApplicationDelegateAdaptor private var delegate: AppDelegate
    @State private var library = ScriptLibrary()
    @State private var settings = AppSettings()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(library)
                .environment(settings)
        }
    }
}

/// What is on stage, for the external display to show the same thing.
@MainActor @Observable final class Stage {
    static let shared = Stage()
    var presenter: PresenterModel?
}

struct RootView: View {
    @Environment(ScriptLibrary.self) private var library
    @Environment(AppSettings.self) private var settings
    @State private var path: [Script.ID] = []
    @State private var presenting: (model: PresenterModel, script: Script)?
    @State private var failure: String?
    /// Where each script was left, and the text it was left in. Kept for this launch.
    @State private var places: [Script.ID: (text: String, tokenId: Int)] = [:]

    var body: some View {
        NavigationStack(path: $path) {
            LibraryView(path: $path)
                .navigationDestination(for: Script.ID.self) { id in
                    if let script = library.script(id) { EditorView(script: script, present: present) }
                }
        }
        .fullScreenCover(isPresented: .constant(presenting != nil)) {
            if let presenting {
                PresenterView(model: presenting.model, title: presenting.script.displayTitle) {
                    Task { await leave() }
                }
                .environment(settings)
            }
        }
        .alert("Couldn't open the script", isPresented: .constant(failure != nil)) {
            Button("OK") { failure = nil }
        } message: {
            Text(failure ?? "")
        }
    }

    private func present(_ script: Script) {
        do {
            let model = try PresenterModel(source: script.text, formatting: script.formatting, settings: settings)
            if let place = places[script.id] {
                if place.text == script.text {
                    model.goTo(place.tokenId)
                } else {
                    model.notice = "The script was edited, so the position was reset to the start."
                }
            }
            presenting = (model, script)
            Stage.shared.presenter = model
        } catch {
            failure = error.localizedDescription
        }
    }

    private func leave() async {
        guard let (model, script) = presenting else { return }
        await model.close()
        if let focus = model.focus { places[script.id] = (script.text, focus) }
        presenting = nil
        Stage.shared.presenter = nil
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication, configurationForConnecting session: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: session.role)
        if session.role == .windowExternalDisplayNonInteractive {
            configuration.delegateClass = ExternalDisplayDelegate.self
        }
        return configuration
    }
}

/// A second screen (HDMI, AirPlay as a separate display, a teleprompter monitor) shows the script
/// full screen while the phone keeps the controls.
final class ExternalDisplayDelegate: NSObject, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: ExternalDisplayView())
        window.isHidden = false
        self.window = window
    }
}

private struct ExternalDisplayView: View {
    var body: some View {
        if let model = Stage.shared.presenter {
            let palette = model.settings.display.theme.presenting(dark: true)
            ScriptView(
                script: model.script, formatting: model.formatting, sections: model.sections, snapshot: model.snapshot, lost: model.lost,
                jumpRange: nil, display: model.settings.display, palette: palette, onTap: nil
            )
            .background(Color(palette.bg))
            .ignoresSafeArea()
        } else {
            Color.black.ignoresSafeArea()
        }
    }
}
