import AppKit
import Foundation
import Testing

@testable import Latent

struct ContentLoaderTests {
    private func bundled() throws -> ContentStore {
        let url = try #require(ContentLoader.bundledContentURL(), "Content folder is missing from the app bundle")
        return ContentLoader.load(from: url)
    }

    @Test func bundledContentLoadsWithoutIssues() throws {
        let store = try bundled()
        #expect(store.issues.isEmpty, "\(store.issues)")
        #expect(store.categories.count == 12)
        #expect(store.categories.map(\.order) == store.categories.map(\.order).sorted())
        #expect(!store.meta.contentVersion.isEmpty)
    }

    @Test func sampleTermsHaveBothLanguages() throws {
        let store = try bundled()
        for id in ["api", "eval", "q8-0", "lora", "gguf", "cfg"] {
            let term = try #require(store.terms[id], "missing term \(id)")
            #expect(term.en != nil, "\(id) has no EN text")
            #expect(!term.text(.en).gist.isEmpty)
            #expect(store.category(term.categoryId) != nil)
            for ref in term.related + term.confusedWith {
                #expect(store.terms[ref] != nil, "\(id) → \(ref)")
            }
            for ref in term.diagramIds {
                #expect(store.diagrams[ref] != nil, "\(id) → diagram \(ref)")
            }
            #expect(Set(term.confusedWith) == Set(term.ru.confusedNotes.keys))
        }
        #expect(try #require(store.terms["q8-0"]).mono)
    }

    @Test func articlesAndDiagramsLoad() throws {
        let store = try bundled()
        let article = try #require(store.articles["weights-quantization"])
        #expect(article.en != nil)
        #expect(article.text(.ru).body.contains("{{diagram:quant-size}}"))
        #expect(!article.text(.ru).body.hasPrefix("---"))
        #expect(try #require(store.diagrams["api-request-response"]).type == .flow)
        #expect(try #require(store.diagrams["quant-size"]).items?.count == 4)
    }

    @Test func categorySymbolsExist() throws {
        let store = try bundled()
        for category in store.categories {
            #expect(
                NSImage(systemSymbolName: category.sfSymbol, accessibilityDescription: nil) != nil,
                "SF Symbol \(category.sfSymbol) of \(category.id) does not exist")
        }
    }

    /// Broken files become issues; valid files next to them still load.
    @Test func brokenContentNeverCrashes() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "latent-broken-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let terms = root.appending(path: "terms/dev")
        try FileManager.default.createDirectory(at: terms, withIntermediateDirectories: true)
        try Data("{ not json".utf8).write(to: root.appending(path: "categories.json"))
        let good = """
            [{"id": "ok", "category": "dev", "subcategory": "web-api", "order": 1, "level": 1, "names": ["OK"],
              "gist": "g", "deeper": "d", "example": "e"},
             {"id": "bad", "names": "not an array"}]
            """
        try Data(good.utf8).write(to: terms.appending(path: "web-api.ru.json"))
        let store = ContentLoader.load(from: root)
        #expect(store.terms["ok"] != nil)
        #expect(store.terms["ok"]?.isFallback(.en) == true)
        #expect(store.terms["bad"] == nil)
        #expect(store.categories.isEmpty)
        #expect(store.issues.count >= 3)  // categories.json, meta.json, the bad term
    }
}

struct ContentModelTests {
    @Test func frontMatter() throws {
        let parsed = try FrontMatter.parse("---\nid: x\nminutes: 6\ndiagrams: [a, b]\nempty: []\n---\n\n# Body\n")
        #expect(parsed.fields["id"] == "x")
        #expect(parsed.fields["minutes"] == "6")
        #expect(parsed.lists["diagrams"] == ["a", "b"])
        #expect(parsed.lists["empty"] == [])
        #expect(parsed.body == "# Body")
        let quoted = try FrontMatter.parse("---\ntitle: \"A: b \\\"c\\\"\"\nplain: a \"b\"\n---\n")
        #expect(quoted.fields["title"] == "A: b \"c\"")
        #expect(quoted.fields["plain"] == "a \"b\"")
        #expect(throws: FrontMatter.ParseError.missingFrontMatter) { try FrontMatter.parse("# no front matter") }
        #expect(throws: FrontMatter.ParseError.unterminated) { try FrontMatter.parse("---\nid: x\n") }
    }

    @Test func contentVersionComparison() {
        #expect(ContentVersion.isNewer("1.10", than: "1.9"))
        #expect(ContentVersion.isNewer("1.0.1", than: "1.0"))
        #expect(!ContentVersion.isNewer("1.0", than: "1.0.0"))
        #expect(!ContentVersion.isNewer("0.9", than: "1.0"))
    }

    @Test func bilingualFallback() {
        let text = Bilingual(ru: "Привет", en: nil)
        #expect(text(.en) == "Привет")
        #expect(text.isFallback(.en))
        #expect(!text.isFallback(.ru))
    }
}
