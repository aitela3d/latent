import Foundation
import Testing

@testable import Latent

@MainActor
struct SearchTests {
    private let store = ContentLoader.bundledContentURL().map { ContentLoader.load(from: $0) } ?? .empty

    @Test func findsByNameExpansionAndTranslation() {
        let index = store.searchIndex
        #expect(index.search("lora").terms.first?.id == "lora")
        #expect(index.search("Low-Rank").terms.first?.id == "lora")
        #expect(index.search("classifier free").terms.first?.id == "cfg")
        #expect(index.search("GGUF").terms.first?.id == "gguf")
    }

    @Test func caseDiacriticsAndPrefix() {
        let index = store.searchIndex
        #expect(index.search("LoR").terms.contains { $0.id == "lora" })
        #expect(index.search("ГГУФ").isEmpty)  // no transliteration magic, just no crash
        #expect(SearchIndex.normalize("Ёлка Café") == "елка cafe")
    }

    @Test func oneTypoForLongWords() {
        #expect(SearchIndex.withinOneEdit("guidance", "guidnace"))
        #expect(SearchIndex.withinOneEdit("evaluation", "evaluaton"))
        #expect(!SearchIndex.withinOneEdit("lora", "lara!!"))
        #expect(store.searchIndex.search("Evaluaton").terms.contains { $0.id == "eval" })
    }

    @Test func findsArticlesAndDiagrams() {
        let results = store.searchIndex.search("квантование")
        #expect(results.articles.contains { $0.id == "weights-quantization" })
        #expect(!store.searchIndex.search("API").diagrams.isEmpty)
    }

    @Test func emptyQueryGivesNothing() {
        #expect(store.searchIndex.search("   ").isEmpty)
    }
}

struct MarkdownLiteTests {
    @Test func blocks() {
        let text = """
            ## Заголовок

            Абзац с **жирным** и [[lora]].

            - один
            - два

            1. первый
            2. второй

            ```
            code here
            ```

            :::tip
            Внутри выноски.
            :::

            | A | B |
            |---|---|
            | 1 | 2 |

            {{diagram:quant-size}}

            `x = y + 1`
            """
        let blocks = MarkdownLite.parse(text)
        #expect(blocks.count == 9)
        #expect(blocks[0] == .heading(level: 2, text: "Заголовок"))
        #expect(blocks[2] == .bullets(["один", "два"]))
        #expect(blocks[3] == .numbered(["первый", "второй"]))
        #expect(blocks[4] == .code("code here"))
        #expect(blocks[5] == .callout(kind: .tip, blocks: [.paragraph("Внутри выноски.")]))
        #expect(blocks[6] == .table(header: ["A", "B"], rows: [["1", "2"]]))
        #expect(blocks[7] == .diagram("quant-size"))
        #expect(blocks[8] == .formula("x = y + 1"))
    }

    @Test func termLinks() {
        let text = "См. [[lora]] и [[cfg|шкалу CFG]], а также [[broken"
        #expect(MarkdownLite.termLinks(in: text) == ["lora", "cfg"])
        let plain = MarkdownLite.plainText(text) { $0.uppercased() }
        #expect(plain == "См. LORA и шкалу CFG, а также [[broken")
        let attributed = MarkdownLite.inline("**a** [[lora]]") { _ in "LoRA" }
        #expect(String(attributed.characters) == "a LoRA")
        #expect(attributed.runs.contains { $0.link?.absoluteString == "latent-term://lora" })
    }
}
