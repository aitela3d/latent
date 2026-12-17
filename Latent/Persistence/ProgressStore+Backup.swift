import Foundation
import SwiftData

/// Daily backups (keep 14), export / import, reset (SPEC §4, §5.11).
extension ProgressStore {
    static let backupsKept = 14
    static let dailyPrefix = "latent-"

    enum BackupError: Error, Equatable {
        case unreadable
        case newerFormat(Int)
    }

    static var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
    }

    func exportData(settings: SettingsSnapshot, now: Date = .now) throws -> Data {
        let file = try BackupFile(context: context, settings: settings, appVersion: Self.appVersion, now: now)
        return try BackupFile.encoder.encode(file)
    }

    /// Writes `latent-YYYY-MM-DD.json` once per study day and keeps the newest 14.
    /// Returns the file written, or nil when today's backup already exists.
    @discardableResult
    func dailyBackupIfNeeded(settings: SettingsSnapshot, now: Date = .now) -> URL? {
        let url = locations.backups.appending(path: "\(Self.dailyPrefix)\(day.key(for: now)).json")
        let manager = FileManager.default
        guard !manager.fileExists(atPath: url.path(percentEncoded: false)) else { return nil }
        do {
            try manager.createDirectory(at: locations.backups, withIntermediateDirectories: true)
            try exportData(settings: settings, now: now).write(to: url, options: .atomic)
            pruneDailyBackups()
            return url
        } catch {
            return nil
        }
    }

    /// Daily files only; manual safety copies (before import / reset) are kept.
    func dailyBackups() -> [URL] {
        let files =
            (try? FileManager.default.contentsOfDirectory(
                at: locations.backups, includingPropertiesForKeys: nil)) ?? []
        return files.filter { Self.isDailyName($0.lastPathComponent) }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    private func pruneDailyBackups() {
        for old in dailyBackups().dropLast(Self.backupsKept) {
            try? FileManager.default.removeItem(at: old)
        }
    }

    static func isDailyName(_ name: String) -> Bool {
        guard name.hasPrefix(dailyPrefix), name.hasSuffix(".json") else { return false }
        let date = name.dropFirst(dailyPrefix.count).dropLast(".json".count)
        return date.count == 10 && date.allSatisfy { $0.isNumber || $0 == "-" }
    }

    /// A safety copy before a destructive action, outside the daily rotation.
    @discardableResult
    func safetyBackup(_ label: String, settings: SettingsSnapshot, now: Date = .now) -> URL? {
        let stamp = ISO8601DateFormatter().string(from: now).replacingOccurrences(of: ":", with: "-")
        let url = locations.backups.appending(path: "before-\(label)-\(stamp).json")
        do {
            try FileManager.default.createDirectory(at: locations.backups, withIntermediateDirectories: true)
            try exportData(settings: settings, now: now).write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    /// Replaces all progress with the file's content and returns its settings.
    /// Validates the whole file before touching anything.
    func importData(_ data: Data, currentSettings: SettingsSnapshot) throws -> SettingsSnapshot {
        let file: BackupFile
        do {
            file = try BackupFile.decoder.decode(BackupFile.self, from: data)
        } catch {
            throw BackupError.unreadable
        }
        guard file.format <= BackupFile.currentFormat else { throw BackupError.newerFormat(file.format) }
        safetyBackup("import", settings: currentSettings)
        deleteEverything()
        file.insert(into: context)
        save()
        return file.settings
    }

    /// Settings → «Сбросить прогресс» (after a double confirmation in the UI).
    func resetProgress(settings: SettingsSnapshot) {
        safetyBackup("reset", settings: settings)
        deleteEverything()
        save()
    }

    private func deleteEverything() {
        try? context.delete(model: StudyCard.self)
        try? context.delete(model: ReviewEntry.self)
        try? context.delete(model: CustomTerm.self)
        try? context.delete(model: ArticleProgress.self)
        try? context.delete(model: DiagramProgress.self)
        try? context.delete(model: ExamResult.self)
        try? context.delete(model: DailyStat.self)
        try? context.delete(model: AchievementUnlock.self)
        try? context.delete(model: AIMessage.self)
    }
}
