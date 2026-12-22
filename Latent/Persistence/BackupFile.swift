import Foundation
import SwiftData

/// All user data as JSON: daily backups and Settings → Export / Import (SPEC §4).
/// Settings are included; the OpenRouter key never is (it lives only in the Keychain).
struct BackupFile: Codable, Sendable {
    static let currentFormat = 1

    var format = Self.currentFormat
    var schemaVersion: String
    var appVersion: String
    var exportedAt: Date
    var settings: SettingsSnapshot
    var cards: [Card]
    var reviews: [Review]
    var customTerms: [Custom]
    var articles: [Article]
    var diagrams: [Diagram]
    var exams: [Exam]
    var days: [Day]
    var achievements: [Achievement]
    var aiMessages: [Message]

    struct Card: Codable, Sendable, Equatable {
        var termId: String
        var state: Int
        var stability: Double
        var difficulty: Double
        var due: Date
        var lastReview: Date?
        var elapsedDays: Double
        var scheduledDays: Double
        var learningSteps: Int
        var reps: Int
        var lapses: Int
        var introducedAt: Date?
        var isSuspended: Bool
        var isFavorite: Bool
        var note: String
        var isLeech: Bool
    }

    struct Review: Codable, Sendable, Equatable {
        var termId: String
        var date: Date
        var rating: Int
        var mode: String
        var elapsedMs: Int
        var scheduledDays: Double
        var stateBefore: Int
        var isPractice: Bool
    }

    struct Custom: Codable, Sendable, Equatable {
        var termId: String
        var categoryId: String
        var level: Int
        var names: [String]
        var expansion: String?
        var translation: String?
        var gistRU: String
        var deeperRU: String
        var coreRU: String?
        var exampleRU: String
        var gistEN: String?
        var deeperEN: String?
        var coreEN: String?
        var exampleEN: String?
        var createdAt: Date
        var updatedAt: Date
    }

    struct Article: Codable, Sendable, Equatable {
        var articleId: String
        var readPercent: Double
        var completedAt: Date?
        var lastOpened: Date
    }

    struct Diagram: Codable, Sendable, Equatable {
        var diagramId: String
        var completedAt: Date
    }

    struct Exam: Codable, Sendable, Equatable {
        var scopeId: String
        var date: Date
        var score: Int
        var total: Int
        var wrongTermIds: [String]
        var difficulty: String
    }

    struct Day: Codable, Sendable, Equatable {
        var day: String
        var reviews: Int
        var newIntroduced: Int
        var correct: Int
        var secondsStudied: Int
        var xp: Int
        var goalMet: Bool
    }

    struct Achievement: Codable, Sendable, Equatable {
        var achievementId: String
        var unlockedAt: Date
    }

    struct Message: Codable, Sendable, Equatable {
        var termId: String
        var role: String
        var text: String
        var createdAt: Date
        var costUSD: Double
    }

    static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        // Milliseconds matter: an answer is recognised by its exact time (SPEC §4.1).
        encoder.dateEncodingStrategy = .custom { date, encoder in
            // A little more than the whole millisecond, because the format cuts and does not round.
            let exact = SyncTime.date(SyncTime.ms(date)).addingTimeInterval(0.0002)
            var box = encoder.singleValueContainer()
            try box.encode(exact.formatted(withMilliseconds))
        }
        return encoder
    }()

    private static let withMilliseconds = Date.ISO8601FormatStyle(includingFractionalSeconds: true)

    static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let box = try decoder.singleValueContainer()
            let text = try box.decode(String.self)
            // Files made before 1.2 have whole seconds.
            if let date = (try? withMilliseconds.parse(text)) ?? (try? Date.ISO8601FormatStyle().parse(text)) { return date }
            throw DecodingError.dataCorruptedError(in: box, debugDescription: "date")
        }
        return decoder
    }()
}

// MARK: - Models ⇄ file

extension BackupFile {
    @MainActor
    init(context: ModelContext, settings: SettingsSnapshot, appVersion: String, now: Date) throws {
        schemaVersion = SchemaV1.versionIdentifier.description
        self.appVersion = appVersion
        exportedAt = now
        self.settings = settings
        cards = try context.fetch(FetchDescriptor<StudyCard>(sortBy: [SortDescriptor(\.termId)])).map {
            Card(
                termId: $0.termId, state: $0.stateRaw, stability: $0.stability, difficulty: $0.difficulty, due: $0.due,
                lastReview: $0.lastReview, elapsedDays: $0.elapsedDays, scheduledDays: $0.scheduledDays,
                learningSteps: $0.learningSteps, reps: $0.reps, lapses: $0.lapses, introducedAt: $0.introducedAt,
                isSuspended: $0.isSuspended, isFavorite: $0.isFavorite, note: $0.note, isLeech: $0.isLeech)
        }
        reviews = try context.fetch(FetchDescriptor<ReviewEntry>(sortBy: [SortDescriptor(\.date), SortDescriptor(\.termId), SortDescriptor(\.mode)])).map {
            Review(
                termId: $0.termId, date: $0.date, rating: $0.rating, mode: $0.mode, elapsedMs: $0.elapsedMs,
                scheduledDays: $0.scheduledDays, stateBefore: $0.stateBefore, isPractice: $0.isPractice)
        }
        customTerms = try context.fetch(FetchDescriptor<CustomTerm>(sortBy: [SortDescriptor(\.termId)])).map {
            Custom(
                termId: $0.termId, categoryId: $0.categoryId, level: $0.level, names: $0.names,
                expansion: $0.expansion, translation: $0.translation, gistRU: $0.gistRU, deeperRU: $0.deeperRU,
                coreRU: $0.coreRU, exampleRU: $0.exampleRU, gistEN: $0.gistEN, deeperEN: $0.deeperEN,
                coreEN: $0.coreEN, exampleEN: $0.exampleEN, createdAt: $0.createdAt, updatedAt: $0.updatedAt)
        }
        articles = try context.fetch(FetchDescriptor<ArticleProgress>(sortBy: [SortDescriptor(\.articleId)])).map {
            Article(
                articleId: $0.articleId, readPercent: $0.readPercent, completedAt: $0.completedAt,
                lastOpened: $0.lastOpened)
        }
        diagrams = try context.fetch(FetchDescriptor<DiagramProgress>(sortBy: [SortDescriptor(\.diagramId)])).map {
            Diagram(diagramId: $0.diagramId, completedAt: $0.completedAt)
        }
        exams = try context.fetch(FetchDescriptor<ExamResult>(sortBy: [SortDescriptor(\.date), SortDescriptor(\.scopeId)])).map {
            Exam(
                scopeId: $0.scopeId, date: $0.date, score: $0.score, total: $0.total, wrongTermIds: $0.wrongTermIds,
                difficulty: $0.difficulty)
        }
        days = try context.fetch(FetchDescriptor<DailyStat>(sortBy: [SortDescriptor(\.day)])).map {
            Day(
                day: $0.day, reviews: $0.reviews, newIntroduced: $0.newIntroduced, correct: $0.correct,
                secondsStudied: $0.secondsStudied, xp: $0.xp, goalMet: $0.goalMet)
        }
        achievements = try context.fetch(
            FetchDescriptor<AchievementUnlock>(sortBy: [SortDescriptor(\.achievementId)])
        ).map { Achievement(achievementId: $0.achievementId, unlockedAt: $0.unlockedAt) }
        aiMessages = try context.fetch(FetchDescriptor<AIMessage>(sortBy: [SortDescriptor(\.createdAt), SortDescriptor(\.termId), SortDescriptor(\.role)])).map {
            Message(termId: $0.termId, role: $0.role, text: $0.text, createdAt: $0.createdAt, costUSD: $0.costUSD)
        }
    }

    /// Inserts everything into an empty context.
    @MainActor
    func insert(into context: ModelContext) {
        for item in cards {
            let card = StudyCard(termId: item.termId, now: item.due)
            card.stateRaw = item.state
            card.stability = item.stability
            card.difficulty = item.difficulty
            card.lastReview = item.lastReview
            card.elapsedDays = item.elapsedDays
            card.scheduledDays = item.scheduledDays
            card.learningSteps = item.learningSteps
            card.reps = item.reps
            card.lapses = item.lapses
            card.introducedAt = item.introducedAt
            card.isSuspended = item.isSuspended
            card.isFavorite = item.isFavorite
            card.note = item.note
            card.isLeech = item.isLeech
            context.insert(card)
        }
        for item in reviews {
            context.insert(
                ReviewEntry(
                    termId: item.termId, date: item.date, rating: item.rating, mode: item.mode,
                    elapsedMs: item.elapsedMs, scheduledDays: item.scheduledDays, stateBefore: item.stateBefore,
                    isPractice: item.isPractice))
        }
        for item in customTerms {
            let term = CustomTerm(termId: item.termId, categoryId: item.categoryId, names: item.names, now: item.createdAt)
            term.level = item.level
            term.expansion = item.expansion
            term.translation = item.translation
            term.gistRU = item.gistRU
            term.deeperRU = item.deeperRU
            term.coreRU = item.coreRU
            term.exampleRU = item.exampleRU
            term.gistEN = item.gistEN
            term.deeperEN = item.deeperEN
            term.coreEN = item.coreEN
            term.exampleEN = item.exampleEN
            term.updatedAt = item.updatedAt
            context.insert(term)
        }
        for item in articles {
            let progress = ArticleProgress(articleId: item.articleId, now: item.lastOpened)
            progress.readPercent = item.readPercent
            progress.completedAt = item.completedAt
            context.insert(progress)
        }
        for item in diagrams {
            context.insert(DiagramProgress(diagramId: item.diagramId, completedAt: item.completedAt))
        }
        for item in exams {
            context.insert(
                ExamResult(
                    scopeId: item.scopeId, date: item.date, score: item.score, total: item.total,
                    wrongTermIds: item.wrongTermIds, difficulty: item.difficulty))
        }
        for item in days {
            let stat = DailyStat(day: item.day)
            stat.reviews = item.reviews
            stat.newIntroduced = item.newIntroduced
            stat.correct = item.correct
            stat.secondsStudied = item.secondsStudied
            stat.xp = item.xp
            stat.goalMet = item.goalMet
            context.insert(stat)
        }
        for item in achievements {
            context.insert(AchievementUnlock(achievementId: item.achievementId, unlockedAt: item.unlockedAt))
        }
        for item in aiMessages {
            context.insert(
                AIMessage(
                    termId: item.termId, role: item.role, text: item.text, createdAt: item.createdAt,
                    costUSD: item.costUSD))
        }
    }
}
