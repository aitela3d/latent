import Foundation

/// Debug builds only: `open Latent.app --args -preview-data` runs with an in-memory progress store,
/// throw-away settings and a few due review cards, so UI checks never touch the owner's data.
enum PreviewData {
    static let flag = "-preview-data"

    static var isOn: Bool {
        #if DEBUG
            ProcessInfo.processInfo.arguments.contains(flag)
        #else
            false
        #endif
    }

    @MainActor
    static func defaults() -> UserDefaults {
        let name = "latent-preview"
        let defaults = UserDefaults(suiteName: name) ?? .standard
        defaults.removePersistentDomain(forName: name)
        // `-preview-whats-new`: skip onboarding and pretend the content was last seen at 0.0.
        if ProcessInfo.processInfo.arguments.contains("-preview-whats-new") {
            defaults.set(true, forKey: AppState.Key.onboardingDone)
            defaults.set("0.0", forKey: AppState.Key.lastSeenContentVersion)
        }
        return defaults
    }

    @MainActor
    static func store() -> ProgressStore {
        ProgressStore(
            inMemoryWith: DataLocations(
                root: FileManager.default.temporaryDirectory.appending(path: "latent-preview", directoryHint: .isDirectory)))
    }

    /// Four terms learned a month ago, now due.
    @MainActor
    static func seed(_ progress: ProgressStore) {
        let scheduler = Scheduler(desiredRetention: 0.9, fuzz: false)
        let past = Date.now.addingTimeInterval(-30 * 86_400)
        for id in ["api", "cfg", "gguf", "eval"] {
            progress.record(termId: id, grade: .easy, mode: .classic, elapsedMs: 1000, scheduler: scheduler, now: past)
        }
    }
}
