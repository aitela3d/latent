import AppKit
import Observation

/// App-wide state: preferences that affect every screen, plus the loaded content.
/// Preferences persist in UserDefaults as soon as they change.
@MainActor
@Observable
final class AppState {
    // MARK: Preferences

    var lang: Lang {
        didSet { defaults.set(lang.rawValue, forKey: Key.language) }
    }
    var theme: AppTheme {
        didSet {
            defaults.set(theme.rawValue, forKey: Key.theme)
            theme.apply()
        }
    }
    var accent: Accent {
        didSet { defaults.set(accent.rawValue, forKey: Key.accent) }
    }
    var animationsOn: Bool {
        didSet { defaults.set(animationsOn, forKey: Key.animationsOn) }
    }
    var soundsOn: Bool {
        didSet { defaults.set(soundsOn, forKey: Key.soundsOn) }
    }
    var soundVolume: Double {
        didSet { defaults.set(soundVolume, forKey: Key.soundVolume) }
    }
    var soundPreset: SoundPreset {
        didSet { defaults.set(soundPreset.rawValue, forKey: Key.soundPreset) }
    }
    /// New terms introduced per day, 1…100 (default 10).
    var newPerDay: Int {
        didSet { defaults.set(newPerDay, forKey: Key.newPerDay) }
    }
    var maxReviewsPerDay: Int {
        didSet { defaults.set(maxReviewsPerDay, forKey: Key.maxReviewsPerDay) }
    }
    /// FSRS desired retention, 0.85…0.95 (default 0.90).
    var desiredRetention: Double {
        didSet { defaults.set(desiredRetention, forKey: Key.desiredRetention) }
    }
    var sessionSize: SessionSize {
        didSet { defaults.set(sessionSize.rawValue, forKey: Key.sessionSize) }
    }
    /// «Только классика»: no quiz modes in study sessions.
    var classicOnly: Bool {
        didSet { defaults.set(classicOnly, forKey: Key.classicOnly) }
    }
    var readerFontSize: ReadingSize {
        didSet { defaults.set(readerFontSize.rawValue, forKey: Key.readerFontSize) }
    }
    /// Optional name for the greeting.
    var userName: String {
        didSet { defaults.set(userName, forKey: Key.userName) }
    }
    /// New terms come from these categories first, in this order (SPEC §5.2, §5.3).
    var focusCategoryIds: [String] {
        didSet { defaults.set(focusCategoryIds, forKey: Key.focusCategoryIds) }
    }
    /// Terms the owner asked to learn next («Учить», «Добавить все в изучение»); they lead the new queue.
    /// Last opened term pages, newest first (Библиотека → Недавние). Not part of backups.
    var recentTermIds: [String] {
        didSet { defaults.set(recentTermIds, forKey: Key.recentTermIds) }
    }
    var priorityTermIds: [String] {
        didSet { defaults.set(priorityTermIds, forKey: Key.priorityTermIds) }
    }
    /// The track whose terms are introduced before everything else («Подборка»); nil = usual order.
    var trackId: String? {
        didSet { defaults.set(trackId, forKey: Key.trackId) }
    }
    var onboardingDone: Bool {
        didSet { defaults.set(onboardingDone, forKey: Key.onboardingDone) }
    }
    var lastSeenContentVersion: String {
        didSet { defaults.set(lastSeenContentVersion, forKey: Key.lastSeenContentVersion) }
    }

    // MARK: Content

    private(set) var content: ContentStore = .empty
    @ObservationIgnored private var bundledContent: ContentStore = .empty
    private(set) var isContentLoaded = false
    /// The `Content` folder is not in the app bundle (a broken build).
    private(set) var contentFolderMissing = false

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        lang = defaults.string(forKey: Key.language).flatMap(Lang.init) ?? .default
        theme = defaults.string(forKey: Key.theme).flatMap(AppTheme.init) ?? .system
        accent = defaults.string(forKey: Key.accent).flatMap(Accent.init) ?? .default
        animationsOn = defaults.object(forKey: Key.animationsOn) as? Bool ?? true
        soundsOn = defaults.object(forKey: Key.soundsOn) as? Bool ?? true
        soundVolume = defaults.object(forKey: Key.soundVolume) as? Double ?? SoundCue.defaultVolume
        soundPreset = defaults.string(forKey: Key.soundPreset).flatMap(SoundPreset.init) ?? .default
        newPerDay = (defaults.object(forKey: Key.newPerDay) as? Int).map { min(max($0, 1), 100) } ?? 10
        maxReviewsPerDay = (defaults.object(forKey: Key.maxReviewsPerDay) as? Int).map { min(max($0, 10), 9999) } ?? 200
        desiredRetention =
            (defaults.object(forKey: Key.desiredRetention) as? Double).map { min(max($0, 0.85), 0.95) } ?? 0.90
        sessionSize = defaults.string(forKey: Key.sessionSize).flatMap(SessionSize.init) ?? .twenty
        classicOnly = defaults.bool(forKey: Key.classicOnly)
        readerFontSize = defaults.string(forKey: Key.readerFontSize).flatMap(ReadingSize.init) ?? .medium
        userName = defaults.string(forKey: Key.userName) ?? ""
        focusCategoryIds = defaults.stringArray(forKey: Key.focusCategoryIds) ?? Self.defaultFocus
        priorityTermIds = defaults.stringArray(forKey: Key.priorityTermIds) ?? []
        recentTermIds = defaults.stringArray(forKey: Key.recentTermIds) ?? []
        trackId = defaults.string(forKey: Key.trackId)
        onboardingDone = defaults.bool(forKey: Key.onboardingDone)
        lastSeenContentVersion = defaults.string(forKey: Key.lastSeenContentVersion) ?? ""
    }

    static let defaultFocus = ["comfyui", "agents", "weights"]

    /// Decodes all bundled content off the main thread. Safe to call more than once.
    func loadContent() async {
        guard !isContentLoaded else { return }
        guard let url = ContentLoader.bundledContentURL() else {
            contentFolderMissing = true
            isContentLoaded = true
            return
        }
        bundledContent = await Task.detached(priority: .userInitiated) { ContentLoader.load(from: url) }.value
        content = bundledContent
        isContentLoaded = true
    }

    /// Re-merges the owner's own terms into the content (after load, edits, backup import).
    func applyCustomTerms(_ custom: [Term]) async {
        let base = bundledContent
        content = await Task.detached(priority: .userInitiated) { CustomTerms.merge(base, custom: custom) }.value
    }

    enum Key {
        static let language = "language"
        static let theme = "theme"
        static let accent = "accent"
        static let animationsOn = "animationsOn"
        static let soundsOn = "soundsOn"
        static let soundVolume = "soundVolume"
        static let soundPreset = "soundPreset"
        static let newPerDay = "newPerDay"
        static let maxReviewsPerDay = "maxReviewsPerDay"
        static let desiredRetention = "desiredRetention"
        static let sessionSize = "sessionSize"
        static let classicOnly = "classicOnly"
        static let readerFontSize = "readerFontSize"
        static let userName = "userName"
        static let focusCategoryIds = "focusCategoryIds"
        static let onboardingDone = "onboardingDone"
        static let priorityTermIds = "priorityTermIds"
        static let trackId = "trackId"
        static let recentTermIds = "recentTermIds"
        static let lastSeenContentVersion = "lastSeenContentVersion"
    }
}

/// How many cards one study session holds (SPEC §5.3).
enum SessionSize: String, CaseIterable, Identifiable, Sendable {
    case twenty, forty, allDue

    var id: String { rawValue }

    /// nil = everything due today.
    var limit: Int? {
        switch self {
        case .twenty: 20
        case .forty: 40
        case .allDue: nil
        }
    }
}

enum AppTheme: String, CaseIterable, Identifiable, Sendable {
    case system, dark, light

    var id: String { rawValue }

    var name: LText {
        switch self {
        case .system: Strings.Settings.themeSystem
        case .dark: Strings.Settings.themeDark
        case .light: Strings.Settings.themeLight
        }
    }

    /// Sets the whole app's appearance, so the adaptive colour tokens follow at once.
    @MainActor
    func apply() {
        NSApp?.appearance =
            switch self {
            case .system: nil
            case .dark: NSAppearance(named: .darkAqua)
            case .light: NSAppearance(named: .aqua)
            }
    }
}

extension AppState {
    var activeTrack: LearningTrack? { content.track(trackId) }

    /// Queues terms to be introduced first; already introduced ones are dropped from the list.
    static let recentLimit = 40

    func noteViewed(_ termId: String) {
        guard recentTermIds.first != termId else { return }
        recentTermIds = Array(([termId] + recentTermIds.filter { $0 != termId }).prefix(Self.recentLimit))
    }

    func addToStudy(_ ids: [String], introduced: Set<String>) {
        var list = priorityTermIds.filter { !introduced.contains($0) }
        for id in ids where !list.contains(id) && !introduced.contains(id) && content.terms[id] != nil {
            list.append(id)
        }
        priorityTermIds = list
    }
}
