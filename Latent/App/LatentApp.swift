import SwiftUI

/// Quitting waits a moment when the last answers still have to reach the phone.
@MainActor
final class QuitDelegate: NSObject, NSApplicationDelegate {
    var sync: SyncService?

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard let sync, sync.hasSomethingToSend else { return .terminateNow }
        Task {
            await sync.finish()
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }
}

@main
struct LatentApp: App {
    @NSApplicationDelegateAdaptor(QuitDelegate.self) private var quit
    @State private var appState: AppState
    @State private var router = Router()
    @State private var progress: ProgressStore
    @State private var study = StudyCoordinator()
    @State private var toaster = Toaster()
    @State private var exams = ExamCoordinator()
    @State private var ai: AIService
    @State private var sounds = SoundPlayer()
    @State private var sync: SyncService

    init() {
        if PreviewData.isOn {
            let store = PreviewData.store()
            PreviewData.seed(store)
            let app = AppState(defaults: PreviewData.defaults())
            _appState = State(initialValue: app)
            _progress = State(initialValue: store)
            _sync = State(
                initialValue: SyncService(
                    progress: store, app: app, keys: .keychain(SyncService.keychainService + ".preview")))
            _ai = State(
                initialValue: AIService(
                    defaults: PreviewData.defaults(), keychainService: "app.latent.Latent.openrouter.preview"))
        } else {
            let app = AppState()
            let store = ProgressStore()
            _appState = State(initialValue: app)
            _progress = State(initialValue: store)
            _sync = State(initialValue: SyncService(progress: store, app: app))
            _ai = State(initialValue: AIService())
        }
    }

    var body: some Scene {
        Window(Strings.appName.en, id: "main") {
            RootView()
                .environment(appState)
                .environment(router)
                .environment(progress)
                .environment(study)
                .environment(toaster)
                .environment(exams)
                .environment(ai)
                .environment(sounds)
                .environment(sync)
                .task { quit.sync = sync }
                .environment(\.lang, appState.lang)
                .resolvesMotion(appEnabled: appState.animationsOn)
                .frame(minWidth: Layout.minWindowWidth, minHeight: Layout.minWindowHeight)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentMinSize)
        .defaultSize(width: 1280, height: 820)
        .windowBackgroundDragBehavior(.enabled)
        .commands { LatentCommands(router: router, appState: appState) }
    }
}
