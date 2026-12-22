import Foundation
import Testing

@testable import Latent

/// Imitation of the few GitHub calls the exchange makes, the same rules as `web/tests/hub.ts`. No network.
final class SyncHub: @unchecked Sendable {
    static let key = "test-key-0000000000000000"

    private let lock = NSLock()
    private var _files: [String: Data] = [:]
    private var _log: [String] = []
    private var _isPrivate = true
    private var _offline = false
    private var _next: [(status: Int, method: String)] = []
    private var _beforePut: (@Sendable () -> Void)?

    private func locked<T>(_ body: () -> T) -> T {
        lock.lock()
        defer { lock.unlock() }
        return body()
    }

    var files: [String: Data] { get { locked { _files } } set { locked { _files = newValue } } }
    var log: [String] { get { locked { _log } } set { locked { _log = newValue } } }
    var isPrivate: Bool { get { locked { _isPrivate } } set { locked { _isPrivate = newValue } } }
    var offline: Bool { get { locked { _offline } } set { locked { _offline = newValue } } }
    var beforePut: (@Sendable () -> Void)? { get { locked { _beforePut } } set { locked { _beforePut = newValue } } }
    /// The next request of this method gets this status.
    func fail(_ status: Int, on method: String) { locked { _next.append((status, method)) } }

    var client: GitHubClient { GitHubClient { [self] request in try answer(request) } }

    static func sha(_ data: Data) -> String {
        "s" + String(data.reduce(UInt64(7)) { ($0 &* 31) &+ UInt64($1) }, radix: 16) + "-\(data.count)"
    }

    func text(_ path: String) -> String { files[path].map { String(decoding: $0, as: UTF8.self) } ?? "" }

    private func answer(_ request: URLRequest) throws -> (Data, HTTPURLResponse) {
        let url = try #require(request.url)
        let method = request.httpMethod ?? "GET"
        let path = url.path()
        #expect(!url.absoluteString.contains(Self.key))
        locked { _log.append("\(method) \(path)") }
        func reply(_ status: Int, _ body: Any? = nil, etag: String? = nil) throws -> (Data, HTTPURLResponse) {
            let data = try (body as? Data) ?? body.map { try JSONSerialization.data(withJSONObject: $0) } ?? Data()
            let response = HTTPURLResponse(
                url: url, statusCode: status, httpVersion: nil, headerFields: etag.map { ["ETag": $0] })
            return (data, try #require(response))
        }
        if offline { throw URLError(.notConnectedToInternet) }
        let planned = locked { () -> Int? in
            guard let index = _next.firstIndex(where: { $0.method == method }) else { return nil }
            return _next.remove(at: index).status
        }
        if let planned { return try reply(planned) }
        guard request.value(forHTTPHeaderField: "Authorization") == "Bearer \(Self.key)" else { return try reply(401) }
        if path == "/user" { return try reply(200, ["login": "me"]) }
        if path == "/repos/me/latent-data" {
            return try reply(200, ["full_name": "me/latent-data", "private": isPrivate, "default_branch": "main"])
        }
        if path == "/repos/me/latent-data/git/trees/main" {
            if files.isEmpty { return try reply(409) }
            let tree = files.sorted { $0.key < $1.key }.map { ["path": $0.key, "type": "blob", "sha": Self.sha($0.value)] }
            let etag = "\"" + tree.compactMap { $0["sha"] }.joined() + "\""
            if request.value(forHTTPHeaderField: "If-None-Match") == etag { return try reply(304) }
            return try reply(200, ["tree": tree], etag: etag)
        }
        if let sha = path.split(separator: "/").last, path.contains("/git/blobs/") {
            return try reply(200, files.values.first { Self.sha($0) == sha })
        }
        if method == "PUT", let range = path.range(of: "/contents/") {
            beforePut?()
            let body = try #require(JSONSerialization.jsonObject(with: request.httpBody ?? Data()) as? [String: Any])
            let file = String(path[range.upperBound...])
            let current = files[file]
            if current != nil, body["sha"] == nil { return try reply(422) }
            if let current, body["sha"] as? String != Self.sha(current) { return try reply(409) }
            let data = try #require(Data(base64Encoded: body["content"] as? String ?? ""))
            files[file] = data
            return try reply(current == nil ? 201 : 200, ["content": ["sha": Self.sha(data)]])
        }
        Issue.record("unexpected request \(method) \(path)")
        return try reply(500)
    }
}

/// One Mac with its own store, settings and key box.
@MainActor
final class SyncMac {
    let progress: ProgressStore
    let app: AppState
    let sync: SyncService
    let keys = KeyBox()

    final class KeyBox: @unchecked Sendable {
        private let lock = NSLock()
        private var value: String?
        var store: SyncService.KeyStore {
            SyncService.KeyStore(
                read: { self.lock.withLock { self.value } }, save: { key in self.lock.withLock { self.value = key }; return true },
                delete: { self.lock.withLock { self.value = nil } })
        }
    }

    /// Shared by the service and the test.
    final class Clock: @unchecked Sendable { var date = Date(timeIntervalSince1970: 1_800_000_000.123) }

    init(_ hub: SyncHub, at start: Date = Date(timeIntervalSince1970: 1_800_000_000.123), folder: URL? = nil, client: GitHubClient? = nil) {

        let root = folder ?? FileManager.default.temporaryDirectory.appending(path: "latent-sync-\(UUID().uuidString)", directoryHint: .isDirectory)
        progress = ProgressStore(inMemoryWith: DataLocations(root: root))
        app = AppState(defaults: UserDefaults(suiteName: "latent-sync-\(UUID().uuidString)") ?? .standard)
        let box = Clock()
        box.date = start
        time = box
        sync = SyncService(progress: progress, app: app, client: client ?? hub.client, keys: keys.store, now: { SyncTime.ms(box.date) }, pause: { _ in })
    }
    let time: Clock

    func connect() async { #expect(await sync.connect(SyncHub.key) == nil) }

    @discardableResult
    func answer(_ term: String, _ grade: Grade = .good, after seconds: Double = 30) -> SRSCard {
        time.date.addTimeInterval(seconds)
        return progress.record(
            termId: term, grade: grade, mode: .classic, elapsedMs: 4000,
            scheduler: Scheduler(desiredRetention: app.desiredRetention), now: time.date)
    }
    func srs(_ term: String) -> SyncCard? { progress.card(term).map { SyncCard($0.srs) } }
}
