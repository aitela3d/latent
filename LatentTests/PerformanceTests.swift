import Foundation
import Testing

@testable import Latent

/// Phase B will bring ~1 000+ terms; the store, search and stats must stay instant at that size.
/// Bounds are for the Debug test build. Release (what install.sh builds), measured 2026-12-14 on the
/// owner's M2 Pro with 1 500 extra terms: store 0.10 s, slowest search 2 ms.
@Suite struct PerformanceTests {
    private func bigStore() throws -> (ContentStore, Duration) {
        let url = try #require(ContentLoader.bundledContentURL())
        let base = ContentLoader.load(from: url)
        let template = try #require(base.terms["gguf"])
        var terms = base.terms
        for index in 0..<1500 {
            let id = "synthetic-\(index)"
            terms[id] = Term(
                id: id, categoryId: template.categoryId, subcategoryId: template.subcategoryId, order: index,
                level: index % 3 + 1, names: ["Term\(index)", "Variant \(index) longer name"], mono: false,
                expansion: "Some Expansion \(index)", translation: "Перевод \(index)", code: nil, confusedWith: [],
                related: [], diagramIds: [], volatility: .evergreen, asOf: nil, sources: [], retired: false,
                ru: template.ru, en: template.en)
        }
        let clock = ContinuousClock()
        var store = ContentStore.empty
        let elapsed = clock.measure {
            store = ContentStore(
                meta: base.meta, categories: base.categories, terms: terms, articles: base.articles,
                diagrams: base.diagrams, issues: [])
        }
        return (store, elapsed)
    }

    @Test func storeAndSearchStayFast() throws {
        let (store, build) = try bigStore()
        #expect(build < .milliseconds(1500), "store build took \(build)")
        let clock = ContinuousClock()
        var worst = Duration.zero
        for query in ["term1", "gguf", "перевод 99", "variant", "квант", "x"] {
            let elapsed = clock.measure { _ = store.searchIndex.search(query) }
            worst = max(worst, elapsed)
        }
        #expect(worst < .milliseconds(250), "slowest search took \(worst)")
    }

    @MainActor
    @Test func statsStayFastWithAYearOfAnswers() throws {
        let (store, _) = try bigStore()
        let progress = ProgressStore(
            inMemoryWith: DataLocations(root: FileManager.default.temporaryDirectory.appending(path: "perf-test")))
        // A year of history inserted directly (recording 6 000 answers one by one is slow in Debug).
        let start = Date.now.addingTimeInterval(-360 * 86_400)
        for index in 0..<1500 {
            let card = StudyCard(termId: "synthetic-\(index)", now: start)
            card.stateRaw = 2
            card.stability = Double(index % 60)
            card.introducedAt = start
            progress.context.insert(card)
        }
        for index in 0..<6000 {
            progress.context.insert(
                ReviewEntry(
                    termId: "synthetic-\(index % 1500)", date: start.addingTimeInterval(Double(index) * 5_000),
                    rating: index % 7 == 0 ? 1 : 3, mode: "classic", elapsedMs: 4000, scheduledDays: 3,
                    stateBefore: 2, isPractice: false))
        }
        progress.save()
        let clock = ContinuousClock()
        let elapsed = clock.measure { _ = progress.statsData(content: store) }
        #expect(elapsed < .milliseconds(2000), "stats took \(elapsed)")
    }
}
