import Foundation
import SwiftData

/// XP, levels, the daily goal and streak, achievements (SPEC §5.12).
extension ProgressStore {
    func totalXP() -> Int {
        ((try? context.fetch(FetchDescriptor<DailyStat>())) ?? []).reduce(0) { $0 + $1.xp }
    }

    func streak(now: Date = .now) -> Streak {
        let days = (try? context.fetch(FetchDescriptor<DailyStat>(predicate: #Predicate { $0.goalMet }))) ?? []
        return StreakCalculator.streak(goalDays: Set(days.map(\.day)), todayKey: day.key(for: now))
    }

    /// Graded answers (not practice) given on the study day of `now`.
    func answersToday(now: Date = .now) -> Int {
        let start = day.start(of: now)
        let end = day.end(of: now)
        let descriptor = FetchDescriptor<ReviewEntry>(
            predicate: #Predicate { !$0.isPractice && $0.date >= start && $0.date < end })
        return (try? context.fetchCount(descriptor)) ?? 0
    }

    /// Cards the study queue would still show today, by the queue's own rule.
    func dueTodayCount(now: Date = .now) -> Int {
        let dayEnd = day.end(of: now)
        return allCards().filter { !$0.isSuspended && QueueBuilder.isDue($0.srs, now: now, dayEnd: dayEnd) }.count
    }

    func unlockedAchievements() -> [String: Date] {
        let items = (try? context.fetch(FetchDescriptor<AchievementUnlock>())) ?? []
        return Dictionary(items.map { ($0.achievementId, $0.unlockedAt) }, uniquingKeysWith: { first, _ in first })
    }

    /// Adds XP to the day of `now`; queues a level-up toast when a level is crossed. Caller saves.
    func award(_ xp: Int, now: Date) {
        guard xp > 0 else { return }
        let before = LevelCurve.level(for: totalXP())
        stat(for: now).xp += xp
        let after = LevelCurve.level(for: totalXP())
        if after > before { events.append(.levelUp(after)) }
    }

    /// After any counted activity: daily goal, then achievements.
    func afterActivity(now: Date, answerHour: Int? = nil, cleanSession: Bool = false) {
        evaluateGoal(now: now)
        checkAchievements(now: now, answerHour: answerHour, cleanSession: cleanSession)
    }

    /// Called when a study session reaches its summary.
    func sessionFinished(answered: Int, correct: Int, now: Date = .now) {
        afterActivity(now: now, cleanSession: answered >= 20 && correct == answered)
    }

    /// A day counts after `goalAnswers` answers, or once all due cards are cleared. Clearing needs at
    /// least one review answered today, so a day with nothing due still asks for `goalAnswers` answers.
    private func evaluateGoal(now: Date) {
        let stat = stat(for: now)
        guard !stat.goalMet else { return }
        let cleared = stat.reviews >= 1 && dueTodayCount(now: now) == 0
        guard cleared || answersToday(now: now) >= XPRules.goalAnswers else { return }
        stat.goalMet = true
        award(XPRules.dailyGoal, now: now)
        save()
        events.append(.goalMet(streak: streak(now: now).current))
    }

    private func checkAchievements(now: Date, answerHour: Int?, cleanSession: Bool) {
        let unlocked = Set(unlockedAchievements().keys)
        let locked = Achievement.all.filter { !unlocked.contains($0.id) }
        guard !locked.isEmpty else { return }
        let snapshot = achievementSnapshot(now: now, answerHour: answerHour, cleanSession: cleanSession)
        let met = locked.filter { $0.isMet(snapshot) }
        guard !met.isEmpty else { return }
        for achievement in met {
            context.insert(AchievementUnlock(achievementId: achievement.id, unlockedAt: now))
            events.append(.achievement(achievement.id))
        }
        save()
    }

    func achievementSnapshot(now: Date, answerHour: Int? = nil, cleanSession: Bool = false) -> AchievementSnapshot {
        let cards = allCards()
        let learnedIds = Set(cards.filter { $0.state == .review || $0.state == .relearning }.map(\.termId))
        let matureIds = Set(cards.filter { TermStatus($0) == .mastered }.map(\.termId))
        let doneDiagrams = Set(((try? context.fetch(FetchDescriptor<DiagramProgress>())) ?? []).map(\.diagramId))
        let exams = (try? context.fetch(FetchDescriptor<ExamResult>())) ?? []
        let passedScopes = Set(exams.filter { $0.total > 0 && Double($0.score) / Double($0.total) >= 0.8 }.map(\.scopeId))
        let answers = (try? context.fetchCount(FetchDescriptor<ReviewEntry>(predicate: #Predicate { !$0.isPractice }))) ?? 0
        let articles = (try? context.fetchCount(
            FetchDescriptor<ArticleProgress>(predicate: #Predicate { $0.completedAt != nil }))) ?? 0

        var snapshot = AchievementSnapshot()
        snapshot.answers = answers
        snapshot.streak = streak(now: now)
        snapshot.learned = learnedIds.count
        snapshot.mature = matureIds.count
        snapshot.articlesRead = articles
        snapshot.diagramsDone = doneDiagrams.count
        snapshot.diagramCategoryDone = content.categories.contains { category in
            let ids = content.diagrams(in: category.id).map(\.id)
            return ids.count >= 2 && ids.allSatisfy(doneDiagrams.contains)
        }
        snapshot.examsPassed = passedScopes.count
        snapshot.examExcellent = exams.contains { $0.total > 0 && Double($0.score) / Double($0.total) >= 0.95 }
        snapshot.level = LevelCurve.level(for: totalXP())
        snapshot.ownTerms = (try? context.fetchCount(FetchDescriptor<CustomTerm>())) ?? 0
        let comfyCore = content.terms(in: "comfyui").filter { $0.level <= 2 }.map(\.id)
        snapshot.comfyCoreMature = !comfyCore.isEmpty && comfyCore.allSatisfy(matureIds.contains)
        snapshot.categoryLearned = content.categories.contains { category in
            let ids = content.terms(in: category.id).map(\.id)
            return ids.count >= 10 && ids.allSatisfy(learnedIds.contains)
        }
        snapshot.cleanSession = cleanSession
        snapshot.answerHour = answerHour
        return snapshot
    }
}
