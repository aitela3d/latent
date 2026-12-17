import Foundation
import Testing

@testable import Latent

@Suite struct OpenRouterTests {
    @Test func parsesStreamLines() throws {
        #expect(try OpenRouterClient.parse(line: "") == nil)
        #expect(try OpenRouterClient.parse(line: ": OPENROUTER PROCESSING") == nil)
        #expect(try OpenRouterClient.parse(line: "data: [DONE]") == .finished)
        let piece = try OpenRouterClient.parse(
            line: #"data: {"id":"x","choices":[{"index":0,"delta":{"content":"При","role":"assistant"},"finish_reason":null}]}"#)
        guard case .chunk(let chunk) = piece else {
            Issue.record("expected a chunk")
            return
        }
        #expect(chunk.choices?.first?.delta?.content == "При")
        let last = try OpenRouterClient.parse(
            line: #"data: {"choices":[{"index":0,"delta":{"content":""},"finish_reason":"stop"}],"usage":{"prompt_tokens":10,"completion_tokens":5,"total_tokens":15,"cost":0.000123}}"#)
        guard case .chunk(let final) = last else {
            Issue.record("expected the usage chunk")
            return
        }
        #expect(final.usage?.cost == 0.000123)
        let failed = try OpenRouterClient.parse(
            line: #"data: {"error":{"code":502,"message":"Provider disconnected"},"choices":[{"index":0,"delta":{"content":""},"finish_reason":"error"}]}"#)
        guard case .chunk(let error) = failed else {
            Issue.record("expected the error chunk")
            return
        }
        #expect(error.error?.message == "Provider disconnected")
        #expect(throws: OpenRouterClient.Failure.badResponse) { try OpenRouterClient.parse(line: "data: {oops") }
    }

    @Test func requestCarriesKeyOnlyInHeader() throws {
        let client = OpenRouterClient(key: "sk-or-test")
        let request = try client.request(
            model: "m/x", messages: [.init(role: "user", content: "hi")], maxTokens: 700, stream: true)
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer sk-or-test")
        let body = try #require(request.httpBody.flatMap { String(data: $0, encoding: .utf8) })
        #expect(body.contains("\"max_tokens\":700") && body.contains("\"stream\":true"))
        #expect(!body.contains("sk-or-test"))
    }

    @Test func fillTouchesOnlyEmptyFields() {
        var draft = CustomTermDraft()
        draft.names = "LoRA"
        draft.gistRU = "Моя суть."
        let reply = """
            Вот JSON:
            {"expansion":"Low-Rank Adaptation","translation":"","gist_ru":"Чужая суть.","deeper_ru":"Глубже.",
             "core_ru":"","example_ru":"Пример.","gist_en":"Gist.","deeper_en":"","core_en":"","example_en":"Example."}
            """
        let filled = AIPrompts.apply(fillJSON: reply, to: &draft)
        #expect(filled == 5)
        #expect(draft.gistRU == "Моя суть.")
        #expect(draft.expansion == "Low-Rank Adaptation")
        #expect(draft.deeperRU == "Глубже." && draft.gistEN == "Gist." && draft.exampleEN == "Example.")
        #expect(AIPrompts.apply(fillJSON: "no json here", to: &draft) == 0)
    }

    @Test func moneyAndMonthFormatting() {
        #expect(AIService.money(0) == "$0")
        #expect(AIService.money(0.000123) == "$0.00012")
        #expect(AIService.money(0.0456) == "$0.046")
        #expect(AIService.money(1.5) == "$1.50")
        #expect(AIService.monthKey(Date(timeIntervalSince1970: 1_781_000_000)).count == 7)
    }
}
