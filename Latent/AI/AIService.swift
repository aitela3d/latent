import Foundation
import Observation

/// Optional AI explanations via OpenRouter (SPEC §5.13): settings, the key (Keychain only), spend.
/// The app works fully without it; every failure is shown as text, never a crash.
@MainActor @Observable
final class AIService {
    /// Answers are capped (SPEC §5.13); filling a whole term needs more room. The cap also covers the
    /// hidden reasoning of thinking models, so it is well above the length of the answer itself.
    static let answerTokens = 2000
    static let fillTokens = 6000
    static let checkTokens = 64
    static let suggestedModel = "google/gemini-3.8-flash"

    var enabled: Bool {
        didSet { defaults.set(enabled, forKey: Key.enabled) }
    }
    var model: String {
        didSet { defaults.set(model, forKey: Key.model) }
    }
    private(set) var hasKey: Bool
    /// OpenRouter's model list for the picker (public, no key); loaded on first open.
    private(set) var catalog: [OpenRouterModel] = []
    private(set) var catalogState: CatalogState = .idle

    enum CatalogState: Equatable {
        case idle, loading, loaded
        case failed(String)
    }
    /// Spend per month "yyyy-MM" in USD, from `usage.cost` of every call.
    private(set) var spend: [String: Double]

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let keychain: KeychainStore

    init(defaults: UserDefaults = .standard, keychainService: String = "app.latent.Latent.openrouter") {
        self.defaults = defaults
        keychain = KeychainStore(service: keychainService, account: "api-key")
        enabled = defaults.bool(forKey: Key.enabled)
        model = defaults.string(forKey: Key.model) ?? ""
        spend = (defaults.dictionary(forKey: Key.spend) as? [String: Double]) ?? [:]
        hasKey = keychain.read() != nil
    }

    var modelId: String { model.trimmingCharacters(in: .whitespacesAndNewlines) }
    /// Ready to make calls: switched on, key saved, model set.
    var isReady: Bool { enabled && hasKey && !modelId.isEmpty }

    var spentThisMonth: Double { spend[Self.monthKey(.now)] ?? 0 }

    func saveKey(_ key: String) -> Bool {
        let value = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty, keychain.save(value) else { return false }
        hasKey = true
        return true
    }

    func loadCatalog(force: Bool = false, lang: Lang = .ru) async {
        if catalogState == .loading || (catalogState == .loaded && !force) { return }
        catalogState = .loading
        do {
            catalog = try await OpenRouterCatalog.fetch()
            catalogState = .loaded
        } catch {
            catalogState = .failed(Self.message(for: Self.networkFailure(error), lang: lang))
        }
    }

    func catalogModel(_ id: String) -> OpenRouterModel? { catalog.first { $0.id == id } }

    private static func networkFailure(_ error: Error) -> Error {
        error is OpenRouterClient.Failure ? error : OpenRouterClient.Failure.network(error.localizedDescription)
    }

    func deleteKey() {
        keychain.delete()
        hasKey = false
    }

    func record(cost: Double?, now: Date = .now) {
        guard let cost, cost > 0 else { return }
        spend[Self.monthKey(now), default: 0] += cost
        defaults.set(spend, forKey: Key.spend)
    }

    /// A client with the stored key, or nil when there is none.
    func client() -> OpenRouterClient? {
        keychain.read().map { OpenRouterClient(key: $0) }
    }

    /// One tiny call: proves the key and the model id work, and shows what it cost.
    func check() async throws -> Double? {
        guard let client = client() else { throw OpenRouterClient.Failure.http(401, nil) }
        let result = try await client.complete(
            model: modelId, messages: [.init(role: "user", content: "Reply with one word: ok")], maxTokens: Self.checkTokens)
        record(cost: result.cost)
        return result.cost
    }

    nonisolated static func monthKey(_ date: Date) -> String {
        let parts = Calendar.current.dateComponents([.year, .month], from: date)
        return String(format: "%04d-%02d", parts.year ?? 0, parts.month ?? 0)
    }

    enum Key {
        static let enabled = "aiEnabled"
        static let model = "aiModel"
        static let spend = "aiSpendByMonth"
    }
}

extension AIService {
    /// Readable text for any failure; never contains the key.
    static func message(for error: Error, lang: Lang) -> String {
        switch error as? OpenRouterClient.Failure {
        case .http(401, _): return Strings.AI.errorKey(lang)
        case .http(402, _): return Strings.AI.errorCredits(lang)
        case .http(429, _): return Strings.AI.errorRate(lang)
        case .http(let code, let message): return Strings.AI.errorHTTP(lang, "\(code)", message ?? "—")
        case .api(let message): return Strings.AI.errorAPI(lang, message)
        case .network(let message): return Strings.AI.errorNetwork(lang, message)
        case .badResponse: return Strings.AI.errorFormat(lang)
        case .empty: return Strings.AI.errorEmpty(lang)
        case .none: return Strings.AI.errorAPI(lang, error.localizedDescription)
        }
    }

    /// "$0.0004"-style text; tiny amounts keep two significant digits.
    nonisolated static func money(_ value: Double) -> String {
        guard value > 0 else { return "$0" }
        let digits = max(2, min(6, Int((-log10(value)).rounded(.up)) + 1))
        return "$" + String(format: "%.\(digits)f", value)
    }
}
