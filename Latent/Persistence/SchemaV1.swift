import Foundation
import SwiftData

/// User data, version 1 (SPEC §4). Every model the spec lists is here from day one, so early
/// phases don't need migrations. Never change a shipped version: add `SchemaV2` + a stage instead.
enum SchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }

    static var models: [any PersistentModel.Type] {
        [
            StudyCard.self, ReviewEntry.self, CustomTerm.self, ArticleProgress.self, DiagramProgress.self,
            ExamResult.self, DailyStat.self, AchievementUnlock.self, AIMessage.self,
        ]
    }

    /// FSRS state + owner flags for one term (content or custom). A card in state `new` with
    /// no `introducedAt` only carries a favourite or a note.
    @Model final class StudyCard {
        @Attribute(.unique) var termId: String
        var stateRaw: Int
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

        init(termId: String, now: Date) {
            self.termId = termId
            stateRaw = 0
            stability = 0
            difficulty = 0
            due = now
            elapsedDays = 0
            scheduledDays = 0
            learningSteps = 0
            reps = 0
            lapses = 0
            isSuspended = false
            isFavorite = false
            note = ""
            isLeech = false
        }
    }

    @Model final class ReviewEntry {
        var termId: String
        var date: Date
        /// 1–4 (`Grade`).
        var rating: Int
        /// `StudyMode` raw value.
        var mode: String
        var elapsedMs: Int
        var scheduledDays: Double
        /// `SRSState` raw value before the answer.
        var stateBefore: Int
        /// Match warm-up and other practice that doesn't touch FSRS.
        var isPractice: Bool

        init(
            termId: String, date: Date, rating: Int, mode: String, elapsedMs: Int, scheduledDays: Double,
            stateBefore: Int, isPractice: Bool
        ) {
            self.termId = termId
            self.date = date
            self.rating = rating
            self.mode = mode
            self.elapsedMs = elapsedMs
            self.scheduledDays = scheduledDays
            self.stateBefore = stateBefore
            self.isPractice = isPractice
        }
    }

    /// The owner's own term (id prefix `my-`), same fields as a content term.
    @Model final class CustomTerm {
        @Attribute(.unique) var termId: String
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

        init(termId: String, categoryId: String, names: [String], now: Date) {
            self.termId = termId
            self.categoryId = categoryId
            level = 1
            self.names = names
            gistRU = ""
            deeperRU = ""
            exampleRU = ""
            createdAt = now
            updatedAt = now
        }
    }

    @Model final class ArticleProgress {
        @Attribute(.unique) var articleId: String
        var readPercent: Double
        var completedAt: Date?
        var lastOpened: Date

        init(articleId: String, now: Date) {
            self.articleId = articleId
            readPercent = 0
            lastOpened = now
        }
    }

    @Model final class DiagramProgress {
        @Attribute(.unique) var diagramId: String
        var completedAt: Date

        init(diagramId: String, completedAt: Date) {
            self.diagramId = diagramId
            self.completedAt = completedAt
        }
    }

    @Model final class ExamResult {
        /// Category id, or "mixed".
        var scopeId: String
        var date: Date
        var score: Int
        var total: Int
        var wrongTermIds: [String]
        var difficulty: String

        init(scopeId: String, date: Date, score: Int, total: Int, wrongTermIds: [String], difficulty: String) {
            self.scopeId = scopeId
            self.date = date
            self.score = score
            self.total = total
            self.wrongTermIds = wrongTermIds
            self.difficulty = difficulty
        }
    }

    @Model final class DailyStat {
        /// `StudyDay.key`, e.g. "2026-12-14".
        @Attribute(.unique) var day: String
        var reviews: Int
        var newIntroduced: Int
        var correct: Int
        var secondsStudied: Int
        var xp: Int
        var goalMet: Bool

        init(day: String) {
            self.day = day
            reviews = 0
            newIntroduced = 0
            correct = 0
            secondsStudied = 0
            xp = 0
            goalMet = false
        }
    }

    @Model final class AchievementUnlock {
        @Attribute(.unique) var achievementId: String
        var unlockedAt: Date

        init(achievementId: String, unlockedAt: Date) {
            self.achievementId = achievementId
            self.unlockedAt = unlockedAt
        }
    }

    @Model final class AIMessage {
        var termId: String
        /// "user" or "assistant".
        var role: String
        var text: String
        var createdAt: Date
        var costUSD: Double

        init(termId: String, role: String, text: String, createdAt: Date, costUSD: Double) {
            self.termId = termId
            self.role = role
            self.text = text
            self.createdAt = createdAt
            self.costUSD = costUSD
        }
    }
}

// The app always uses the latest schema through these names.
typealias StudyCard = SchemaV1.StudyCard
typealias ReviewEntry = SchemaV1.ReviewEntry
typealias CustomTerm = SchemaV1.CustomTerm
typealias ArticleProgress = SchemaV1.ArticleProgress
typealias DiagramProgress = SchemaV1.DiagramProgress
typealias ExamResult = SchemaV1.ExamResult
typealias DailyStat = SchemaV1.DailyStat
typealias AchievementUnlock = SchemaV1.AchievementUnlock
typealias AIMessage = SchemaV1.AIMessage

enum LatentMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}

extension StudyCard {
    var srs: SRSCard {
        get {
            SRSCard(
                due: due, stability: stability, difficulty: difficulty, elapsedDays: elapsedDays,
                scheduledDays: scheduledDays, learningSteps: learningSteps, reps: reps, lapses: lapses,
                state: SRSState(rawValue: stateRaw) ?? .new, lastReview: lastReview)
        }
        set {
            due = newValue.due
            stability = newValue.stability
            difficulty = newValue.difficulty
            elapsedDays = newValue.elapsedDays
            scheduledDays = newValue.scheduledDays
            learningSteps = newValue.learningSteps
            reps = newValue.reps
            lapses = newValue.lapses
            stateRaw = newValue.state.rawValue
            lastReview = newValue.lastReview
            isLeech = newValue.isLeech
        }
    }

    var state: SRSState { SRSState(rawValue: stateRaw) ?? .new }
}
