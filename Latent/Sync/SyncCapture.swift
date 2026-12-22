import Foundation
import SwiftData

/// Settings that belong to learning and are shared by all devices. The look, the language and the AI stay on the Mac.
extension AppState {
    static let sharedDefaults: [String: SyncValue] = [
        Key.newPerDay: .number(10), Key.maxReviewsPerDay: .number(200), Key.desiredRetention: .number(0.9),
        Key.sessionSize: .string(SessionSize.twenty.rawValue), Key.classicOnly: .bool(false),
        Key.focusCategoryIds: .strings(defaultFocus), Key.priorityTermIds: .strings([]), Key.trackId: .string(""),
    ]

    var sharedSettings: [String: SyncValue] {
        [
            Key.newPerDay: .number(Double(newPerDay)), Key.maxReviewsPerDay: .number(Double(maxReviewsPerDay)),
            // The slider leaves tails like 0.9000000000000001.
            Key.desiredRetention: .number((desiredRetention * 1000).rounded() / 1000),
            Key.sessionSize: .string(sessionSize.rawValue), Key.classicOnly: .bool(classicOnly),
            Key.focusCategoryIds: .strings(focusCategoryIds), Key.priorityTermIds: .strings(priorityTermIds),
            Key.trackId: .string(trackId ?? ""),
        ]
    }

    func applyShared(_ key: String, _ value: SyncValue) {
        var snapshot = SettingsSnapshot()
        switch (key, value) {
        case (Key.newPerDay, .number(let number)): snapshot.newPerDay = Int(exactly: number.rounded())
        case (Key.maxReviewsPerDay, .number(let number)): snapshot.maxReviewsPerDay = Int(exactly: number.rounded())
        case (Key.desiredRetention, .number(let number)): snapshot.desiredRetention = number
        case (Key.sessionSize, .string(let text)): snapshot.sessionSize = text
        case (Key.classicOnly, .bool(let on)): snapshot.classicOnly = on
        case (Key.focusCategoryIds, .strings(let ids)): snapshot.focusCategoryIds = ids
        case (Key.priorityTermIds, .strings(let ids)): snapshot.priorityTermIds = ids
        case (Key.trackId, .string(let id)): snapshot.trackId = id
        default: return
        }
        apply(snapshot)
    }
}

/// Finds what was done on this Mac since the last look and writes it down as records.
@MainActor
struct SyncCapture {
    let progress: ProgressStore
    let app: AppState
    let mirror: SyncMirror
    let now: Int
    /// This Mac meets the repository for the first time. What is already there was set on purpose on another device,
    /// while the moment of a local setting is unknown: the repository wins, local values only fill the gaps.
    let first: Bool
    /// Terms whose card has to be counted anew, and notes that were joined: `SyncApply` brings them to SwiftData.
    private(set) var changed: Set<String> = []

    init(progress: ProgressStore, app: AppState, mirror: SyncMirror, now: Int) {
        self.progress = progress
        self.app = app
        self.mirror = mirror
        self.now = now
        first = !mirror.state.started
    }

    mutating func run() {
        let cards = progress.allCards()
        answers(cards)
        flags(cards)
        reading()
        goalsAndExams()
        ownTerms()
        for (key, value) in app.sharedSettings {
            var payload = SyncPayload()
            payload.key = key
            payload.value = value
            state("p:\(key)", .setting, payload, isDefault: value == AppState.sharedDefaults[key])
        }
        mirror.state.capturedAt = now
        mirror.state.started = true
        mirror.needsFullScan = false
    }

    // MARK: Answers

    private mutating func answers(_ cards: [StudyCard]) {
        let day = 86_400_000
        let since = first || mirror.needsFullScan ? Date.distantPast : SyncTime.date(mirror.state.capturedAt - day)
        let entries =
            (try? progress.context.fetch(
                FetchDescriptor<ReviewEntry>(predicate: #Predicate { $0.date > since }, sortBy: [SortDescriptor(\.date)]))) ?? []
        let byId = Dictionary(cards.map { ($0.termId, $0) }, uniquingKeysWith: { a, _ in a })
        var last: [String: String] = [:]
        var found: [(id: String, payload: SyncPayload)] = []
        var newest: [String: Int] = [:]
        for entry in entries {
            let at = SyncTime.ms(entry.date)
            let id = "r:\(entry.termId):\(at)"
            defer { if !entry.isPractice { last[entry.termId] = id } }
            guard mirror.records[id] == nil, !mirror.hasExact(entry, at: at) else { continue }
            var payload = SyncPayload()
            payload.term = entry.termId
            payload.at = at
            payload.grade = min(max(entry.rating, 1), 4)
            payload.mode = entry.mode
            payload.ms = entry.elapsedMs
            payload.days = entry.scheduledDays
            payload.before = min(max(entry.stateBefore, 0), 3)
            if entry.isPractice {
                payload.practice = true
            } else {
                let known = first ? nil : CardLog.fold(mirror.records(ofTerm: entry.termId)).last
                payload.prev = last[entry.termId] ?? known
                payload.ret = app.desiredRetention
                // Another device's clock runs ahead: the order of answers decides, so the card is counted anew.
                if let known, let latest = mirror.records[known]?.payload.at, latest >= at { changed.insert(id) }
                newest[entry.termId] = found.count
            }
            found.append((id, payload))
        }
        // The card a term has now is the result of its newest answer.
        for (term, index) in newest {
            if let card = byId[term], card.state != .new { found[index].payload.card = SyncCard(card.srs) }
        }
        for (id, payload) in found { mirror.put(id, .review, payload, at: payload.at ?? now) }
        // Cards without a single answer (very old imports).
        for card in cards where card.state != .new && mirror.records(ofTerm: card.termId).isEmpty {
            var payload = SyncPayload()
            payload.term = card.termId
            payload.at = SyncTime.ms(card.introducedAt ?? card.lastReview ?? card.due)
            payload.card = SyncCard(card.srs)
            mirror.put("b:\(card.termId)", .base, payload, at: payload.at ?? now)
        }
    }

    // MARK: Everything that has a current value

    /// Writes a record when the value differs from the recorded one, or from the default when nothing is recorded.
    private mutating func state(_ id: String, _ kind: SyncRecord.Kind, _ payload: SyncPayload, isDefault: Bool) {
        if let old = mirror.records[id], !old.deleted {
            if first || old.payload == payload { return }
        } else if isDefault {
            return
        }
        mirror.put(id, kind, payload, at: now)
    }

    private mutating func flags(_ cards: [StudyCard]) {
        let byId = Dictionary(cards.map { ($0.termId, $0) }, uniquingKeysWith: { a, _ in a })
        // Terms that have a flag here or had one in the records.
        let recorded = mirror.records.values.filter { [.favorite, .paused, .note].contains($0.kind) }.compactMap(\.payload.term)
        for term in Set(byId.keys).union(recorded) {
            let card = byId[term]
            var favorite = SyncPayload()
            favorite.term = term
            favorite.on = card?.isFavorite ?? false
            state("f:\(term)", .favorite, favorite, isDefault: favorite.on == false)
            var paused = SyncPayload()
            paused.term = term
            paused.on = card?.isSuspended ?? false
            state("s:\(term)", .paused, paused, isDefault: paused.on == false)
            note(term, card?.note ?? "")
        }
    }

    private mutating func note(_ term: String, _ text: String) {
        let id = "n:\(term)"
        var payload = SyncPayload()
        payload.term = term
        payload.text = text
        let other = mirror.records[id]?.payload.text ?? ""
        // Two different notes written before the devices knew each other: keep both.
        if first, !text.isEmpty, !other.isEmpty, !other.contains(text) {
            payload.text = text.contains(other) ? text : other + "\n\n" + text
            mirror.put(id, .note, payload, at: now)
            changed.insert(id)
            return
        }
        if first, other.isEmpty, !text.isEmpty { return mirror.put(id, .note, payload, at: now) }
        state(id, .note, payload, isDefault: text.isEmpty)
    }

    private func reading() {
        for item in progress.allArticleProgress().values {
            let id = "o:\(item.articleId)"
            let old = mirror.records[id]?.payload
            let opened = SyncTime.ms(item.lastOpened)
            let percent = (item.readPercent * 100).rounded() / 100
            if opened > old?.at ?? 0 || percent > (old?.percent ?? 0) + 0.001 {
                var payload = SyncPayload()
                payload.article = item.articleId
                payload.at = max(opened, old?.at ?? 0)
                payload.percent = max(percent, old?.percent ?? 0)
                mirror.put(id, .opened, payload, at: payload.at ?? now)
            }
            if let done = item.completedAt, mirror.records["a:\(item.articleId)"] == nil {
                var payload = SyncPayload()
                payload.article = item.articleId
                payload.at = SyncTime.ms(done)
                mirror.put("a:\(item.articleId)", .read, payload, at: SyncTime.ms(done))
            }
        }
        for item in (try? progress.context.fetch(FetchDescriptor<DiagramProgress>())) ?? []
        where mirror.records["d:\(item.diagramId)"] == nil {
            var payload = SyncPayload()
            payload.diagram = item.diagramId
            payload.at = SyncTime.ms(item.completedAt)
            mirror.put("d:\(item.diagramId)", .diagram, payload, at: SyncTime.ms(item.completedAt))
        }
    }

    private func goalsAndExams() {
        let met = (try? progress.context.fetch(FetchDescriptor<DailyStat>(predicate: #Predicate { $0.goalMet }))) ?? []
        for stat in met where mirror.records["g:\(stat.day)"] == nil {
            var payload = SyncPayload()
            payload.day = stat.day
            mirror.put("g:\(stat.day)", .goal, payload, at: now)
        }
        for exam in progress.examResults() {
            let at = SyncTime.ms(exam.date)
            let id = "e:\(exam.scopeId):\(at)"
            guard mirror.records[id] == nil else { continue }
            var payload = SyncPayload()
            payload.scope = exam.scopeId
            payload.at = at
            payload.score = exam.score
            payload.total = exam.total
            payload.wrong = exam.wrongTermIds
            payload.difficulty = exam.difficulty
            mirror.put(id, .exam, payload, at: at)
        }
    }

    private func ownTerms() {
        let local = progress.customTermRecords()
        for term in local {
            let id = "t:\(term.termId)"
            let custom = SyncCustomTerm(term)
            let old = mirror.records[id]
            let edited = SyncTime.ms(term.updatedAt)
            if let old, !old.deleted, old.payload.custom == custom { continue }
            // At the first meeting the version edited later stays.
            if first, let old, old.updatedAt >= edited { continue }
            var payload = SyncPayload()
            payload.term = term.termId
            payload.custom = custom
            mirror.put(id, .term, payload, at: edited)
        }
        guard !first else { return }
        let ids = Set(local.map(\.termId))
        for record in mirror.records.values where record.kind == .term && !record.deleted {
            guard let term = record.payload.term, !ids.contains(term) else { continue }
            var payload = SyncPayload()
            payload.term = term
            mirror.put(record.id, .term, payload, at: now, deleted: true)
        }
    }
}

extension SyncMirror {
    /// Backups made before 1.2 cut the time of an answer to whole seconds. Such an answer is the same one as
    /// the exact record of that second, not a second answer.
    func hasExact(_ entry: ReviewEntry, at: Int) -> Bool {
        guard at % 1000 == 0 else { return false }
        return records(ofTerm: entry.termId).contains { record in
            let payload = record.payload
            return record.kind == .review && payload.at.map { $0 != at && $0 / 1000 == at / 1000 } == true
                && payload.grade == entry.rating && payload.mode == entry.mode
        }
    }
}

extension SyncCustomTerm {
    init(_ term: CustomTerm) {
        self.init(
            category: term.categoryId, level: term.level, names: term.names, expansion: term.expansion,
            translation: term.translation, gistRU: term.gistRU, deeperRU: term.deeperRU, coreRU: term.coreRU,
            exampleRU: term.exampleRU, gistEN: term.gistEN, deeperEN: term.deeperEN, coreEN: term.coreEN,
            exampleEN: term.exampleEN, createdAt: SyncTime.ms(term.createdAt))
    }

    @MainActor func write(to term: CustomTerm, updatedAt: Int) {
        term.categoryId = category
        term.level = min(max(level, 1), 3)
        term.names = names
        term.expansion = expansion
        term.translation = translation
        term.gistRU = gistRU
        term.deeperRU = deeperRU
        term.coreRU = coreRU
        term.exampleRU = exampleRU
        term.gistEN = gistEN
        term.deeperEN = deeperEN
        term.coreEN = coreEN
        term.exampleEN = exampleEN
        term.createdAt = SyncTime.date(createdAt)
        term.updatedAt = SyncTime.date(updatedAt)
    }
}
