import Foundation
import SwiftData

/// Exam history (SPEC §5.8). Exams never touch FSRS state.
extension ProgressStore {
    func examResults(scopeId: String? = nil) -> [ExamResult] {
        let all = (try? context.fetch(FetchDescriptor<ExamResult>(sortBy: [SortDescriptor(\.date, order: .reverse)]))) ?? []
        guard let scopeId else { return all }
        return all.filter { $0.scopeId == scopeId }
    }

    /// Best score 0…1 for a scope, any difficulty.
    func bestExamScore(scopeId: String) -> Double? {
        examResults(scopeId: scopeId).filter { $0.total > 0 }.map { Double($0.score) / Double($0.total) }.max()
    }

    /// Saves the result; a pass earns XP at most once per scope per study day (no farming by retakes).
    func saveExam(_ session: ExamSession, now: Date = .now) {
        guard !session.savedResult else { return }
        let earlierToday = examResults(scopeId: session.scope.id).contains {
            $0.date >= day.start(of: now) && $0.total > 0 && Double($0.score) / Double($0.total) >= ExamBuilder.passMark
        }
        context.insert(
            ExamResult(
                scopeId: session.scope.id, date: now, score: session.score, total: session.questions.count,
                wrongTermIds: session.wrongTermIds, difficulty: session.difficulty.rawValue))
        if session.passed, !earlierToday {
            award(session.excellent ? XPRules.examExcellent : XPRules.examPassed, now: now)
        }
        save()
        session.markSaved()
        afterActivity(now: now)
    }
}
