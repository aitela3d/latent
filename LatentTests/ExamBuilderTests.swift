import Foundation
import Testing

@testable import Latent

@Suite struct ExamBuilderTests {
    private func content() throws -> ContentStore {
        let url = try #require(ContentLoader.bundledContentURL())
        return ContentLoader.load(from: url)
    }

    @Test func scopeIdsRoundTrip() {
        #expect(ExamScope(categoryId: "comfyui").id == "comfyui")
        #expect(ExamScope(categoryId: "comfyui", subcategoryId: "sampling").id == "comfyui/sampling")
        #expect(ExamScope(id: "comfyui/sampling") == ExamScope(categoryId: "comfyui", subcategoryId: "sampling"))
        #expect(ExamScope(id: "") == nil)
        #expect(ExamScope(categoryId: "x").questionTarget == 20)
        #expect(ExamScope(categoryId: "x", subcategoryId: "y").questionTarget == 10)
    }

    @Test func oneQuestionPerTermWithValidAnswers() throws {
        let content = try content()
        let scope = ExamScope(categoryId: "weights")
        let questions = ExamBuilder.build(scope, difficulty: .hard, content: content, lang: .ru, seed: 42)
        let eligible = ExamBuilder.eligibleTerms(scope, difficulty: .hard, content: content)
        #expect(questions.count == min(eligible.count, scope.questionTarget))
        #expect(Set(questions.map(\.termId)).count == questions.count)
        for question in questions {
            #expect((0..<question.optionCount).contains(question.correctIndex))
            #expect(eligible.contains { $0.id == question.termId })
        }
        // Same seed, same exam.
        #expect(ExamBuilder.build(scope, difficulty: .hard, content: content, lang: .ru, seed: 42) == questions)
    }

    @Test func trueFalseUsesOwnGistOnlyWhenTrue() throws {
        let content = try content()
        let term = try #require(content.terms["gguf"])
        for seed in 1...20 {
            var rng = SeededRandom(seed: UInt64(seed))
            guard case .trueFalse(_, _, _, _, let isTrue, let shown) = ExamBuilder.trueFalse(
                for: term, content: content, lang: .ru, rng: &rng)
            else {
                Issue.record("expected a true/false question")
                return
            }
            #expect(isTrue == (shown == term.id))
        }
    }

    @MainActor
    @Test func scoringAndUnansweredQuestions() throws {
        let content = try content()
        let scope = ExamScope(categoryId: "weights")
        let questions = ExamBuilder.build(scope, difficulty: .hard, content: content, lang: .ru, seed: 7)
        try #require(questions.count >= 2)
        let session = ExamSession(scope: scope, difficulty: .hard, questions: questions, timed: false)
        session.answer(questions[0].correctIndex)
        session.finish()
        #expect(session.isFinished)
        #expect(session.score == 1)
        #expect(session.wrongTermIds.count == questions.count - 1)
        // Exams never touch FSRS: saving leaves no study cards behind.
        let store = ProgressStore(
            inMemoryWith: DataLocations(root: FileManager.default.temporaryDirectory.appending(path: "exam-test")))
        store.saveExam(session)
        #expect(store.allCards().isEmpty)
        #expect(store.examResults(scopeId: "weights").count == 1)
    }
}

@Suite struct WhatsNewTests {
    @Test func showsOnlyNewerEntries() {
        let entry: (String) -> ChangelogEntry = {
            ChangelogEntry(version: $0, date: "2026-12-14", added: ["gguf"], updated: [], notes: nil)
        }
        let meta = ContentMeta(contentVersion: "1.2", asOf: "2026-12", changelog: [entry("1.0"), entry("1.1"), entry("1.2")])
        #expect(WhatsNew.entries(meta: meta, lastSeen: "").isEmpty)
        #expect(WhatsNew.entries(meta: meta, lastSeen: "1.2").isEmpty)
        #expect(WhatsNew.entries(meta: meta, lastSeen: "1.0").map(\.version) == ["1.2", "1.1"])
        #expect(WhatsNew.entries(meta: meta, lastSeen: "0.9").count == 3)
    }
}
