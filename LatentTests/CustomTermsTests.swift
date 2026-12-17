import Foundation
import Testing

@testable import Latent

@Suite struct CustomTermsTests {
    @Test func idsAreStableSlugs() {
        #expect(CustomTerms.makeId(for: ["Flux Kontext", "Kontext"], existing: []) == "my-flux-kontext")
        #expect(CustomTerms.makeId(for: ["Q4_K_M"], existing: []) == "my-q4-k-m")
        #expect(CustomTerms.makeId(for: ["LoRA"], existing: ["my-lora"]) == "my-lora-2")
        let cyrillic = CustomTerms.makeId(for: ["Пайплайн"], existing: [])
        #expect(cyrillic.hasPrefix("my-") && cyrillic.count == 11)
    }

    @Test func draftNeedsNameAndGist() {
        var draft = CustomTermDraft()
        draft.names = " , "
        draft.gistRU = "Суть"
        #expect(!draft.isValid)
        draft.names = "LoRA,  Low-Rank Adaptation ,"
        #expect(draft.nameList == ["LoRA", "Low-Rank Adaptation"])
        #expect(draft.isValid)
    }

    @MainActor
    @Test func savedTermsMergeIntoContent() throws {
        let url = try #require(ContentLoader.bundledContentURL())
        let base = ContentLoader.load(from: url)
        let store = ProgressStore(
            inMemoryWith: DataLocations(root: FileManager.default.temporaryDirectory.appending(path: "custom-test")))
        var draft = CustomTermDraft()
        draft.names = "Kontext"
        draft.gistRU = "Модель для правки картинок текстом."
        draft.categoryId = "comfyui"
        let inComfy = store.saveCustomTerm(draft, termId: nil)
        draft.names = "Мой сленг"
        draft.categoryId = CustomTerms.categoryId
        let inMine = store.saveCustomTerm(draft, termId: nil)

        let merged = CustomTerms.merge(base, custom: store.customTerms())
        #expect(merged.terms[inComfy]?.categoryId == "comfyui")
        #expect(merged.terms(in: "comfyui").contains { $0.id == inComfy })
        #expect(merged.category(CustomTerms.categoryId) != nil)
        #expect(merged.terms(in: CustomTerms.categoryId).map(\.id) == [inMine])
        #expect(merged.terms.count == base.terms.count + 2)
        // Without custom terms the "my" category stays hidden.
        #expect(CustomTerms.merge(base, custom: []).category(CustomTerms.categoryId) == nil)

        // Editing keeps the id; deleting removes the record and its card.
        draft.gistRU = "Другая суть."
        #expect(store.saveCustomTerm(draft, termId: inMine) == inMine)
        #expect(store.customTermRecord(inMine)?.gistRU == "Другая суть.")
        store.setFavorite(inMine, true)
        store.deleteCustomTerm(inMine)
        #expect(store.customTermRecord(inMine) == nil)
        #expect(store.card(inMine) == nil)
    }
}
