import Foundation

/// Chat completions on OpenRouter (docs checked 2026-12: `POST /api/v1/chat/completions`, SSE `data:` lines
/// ending with `data: [DONE]`, `: OPENROUTER PROCESSING` keep-alive comments, `usage.cost` in the final
/// chunk without extra parameters, mid-stream errors as a chunk with top-level `error`).
/// The key goes only into the Authorization header; it never appears in errors or logs.
struct OpenRouterClient: Sendable {
    struct Message: Encodable, Sendable, Equatable {
        let role: String
        let content: String
    }

    enum Event: Sendable, Equatable {
        case text(String)
        /// `usage.cost`, in OpenRouter credits (1 credit = 1 USD).
        case done(cost: Double?)
    }

    enum Failure: Error, Sendable, Equatable {
        case http(Int, String?)
        case api(String)
        case network(String)
        case badResponse
        /// The model answered with no text (usually: all tokens went into hidden reasoning).
        case empty
    }

    let key: String
    var session: URLSession = .shared

    private static let endpoint = URL(string: "https://openrouter.ai/api/v1/chat/completions")

    private struct Body: Encodable {
        let model: String
        let messages: [Message]
        let max_tokens: Int
        let stream: Bool
    }

    func request(model: String, messages: [Message], maxTokens: Int, stream: Bool) throws -> URLRequest {
        guard let url = Self.endpoint else { throw Failure.badResponse }
        var request = URLRequest(url: url, timeoutInterval: 90)
        request.httpMethod = "POST"
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(
            Body(model: model, messages: messages, max_tokens: maxTokens, stream: stream))
        return request
    }

    /// One answer, not streamed (used for the model check and «Заполнить через ИИ»).
    func complete(model: String, messages: [Message], maxTokens: Int) async throws -> (text: String, cost: Double?) {
        let request = try request(model: model, messages: messages, maxTokens: maxTokens, stream: false)
        let (data, response) = try await load(request)
        try Self.check(response, body: data)
        let chunk = try Self.decode(data)
        if let message = chunk.error?.message { throw Failure.api(message) }
        let text = chunk.choices?.first?.message?.content ?? ""
        return (text, chunk.usage?.cost)
    }

    /// Text pieces as they arrive, then `.done` with the cost.
    func stream(model: String, messages: [Message], maxTokens: Int) -> AsyncThrowingStream<Event, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    let request = try request(model: model, messages: messages, maxTokens: maxTokens, stream: true)
                    let (bytes, response) = try await session.bytes(for: request)
                    if let http = response as? HTTPURLResponse, http.statusCode != 200 {
                        var body = Data()
                        for try await byte in bytes.prefix(16_384) { body.append(byte) }
                        try Self.check(response, body: body)
                    }
                    var cost: Double?
                    lines: for try await line in bytes.lines {
                        switch try Self.parse(line: line) {
                        case .none: continue
                        case .finished: break lines
                        case .chunk(let chunk):
                            if let message = chunk.error?.message { throw Failure.api(message) }
                            if let text = chunk.choices?.first?.delta?.content, !text.isEmpty {
                                continuation.yield(.text(text))
                            }
                            if let value = chunk.usage?.cost { cost = value }
                        }
                    }
                    continuation.yield(.done(cost: cost))
                    continuation.finish()
                } catch let error as URLError {
                    continuation.finish(throwing: error.code == .cancelled ? CancellationError() : Failure.network(error.localizedDescription))
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    // MARK: Parsing (static, tested)

    enum Line: Equatable { case chunk(Chunk), finished }

    struct Chunk: Decodable, Equatable {
        struct Content: Decodable, Equatable { let content: String? }
        struct Choice: Decodable, Equatable {
            let delta: Content?
            let message: Content?
        }
        struct Usage: Decodable, Equatable { let cost: Double? }
        struct APIError: Decodable, Equatable { let message: String? }
        let choices: [Choice]?
        let usage: Usage?
        let error: APIError?
    }

    /// Nil for blank lines and keep-alive comments.
    static func parse(line: String) throws -> Line? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard trimmed.hasPrefix("data:") else { return nil }
        let payload = trimmed.dropFirst(5).trimmingCharacters(in: .whitespaces)
        if payload == "[DONE]" { return .finished }
        return .chunk(try decode(Data(payload.utf8)))
    }

    static func decode(_ data: Data) throws -> Chunk {
        do {
            return try JSONDecoder().decode(Chunk.self, from: data)
        } catch {
            throw Failure.badResponse
        }
    }

    static func check(_ response: URLResponse, body: Data) throws {
        guard let http = response as? HTTPURLResponse else { throw Failure.badResponse }
        guard http.statusCode == 200 else {
            let message = (try? decode(body))?.error?.message
            throw Failure.http(http.statusCode, message)
        }
    }

    private func load(_ request: URLRequest) async throws -> (Data, URLResponse) {
        do {
            return try await session.data(for: request)
        } catch let error as URLError {
            throw error.code == .cancelled ? CancellationError() : Failure.network(error.localizedDescription)
        }
    }
}
