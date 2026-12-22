import Foundation

// See scripts/make_fixtures.sh.
let content = ContentLoader.load(from: URL(filePath: CommandLine.arguments[1]))
let out = URL(filePath: CommandLine.arguments[2])
var rng = SeededRandom(seed: 20_261_222)
let start = SyncTime.ms(Date(timeIntervalSince1970: 1_766_400_000))

func write(_ name: String, _ value: some Encodable) throws {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    try encoder.encode(value).write(to: out.appending(path: name))
    print(name)
}

// MARK: Cards after each answer

struct CardCase: Encodable {
    struct Step: Encodable { let now: Int, grade: Int, card: SyncCard }
    let retention: Double
    let steps: [Step]
}
@MainActor func randomGap(_ card: SRSCard?, _ now: Int) -> Int {
    guard let card else { return 0 }
    // Mostly on time, sometimes the same day, early or very late.
    let due = max(SyncTime.ms(card.due) - now, 1000)
    switch Int.random(in: 0..<10, using: &rng) {
    case 0: return Int.random(in: 1000...600_000, using: &rng)
    case 1: return due / 3
    case 2: return due * 3 + 86_400_000
    default: return due + Int.random(in: 0...50_000_000, using: &rng)
    }
}
var cards: [CardCase] = []
for index in 0..<240 {
    let retention = [0.85, 0.9, 0.9, 0.9, 0.93, 0.95][index % 6]
    let scheduler = Scheduler(desiredRetention: retention)
    var now = start + Int.random(in: 0...9_000_000_000, using: &rng)
    var card: SRSCard?
    var steps: [CardCase.Step] = []
    for _ in 0..<14 {
        now += randomGap(card, now)
        let grade = [1, 2, 3, 3, 3, 3, 4, 4].randomElement(using: &rng) ?? 3
        let date = SyncTime.date(now)
        let next = scheduler.review(card ?? .new(now: date), grade: Grade(rawValue: grade) ?? .good, now: date)
        steps.append(.init(now: now, grade: grade, card: SyncCard(next)))
        card = SyncCard(next).srs
    }
    cards.append(CardCase(retention: retention, steps: steps))
}
try write("cards.json", cards)

// MARK: One term answered on two devices that don't always see each other

struct FoldCase: Encodable {
    let records: [SyncRecord]
    let card: SyncCard?
    let last: String?
    let introducedAt: Int?
}
var folds: [FoldCase] = []
for index in 0..<160 {
    var known: [[SyncRecord]] = [[], []]
    var now = start + Int.random(in: 0...3_000_000_000, using: &rng)
    if index % 10 == 9 {
        let card = Scheduler(desiredRetention: 0.9).review(.new(now: SyncTime.date(now)), grade: .easy, now: SyncTime.date(now))
        known[0].append(SyncRecord(
            id: "b:x", kind: .base, updatedAt: now, dev: "a", payload: SyncPayload(term: "x", at: now, card: SyncCard(card))))
    }
    for _ in 0..<Int.random(in: 1...9, using: &rng) {
        let side = Int.random(in: 0...1, using: &rng)
        now += Int.random(in: 1...400_000_000, using: &rng)
        let state = CardLog.fold(known[side])
        let grade = Int.random(in: 1...4, using: &rng)
        let retention = side == 0 ? 0.9 : 0.93
        let at = SyncTime.date(now)
        let next = Scheduler(desiredRetention: retention).review(state.card ?? .new(now: at), grade: Grade(rawValue: grade) ?? .good, now: at)
        var payload = SyncPayload(term: "x", at: now, grade: grade, mode: "classic", ms: 4000, before: state.card?.state.rawValue ?? 0)
        payload.ret = retention
        payload.prev = state.last
        // Older history has no saved card.
        if Int.random(in: 0..<5, using: &rng) > 0 { payload.card = SyncCard(next) }
        known[side].append(SyncRecord(id: "r:x:\(now)", kind: .review, updatedAt: now, dev: side == 0 ? "a" : "b", payload: payload))
        if Int.random(in: 0..<2, using: &rng) == 0 {
            let all = Dictionary((known[0] + known[1]).map { ($0.id, $0) }, uniquingKeysWith: SyncRecord.newer)
            known[side] = all.values.sorted { $0.id < $1.id }
        }
    }
    var all = Array(Dictionary((known[0] + known[1]).map { ($0.id, $0) }, uniquingKeysWith: SyncRecord.newer).values)
    // A copy from an old backup: the same answer with its time cut to seconds.
    if index % 4 == 0, let review = all.filter({ $0.kind == .review }).min(by: { $0.id < $1.id }), let at = review.payload.at {
        var copy = review
        copy.payload.at = at / 1000 * 1000
        copy.payload.prev = nil
        copy.payload.card = nil
        copy.updatedAt = at / 1000 * 1000
        copy.id = "r:x:\(at / 1000 * 1000)"
        if copy.id != review.id { all.append(copy) }
    }
    all.shuffle(using: &rng)
    let result = CardLog.fold(all)
    folds.append(FoldCase(records: all, card: result.card.map(SyncCard.init), last: result.last, introducedAt: result.introducedAt))
}
try write("folds.json", folds)

// MARK: Queues

struct QueueCase: Encodable {
    let now: Int
    let dayEnd: Int
    let cards: [String: SyncCard]
    let suspended: [String]
    let focus: [String]
    let priority: [String]
    let track: String?
    let newRemaining: Int
    let reviewRemaining: Int
    let limit: Int?
    let scope: String?
    let queue: [String]
}
let ids = content.terms.keys.sorted()
var queues: [QueueCase] = []
for index in 0..<60 {
    let now = start + index * 7_300_000
    let dayEnd = now + Int.random(in: 1...86_400_000, using: &rng)
    var states: [String: SyncCard] = [:]
    for id in ids.shuffled(using: &rng).prefix(Int.random(in: 0...90, using: &rng)) {
        var card = SRSCard.new(now: SyncTime.date(now + Int.random(in: -400_000_000...400_000_000, using: &rng) / 60_000 * 60_000))
        card.state = [.learning, .review, .review, .review, .relearning].randomElement(using: &rng) ?? .review
        if card.state != .review { card.due = SyncTime.date(now + Int.random(in: -3_600_000...3_600_000, using: &rng)) }
        card.reps = 3
        states[id] = SyncCard(card)
    }
    let suspended = Array(states.keys.sorted().prefix(index % 5))
    let focus = Array(content.categories.map(\.id).shuffled(using: &rng).prefix(index % 4))
    let priority = Array(ids.shuffled(using: &rng).prefix(index % 6))
    let track = index % 3 == 0 ? content.tracks.first?.id : nil
    let scope = index % 7 == 6 ? content.categories[index % content.categories.count].id : nil
    let limit = [20, 40, nil][index % 3]
    let newRemaining = Int.random(in: 0...15, using: &rng)
    let reviewRemaining = Int.random(in: 0...80, using: &rng)
    let queue = QueueBuilder.build(.init(
        now: SyncTime.date(now), dayEnd: SyncTime.date(dayEnd), cards: states.mapValues(\.srs), suspended: Set(suspended),
        newCandidates: QueueBuilder.newCandidates(
            content: content, focus: focus, introduced: Set(states.keys), priority: priority,
            track: content.track(track)?.termIds ?? []),
        newRemaining: newRemaining, reviewRemaining: reviewRemaining, sessionLimit: limit,
        scope: scope.map { Set(content.terms(in: $0).map(\.id)) }))
    queues.append(QueueCase(
        now: now, dayEnd: dayEnd, cards: states, suspended: suspended, focus: focus, priority: priority, track: track,
        newRemaining: newRemaining, reviewRemaining: reviewRemaining, limit: limit, scope: scope,
        queue: queue.map { ($0.isNew ? "+" : "") + $0.termId }))
}
try write("queues.json", queues)

// MARK: Masked gists of every term, as fingerprints

func fnv(_ text: String) -> UInt32 {
    text.utf8.reduce(2_166_136_261) { ($0 ^ UInt32($1)) &* 16_777_619 }
}
var masks: [String: [UInt32]] = [:]
for (id, term) in content.terms {
    masks[id] = [Lang.ru, .en].map { fnv(AnswerMask.gist(of: term, content: content, lang: $0)) }
}
try write("masks.json", masks)

// MARK: Study days, with the clock changes of two zones

struct DayCase: Encodable { let zone: String, now: Int, start: Int, end: Int, key: String }
var days: [DayCase] = []
for zone in ["Europe/Moscow", "America/New_York", "Europe/Berlin"] {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: zone) ?? .gmt
    let day = StudyDay(calendar: calendar)
    var moments = (0..<40).map { _ in start + Int.random(in: 0...31_536_000_000, using: &rng) }
    // Around the nights when clocks change (March 2026/2027, November 2026) and around 04:00.
    for base in [1_772_953_200_000, 1_774_746_000_000, 1_793_512_800_000, 1_792_890_000_000] {
        moments += (-8...8).map { base + $0 * 3_600_000 + 60_000 }
    }
    for now in moments {
        let date = SyncTime.date(now)
        days.append(DayCase(
            zone: zone, now: now, start: SyncTime.ms(day.start(of: date)), end: SyncTime.ms(day.end(of: date)), key: day.key(for: date)))
    }
}
try write("days.json", days)

// MARK: Search

let queries = [
    "lora", "лора", "LoRA", "low-rank", "Low Rank", "вес", "веса", "квантование", "quantiz", "gguf", "q4_k_m", "cfg", "сэмплер",
    "sampler", "семплер", "ksampler", "агент", "agent", "mcp", "контекст", "context window", "runpod", "под", "vram",
    "ёмкость", "ещё", "шум", "denoise", "denoize", "диффузия", "difusion", "трансформер", "api", "rest api", "png", "alpha",
    "git", "коммит", "saas", "mrr", "pbr", "normal map", "нормал", "hdri", "claude", "opus", "seed", "сид", "vae decode",
    "zzzz", "a", "я", "промпт инжиниринг", "prompt engineering", "face detail", "маска", "fps",
]
struct SearchCase: Encodable { let query: String, terms: [String], articles: [String], diagrams: [String] }
try write("search.json", queries.map { query in
    let results = content.searchIndex.search(query)
    return SearchCase(query: query, terms: results.terms.map(\.id), articles: results.articles.map(\.id), diagrams: results.diagrams.map(\.id))
})
