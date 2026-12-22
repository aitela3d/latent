import Foundation
import SwiftData
import Testing

@testable import Latent

/// The real Mac code against the web app in a real browser engine: scripts/e2e_sync.sh starts both and a local
/// server that behaves like GitHub.
@MainActor
struct SyncEndToEndTests {
    nonisolated static let hub = ProcessInfo.processInfo.environment["LATENT_HUB"].flatMap(URL.init)

    private struct File: Decodable { let records: [SyncRecord] }

    @Test(.enabled(if: hub != nil), .timeLimit(.minutes(2)))
    func theMacAndThePhoneAgree() async throws {
        let hub = try #require(Self.hub)
        let client = GitHubClient { request in
            var local = request
            local.url = request.url.flatMap { URL(string: $0.absoluteString.replacingOccurrences(of: "https://api.github.com", with: hub.absoluteString)) }
            let (data, response) = try await URLSession.shared.data(for: local)
            return (data, try #require(response as? HTTPURLResponse))
        }
        let past = Date.now.addingTimeInterval(-40 * 86_400)
        let mac = SyncMac(SyncHub(), at: past, client: client)
        for term in ["lora", "cfg", "vae", "gguf"] { mac.answer(term, .easy) }
        mac.time.date = .now
        mac.progress.setFavorite("lora", true)
        mac.progress.setNote("cfg", "заметка с Mac")
        mac.app.newPerDay = 1
        await mac.connect()
        #expect(await mac.sync.sync())

        let device = mac.sync.mirror.state.device
        var files: [String: String] = [:]
        for _ in 0..<90 where files.keys.allSatisfy({ $0.contains(device) }) {
            try await Task.sleep(for: .milliseconds(700))
            files = try JSONDecoder().decode([String: String].self, from: try await URLSession.shared.data(from: hub.appending(path: "files")).0)
        }
        let path = try #require(files.keys.first { !$0.contains(device) })
        let phone = try JSONDecoder().decode(File.self, from: Data(try #require(files[path]).utf8)).records
        mac.time.date = .now
        #expect(await mac.sync.sync(force: true))
        #expect(mac.sync.error == nil)
        var checked = 0
        for term in ["lora", "cfg", "vae", "gguf"] {
            let last = try #require(phone.filter { $0.kind == .review && $0.payload.term == term }.max { $0.updatedAt < $1.updatedAt })
            #expect(mac.srs(term) == last.payload.card)
            #expect(mac.progress.card(term)?.reps ?? 0 >= 2)
            checked += 1
        }
        #expect(checked == 4)
        #expect(mac.progress.stat(for: .now).reviews == 4)
        #expect(mac.progress.stat(for: .now).newIntroduced == 1)
        #expect(mac.progress.answersToday() >= 5)
    }
}
