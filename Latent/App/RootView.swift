import SwiftUI

/// Window content: the shell once content is loaded.
struct RootView: View {
    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(StudyCoordinator.self) private var study
    @Environment(SoundPlayer.self) private var sounds
    @Environment(SyncService.self) private var sync
    @Environment(\.lang) private var lang

    var body: some View {
        ZStack {
            Palette.background.ignoresSafeArea()
            if appState.isContentLoaded {
                MainShell()
                if !appState.onboardingDone {
                    OnboardingView()
                        .transition(.opacity)
                } else if case let entries = WhatsNew.entries(
                    meta: appState.content.meta, lastSeen: appState.lastSeenContentVersion), !entries.isEmpty
                {
                    WhatsNewView(entries: entries)
                        .transition(.opacity)
                }
            } else {
                Text(Strings.Content.loading(lang))
                    .font(Typo.body)
                    .foregroundStyle(Palette.text2)
            }
        }
        .containerBackground(Palette.background, for: .window)
        .tint(appState.accent.fill)
        .environment(\.accent, appState.accent)
        .task {
            await appState.loadContent()
            await appState.applyCustomTerms(progress.customTerms())
            progress.content = appState.content
            // First sight of the content: nothing to compare with, so no «Что нового».
            if appState.lastSeenContentVersion.isEmpty {
                appState.lastSeenContentVersion = appState.content.meta.contentVersion
            }
            _ = progress.refreshDay()
            progress.dailyBackupIfNeeded(settings: appState.settingsSnapshot)
            await sync.start()
        }
        // Each of these does nothing while sync is off.
        .onChange(of: progress.revision) { sync.noteLocalChange() }
        .onChange(of: appState.sharedSettings) { sync.noteLocalChange() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            sync.becameActive()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in
            sync.resignedActive()
        }
        // The app may stay open for days: a new day needs fresh counters and its own backup.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            guard appState.isContentLoaded, progress.refreshDay() else { return }
            progress.dailyBackupIfNeeded(settings: appState.settingsSnapshot)
        }
        .onChange(of: appState.theme, initial: true) { _, theme in theme.apply() }
        .onChange(of: appState.soundsOn ? appState.soundVolume : 0, initial: true) { _, volume in
            sounds.volume = volume
        }
        .onChange(of: appState.soundPreset, initial: true) { _, preset in sounds.preset = preset }
        .onAppear { study.sound = { [sounds] cue in sounds.play(cue) } }
    }
}
