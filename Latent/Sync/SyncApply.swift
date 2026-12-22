import Foundation
import SwiftData

/// Brings records that came from other devices into SwiftData. Only what really changed is touched: a card
/// that nobody answered elsewhere stays exactly as it is.
@MainActor
struct SyncApply {
    let progress: ProgressStore
    let app: AppState
    let mirror: SyncMirror

    private var stats: [String: DailyStat] = [:]
    private(set) var ownTermsChanged = false

    init(progress: ProgressStore, app: AppState, mirror: SyncMirror) {
        self.progress = progress
        self.app = app
        self.mirror = mirror
    }

    /// Returns false when SwiftData could not save; the mirror must then stay as it was on disk.
    mutating func run(_ changed: Set<String>) -> Bool {
        guard !changed.isEmpty else { return true }
        let records = changed.compactMap { mirror.records[$0] }.sorted { ($0.updatedAt, $0.id) < ($1.updatedAt, $1.id) }
        answers(records.filter { $0.kind == .review && !$0.deleted })
        for term in Set(records.filter { $0.kind == .review || $0.kind == .base }.compactMap(\.payload.term)) { refold(term) }
        for record in records { current(record) }
        return progress.save()
    }

    // MARK: Answers

    private mutating func answers(_ records: [SyncRecord]) {
        let times = records.compactMap(\.payload.at)
        guard let from = times.min(), let to = times.max() else { return }
        let start = SyncTime.date(from - 1000)
        let end = SyncTime.date(to + 1000)
        let entries =
            (try? progress.context.fetch(
                FetchDescriptor<ReviewEntry>(predicate: #Predicate { $0.date >= start && $0.date <= end }))) ?? []
        var here: Set<String> = []
        var cut: [String: ReviewEntry] = [:]
        for entry in entries {
            let at = SyncTime.ms(entry.date)
            here.insert("r:\(entry.termId):\(at)")
            if at % 1000 == 0 { cut[Self.second(entry.termId, at, entry.rating, entry.mode)] = entry }
        }
        var days: Set<String> = []
        for record in records where !here.contains(record.id) {
            let payload = record.payload
            guard let term = payload.term, let at = payload.at, let grade = payload.grade, let mode = payload.mode else { continue }
            let date = SyncTime.date(at)
            // The same answer from an old backup, without its milliseconds.
            if let same = cut.removeValue(forKey: Self.second(term, at, grade, mode)) {
                same.date = date
                continue
            }
            let practice = payload.practice == true
            progress.context.insert(
                ReviewEntry(
                    termId: term, date: date, rating: grade, mode: mode, elapsedMs: payload.ms ?? 0,
                    scheduledDays: payload.days ?? 0, stateBefore: payload.before ?? 0, isPractice: practice))
            let stat = stat(date)
            stat.secondsStudied += (payload.ms ?? 0) / 1000
            guard !practice else { continue }
            if payload.before == SRSState.new.rawValue { stat.newIntroduced += 1 }
            if payload.before == SRSState.review.rawValue { stat.reviews += 1 }
            if grade > Grade.again.rawValue { stat.correct += 1 }
            stat.xp += Grade(rawValue: grade).map(XPRules.answer) ?? 0
            if payload.before == SRSState.new.rawValue { stat.xp += XPRules.newTerm }
            days.insert(stat.day)
        }
        // Ten answers make a day count, no matter where they were given.
        for (key, stat) in stats where days.contains(key) && !stat.goalMet {
            if progress.answers(onDay: key) >= XPRules.goalAnswers { meetGoal(stat) }
        }
    }

    private static func second(_ term: String, _ at: Int, _ grade: Int, _ mode: String) -> String {
        "\(term)|\(at / 1000)|\(grade)|\(mode)"
    }

    private func refold(_ term: String) {
        let result = CardLog.fold(mirror.records(ofTerm: term))
        guard let srs = result.card else { return }
        let card = progress.cardOrNew(term, now: srs.due)
        card.srs = srs
        if let first = result.introducedAt.map(SyncTime.date), card.introducedAt.map({ first < $0 }) ?? true {
            card.introducedAt = first
        }
    }

    // MARK: Days

    private mutating func stat(_ date: Date) -> DailyStat {
        let key = progress.day.key(for: date)
        if let stat = stats[key] { return stat }
        let stat = progress.stat(for: date)
        stats[key] = stat
        return stat
    }

    private func meetGoal(_ stat: DailyStat) {
        stat.goalMet = true
        stat.xp += XPRules.dailyGoal
    }

    // MARK: Everything that has a current value

    private mutating func current(_ record: SyncRecord) {
        let payload = record.payload
        switch record.kind {
        case .review, .base: break
        case .favorite: if let term = payload.term { flag(term, payload.on == true, \.isFavorite) }
        case .paused: if let term = payload.term { flag(term, payload.on == true, \.isSuspended) }
        case .note:
            guard let term = payload.term, let text = payload.text else { return }
            if text != progress.card(term)?.note ?? "" { progress.cardOrNew(term, now: .now).note = text }
        case .opened, .read: article(record)
        case .diagram:
            guard let id = payload.diagram, let at = payload.at, !progress.diagramDone(id) else { return }
            progress.context.insert(DiagramProgress(diagramId: id, completedAt: SyncTime.date(at)))
            stat(SyncTime.date(at)).xp += XPRules.diagram
        case .goal:
            guard let day = payload.day, let start = progress.day.date(forKey: day) else { return }
            let stat = stat(start)
            if !stat.goalMet { meetGoal(stat) }
        case .exam: exam(payload)
        case .term: ownTerm(record)
        case .setting:
            guard let key = payload.key, let value = payload.value, app.sharedSettings[key] != value else { return }
            app.applyShared(key, value)
        }
    }

    private func flag(_ term: String, _ on: Bool, _ path: ReferenceWritableKeyPath<StudyCard, Bool>) {
        if let card = progress.card(term) {
            if card[keyPath: path] != on { card[keyPath: path] = on }
        } else if on {
            progress.cardOrNew(term, now: .now)[keyPath: path] = true
        }
    }

    private mutating func article(_ record: SyncRecord) {
        guard let id = record.payload.article, let at = record.payload.at else { return }
        let date = SyncTime.date(at)
        let item = progress.articleProgress(id) ?? {
            let item = ArticleProgress(articleId: id, now: date)
            progress.context.insert(item)
            return item
        }()
        item.lastOpened = max(item.lastOpened, date)
        if record.kind == .opened {
            item.readPercent = max(item.readPercent, min(record.payload.percent ?? 0, 1))
        } else if item.completedAt == nil {
            item.completedAt = date
            item.readPercent = max(item.readPercent, ProgressStore.readFraction)
            stat(date).xp += XPRules.article
        }
    }

    private mutating func exam(_ payload: SyncPayload) {
        guard let scope = payload.scope, let at = payload.at, let score = payload.score, let total = payload.total else { return }
        let all = progress.examResults(scopeId: scope)
        guard !all.contains(where: { SyncTime.ms($0.date) == at || SyncTime.ms($0.date) == at / 1000 * 1000 }) else { return }
        let date = SyncTime.date(at)
        progress.context.insert(
            ExamResult(
                scopeId: scope, date: date, score: score, total: total, wrongTermIds: payload.wrong ?? [],
                difficulty: payload.difficulty ?? ""))
        func share(_ score: Int, _ total: Int) -> Double { total > 0 ? Double(score) / Double(total) : 0 }
        let day = progress.day.key(for: date)
        // As in the exam itself: a pass is rewarded once per scope and day.
        let passed = all.contains {
            progress.day.key(for: $0.date) == day && share($0.score, $0.total) >= ExamBuilder.passMark
        }
        guard !passed, share(score, total) >= ExamBuilder.passMark else { return }
        stat(date).xp += share(score, total) >= ExamBuilder.excellentMark ? XPRules.examExcellent : XPRules.examPassed
    }

    private mutating func ownTerm(_ record: SyncRecord) {
        guard let id = record.payload.term else { return }
        let existing = progress.customTermRecord(id)
        if record.deleted {
            guard let existing else { return }
            progress.context.delete(existing)
            if let card = progress.card(id) { progress.context.delete(card) }
        } else if let custom = record.payload.custom {
            let term = existing ?? {
                let term = CustomTerm(
                    termId: id, categoryId: custom.category, names: custom.names, now: SyncTime.date(custom.createdAt))
                progress.context.insert(term)
                return term
            }()
            custom.write(to: term, updatedAt: record.updatedAt)
        }
        ownTermsChanged = true
    }
}

extension ProgressStore {
    /// Rows that are only ever added; import and reset switch the exchange over by themselves.
    var growingRows: Int {
        let counts = [
            try? context.fetchCount(FetchDescriptor<ReviewEntry>()), try? context.fetchCount(FetchDescriptor<ArticleProgress>()),
            try? context.fetchCount(FetchDescriptor<DiagramProgress>()), try? context.fetchCount(FetchDescriptor<ExamResult>()),
        ]
        return counts.reduce(0) { $0 + ($1 ?? 0) }
    }

    /// Graded answers given on one study day.
    func answers(onDay key: String) -> Int {
        guard let start = day.date(forKey: key) else { return 0 }
        return answersToday(now: start)
    }
}
