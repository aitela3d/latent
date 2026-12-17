import Foundation
import Observation

/// One running exam: questions are answered in order, results are revealed only at the end.
@MainActor @Observable
final class ExamSession {
    let scope: ExamScope
    let difficulty: ExamDifficulty
    let questions: [ExamQuestion]
    /// Total seconds when the timer is on (off by default, SPEC §5.8).
    let timeLimit: TimeInterval?
    let startedAt: Date

    private(set) var answers: [Int?]
    private(set) var index = 0
    private(set) var finishedAt: Date?
    private(set) var savedResult = false

    static let secondsPerQuestion: TimeInterval = 40

    init(scope: ExamScope, difficulty: ExamDifficulty, questions: [ExamQuestion], timed: Bool, now: Date = .now) {
        self.scope = scope
        self.difficulty = difficulty
        self.questions = questions
        timeLimit = timed ? Double(questions.count) * Self.secondsPerQuestion : nil
        startedAt = now
        answers = Array(repeating: nil, count: questions.count)
    }

    var current: ExamQuestion? { questions.indices.contains(index) && finishedAt == nil ? questions[index] : nil }
    var isFinished: Bool { finishedAt != nil }
    var score: Int { ExamBuilder.score(questions, answers: answers) }
    var fraction: Double { questions.isEmpty ? 0 : Double(score) / Double(questions.count) }
    var passed: Bool { fraction >= ExamBuilder.passMark }
    var excellent: Bool { fraction >= ExamBuilder.excellentMark }
    var wrongTermIds: [String] {
        zip(questions, answers).filter { $0.0.correctIndex != $0.1 }.map(\.0.termId)
    }

    func answer(_ option: Int, now: Date = .now) {
        guard let question = current, (0..<question.optionCount).contains(option) else { return }
        answers[index] = option
        if index + 1 < questions.count {
            index += 1
        } else {
            finishedAt = now
        }
    }

    /// Time ran out or the owner stopped: unanswered questions count as wrong.
    func finish(now: Date = .now) {
        guard finishedAt == nil else { return }
        finishedAt = now
    }

    func markSaved() { savedResult = true }
}

/// Keeps the exam alive while the owner moves between sections.
@MainActor @Observable
final class ExamCoordinator {
    var session: ExamSession?

    func start(_ scope: ExamScope, difficulty: ExamDifficulty, timed: Bool, content: ContentStore, lang: Lang) {
        let questions = ExamBuilder.build(
            scope, difficulty: difficulty, content: content, lang: lang, seed: UInt64.random(in: 1...UInt64.max))
        session = ExamSession(scope: scope, difficulty: difficulty, questions: questions, timed: timed)
    }

    func close() { session = nil }
}
