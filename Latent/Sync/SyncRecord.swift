import Foundation

/// The unit of sync, the same in the Mac app and in the web app (SPEC §4.1). Records are only added or
/// replaced by a newer version, never rewritten in place by another device.
struct SyncRecord: Sendable, Equatable, Identifiable {
    enum Kind: String, Sendable, CaseIterable {
        case review, base, favorite, paused, note, read, opened, diagram, goal, exam, term, setting
    }

    /// The highest format this app understands; files with a higher `v` are left alone.
    static let schema = 1

    /// Made of the data itself (`r:<term>:<ms>`), so the same thing recorded twice is one record.
    var id: String
    var kind: Kind
    /// Milliseconds since 1970, like every moment in a record.
    var updatedAt: Int
    var deleted = false
    /// The device that wrote this version.
    var dev = ""
    var payload: SyncPayload

    var month: String { SyncTime.month(updatedAt) }

    /// Last writer wins; equal times are settled the same way on every device.
    static func newer(_ a: SyncRecord, _ b: SyncRecord) -> SyncRecord {
        if a.updatedAt != b.updatedAt { return a.updatedAt > b.updatedAt ? a : b }
        if (a.payload.card == nil) != (b.payload.card == nil) { return a.payload.card == nil ? b : a }
        return a.dev >= b.dev ? a : b
    }
}

/// Every field any kind of record uses. One flat type keeps both apps' formats easy to compare.
struct SyncPayload: Codable, Sendable, Equatable {
    var term: String?
    var at: Int?

    // review, base
    var grade: Int?
    var mode: String?
    var ms: Int?
    var days: Double?
    var before: Int?
    /// Warm-ups that don't touch the schedule.
    var practice: Bool?
    /// The moment the card was scheduled at, when it differs from `at`.
    var sat: Int?
    /// Target retention used for the interval.
    var ret: Double?
    /// The answer this card state was built on; nil for the first answer to a term.
    var prev: String?
    var card: SyncCard?

    // favorite, paused
    var on: Bool?
    // note
    var text: String?
    // read, opened
    var article: String?
    var percent: Double?
    // diagram
    var diagram: String?
    // goal
    var day: String?
    // exam
    var scope: String?
    var score: Int?
    var total: Int?
    var wrong: [String]?
    var difficulty: String?
    // setting
    var key: String?
    var value: SyncValue?
    // term (own terms)
    var custom: SyncCustomTerm?
}

struct SyncCustomTerm: Codable, Sendable, Equatable {
    var category: String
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
    var createdAt: Int
}

/// A setting that belongs to learning, not to one device.
enum SyncValue: Codable, Sendable, Equatable {
    case bool(Bool)
    case number(Double)
    case string(String)
    case strings([String])

    init(from decoder: Decoder) throws {
        let box = try decoder.singleValueContainer()
        if let value = try? box.decode(Bool.self) { self = .bool(value) }
        else if let value = try? box.decode(Double.self) { self = .number(value) }
        else if let value = try? box.decode(String.self) { self = .string(value) }
        else { self = .strings(try box.decode([String].self)) }
    }

    func encode(to encoder: Encoder) throws {
        var box = encoder.singleValueContainer()
        switch self {
        case .bool(let value): try box.encode(value)
        case .number(let value): try box.encode(value)
        case .string(let value): try box.encode(value)
        case .strings(let value): try box.encode(value)
        }
    }
}

/// A card state as ten numbers: due, stability, difficulty, elapsed days, scheduled days, learning step,
/// repetitions, lapses, state, last review (0 = never).
struct SyncCard: Codable, Sendable, Equatable {
    var srs: SRSCard

    init(_ card: SRSCard) {
        srs = card
        // Whole milliseconds, so the card is the same number for number after a trip through a file.
        srs.due = SyncTime.date(SyncTime.ms(card.due))
        srs.lastReview = card.lastReview.map { SyncTime.date(SyncTime.ms($0)) }
    }

    init(from decoder: Decoder) throws {
        var list = try decoder.unkeyedContainer()
        let due = try list.decode(Double.self)
        let stability = try list.decode(Double.self)
        let difficulty = try list.decode(Double.self)
        let elapsed = try list.decode(Double.self)
        let scheduled = try list.decode(Double.self)
        let step = try list.decode(Int.self)
        let reps = try list.decode(Int.self)
        let lapses = try list.decode(Int.self)
        let state = try list.decode(Int.self)
        let last = try list.decode(Double.self)
        guard let state = SRSState(rawValue: state) else {
            throw DecodingError.dataCorruptedError(in: list, debugDescription: "card state")
        }
        srs = SRSCard(
            due: SyncTime.date(Int(due)), stability: stability, difficulty: difficulty, elapsedDays: elapsed,
            scheduledDays: scheduled, learningSteps: step, reps: reps, lapses: lapses, state: state,
            lastReview: last > 0 ? SyncTime.date(Int(last)) : nil)
    }

    func encode(to encoder: Encoder) throws {
        var list = encoder.unkeyedContainer()
        try list.encode(SyncTime.ms(srs.due))
        try list.encode(srs.stability)
        try list.encode(srs.difficulty)
        try list.encode(srs.elapsedDays)
        try list.encode(srs.scheduledDays)
        try list.encode(srs.learningSteps)
        try list.encode(srs.reps)
        try list.encode(srs.lapses)
        try list.encode(srs.state.rawValue)
        try list.encode(srs.lastReview.map(SyncTime.ms) ?? 0)
    }
}

enum SyncTime {
    static func ms(_ date: Date) -> Int { Int((date.timeIntervalSince1970 * 1000).rounded()) }
    static func date(_ ms: Int) -> Date { Date(timeIntervalSince1970: Double(ms) / 1000) }

    /// "2026-12", in UTC, the same on every device.
    static func month(_ ms: Int) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let parts = calendar.dateComponents([.year, .month], from: date(ms))
        return String(format: "%04d-%02d", parts.year ?? 1970, parts.month ?? 1)
    }
}

// MARK: - Files

extension SyncRecord: Codable {
    private enum Keys: String, CodingKey { case id, type, updatedAt, deleted, dev, payload }

    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: Keys.self)
        id = try box.decode(String.self, forKey: .id)
        guard !id.isEmpty, id.count < 200, let kind = Kind(rawValue: try box.decode(String.self, forKey: .type)) else {
            throw DecodingError.dataCorruptedError(forKey: .type, in: box, debugDescription: "unknown record")
        }
        self.kind = kind
        payload = try box.decode(SyncPayload.self, forKey: .payload)
        guard let time = try box.decodeIfPresent(Double.self, forKey: .updatedAt) ?? payload.at.map(Double.init),
            time.isFinite, abs(time) < 8.64e15
        else { throw DecodingError.dataCorruptedError(forKey: .updatedAt, in: box, debugDescription: "no time") }
        updatedAt = Int(time)
        deleted = try box.decodeIfPresent(Bool.self, forKey: .deleted) ?? false
        dev = try box.decodeIfPresent(String.self, forKey: .dev) ?? ""
        guard isComplete else {
            throw DecodingError.dataCorruptedError(forKey: .payload, in: box, debugDescription: "incomplete")
        }
    }

    /// Default values are left out: the files travel over mobile data.
    func encode(to encoder: Encoder) throws {
        var box = encoder.container(keyedBy: Keys.self)
        try box.encode(id, forKey: .id)
        try box.encode(kind.rawValue, forKey: .type)
        if updatedAt != payload.at { try box.encode(updatedAt, forKey: .updatedAt) }
        if deleted { try box.encode(true, forKey: .deleted) }
        if !dev.isEmpty { try box.encode(dev, forKey: .dev) }
        try box.encode(payload, forKey: .payload)
    }

    /// Everything from a file or the network must carry the fields its kind needs.
    private var isComplete: Bool {
        let p = payload
        switch kind {
        case .review:
            return p.term != nil && p.at != nil && p.grade.map { (1...4).contains($0) } == true && p.mode != nil
                && p.before.map { (0...3).contains($0) } == true
        case .base: return p.term != nil && p.at != nil && p.card != nil
        case .favorite, .paused: return p.term != nil && p.on != nil
        case .note: return p.term != nil && p.text != nil
        case .read, .opened: return p.article != nil && p.at != nil
        case .diagram: return p.diagram != nil && p.at != nil
        case .goal: return p.day != nil
        case .exam: return p.scope != nil && p.at != nil && p.score != nil && p.total != nil
        case .term: return p.term != nil && (deleted || p.custom != nil)
        case .setting: return p.key != nil && p.value != nil
        }
    }
}
