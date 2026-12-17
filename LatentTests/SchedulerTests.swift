import Foundation
import Testing

@testable import Latent

/// Reference values for FSRS-6 default weights (w2 = 2.3065, w3 = 8.2956, w4 = 6.4133, w5 = 0.8334,
/// w20 = 0.1542), worked out by hand from the formulas on the official algorithm page.
struct SchedulerTests {
    private let t0 = Date(timeIntervalSince1970: 1_800_000_000)
    private let scheduler = Scheduler(desiredRetention: 0.90, fuzz: false)

    @Test func newCardGoodStartsLearning() {
        let card = scheduler.review(.new(now: t0), grade: .good, now: t0)
        #expect(card.state == .learning)
        #expect(abs(card.stability - 2.3065) < 1e-4)  // S0(Good) = w2
        #expect(abs(card.difficulty - 2.1181) < 1e-3)  // D0(3) = w4 − e^(2·w5) + 1
        #expect(card.due == t0.addingTimeInterval(10 * 60))  // second learning step
    }

    @Test func newCardAgainAndHardStayInMinutes() {
        let again = scheduler.review(.new(now: t0), grade: .again, now: t0)
        #expect(again.due == t0.addingTimeInterval(60))
        let hard = scheduler.review(.new(now: t0), grade: .hard, now: t0)
        #expect(hard.due > t0.addingTimeInterval(60) && hard.due <= t0.addingTimeInterval(600))
    }

    @Test func newCardEasyGraduates() {
        let card = scheduler.review(.new(now: t0), grade: .easy, now: t0)
        #expect(card.state == .review)
        #expect(abs(card.stability - 8.2956) < 1e-4)  // S0(Easy) = w3
        #expect(card.difficulty == 1)  // D0(4) < 1 → clamped
        #expect(card.scheduledDays == 8)  // at 90 % the interval equals S
    }

    @Test func desiredRetentionChangesIntervals() {
        let strict = Scheduler(desiredRetention: 0.95, fuzz: false).review(.new(now: t0), grade: .easy, now: t0)
        let relaxed = Scheduler(desiredRetention: 0.85, fuzz: false).review(.new(now: t0), grade: .easy, now: t0)
        #expect(strict.scheduledDays == 3)  // 8.2956 × 0.4025
        #expect(relaxed.scheduledDays == 16)  // 8.2956 × 1.9062
    }

    @Test func learningThenReview() {
        let first = scheduler.review(.new(now: t0), grade: .good, now: t0)
        let second = scheduler.review(first, grade: .good, now: first.due)
        #expect(second.state == .review)
        #expect(second.scheduledDays >= 1)
        #expect(second.reps == 2)
    }

    @Test func lapseGoesToRelearning() {
        var card = scheduler.review(.new(now: t0), grade: .easy, now: t0)
        card = scheduler.review(card, grade: .again, now: card.due)
        #expect(card.state == .relearning)
        #expect(card.lapses == 1)
        #expect(card.stability < 8.2956)
    }

    @Test func retrievabilityIsNinetyPercentAtStability() {
        let lastReview = t0.addingTimeInterval(-10 * 86_400)
        let card = SRSCard(
            due: t0, stability: 10, difficulty: 5, scheduledDays: 10, reps: 3, state: .review,
            lastReview: lastReview)
        #expect(abs(scheduler.retrievability(card, now: t0) - 0.9) < 0.005)
        #expect(scheduler.retrievability(.new(now: t0), now: t0) == 0)
    }

    @Test func intervalsAreCapped() {
        let card = SRSCard(
            due: t0, stability: 5000, difficulty: 3, scheduledDays: 300, reps: 10, state: .review,
            lastReview: t0.addingTimeInterval(-300 * 86_400))
        let next = scheduler.review(card, grade: .easy, now: t0)
        #expect(next.scheduledDays <= Scheduler.maximumInterval)
    }

    @Test func previewCoversAllGrades() {
        let preview = scheduler.preview(.new(now: t0), now: t0)
        #expect(Set(preview.keys) == Set(Grade.allCases))
        #expect((preview[.easy]?.due ?? t0) > (preview[.good]?.due ?? t0))
    }

    @Test func leechAfterSixLapses() {
        var card = SRSCard.new(now: t0)
        card.lapses = 5
        #expect(!card.isLeech)
        card.lapses = 6
        #expect(card.isLeech)
    }
}
