import Foundation

/// Turns the answers to one term, given on any devices, into its card. The same records always give the
/// same card, so two devices can't drift apart (SPEC §4.1). The web app has the same rules in `fold.ts`.
enum CardLog {
    static let defaultRetention = 0.9

    struct Result: Equatable, Sendable {
        var card: SRSCard?
        /// The record the card ends with; the next answer refers to it.
        var last: String?
        /// First graded answer.
        var introducedAt: Int?
    }

    static func fold(_ records: [SyncRecord]) -> Result {
        let events = ordered(records)
        let known = Set(events.map(\.id))
        var result = Result()
        for event in events {
            let payload = event.payload
            let prev = payload.prev
            if event.kind == .base {
                // A card without answers (an old import) only matters when nothing else is known.
                if result.card == nil { result.card = payload.card?.srs }
            } else {
                result.introducedAt = result.introducedAt ?? payload.at
                // Built on the previous answer, or on one we can't see: the saved card is exact.
                let follows = prev == result.last || prev.map { !known.contains($0) } == true
                if let card = payload.card, follows {
                    result.card = card.srs
                } else if let grade = payload.grade.flatMap(Grade.init), let at = payload.at {
                    // Another device answered in between: repeat this answer on top of that.
                    result.card = replay(result.card, grade: grade, at: payload.sat ?? at, retention: payload.ret)
                }
            }
            result.last = event.id
        }
        return result
    }

    private static func replay(_ card: SRSCard?, grade: Grade, at: Int, retention: Double?) -> SRSCard {
        let last = card?.lastReview.map(SyncTime.ms) ?? 0
        let now = SyncTime.date(max(at, last))
        let scheduler = Scheduler(desiredRetention: min(max(retention ?? defaultRetention, 0.7), 0.99))
        return SyncCard(scheduler.review(card ?? .new(now: now), grade: grade, now: now)).srs
    }

    /// Graded answers in the order they were given. Backups made before 1.2 cut times to whole seconds:
    /// such a copy is dropped when the exact record of the same answer is here too.
    private static func ordered(_ records: [SyncRecord]) -> [SyncRecord] {
        let events = records.filter {
            !$0.deleted && ($0.kind == .base || $0.kind == .review && $0.payload.practice != true)
        }
        var exact: [String: Int] = [:]
        for event in events where !isCut(event) { exact[secondKey(event), default: 0] += 1 }
        return events.sorted { ($0.payload.at ?? 0, $0.id) < ($1.payload.at ?? 0, $1.id) }
            .filter { event in
                guard isCut(event), let copies = exact[secondKey(event)], copies > 0 else { return true }
                exact[secondKey(event)] = copies - 1
                return false
            }
    }

    private static func isCut(_ record: SyncRecord) -> Bool {
        record.kind == .review && (record.payload.at ?? 1) % 1000 == 0
    }

    private static func secondKey(_ record: SyncRecord) -> String {
        "\((record.payload.at ?? 0) / 1000)|\(record.payload.grade ?? 0)|\(record.payload.mode ?? "")"
    }
}
