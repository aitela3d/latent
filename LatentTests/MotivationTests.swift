import Foundation
import Testing

@testable import Latent

@Suite struct MotivationTests {
    @Test func levelCurveFollowsTheSpec() {
        #expect(LevelCurve.threshold(1) == 0)
        #expect(LevelCurve.threshold(2) == 150)
        #expect(LevelCurve.threshold(3) == 400)  // 150·2^1.4 = 395.9
        #expect(LevelCurve.threshold(11) == 3770)  // 150·10^1.4 = 3767.8
        #expect(LevelCurve.level(for: 0) == 1)
        #expect(LevelCurve.level(for: 149) == 1)
        #expect(LevelCurve.level(for: 150) == 2)
        let progress = LevelCurve.progress(for: 275)
        #expect(progress.level == 2 && progress.inLevel == 125 && progress.span == 250)
    }

    @Test func streakCountsBackFromTodayOrYesterday() {
        let days: Set = ["2026-12-10", "2026-12-12", "2026-12-13"]
        let notYet = StreakCalculator.streak(goalDays: days, todayKey: "2026-12-14")
        #expect(notYet == Streak(current: 2, best: 2, todayCounted: false))
        let counted = StreakCalculator.streak(goalDays: days.union(["2026-12-14"]), todayKey: "2026-12-14")
        #expect(counted == Streak(current: 3, best: 3, todayCounted: true))
        let broken = StreakCalculator.streak(goalDays: days, todayKey: "2026-12-16")
        #expect(broken.current == 0 && broken.best == 2)
        // Month and year boundaries are consecutive days.
        let boundary = StreakCalculator.streak(goalDays: ["2026-12-31", "2027-01-01"], todayKey: "2027-01-01")
        #expect(boundary.current == 2)
    }

    @MainActor
    @Test func answersEarnXPAndTenAnswersMeetTheGoal() throws {
        let store = ProgressStore(
            inMemoryWith: DataLocations(root: FileManager.default.temporaryDirectory.appending(path: "motivation-test")))
        let scheduler = Scheduler(desiredRetention: 0.9, fuzz: false)
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        // First answer on a new term: 3 for Good + 5 for the new term.
        _ = store.record(termId: "t0", grade: .good, mode: .classic, elapsedMs: 1000, scheduler: scheduler, now: now)
        #expect(store.totalXP() == 8)
        #expect(store.events.contains(.achievement("first-step")))
        #expect(!store.stat(for: now).goalMet)
        for index in 1..<10 {
            _ = store.record(
                termId: "t\(index)", grade: .again, mode: .classic, elapsedMs: 1000, scheduler: scheduler,
                now: now.addingTimeInterval(Double(index)))
        }
        #expect(store.stat(for: now).goalMet)
        // 8 + nine Again answers on new terms (1 + 5 each) + 10 for the goal.
        #expect(store.totalXP() == 8 + 9 * 6 + XPRules.dailyGoal)
        #expect(store.events.contains(.goalMet(streak: 1)))
        #expect(store.streak(now: now).todayCounted)
    }

    /// One answer in the morning must not close the day while other cards are due later today.
    @MainActor
    @Test func clearingCountsCardsDueLaterToday() throws {
        let store = ProgressStore(
            inMemoryWith: DataLocations(root: FileManager.default.temporaryDirectory.appending(path: "goal-test")))
        let scheduler = Scheduler(desiredRetention: 0.9, fuzz: false)
        let start = store.day.start(of: Date(timeIntervalSince1970: 1_800_000_000))
        for (index, id) in ["early", "late"].enumerated() {
            let card = store.cardOrNew(id, now: start)
            card.srs = SRSCard(
                due: start.addingTimeInterval(Double(index) * 10 * 3600), stability: 5, difficulty: 5, reps: 2,
                state: .review)
        }
        store.save()
        let morning = start.addingTimeInterval(3600)
        #expect(store.dueTodayCount(now: morning) == 2)
        _ = store.record(termId: "early", grade: .good, mode: .classic, elapsedMs: 1000, scheduler: scheduler, now: morning)
        #expect(!store.stat(for: morning).goalMet)
        _ = store.record(
            termId: "late", grade: .good, mode: .classic, elapsedMs: 1000, scheduler: scheduler,
            now: morning.addingTimeInterval(60))
        #expect(store.stat(for: morning).goalMet)
    }

    @MainActor
    @Test func newDayIsNoticedOnce() {
        let store = ProgressStore(
            inMemoryWith: DataLocations(root: FileManager.default.temporaryDirectory.appending(path: "day-test")))
        let start = store.day.start(of: Date(timeIntervalSince1970: 1_800_000_000))
        #expect(!store.refreshDay(now: start))
        #expect(!store.refreshDay(now: start.addingTimeInterval(20 * 3600)))
        let revision = store.revision
        #expect(store.refreshDay(now: start.addingTimeInterval(25 * 3600)))
        #expect(store.revision == revision + 1)
        #expect(!store.refreshDay(now: start.addingTimeInterval(26 * 3600)))
    }

    @MainActor
    @Test func statsCountTodayAndForecast() throws {
        let store = ProgressStore(
            inMemoryWith: DataLocations(root: FileManager.default.temporaryDirectory.appending(path: "stats-test")))
        let scheduler = Scheduler(desiredRetention: 0.9, fuzz: false)
        let now = Date.now
        _ = store.record(termId: "a", grade: .good, mode: .classic, elapsedMs: 1000, scheduler: scheduler, now: now)
        _ = store.record(termId: "b", grade: .easy, mode: .classic, elapsedMs: 1000, scheduler: scheduler, now: now)
        let data = store.statsData(content: .empty, now: now)
        #expect(data.activity[store.day.key(for: now)] == 2)
        #expect(data.last30.last?.new == 2)
        #expect(data.last30.count == 30)
        #expect(data.forecast.count == 14)
        // "a" is due again today (10-minute step), "b" in 8 days.
        #expect(data.forecast.reduce(0) { $0 + $1.value } == 2)
        #expect(data.buttons[.good] == 1 && data.buttons[.easy] == 1)
    }
}

@Suite struct SoundTests {
    @Test(arguments: SoundPreset.allCases)
    func cuesRenderSoftAndShort(preset: SoundPreset) {
        for cue in SoundCue.allCases {
            let samples = preset.samples(cue)
            let seconds = Double(samples.count) / SoundCue.sampleRate
            #expect(seconds > 0.05 && seconds <= 1.2, "\(preset) \(cue) lasts \(seconds) s")
            // Quiet: normalised to a modest peak, never near clipping.
            #expect(samples.allSatisfy { abs($0) <= 0.56 })
            // Soft edges: starts and ends near silence.
            #expect(abs(samples.first ?? 1) < 0.01 && abs(samples.last ?? 1) < 0.01)
        }
    }

    @Test func presetsDiffer() {
        let flips = SoundPreset.allCases.map { $0.samples(.flip) }
        #expect(flips[0] != flips[1] && flips[1] != flips[2] && flips[0] != flips[2])
        // Deterministic: the same cue renders the same way every time.
        #expect(SoundPreset.drops.samples(.correct) == SoundPreset.drops.samples(.correct))
    }
}
