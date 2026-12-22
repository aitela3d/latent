import Foundation

/// A study day starts at 04:00 local time, so a late-night session still counts for the evening.
struct StudyDay: Sendable {
    static let rolloverHour = 4
    var calendar: Calendar = .current

    func start(of date: Date) -> Date {
        let shifted = date.addingTimeInterval(-Double(Self.rolloverHour) * 3600)
        let midnight = calendar.startOfDay(for: shifted)
        return calendar.date(byAdding: .hour, value: Self.rolloverHour, to: midnight) ?? midnight
    }

    func end(of date: Date) -> Date {
        calendar.date(byAdding: .day, value: 1, to: start(of: date)) ?? start(of: date).addingTimeInterval(86_400)
    }

    /// "2026-12-14" for the study day that contains `date`.
    func key(for date: Date) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: start(of: date))
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// Noon of the study day with this key.
    func date(forKey key: String) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 12))
    }
}

/// Builds the session queue (SPEC §5.3): due reviews first (most overdue first, capped by the
/// daily review limit), then new terms up to today's remainder, one new after every 3 reviews.
enum QueueBuilder {
    static let reviewsPerNew = 3
    /// Learning cards this close to due are shown now rather than left for later.
    static let learnAhead: TimeInterval = 20 * 60

    struct Item: Hashable, Sendable {
        let termId: String
        let isNew: Bool
    }

    struct Input: Sendable {
        var now: Date
        /// Start of the next study day.
        var dayEnd: Date
        /// Introduced cards (state ≠ new) by term id.
        var cards: [String: SRSCard]
        var suspended: Set<String> = []
        /// New-term candidates in priority order (see `newCandidates`).
        var newCandidates: [String]
        var newRemaining: Int
        var reviewRemaining: Int
        /// Session size; nil means all due.
        var sessionLimit: Int?
        /// Only these terms (a category session); nil means everything.
        var scope: Set<String>?
    }

    /// Whether a card belongs to today: reviews due before the day ends, learning steps due about now.
    static func isDue(_ card: SRSCard, now: Date, dayEnd: Date) -> Bool {
        switch card.state {
        case .new: false
        case .learning, .relearning: card.due <= now.addingTimeInterval(learnAhead)
        case .review: card.due < dayEnd
        }
    }

    static func build(_ input: Input) -> [Item] {
        // The daily limit counts reviews only; a started learning card always gets its next step.
        var reviewsLeft = max(input.reviewRemaining, 0)
        let due = input.cards
            .filter { id, card in
                !input.suspended.contains(id) && input.scope?.contains(id) ?? true
                    && isDue(card, now: input.now, dayEnd: input.dayEnd)
            }
            .sorted { ($0.value.due, $0.key) < ($1.value.due, $1.key) }
            .filter { _, card in
                guard card.state == .review else { return true }
                reviewsLeft -= 1
                return reviewsLeft >= 0
            }
            .map { Item(termId: $0.key, isNew: false) }

        let fresh = input.newCandidates
            .filter { input.cards[$0] == nil && !input.suspended.contains($0) && (input.scope?.contains($0) ?? true) }
            .prefix(max(input.newRemaining, 0))
            .map { Item(termId: $0, isNew: true) }

        var queue: [Item] = []
        var reviews = due[...]
        var news = fresh[...]
        while !reviews.isEmpty || !news.isEmpty {
            for _ in 0..<reviewsPerNew {
                if let next = reviews.popFirst() { queue.append(next) }
            }
            if let next = news.popFirst() { queue.append(next) }
        }
        if let limit = input.sessionLimit { return Array(queue.prefix(limit)) }
        return queue
    }

    /// New-term order: terms the owner queued by hand, then the active track, then focus categories in the owner's order,
    /// then the other categories in their usual order. Inside a category: subcategory order, `order`, level.
    static func newCandidates(
        content: ContentStore, focus: [String], introduced: Set<String>, priority: [String] = [],
        track: [String] = []
    ) -> [String] {
        let rest = content.categories.map(\.id).filter { !focus.contains($0) }
        var firstSet = Set<String>()
        let first = (priority + track).filter {
            !introduced.contains($0) && content.terms[$0] != nil && firstSet.insert($0).inserted
        }
        return first
            + (focus + rest).flatMap { categoryId in
                content.terms(in: categoryId).map(\.id).filter { !introduced.contains($0) && !firstSet.contains($0) }
            }
    }
}
