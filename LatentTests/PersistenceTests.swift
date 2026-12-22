import Foundation
import SwiftData
import Testing

@testable import Latent

@MainActor
struct PersistenceTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let scheduler = Scheduler(desiredRetention: 0.9, fuzz: false)

    private func tempLocations() -> DataLocations {
        DataLocations(
            root: FileManager.default.temporaryDirectory.appending(
                path: "latent-tests-\(UUID().uuidString)", directoryHint: .isDirectory))
    }

    @Test func recordingUpdatesCardLogAndDay() throws {
        let store = ProgressStore(inMemoryWith: tempLocations())
        store.record(termId: "lora", grade: .good, mode: .intro, elapsedMs: 4200, scheduler: scheduler, now: now)
        let card = try #require(store.card("lora"))
        #expect(card.state == .learning)
        #expect(card.introducedAt == now)
        let stat = store.stat(for: now)
        #expect(stat.newIntroduced == 1)
        #expect(stat.reviews == 0)
        #expect(stat.correct == 1)
        #expect(stat.secondsStudied == 4)
        #expect(try store.context.fetchCount(FetchDescriptor<ReviewEntry>()) == 1)
        #expect(store.introducedCards().keys.sorted() == ["lora"])
        #expect(store.revision > 0)
    }

    @Test func practiceDoesNotTouchFSRS() throws {
        let store = ProgressStore(inMemoryWith: tempLocations())
        store.record(termId: "cfg", grade: .easy, mode: .classic, elapsedMs: 1000, scheduler: scheduler, now: now)
        let before = try #require(store.card("cfg")).srs
        store.recordPractice(termId: "cfg", correct: false, mode: .match, elapsedMs: 900, now: now)
        #expect(try #require(store.card("cfg")).srs == before)
        let practice = try store.context.fetch(FetchDescriptor<ReviewEntry>()).filter(\.isPractice)
        #expect(practice.count == 1)
    }

    @Test func exportImportRoundTrip() throws {
        let store = ProgressStore(inMemoryWith: tempLocations())
        store.record(termId: "lora", grade: .easy, mode: .classic, elapsedMs: 2000, scheduler: scheduler, now: now)
        store.record(termId: "gguf", grade: .again, mode: .quiz, elapsedMs: 3000, scheduler: scheduler, now: now)
        store.setFavorite("api", true)
        store.setNote("lora", "rank 16 is enough")
        store.context.insert(
            ExamResult(scopeId: "weights", date: now, score: 8, total: 10, wrongTermIds: ["q8-0"], difficulty: "normal"))
        store.save()
        var settings = SettingsSnapshot()
        settings.trackId = "self-checking-pipelines"
        settings.newPerDay = 15
        let exported = try store.exportData(settings: settings, now: now)

        store.resetProgress(settings: settings)
        #expect(store.allCards().isEmpty)

        let restored = try store.importData(exported, currentSettings: SettingsSnapshot())
        #expect(restored.trackId == "self-checking-pipelines")
        #expect(restored.newPerDay == 15)
        let again = try BackupFile.decoder.decode(BackupFile.self, from: store.exportData(settings: settings, now: now))
        let original = try BackupFile.decoder.decode(BackupFile.self, from: exported)
        #expect(again.cards == original.cards)
        #expect(again.reviews == original.reviews)
        #expect(again.exams == original.exams)
        #expect(again.days == original.days)
        #expect(try #require(store.card("lora")).note == "rank 16 is enough")
        #expect(try #require(store.card("api")).isFavorite)
    }

    @Test func importRejectsGarbageAndKeepsData() throws {
        let store = ProgressStore(inMemoryWith: tempLocations())
        store.record(termId: "lora", grade: .good, mode: .intro, elapsedMs: 1000, scheduler: scheduler, now: now)
        #expect(throws: ProgressStore.BackupError.unreadable) {
            try store.importData(Data("not json".utf8), currentSettings: SettingsSnapshot())
        }
        #expect(store.card("lora") != nil)
    }

    @Test func dailyBackupKeepsFourteen() throws {
        let locations = tempLocations()
        let store = ProgressStore(inMemoryWith: locations)
        try FileManager.default.createDirectory(at: locations.backups, withIntermediateDirectories: true)
        for day in 1...16 {
            let name = String(format: "latent-2026-11-%02d.json", day)
            try Data("{}".utf8).write(to: locations.backups.appending(path: name))
        }
        try Data("{}".utf8).write(to: locations.backups.appending(path: "before-import-x.json"))
        let written = try #require(store.dailyBackupIfNeeded(settings: SettingsSnapshot(), now: now))
        #expect(store.dailyBackup(at: written) != nil)
        let daily = store.dailyBackups().map(\.lastPathComponent)
        #expect(daily.count == ProgressStore.backupsKept)
        #expect(daily.last == written.lastPathComponent)
        #expect(!daily.contains("latent-2026-11-01.json"))
        #expect(FileManager.default.fileExists(atPath: locations.backups.appending(path: "before-import-x.json").path()))
        #expect(store.dailyBackupIfNeeded(settings: SettingsSnapshot(), now: now) == nil)
    }

    @Test func onDiskStorePersistsAndCopiesBeforeMigration() throws {
        let locations = tempLocations()
        let defaults = try #require(UserDefaults(suiteName: "latent-tests-\(UUID().uuidString)"))
        do {
            let store = ProgressStore(locations: locations, defaults: defaults)
            #expect(store.problem == nil)
            store.record(termId: "eval", grade: .good, mode: .intro, elapsedMs: 500, scheduler: scheduler, now: now)
        }
        #expect(defaults.string(forKey: ProgressStore.schemaVersionKey) == SchemaV1.versionIdentifier.description)
        defaults.set("0.9.0", forKey: ProgressStore.schemaVersionKey)
        let reopened = ProgressStore(locations: locations, defaults: defaults)
        #expect(reopened.card("eval")?.state == .learning)
        let folders = try FileManager.default.contentsOfDirectory(atPath: locations.backups.path())
        #expect(folders.contains { $0.hasPrefix("pre-migration-0.9.0") })
    }
}

extension ProgressStore {
    /// Test helper: decodes a backup file.
    func dailyBackup(at url: URL) -> BackupFile? {
        (try? Data(contentsOf: url)).flatMap { try? BackupFile.decoder.decode(BackupFile.self, from: $0) }
    }
}
