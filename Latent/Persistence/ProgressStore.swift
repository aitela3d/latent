import Foundation
import Observation
import SwiftData

/// Where user data lives: `Application Support/Latent/` inside the sandbox container.
struct DataLocations: Sendable {
    let root: URL
    var store: URL { root.appending(path: "latent.store") }
    var backups: URL { root.appending(path: "Backups", directoryHint: .isDirectory) }

    static var standard: DataLocations {
        let base =
            FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(filePath: NSHomeDirectory()).appending(path: "Library/Application Support")
        return DataLocations(root: base.appending(path: "Latent", directoryHint: .isDirectory))
    }
}

enum StudyMode: String, Codable, Sendable {
    case intro, classic, quiz, expansion, match
}

/// The owner's progress (SwiftData) on the main actor. Views read `revision` to refresh after changes.
@MainActor @Observable
final class ProgressStore {
    enum Problem: Equatable {
        /// The store could not be opened; this session runs in memory and saves nothing.
        case openFailed(String)
        case saveFailed(String)
    }

    private(set) var revision = 0
    @ObservationIgnored private var lastSeenDay: String?
    private(set) var problem: Problem?
    /// Toasts waiting to be shown (goal met, level up, achievement), oldest first.
    var events: [MotivationEvent] = []
    /// Set after the content loads; achievement rules need it.
    @ObservationIgnored var content: ContentStore = .empty

    @ObservationIgnored let container: ModelContainer
    @ObservationIgnored let locations: DataLocations
    @ObservationIgnored let day: StudyDay
    @ObservationIgnored private let defaults: UserDefaults
    var context: ModelContext { container.mainContext }

    static let schemaVersionKey = "storeSchemaVersion"

    init(locations: DataLocations = .standard, defaults: UserDefaults = .standard, day: StudyDay = StudyDay()) {
        self.locations = locations
        self.defaults = defaults
        self.day = day
        let current = SchemaV1.versionIdentifier.description
        do {
            try FileManager.default.createDirectory(at: locations.root, withIntermediateDirectories: true)
            if let stored = defaults.string(forKey: Self.schemaVersionKey), stored != current {
                Self.copyStoreFiles(locations, label: "pre-migration-\(stored)")
            }
            container = try Self.makeContainer(url: locations.store)
            defaults.set(current, forKey: Self.schemaVersionKey)
        } catch {
            Self.copyStoreFiles(locations, label: "unopenable")
            problem = .openFailed(String(describing: error))
            container = Self.memoryContainer()
        }
    }

    /// In-memory store for tests and previews; backups still go to `locations`.
    init(inMemoryWith locations: DataLocations, day: StudyDay = StudyDay()) {
        self.locations = locations
        defaults = UserDefaults(suiteName: "latent-tests-\(UUID().uuidString)") ?? .standard
        self.day = day
        container = Self.memoryContainer()
    }

    private static func makeContainer(url: URL) throws -> ModelContainer {
        let schema = Schema(versionedSchema: SchemaV1.self)
        let configuration = ModelConfiguration(schema: schema, url: url)
        return try ModelContainer(for: schema, migrationPlan: LatentMigrationPlan.self, configurations: configuration)
    }

    private static func memoryContainer() -> ModelContainer {
        let schema = Schema(versionedSchema: SchemaV1.self)
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        // An in-memory store with our own schema cannot fail in practice; if it ever does,
        // there is nothing left to fall back to, and SwiftData's own error is the clearest report.
        guard let container = try? ModelContainer(for: schema, configurations: configuration) else {
            fatalError("SwiftData cannot create an in-memory store")
        }
        return container
    }

    /// Raw copy of the store files before a migration or after a failed open (SPEC §4).
    private static func copyStoreFiles(_ locations: DataLocations, label: String) {
        let manager = FileManager.default
        guard manager.fileExists(atPath: locations.store.path(percentEncoded: false)) else { return }
        let stamp = ISO8601DateFormatter().string(from: .now).replacingOccurrences(of: ":", with: "-")
        let folder = locations.backups.appending(path: "\(label)-\(stamp)", directoryHint: .isDirectory)
        try? manager.createDirectory(at: folder, withIntermediateDirectories: true)
        for suffix in ["", "-wal", "-shm"] {
            let source = URL(filePath: locations.store.path(percentEncoded: false) + suffix)
            try? manager.copyItem(at: source, to: folder.appending(path: source.lastPathComponent))
        }
    }

    @discardableResult
    func save() -> Bool {
        do {
            try context.save()
            revision += 1
            return true
        } catch {
            problem = .saveFailed(String(describing: error))
            return false
        }
    }

    /// Redraws everything that depends on «today» when the app is still open on a new study day.
    /// Returns true when the day has changed since the last call.
    func refreshDay(now: Date = .now) -> Bool {
        let key = day.key(for: now)
        defer { lastSeenDay = key }
        guard let lastSeenDay, lastSeenDay != key else { return false }
        revision += 1
        return true
    }

    // MARK: Reading

    func card(_ termId: String) -> StudyCard? {
        let descriptor = FetchDescriptor<StudyCard>(predicate: #Predicate { $0.termId == termId })
        return (try? context.fetch(descriptor))?.first
    }

    func allCards() -> [StudyCard] {
        (try? context.fetch(FetchDescriptor<StudyCard>())) ?? []
    }

    /// Cards that have been introduced (state ≠ new), for the queue builder.
    func introducedCards() -> [String: SRSCard] {
        var result: [String: SRSCard] = [:]
        for card in allCards() where card.state != .new { result[card.termId] = card.srs }
        return result
    }

    func suspendedIds() -> Set<String> {
        Set(allCards().filter(\.isSuspended).map(\.termId))
    }

    /// Today's counters; created on first use.
    func stat(for date: Date) -> DailyStat {
        let key = day.key(for: date)
        let descriptor = FetchDescriptor<DailyStat>(predicate: #Predicate { $0.day == key })
        if let existing = (try? context.fetch(descriptor))?.first { return existing }
        let stat = DailyStat(day: key)
        context.insert(stat)
        return stat
    }

    func cardOrNew(_ termId: String, now: Date) -> StudyCard {
        if let existing = card(termId) { return existing }
        let card = StudyCard(termId: termId, now: now)
        context.insert(card)
        return card
    }

    // MARK: Writing

    /// Applies an answer: FSRS update, review log, daily counters, then saves.
    @discardableResult
    func record(
        termId: String, grade: Grade, mode: StudyMode, elapsedMs: Int, scheduler: Scheduler, now: Date,
        scheduleAt: Date? = nil
    ) -> SRSCard {
        let card = cardOrNew(termId, now: now)
        let before = card.srs
        // `scheduleAt` is when the answer buttons' interval labels were computed (see StudySession).
        let after = scheduler.review(before, grade: grade, now: scheduleAt ?? now)
        card.srs = after
        if card.introducedAt == nil { card.introducedAt = now }
        context.insert(
            ReviewEntry(
                termId: termId, date: now, rating: grade.rawValue, mode: mode.rawValue, elapsedMs: elapsedMs,
                scheduledDays: after.scheduledDays, stateBefore: before.state.rawValue, isPractice: false))
        let stat = stat(for: now)
        switch before.state {
        case .new: stat.newIntroduced += 1
        case .review: stat.reviews += 1
        case .learning, .relearning: break
        }
        if grade != .again { stat.correct += 1 }
        stat.secondsStudied += elapsedMs / 1000
        award(XPRules.answer(grade) + (before.state == .new ? XPRules.newTerm : 0), now: now)
        save()
        afterActivity(now: now, answerHour: day.calendar.component(.hour, from: now))
        return after
    }

    /// Match warm-up and other practice: logged, FSRS untouched.
    func recordPractice(termId: String, correct: Bool, mode: StudyMode, elapsedMs: Int, now: Date) {
        let state = card(termId)?.srs
        context.insert(
            ReviewEntry(
                termId: termId, date: now, rating: correct ? Grade.good.rawValue : Grade.again.rawValue,
                mode: mode.rawValue, elapsedMs: elapsedMs, scheduledDays: state?.scheduledDays ?? 0,
                stateBefore: state?.state.rawValue ?? 0, isPractice: true))
        stat(for: now).secondsStudied += elapsedMs / 1000
        save()
    }

    func setFavorite(_ termId: String, _ value: Bool) {
        cardOrNew(termId, now: .now).isFavorite = value
        save()
    }

    func setNote(_ termId: String, _ text: String) {
        cardOrNew(termId, now: .now).note = text
        save()
    }

    func setSuspended(_ termId: String, _ value: Bool) {
        cardOrNew(termId, now: .now).isSuspended = value
        save()
    }
}
