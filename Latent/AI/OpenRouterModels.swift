import Foundation

/// One model from OpenRouter's public catalog (`GET /api/v1/models`, no key needed).
struct OpenRouterModel: Sendable, Identifiable, Equatable {
    let id: String
    let name: String
    let contextLength: Int?
    /// USD per 1 M tokens; nil when the catalog doesn't say.
    let inputPerMillion: Double?
    let outputPerMillion: Double?

    var isFree: Bool { inputPerMillion == 0 && outputPerMillion == 0 }

    func matches(_ query: String) -> Bool {
        let words = query.lowercased().split(whereSeparator: \.isWhitespace)
        let haystack = (id + " " + name).lowercased()
        return words.allSatisfy { haystack.contains($0) }
    }
}

/// Loads and parses the model list. Only models that answer with text are kept; the `:batch`
/// variants are dropped (they are for the batch API, not for chat calls).
enum OpenRouterCatalog {
    static let endpoint = URL(string: "https://openrouter.ai/api/v1/models")

    static func fetch(session: URLSession = .shared) async throws -> [OpenRouterModel] {
        guard let url = endpoint else { throw OpenRouterClient.Failure.badResponse }
        let (data, response) = try await session.data(for: URLRequest(url: url, timeoutInterval: 30))
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw OpenRouterClient.Failure.http(http.statusCode, nil)
        }
        return try parse(data)
    }

    static func parse(_ data: Data) throws -> [OpenRouterModel] {
        let list = try JSONDecoder().decode(List.self, from: data)
        return list.data
            .filter { !$0.id.hasSuffix(":batch") && ($0.architecture?.outputModalities ?? ["text"]).contains("text") }
            .map {
                OpenRouterModel(
                    id: $0.id, name: $0.name ?? $0.id, contextLength: $0.contextLength,
                    inputPerMillion: perMillion($0.pricing?.prompt), outputPerMillion: perMillion($0.pricing?.completion))
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    private static func perMillion(_ perToken: String?) -> Double? {
        guard let perToken, let value = Double(perToken), value >= 0 else { return nil }
        return value * 1_000_000
    }

    private struct List: Decodable {
        let data: [Entry]
    }

    private struct Entry: Decodable {
        let id: String
        let name: String?
        let contextLength: Int?
        let pricing: Pricing?
        let architecture: Architecture?

        enum CodingKeys: String, CodingKey {
            case id, name, pricing, architecture
            case contextLength = "context_length"
        }
    }

    private struct Pricing: Decodable {
        let prompt: String?
        let completion: String?
    }

    private struct Architecture: Decodable {
        let outputModalities: [String]?

        enum CodingKeys: String, CodingKey {
            case outputModalities = "output_modalities"
        }
    }
}
