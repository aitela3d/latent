import Foundation
import Testing

@testable import Latent

struct QueueBuilderTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private var dayEnd: Date { now.addingTimeInterval(6 * 3600) }

    private func review(dueIn seconds: TimeInterval, state: SRSState = .review) -> SRSCard {
        SRSCard(due: now.addingTimeInterval(seconds), stability: 5, difficulty: 5, reps: 2, state: state)
    }

    private func input(
        cards: [String: SRSCard], new: [String] = [], newRemaining: Int = 10, reviewRemaining: Int = 200
    ) -> QueueBuilder.Input {
        QueueBuilder.Input(
            now: now, dayEnd: dayEnd, cards: cards, newCandidates: new, newRemaining: newRemaining,
            reviewRemaining: reviewRemaining)
    }

    @Test func mostOverdueFirstWithOneNewAfterThreeReviews() {
        var cards: [String: SRSCard] = [:]
        for index in 1...7 { cards["r\(index)"] = review(dueIn: Double(index) * -3600) }
        let queue = QueueBuilder.build(input(cards: cards, new: ["n1", "n2", "n3"], newRemaining: 2))
        #expect(queue.map(\.termId) == ["r7", "r6", "r5", "n1", "r4", "r3", "r2", "n2", "r1"])
        #expect(queue.filter(\.isNew).count == 2)
    }

    @Test func dailyLimitsApply() {
        var cards: [String: SRSCard] = [:]
        for index in 1...5 { cards["r\(index)"] = review(dueIn: Double(index) * -60) }
        let queue = QueueBuilder.build(input(cards: cards, new: ["n1"], newRemaining: 0, reviewRemaining: 2))
        #expect(queue.map(\.termId) == ["r5", "r4"])
    }

    @Test func learningCardsIgnoreTheReviewLimit() {
        let cards = [
            "review": review(dueIn: -120),
            "step": review(dueIn: -60, state: .learning),
            "lapse": review(dueIn: 60, state: .relearning),
        ]
        let queue = QueueBuilder.build(input(cards: cards, reviewRemaining: 0))
        #expect(queue.map(\.termId) == ["step", "lapse"])
    }

    @Test func onlyDueCardsAreTaken() {
        let cards = [
            "later-today": review(dueIn: 3 * 3600),
            "tomorrow": review(dueIn: 7 * 3600),
            "learning-soon": review(dueIn: 10 * 60, state: .learning),
            "learning-later": review(dueIn: 40 * 60, state: .relearning),
        ]
        let ids = Set(QueueBuilder.build(input(cards: cards)).map(\.termId))
        #expect(ids == ["later-today", "learning-soon"])
    }

    @Test func suspendedScopeAndSessionLimit() {
        var cards: [String: SRSCard] = [:]
        for index in 1...6 { cards["r\(index)"] = review(dueIn: Double(index) * -60) }
        var request = input(cards: cards, new: ["n1", "n2", "r1"])
        request.suspended = ["r6", "n1"]
        request.scope = ["r5", "r4", "r1", "n1", "n2"]
        request.sessionLimit = 3
        let queue = QueueBuilder.build(request)
        // r1 is already introduced, so it is not a new candidate.
        #expect(queue.map(\.termId) == ["r5", "r4", "r1"])
        request.sessionLimit = nil
        #expect(QueueBuilder.build(request).map(\.termId) == ["r5", "r4", "r1", "n2"])
    }

    @Test func newCandidatesFollowFocusOrder() throws {
        let url = try #require(ContentLoader.bundledContentURL())
        let content = ContentLoader.load(from: url)
        let ids = QueueBuilder.newCandidates(content: content, focus: ["weights", "dev"], introduced: ["gguf"])
        let categories = ids.compactMap { content.terms[$0]?.categoryId }
        // Focus categories come first, each as one contiguous block.
        let blocks = categories.reduce(into: [String]()) { if $0.last != $1 { $0.append($1) } }
        #expect(Array(blocks.prefix(2)) == ["weights", "dev"])
        #expect(Set(blocks).count == blocks.count)
        #expect(!ids.contains("gguf"))
        #expect(ids.count == content.activeTermCount - 1)
    }

    @Test func activeTrackLeadsTheNewTerms() throws {
        let url = try #require(ContentLoader.bundledContentURL())
        let content = ContentLoader.load(from: url)
        let track = try #require(content.tracks.first)
        #expect(content.categories.contains { $0.id == track.categoryId })
        #expect(Set(track.termIds).count == track.termIds.count)
        #expect(track.termIds.allSatisfy { content.terms[$0] != nil })

        let started = track.termIds[0]
        let ids = QueueBuilder.newCandidates(
            content: content, focus: ["dev"], introduced: [started], priority: ["gguf", track.termIds[2]],
            track: track.termIds)
        // Hand-picked terms, then the track in its own order, then everything else once.
        let rest = track.termIds.dropFirst().filter { $0 != track.termIds[2] }
        #expect(Array(ids.prefix(2 + rest.count)) == ["gguf", track.termIds[2]] + rest)
        #expect(content.terms[ids[2 + rest.count]]?.categoryId == "dev")
        #expect(Set(ids).count == ids.count)
        #expect(ids.count == content.activeTermCount - 1)
    }

    @Test func studyDayRollsOverAtFour() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Moscow"))
        let day = StudyDay(calendar: calendar)
        let lateNight = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 2)))
        let morning = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 5)))
        #expect(day.key(for: lateNight) == "2026-12-13")
        #expect(day.key(for: morning) == "2026-12-14")
        let expectedEnd = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 4)))
        #expect(day.end(of: lateNight) == expectedEnd)
    }
}
