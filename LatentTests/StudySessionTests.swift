import Foundation
import SwiftData
import Testing

@testable import Latent

@MainActor
final class TestClock {
    var now = Date(timeIntervalSince1970: 1_800_000_000)
    func tick(_ seconds: TimeInterval) { now = now.addingTimeInterval(seconds) }
}

@MainActor
struct StudySessionTests {
    private let content = ContentLoader.bundledContentURL().map { ContentLoader.load(from: $0) } ?? .empty
    private let scheduler = Scheduler(desiredRetention: 0.9, fuzz: false)

    private func store() -> ProgressStore {
        ProgressStore(
            inMemoryWith: DataLocations(
                root: FileManager.default.temporaryDirectory.appending(path: "latent-tests-\(UUID().uuidString)")))
    }

    @Test func quizPrefersConfusedWithAndHasFourUniqueOptions() throws {
        let term = try #require(content.terms["q8-0"])
        var rng = SeededRandom(seed: 7)
        let question = try #require(
            QuizBuilder.question(for: term, kind: .termToGist, content: content, lang: .ru, rng: &rng))
        #expect(question.options.count == 4)
        #expect(Set(question.options).count == 4)
        #expect(question.optionTermIds[question.correctIndex] == "q8-0")
        #expect(question.optionTermIds.contains("gguf"))  // confusedWith comes first
        #expect(!question.options[question.correctIndex].contains("[["))
    }

    @Test func expansionQuestionsUseExpansions() throws {
        var rng = SeededRandom(seed: 3)
        let term = try #require(content.terms["lora"])
        if let question = QuizBuilder.question(for: term, kind: .expansion, content: content, lang: .en, rng: &rng) {
            #expect(question.options[question.correctIndex] == term.expansion)
            #expect(question.prompt == term.primaryName)
        }
        let noExpansion = try #require(content.terms.values.first { $0.expansion == nil })
        #expect(QuizBuilder.question(for: noExpansion, kind: .expansion, content: content, lang: .ru, rng: &rng) == nil)
    }

    @Test func maskHidesNamesAsWholeWords() {
        #expect(AnswerMask.hide(["LoRA"], in: "LoRA — файл. QLoRA другой, LoRA-файл.") == "••• — файл. QLoRA другой, •••-файл.")
        #expect(AnswerMask.hide(["Epoch", "Эпоха"], in: "За эпохи и эпохой; Epoch.") == "За ••• и •••; •••.")
        #expect(AnswerMask.hide(["Go"], in: "Go: let's go") == "•••: let's go")
        #expect(AnswerMask.hide(["Loss function", "Loss"], in: "loss  function and loss") == "••• and •••")
    }

    /// «Суть → термин» must not contain the answer, in either language.
    @Test(arguments: [Lang.ru, .en])
    func gistQuestionsNeverNameTheAnswer(lang: Lang) {
        for term in content.terms.values where !term.retired {
            let gist = AnswerMask.gist(of: term, content: content, lang: lang)
            let words = Set(SearchIndex.words(gist))
            for name in term.names where name.count >= 2 && SearchIndex.words(name) == [name] {
                #expect(!words.contains(name), "\(term.id): \(name)")
            }
            #expect(SearchIndex.words(gist).count >= 4, "\(term.id): too little left")
        }
    }

    @Test func quizGrades() {
        #expect(QuizBuilder.grade(correct: true, seconds: 4) == .good)
        #expect(QuizBuilder.grade(correct: true, seconds: 20) == .hard)
        #expect(QuizBuilder.grade(correct: false, seconds: 2) == .again)
    }

    @Test func modeMix() throws {
        let term = try #require(content.terms["api"])
        var rng = SeededRandom(seed: 42)
        #expect(ModePicker.mode(for: .new, term: term, classicOnly: false, rng: &rng) == .classic)
        #expect(ModePicker.mode(for: .review, term: term, classicOnly: true, rng: &rng) == .classic)
        var counts: [StudyMode: Int] = [:]
        for _ in 0..<2000 { counts[ModePicker.mode(for: .review, term: term, classicOnly: false, rng: &rng), default: 0] += 1 }
        #expect((1080...1320).contains(counts[.classic] ?? 0))
        #expect((480...720).contains(counts[.quiz] ?? 0))
        #expect((120...280).contains(counts[.expansion] ?? 0))
    }

    @Test func newTermIsIntroducedThenAskedUntilItGraduates() throws {
        let progress = store()
        let clock = TestClock()
        let session = StudySession(
            queue: [QueueBuilder.Item(termId: "lora", isNew: true)], content: content, progress: progress,
            scheduler: scheduler, lang: .ru, classicOnly: true, seed: 1, clock: { clock.now })
        #expect(session.step == .intro("lora"))
        session.continueIntro()
        #expect(progress.card("lora") == nil)  // the intro itself is not a review
        #expect(session.step == .classic("lora"))
        session.rate(.good)  // ignored until flipped
        #expect(progress.card("lora") == nil)
        session.flip()
        clock.tick(5)
        session.rate(.good)
        #expect(progress.card("lora")?.state == .learning)
        #expect(session.step == .classic("lora"))
        session.flip()
        session.rate(.good)
        #expect(progress.card("lora")?.state == .review)
        #expect(session.isFinished)
        #expect(session.stats.answered == 2)
        #expect(session.stats.newIntroduced == 1)
        #expect(session.stats.accuracy == 1)
    }

    @Test func reviewsMixModesAndEndWithMatch() throws {
        let progress = store()
        let clock = TestClock()
        let ids = ["api", "cfg", "eval", "gguf", "lora"]
        for id in ids {
            progress.record(termId: id, grade: .easy, mode: .classic, elapsedMs: 1000, scheduler: scheduler, now: clock.now)
        }
        clock.tick(30 * 86_400)
        let session = StudySession(
            queue: ids.map { QueueBuilder.Item(termId: $0, isNew: false) }, content: content, progress: progress,
            scheduler: scheduler, lang: .ru, classicOnly: false, seed: 11, clock: { clock.now })
        var guardSteps = 0
        while guardSteps < 50 {
            guardSteps += 1
            switch session.step {
            case .classic:
                session.flip()
                session.rate(.good)
            case .quiz(let question):
                session.choose(question.correctIndex)
                session.next()
            case .intro:
                session.continueIntro()
            case .match, .summary:
                guardSteps = 100
            }
        }
        guard case .match(let pairs) = session.step else {
            Issue.record("expected the Match warm-up, got \(session.step)")
            return
        }
        #expect(Set(pairs.map(\.termId)) == Set(ids))
        let before = try progress.context.fetchCount(FetchDescriptor<ReviewEntry>())
        session.finishMatch(mistakes: ["cfg"])
        #expect(session.isFinished)
        let practice = try progress.context.fetch(FetchDescriptor<ReviewEntry>()).filter(\.isPractice)
        #expect(practice.count == 5)
        #expect(try progress.context.fetchCount(FetchDescriptor<ReviewEntry>()) == before + 5)
        #expect(session.stats.reviewed == 5)
        #expect(session.stats.correct == 5)
    }

    @Test func endingEarlyKeepsAnswers() {
        let progress = store()
        let session = StudySession(
            queue: [QueueBuilder.Item(termId: "api", isNew: true), QueueBuilder.Item(termId: "cfg", isNew: true)],
            content: content, progress: progress, scheduler: scheduler, lang: .ru, classicOnly: true, seed: 2)
        session.continueIntro()
        #expect(session.step == .intro("cfg"))  // the next new term comes before the re-ask
        session.continueIntro()
        #expect(session.step == .classic("api"))
        session.flip()
        session.rate(.again)
        session.end()
        #expect(session.isFinished)
        #expect(progress.card("api")?.lapses == 0)
        #expect(progress.card("api")?.state == .learning)
        #expect(session.stats.hardest == ["api"])
    }
}
