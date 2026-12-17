import FSRS
import Foundation

/// Answer grade, keys 1–4 (Снова / Трудно / Хорошо / Легко).
enum Grade: Int, CaseIterable, Codable, Sendable {
    case again = 1, hard, good, easy
}

enum SRSState: Int, Codable, Sendable {
    case new = 0, learning, review, relearning
}

/// Our own copy of the FSRS memory state, so only this file imports the FSRS package
/// (its `Card`, `Rating`, `CardState`, `ReviewLog` names would clash with ours).
struct SRSCard: Hashable, Codable, Sendable {
    var due: Date
    var stability: Double = 0
    var difficulty: Double = 0
    var elapsedDays: Double = 0
    var scheduledDays: Double = 0
    var learningSteps: Int = 0
    var reps: Int = 0
    var lapses: Int = 0
    var state: SRSState = .new
    var lastReview: Date?

    static func new(now: Date) -> SRSCard { SRSCard(due: now) }

    /// SPEC §5.3: lapses ≥ 6 → «Трудный».
    var isLeech: Bool { lapses >= Scheduler.leechLapses }
}

/// FSRS-6 via the official `swift-fsrs` package (SPEC §7): default weights, fuzz on,
/// maximum interval 365 days, learning steps 1 m / 10 m, relearning 10 m.
struct Scheduler: Sendable {
    static let maximumInterval = 365.0
    static let learningSteps = ["1m", "10m"]
    static let relearningSteps = ["10m"]
    static let leechLapses = 6

    let desiredRetention: Double
    private let fsrs: FSRS

    init(desiredRetention: Double, fuzz: Bool = true) {
        self.desiredRetention = desiredRetention
        fsrs = FSRS(
            parameters: FSRSParameters(
                requestRetention: desiredRetention, maximumInterval: Self.maximumInterval,
                w: FSRSDefaults.defaultWv6, enableFuzz: fuzz, enableShortTerm: true,
                learningSteps: Self.learningSteps, relearningSteps: Self.relearningSteps))
    }

    /// The card after answering. Never throws: the package only rejects the `manual` rating.
    func review(_ card: SRSCard, grade: Grade, now: Date) -> SRSCard {
        guard let item = try? fsrs.next(card: card.fsrs, now: now, grade: grade.rating) else {
            var fallback = card
            fallback.due = now.addingTimeInterval(600)
            return fallback
        }
        return SRSCard(item.card).capped(now: now)
    }

    /// Next state for every grade, for the interval labels on the answer buttons.
    func preview(_ card: SRSCard, now: Date) -> [Grade: SRSCard] {
        guard let preview = try? fsrs.repeat(card: card.fsrs, now: now) else { return [:] }
        var result: [Grade: SRSCard] = [:]
        for grade in Grade.allCases {
            if let item = preview[grade.rating] { result[grade] = SRSCard(item.card).capped(now: now) }
        }
        return result
    }

    /// Probability of recall right now (0…1); 0 for new cards.
    func retrievability(_ card: SRSCard, now: Date) -> Double {
        guard card.state != .new else { return 0 }
        return fsrs.getRetrievability(card: card.fsrs, now: now).number
    }
}

private extension Grade {
    var rating: Rating {
        switch self {
        case .again: .again
        case .hard: .hard
        case .good: .good
        case .easy: .easy
        }
    }
}

private extension SRSCard {
    /// The package keeps Hard < Good < Easy by adding a day each, which can pass the maximum
    /// interval by 1–2 days at the ceiling (same as upstream ts-fsrs). We clamp it.
    func capped(now: Date) -> SRSCard {
        guard scheduledDays > Scheduler.maximumInterval else { return self }
        var card = self
        card.scheduledDays = Scheduler.maximumInterval
        card.due = now.addingTimeInterval(Scheduler.maximumInterval * 86_400)
        return card
    }

    init(_ card: Card) {
        self.init(
            due: card.due, stability: card.stability, difficulty: card.difficulty, elapsedDays: card.elapsedDays,
            scheduledDays: card.scheduledDays, learningSteps: card.learningSteps, reps: card.reps,
            lapses: card.lapses, state: SRSState(rawValue: card.state.rawValue) ?? .new, lastReview: card.lastReview)
    }

    var fsrs: Card {
        Card(
            due: due, stability: stability, difficulty: difficulty, elapsedDays: elapsedDays,
            scheduledDays: scheduledDays, learningSteps: learningSteps, reps: reps, lapses: lapses,
            state: CardState(rawValue: state.rawValue) ?? .new, lastReview: lastReview)
    }
}
