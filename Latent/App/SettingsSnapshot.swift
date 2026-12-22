import Foundation

/// Settings inside a backup. Every field is optional so older and newer backups still import.
/// The OpenRouter key is never part of it.
struct SettingsSnapshot: Codable, Sendable, Equatable {
    var language: String?
    var theme: String?
    var accent: String?
    var animationsOn: Bool?
    var soundsOn: Bool?
    var soundVolume: Double?
    var soundPreset: String?
    var newPerDay: Int?
    var maxReviewsPerDay: Int?
    var desiredRetention: Double?
    var sessionSize: String?
    var classicOnly: Bool?
    var readerFontSize: String?
    var userName: String?
    var focusCategoryIds: [String]?
    var onboardingDone: Bool?
    var priorityTermIds: [String]?
    /// Empty string: no track (nil means the backup is older than tracks).
    var trackId: String?
}

extension AppState {
    var settingsSnapshot: SettingsSnapshot {
        SettingsSnapshot(
            language: lang.rawValue, theme: theme.rawValue, accent: accent.rawValue, animationsOn: animationsOn,
            soundsOn: soundsOn, soundVolume: soundVolume, soundPreset: soundPreset.rawValue, newPerDay: newPerDay, maxReviewsPerDay: maxReviewsPerDay,
            desiredRetention: desiredRetention, sessionSize: sessionSize.rawValue, classicOnly: classicOnly,
            readerFontSize: readerFontSize.rawValue, userName: userName, focusCategoryIds: focusCategoryIds,
            onboardingDone: onboardingDone, priorityTermIds: priorityTermIds, trackId: trackId ?? "")
    }

    func apply(_ snapshot: SettingsSnapshot) {
        if let value = snapshot.language.flatMap(Lang.init) { lang = value }
        if let value = snapshot.theme.flatMap(AppTheme.init) { theme = value }
        if let value = snapshot.accent.flatMap(Accent.init) { accent = value }
        if let value = snapshot.animationsOn { animationsOn = value }
        if let value = snapshot.soundsOn { soundsOn = value }
        if let value = snapshot.soundVolume { soundVolume = min(max(value, 0), 1) }
        if let value = snapshot.soundPreset.flatMap(SoundPreset.init) { soundPreset = value }
        if let value = snapshot.newPerDay { newPerDay = min(max(value, 1), 100) }
        if let value = snapshot.maxReviewsPerDay { maxReviewsPerDay = min(max(value, 10), 9999) }
        if let value = snapshot.desiredRetention { desiredRetention = min(max(value, 0.85), 0.95) }
        if let value = snapshot.sessionSize.flatMap(SessionSize.init) { sessionSize = value }
        if let value = snapshot.classicOnly { classicOnly = value }
        if let value = snapshot.readerFontSize.flatMap(ReadingSize.init) { readerFontSize = value }
        if let value = snapshot.userName { userName = value }
        if let value = snapshot.focusCategoryIds { focusCategoryIds = value }
        if let value = snapshot.onboardingDone { onboardingDone = value }
        if let value = snapshot.priorityTermIds { priorityTermIds = value }
        if let value = snapshot.trackId { trackId = value.isEmpty ? nil : value }
    }
}
