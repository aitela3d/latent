import Foundation
import SwiftData

/// Everything the Statistics and Today screens draw, computed once per data change (SPEC §5.11).
struct StatsData: Sendable {
    struct DayCount: Sendable, Identifiable {
        let day: Date
        let new: Int
        let review: Int
        var id: Date { day }
        var total: Int { new + review }
    }

    struct Point: Sendable, Identifiable {
        let date: Date
        let value: Double
        var id: Date { date }
    }

    struct CategoryProgress: Sendable, Identifiable {
        let id: String
        let total: Int
        let learned: Int
        let mature: Int
        /// Best exam score 0…1, if any exam was taken.
        let examBest: Double?
    }

    struct States: Sendable {
        var new = 0
        var learning = 0
        var young = 0
        var mature = 0
    }

    /// Graded answers per study day ("yyyy-MM-dd") over the last year.
    var activity: [String: Int] = [:]
    var last30: [DayCount] = []
    var forecast: [Point] = []
    var weeklyMinutes: [Point] = []
    var buttons: [Grade: Int] = [:]
    var retentionTrend: [Point] = []
    /// Share of review answers that were not «Снова» over 30 days.
    var retention30: Double?
    var states = States()
    var categories: [CategoryProgress] = []
    var learned = 0
    var articlesRead = 0
    var diagramsDone = 0
    var examsPassed = 0
    var xp = 0
    var streak = Streak()

    static let empty = StatsData()
}

extension ProgressStore {
    func statsData(content: ContentStore, now: Date = .now) -> StatsData {
        var data = StatsData()
        let calendar = day.calendar
        let today = day.start(of: now)
        let yearAgo = calendar.date(byAdding: .day, value: -370, to: today) ?? today
        let entries = (try? context.fetch(
            FetchDescriptor<ReviewEntry>(predicate: #Predicate { !$0.isPractice && $0.date >= yearAgo }))) ?? []

        // Activity, last 30 days, buttons, retention.
        let monthAgo = calendar.date(byAdding: .day, value: -29, to: today) ?? today
        var newByDay: [String: Int] = [:]
        var reviewByDay: [String: Int] = [:]
        var reviewAnswers = 0
        var reviewKept = 0
        var weekly: [Date: (kept: Int, total: Int)] = [:]
        for entry in entries {
            let key = day.key(for: entry.date)
            data.activity[key, default: 0] += 1
            let isReview = entry.stateBefore == SRSState.review.rawValue
            if entry.date >= monthAgo {
                if entry.stateBefore == SRSState.new.rawValue {
                    newByDay[key, default: 0] += 1
                } else {
                    reviewByDay[key, default: 0] += 1
                }
                if let grade = Grade(rawValue: entry.rating) { data.buttons[grade, default: 0] += 1 }
                if isReview {
                    reviewAnswers += 1
                    if entry.rating > Grade.again.rawValue { reviewKept += 1 }
                }
            }
            if isReview, let week = calendar.dateInterval(of: .weekOfYear, for: entry.date)?.start {
                var bucket = weekly[week] ?? (0, 0)
                bucket.total += 1
                if entry.rating > Grade.again.rawValue { bucket.kept += 1 }
                weekly[week] = bucket
            }
        }
        data.retention30 = reviewAnswers > 0 ? Double(reviewKept) / Double(reviewAnswers) : nil
        data.last30 = (0..<30).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let key = day.key(for: date)
            return StatsData.DayCount(day: date, new: newByDay[key] ?? 0, review: reviewByDay[key] ?? 0)
        }
        let twelveWeeksAgo = calendar.date(byAdding: .weekOfYear, value: -12, to: today) ?? today
        data.retentionTrend = weekly.filter { $0.key >= twelveWeeksAgo && $0.value.total >= 5 }
            .map { StatsData.Point(date: $0.key, value: Double($0.value.kept) / Double($0.value.total)) }
            .sorted { $0.date < $1.date }

        // Time studied per week from the daily counters.
        let stats = (try? context.fetch(FetchDescriptor<DailyStat>())) ?? []
        var minutes: [Date: Double] = [:]
        for stat in stats {
            guard let date = dateFromKey(stat.day), date >= twelveWeeksAgo,
                let week = calendar.dateInterval(of: .weekOfYear, for: date)?.start
            else { continue }
            minutes[week, default: 0] += Double(stat.secondsStudied) / 60
        }
        data.weeklyMinutes = minutes.map { StatsData.Point(date: $0.key, value: $0.value) }.sorted { $0.date < $1.date }
        data.xp = stats.reduce(0) { $0 + $1.xp }
        data.streak = streak(now: now)

        // Cards: forecast, states, categories.
        let cards = allCards().filter { !$0.isSuspended }
        var dueByDay: [Int: Int] = [:]
        for card in cards where card.state != .new {
            let offset = max(calendar.dateComponents([.day], from: today, to: day.start(of: card.due)).day ?? 0, 0)
            if offset < 14 { dueByDay[offset, default: 0] += 1 }
        }
        data.forecast = (0..<14).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: today).map {
                StatsData.Point(date: $0, value: Double(dueByDay[offset] ?? 0))
            }
        }
        let byTerm = Dictionary(cards.map { ($0.termId, $0) }, uniquingKeysWith: { first, _ in first })
        let examBest = examBestScores()
        data.examsPassed = Set(examBest.filter { $0.value >= ExamBuilder.passMark }.keys).count
        for category in content.categories {
            for term in content.terms(in: category.id) {
                switch TermStatus(byTerm[term.id]) {
                case .new: data.states.new += 1
                case .learning: data.states.learning += 1
                case .known: data.states.young += 1
                case .mastered: data.states.mature += 1
                }
            }
        }
        data.categories = categoryProgress(content: content, cards: byTerm, examBest: examBest)
        data.learned = data.categories.reduce(0) { $0 + $1.learned }
        data.articlesRead = (try? context.fetchCount(
            FetchDescriptor<ArticleProgress>(predicate: #Predicate { $0.completedAt != nil }))) ?? 0
        data.diagramsDone = (try? context.fetchCount(FetchDescriptor<DiagramProgress>())) ?? 0
        return data
    }

    /// Best score 0…1 per exam scope id.
    func examBestScores() -> [String: Double] {
        var best: [String: Double] = [:]
        for exam in (try? context.fetch(FetchDescriptor<ExamResult>())) ?? [] where exam.total > 0 {
            best[exam.scopeId] = max(best[exam.scopeId] ?? 0, Double(exam.score) / Double(exam.total))
        }
        return best
    }

    /// Learned / mature counts and best exam per category (categories with terms only).
    func categoryProgress(
        content: ContentStore, cards: [String: StudyCard]? = nil, examBest: [String: Double]? = nil
    ) -> [StatsData.CategoryProgress] {
        let byTerm =
            cards
            ?? Dictionary(
                allCards().filter { !$0.isSuspended }.map { ($0.termId, $0) }, uniquingKeysWith: { first, _ in first })
        let best = examBest ?? examBestScores()
        return content.categories.compactMap { category in
            let terms = content.terms(in: category.id)
            guard !terms.isEmpty else { return nil }
            var learned = 0
            var mature = 0
            for term in terms {
                switch TermStatus(byTerm[term.id]) {
                case .known: learned += 1
                case .mastered:
                    learned += 1
                    mature += 1
                case .new, .learning: break
                }
            }
            return StatsData.CategoryProgress(
                id: category.id, total: terms.count, learned: learned, mature: mature, examBest: best[category.id])
        }
    }

    /// Noon of a "yyyy-MM-dd" study-day key in the user's calendar.
    func dateFromKey(_ key: String) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return day.calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 12))
    }
}
