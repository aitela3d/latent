import SwiftUI

@main
struct LatentApp: App {
    @State private var appState: AppState
    @State private var router = Router()
    @State private var progress: ProgressStore
    @State private var study = StudyCoordinator()
    @State private var toaster = Toaster()
    @State private var exams = ExamCoordinator()
    @State private var ai: AIService
    @State private var sounds = SoundPlayer()

    init() {
        if PreviewData.isOn {
            let store = PreviewData.store()
            PreviewData.seed(store)
            _appState = State(initialValue: AppState(defaults: PreviewData.defaults()))
            _progress = State(initialValue: store)
            _ai = State(
                initialValue: AIService(
                    defaults: PreviewData.defaults(), keychainService: "app.latent.Latent.openrouter.preview"))
        } else {
            _appState = State(initialValue: AppState())
            _progress = State(initialValue: ProgressStore())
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
