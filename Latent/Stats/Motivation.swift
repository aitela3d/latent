import Foundation

/// XP amounts (SPEC §5.12).
enum XPRules {
    static let newTerm = 5
    static let article = 20
    static let diagram = 5
    static let examPassed = 40
    static let examExcellent = 60
    static let dailyGoal = 10
    /// A day counts after this many answers, or when every due card is cleared.
    static let goalAnswers = 10

    static func answer(_ grade: Grade) -> Int {
        switch grade {
        case .again: 1
        case .hard: 2
        case .good, .easy: 3
        }
    }
}

/// Level n needs `150·(n−1)^1.4` cumulative XP, rounded to 10; level 1 starts at 0.
enum LevelCurve {
    static func threshold(_ level: Int) -> Int {
        guard level > 1 else { return 0 }
        let raw = 150 * pow(Double(level - 1), 1.4)
        return Int((raw / 10).rounded()) * 10
    }

    static func level(for xp: Int) -> Int {
        var level = 1
        while threshold(level + 1) <= xp { level += 1 }
        return level
    }

    /// XP gained inside the current level and the size of the level.
    static func progress(for xp: Int) -> (level: Int, inLevel: Int, span: Int) {
        let level = level(for: xp)
        let start = threshold(level)
        return (level, xp - start, threshold(level + 1) - start)
    }
}

struct Streak: Equatable, Sendable {
    var current = 0
    var best = 0
    /// False until today's goal is met; the streak is still alive if yesterday counted.
    var todayCounted = false
}

enum StreakCalculator {
    /// `goalDays` are `StudyDay` keys ("yyyy-MM-dd") of days whose goal was met.
    static func streak(goalDays: Set<String>, todayKey: String) -> Streak {
        let numbers = Set(goalDays.compactMap(dayNumber))
        guard let today = dayNumber(todayKey) else { return Streak() }
        var result = Streak(todayCounted: numbers.contains(today))
        var cursor = result.todayCounted ? today : today - 1
        while numbers.contains(cursor) {
            result.current += 1
            cursor -= 1
        }
        var run = 0
        var previous: Int?
        for number in numbers.sorted() {
            run = previous.map { number == $0 + 1 } == true ? run + 1 : 1
            result.best = max(result.best, run)
            previous = number
        }
        result.best = max(result.best, result.current)
        return result
    }

    /// Days since 1970 for a "yyyy-MM-dd" key, calendar-independent.
    static func dayNumber(_ key: String) -> Int? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        var components = DateComponents()
        components.year = parts[0]
        components.month = parts[1]
        components.day = parts[2]
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        guard let date = calendar.date(from: components) else { return nil }
        return Int((date.timeIntervalSince1970 / 86_400).rounded(.down))
    }
}

/// Something worth a toast.
enum MotivationEvent: Equatable, Sendable {
    case goalMet(streak: Int)
    case levelUp(Int)
    case achievement(String)
}
