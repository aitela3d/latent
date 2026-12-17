import Foundation
import Testing

@testable import Latent

/// Owner acceptance fixes (A5): diagram keys, model catalog, weekday labels, interval labels.
@MainActor
struct FeedbackTests {
    private let content = ContentLoader.bundledContentURL().map { ContentLoader.load(from: $0) } ?? .empty

    @Test func diagramKeysUsePhysicalPositions() {
        // A and D by key position, so the Russian layout (Ф, В) behaves the same.
        #expect(DiagramKey.from(keyCode: 0) == .previous)
        #expect(DiagramKey.from(keyCode: 123) == .previous)
        #expect(DiagramKey.from(keyCode: 2) == .next)
        #expect(DiagramKey.from(keyCode: 124) == .next)
        #expect(DiagramKey.from(keyCode: 49) == .toggleFullscreen)
        #expect(DiagramKey.from(keyCode: 53) == .close)
        #expect(DiagramKey.from(keyCode: 1) == nil)  // S
    }

    @Test func diagramStepsStopAtBothEnds() throws {
        let diagram = try #require(content.diagrams.values.first { $0.type != .sequence && ($0.steps?.count ?? 0) > 1 })
        let last = DiagramSteps.count(diagram) - 1
        #expect(DiagramSteps.moved(diagram, from: -1, by: -1) == nil)
        #expect(DiagramSteps.moved(diagram, from: -1, by: 1) == 0)
        #expect(DiagramSteps.moved(diagram, from: last, by: 1) == nil)
        #expect(DiagramSteps.moved(diagram, from: last, by: -1) == last - 1)
    }

    @Test func articleDiagramsTrackTheVisibleOneAndFullscreen() throws {
        let article = try #require(content.articles["cgi-pbr"])
        let state = ArticleDiagrams()
        state.setOrder(ArticleDiagrams.ids(in: article.text(.ru).body))
        #expect(state.order == ["pbr-channels"])
        #expect(state.activeId == nil)
        #expect(!state.handle(.next, isRepeat: false, content: content, motion: false))  // nothing in view
        state.setVisible("pbr-channels", true)
        #expect(state.handle(.next, isRepeat: false, content: content, motion: false))
        let diagram = try #require(content.diagrams["pbr-channels"])
        #expect(state.index(of: diagram) == 0)
        #expect(state.handle(.toggleFullscreen, isRepeat: false, content: content, motion: false))
        #expect(state.fullscreenId == "pbr-channels")
        #expect(state.handle(.toggleFullscreen, isRepeat: true, content: content, motion: false))  // repeat: no flip
        #expect(state.fullscreenId == "pbr-channels")
        #expect(state.handle(.close, isRepeat: false, content: content, motion: false))
        #expect(state.fullscreenId == nil)
        #expect(state.index(of: diagram) == 0)  // the step survives the round trip
    }

    @Test func catalogKeepsChatModelsAndPricesPerMillion() throws {
        let json = """
            {"data":[
              {"id":"anthropic/claude-sonnet-5.5","name":"Anthropic: Claude Sonnet 5.5","context_length":1000000,
               "pricing":{"prompt":"0.000002","completion":"0.00001"},
               "architecture":{"output_modalities":["text"]}},
              {"id":"anthropic/claude-sonnet-5.5:batch","name":"Batch","pricing":{"prompt":"0.000001","completion":"0.000005"},
               "architecture":{"output_modalities":["text"]}},
              {"id":"some/image-model","name":"Image only","architecture":{"output_modalities":["image"]}},
              {"id":"meta/free-model:free","name":"A free model","pricing":{"prompt":"0","completion":"0"}}
            ]}
            """
        let models = try OpenRouterCatalog.parse(Data(json.utf8))
        #expect(models.map(\.id) == ["meta/free-model:free", "anthropic/claude-sonnet-5.5"])
        let sonnet = try #require(models.last)
        #expect(abs((sonnet.inputPerMillion ?? 0) - 2) < 1e-9)
        #expect(abs((sonnet.outputPerMillion ?? 0) - 10) < 1e-9)
        #expect(models.first?.isFree == true)
        #expect(sonnet.matches("claude 5.5") && !sonnet.matches("gemini"))
    }

    @Test func weekdaysHaveTwoLetters() {
        #expect((1...7).map { Strings.Stats.weekdayShort($0, .ru) } == ["Вс", "Пн", "Вт", "Ср", "Чт", "Пт", "Сб"])
        #expect((1...7).map { Strings.Stats.weekdayShort($0, .en) } == ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"])
    }

    /// With fuzz on, the interval shown on a grade button is exactly the one the card gets.
    @Test func gradeLabelMatchesTheScheduledInterval() throws {
        let scheduler = Scheduler(desiredRetention: 0.9, fuzz: true)
        let progress = ProgressStore(
            inMemoryWith: DataLocations(
                root: FileManager.default.temporaryDirectory.appending(path: "latent-tests-\(UUID().uuidString)")))
        let clock = TestClock()
        for id in ["api", "cfg", "eval", "gguf", "lora"] {
            progress.record(termId: id, grade: .good, mode: .classic, elapsedMs: 1000, scheduler: scheduler, now: clock.now)
            clock.tick(700)
            progress.record(termId: id, grade: .good, mode: .classic, elapsedMs: 1000, scheduler: scheduler, now: clock.now)
        }
        clock.tick(20 * 86_400)
        let session = StudySession(
            queue: [QueueBuilder.Item(termId: "lora", isNew: false)], content: content, progress: progress,
            scheduler: scheduler, lang: .ru, classicOnly: true, seed: 3, clock: { clock.now })
        #expect(session.step == .classic("lora"))
        let before = try #require(progress.card("lora")?.srs)
        let shown = try #require(scheduler.preview(before, now: session.previewTime)[.easy])
        session.flip()
        clock.tick(9)  // the answer comes a few seconds later
        session.rate(.easy)
        let after = try #require(progress.card("lora")?.srs)
        #expect(after.due == shown.due)
        #expect(after.scheduledDays == shown.scheduledDays)
    }
}
