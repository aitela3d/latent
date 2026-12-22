import Foundation
import Observation

/// Sync with the phone through the owner's private GitHub repository (SPEC §4.1). Off until a key is pasted:
/// then nothing here runs, and nothing goes to the network. Each device writes only its own files and reads
/// everybody's, so two devices can't overwrite each other.
@MainActor @Observable
final class SyncService {
    enum Phase: Equatable { case off, idle, busy }

    /// Where the key lives. The tests use a box in memory instead of the Keychain.
    struct KeyStore: Sendable {
        var read: @Sendable () -> String?
        var save: @Sendable (String) -> Bool
        var delete: @Sendable () -> Void

        static func keychain(_ service: String) -> KeyStore {
            let store = KeychainStore(service: service, account: GitHubClient.repoName)
            return KeyStore(read: { store.read() }, save: { store.save($0) }, delete: { store.delete() })
        }
    }

    private(set) var phase: Phase = .off
    private(set) var error: SyncError?
    private(set) var lastSync: Date?
    /// Stays until the owner does something; shown in the sidebar too.
    var needsOwner: Bool { phase != .off && error.map { !$0.passes } == true }

    @ObservationIgnored private let progress: ProgressStore
    @ObservationIgnored private let app: AppState
    @ObservationIgnored let mirror: SyncMirror
    @ObservationIgnored private let client: GitHubClient
    @ObservationIgnored private let keys: KeyStore
    @ObservationIgnored private let now: () -> Int
    @ObservationIgnored private let pause: @Sendable (Int) async -> Void
    @ObservationIgnored private var key: String?
    @ObservationIgnored private var running: Task<Bool, Never>?
    /// Another key, a reset or «off» makes everything still running belong to the past.
    @ObservationIgnored private var epoch = 0
    @ObservationIgnored private var failures = 0
    @ObservationIgnored private(set) var retryAt = 0
    @ObservationIgnored private var privacyCheckedAt = 0
    @ObservationIgnored private var lastPull = 0
    @ObservationIgnored private var captureTask: Task<Void, Never>?
    @ObservationIgnored private var quietTask: Task<Void, Never>?
    @ObservationIgnored private var retryTask: Task<Void, Never>?
    @ObservationIgnored private var openTask: Task<Void, Never>?

    static let folderName = "Sync"
    static let keychainService = "app.latent.Latent.github"
    private static let hour = 3_600_000

    init(
        progress: ProgressStore, app: AppState, client: GitHubClient = .live,
        keys: KeyStore = .keychain(SyncService.keychainService), now: @escaping () -> Int = { SyncTime.ms(.now) },
        pause: @escaping @Sendable (Int) async -> Void = { try? await Task.sleep(for: .milliseconds($0)) }
    ) {
        self.progress = progress
        self.app = app
        self.client = client
        self.keys = keys
        self.now = now
        self.pause = pause
        mirror = SyncMirror(folder: progress.locations.root.appending(path: Self.folderName, directoryHint: .isDirectory))
    }

    var isOn: Bool { phase != .off }
    private var ready: Bool { key != nil && mirror.state.repo != nil }

    // MARK: On and off

    /// Called once the content is loaded. Reads the Keychain only when sync was on.
    func start() async {
        mirror.load()
        guard mirror.state.repo != nil else { return }
        lastSync = mirror.state.lastSync.map(SyncTime.date)
        phase = .idle
        let mine = epoch
        let keys = keys
        let saved = await Task.detached { keys.read() }.value
        guard mine == epoch else { return }
        key = saved
        guard saved != nil else {
            error = .token
            return
        }
        keepOpen()
        await sync()
    }

    /// Checks the key, finds the private repository and makes a backup before anything is mixed in.
    func connect(_ raw: String) async -> SyncError? {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (20...300).contains(text.count), text.unicodeScalars.allSatisfy({ (0x21...0x7E).contains($0.value) })
        else { return .token }
        if case .openFailed = progress.problem { return .storage }
        do {
            let repo = try await client.findRepo(key: text)
            guard progress.safetyBackup("sync", settings: app.settingsSnapshot) != nil, keys.save(text) else { return .storage }
            restart()
            key = text
            mirror.startExchange(repo: repo.full_name, branch: repo.default_branch)
            try mirror.save()
            privacyCheckedAt = now()
            lastSync = mirror.state.lastSync.map(SyncTime.date)
            phase = .idle
            error = nil
            keepOpen()
            return nil
        } catch let failure as GitHubClient.Failure {
            return failure.code
        } catch {
            return .storage
        }
    }

    /// The key and the copy of the records leave this Mac; the progress stays.
    func disconnect() {
        restart()
        key = nil
        keys.delete()
        mirror.erase()
        openTask?.cancel()
        phase = .off
        error = nil
        lastSync = nil
    }

    /// Progress was replaced by a backup: the devices meet anew and the records are merged again.
    func progressReplaced() {
        guard mirror.state.repo != nil else { return }
        restart()
        mirror.startOver()
        try? mirror.save()
        phase = .idle
        Task { await sync(force: true) }
    }

    private func restart() {
        epoch += 1
        running = nil
        failures = 0
        retryAt = 0
        for task in [captureTask, quietTask, retryTask] { task?.cancel() }
    }

    // MARK: When

    /// Something changed on this Mac. It is written down at once, so the time is right, and sent a minute later.
    func noteLocalChange() {
        guard isOn, mirror.state.started else { return }
        captureTask?.cancel()
        captureTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled, let self, self.isOn, self.captureNow() else { return }
            self.sendSoon()
        }
    }

    private func sendSoon() {
        guard !mirror.state.dirty.isEmpty else { return }
        quietTask?.cancel()
        quietTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(60))
            guard !Task.isCancelled else { return }
            await self?.sync()
        }
    }

    func becameActive() {
        guard ready, now() - lastPull > 20_000 else { return }
        Task { await sync() }
    }

    func resignedActive() {
        guard ready else { return }
        captureTask?.cancel()
        guard captureNow(), !mirror.state.dirty.isEmpty else { return }
        Task { await sync(pushOnly: true) }
    }

    /// Before quitting: the phone should see what was just done here. Waits a few seconds at most.
    func finish() async {
        guard ready else { return }
        _ = await running?.value
        guard captureNow(), !mirror.state.dirty.isEmpty else { return }
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await self.sync(pushOnly: true) }
            group.addTask { try? await Task.sleep(for: .seconds(5)) }
            await group.next()
            group.cancelAll()
        }
    }
    var hasSomethingToSend: Bool { ready && !needsOwner }

    /// An app that simply stays open must also see what was done on the phone.
    private func keepOpen() {
        openTask?.cancel()
        openTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(300))
                guard !Task.isCancelled, let self else { return }
                if !self.needsOwner { await self.sync() }
            }
        }
    }

    // MARK: One exchange

    /// Reads, merges, sends. `pushOnly` skips the reading: used while the app goes to the background.
    @discardableResult
    func sync(pushOnly: Bool = false, force: Bool = false) async -> Bool {
        if let running { return await running.value }
        guard ready, force || now() >= retryAt, !(pushOnly && (needsOwner || !mirror.state.started)) else { return false }
        let mine = epoch
        let task = Task { await self.exchange(pushOnly: pushOnly, epoch: mine) }
        running = task
        let done = await task.value
        if mine == epoch { running = nil }
        return done
    }

    /// Sync was turned off or started over meanwhile: this run must not write anything more.
    private struct Stale: Error {}
    private func check(_ mine: Int) throws { if mine != epoch { throw Stale() } }

    private func exchange(pushOnly: Bool, epoch mine: Int) async -> Bool {
        phase = .busy
        do {
            // What was done here before the reading gets its real time.
            if !captureNow() { throw GitHubClient.Failure(code: .storage) }
            if !pushOnly { try await pull(mine) }
            var attempt = 0
            while true {
                do {
                    try await push(mine)
                    break
                } catch let failure as GitHubClient.Failure where failure.code == .conflict && attempt < 3 {
                    // Another device wrote at the same moment: read again and repeat. Its files are not ours.
                    await pause(300 << attempt)
                    attempt += 1
                    try check(mine)
                    try await pull(mine, fresh: true)
                }
            }
            mirror.state.lastSync = now()
            try mirror.save()
            lastSync = SyncTime.date(now())
            failures = 0
            retryAt = 0
            error = nil
            phase = .idle
            return true
        } catch {
            guard mine == epoch else { return false }
            failed(error as? GitHubClient.Failure ?? GitHubClient.Failure(code: .storage))
            return false
        }
    }

    private func failed(_ failure: GitHubClient.Failure) {
        error = failure.code
        phase = .idle
        if failure.retryAt > 0 {
            retryAt = failure.retryAt
        } else if failure.code == .offline {
            retryAt = now() + 15_000
        } else {
            // 2, 4, 8… minutes, at most half an hour.
            retryAt = now() + min(1_800_000, 120_000 << min(failures, 4))
            failures += 1
        }
        guard failure.code.passes else { return }
        retryTask?.cancel()
        let wait = max(retryAt - now(), 1000) + 500
        retryTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(wait))
            guard !Task.isCancelled else { return }
            await self?.sync()
        }
    }

    // MARK: Reading

    private func pull(_ mine: Int, fresh: Bool = false) async throws {
        guard let key, let repo = mirror.state.repo else { throw Stale() }
        lastPull = now()
        if now() - privacyCheckedAt > Self.hour {
            let reply = try await client.call("GET", "/repos/\(repo)", key: key)
            try check(mine)
            guard try reply.decode(GitHubClient.Repo.self).private else { throw GitHubClient.Failure(code: .isPublic) }
            privacyCheckedAt = now()
        }
        let branch = mirror.state.branch.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "main"
        var headers: [String: String] = [:]
        if let etag = mirror.state.etag, !fresh { headers["If-None-Match"] = etag }
        let reply = try await client.call(
            "GET", "/repos/\(repo)/git/trees/\(branch)?recursive=1", key: key, headers: headers, allow: [304, 404, 409])
        try check(mine)
        if reply.status == 304 { return }
        guard reply.ok else {
            // A repository without a single file answers 404 or 409. Make sure it is really still there.
            _ = try await client.call("GET", "/repos/\(repo)", key: key)
            try check(mine)
            forgetGone(present: [])
            try takeIn([], shas: [:])
            return
        }
        let tree = try reply.decode(GitHubClient.Tree.self)
        if tree.truncated != true { forgetGone(present: Set(tree.tree.map(\.path))) }
        var incoming: [SyncRecord] = []
        var read: [String: String] = [:]
        var newerSeen = false
        for item in tree.tree where item.type == "blob" && mirror.state.shas[item.path] != item.sha {
            guard let device = Self.device(of: item.path) else { continue }
            let blob = try await client.call(
                "GET", "/repos/\(repo)/git/blobs/\(item.sha)", key: key, headers: ["Accept": "application/vnd.github.raw+json"])
            try check(mine)
            do {
                let data = blob.data
                // A broken file must not stop the others.
                guard let records = try await Task.detached(operation: { try SyncFile.decode(data, device: device) }).value
                else { continue }
                incoming += records
                read[item.path] = item.sha
            } catch { newerSeen = true }
            try check(mine)
        }
        try takeIn(incoming, shas: read)
        if newerSeen { throw GitHubClient.Failure(code: .newer) }
        mirror.state.etag = reply.etag
    }

    /// `devices/<device>/<YYYY-MM>.json` → the device.
    static func device(of path: String) -> String? {
        let parts = path.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
        guard parts.count == 3, parts[0] == "devices", (1...64).contains(parts[1].count),
            parts[1].unicodeScalars.allSatisfy({ $0.isASCII && ($0.properties.isAlphabetic || (48...57).contains($0.value) || $0 == "-" || $0 == "_") }),
            parts[2].wholeMatch(of: /\d{4}-\d{2}\.json/) != nil
        else { return nil }
        return parts[1]
    }

    /// Files that are no longer in the repository (it was cleared or made anew). This Mac's own ones are sent again.
    private func forgetGone(present: Set<String>) {
        for path in mirror.state.shas.keys where !present.contains(path) {
            mirror.state.shas[path] = nil
            if Self.device(of: path) == mirror.state.device {
                mirror.state.dirty.insert(String(path.suffix(12).prefix(7)))
            }
        }
    }

    // MARK: Merging, in one step without interruptions

    /// Writes down what was done on this Mac. False when the progress can't be trusted right now.
    /// Before the first meeting with the repository there is nothing to compare with: `takeIn` does that one.
    private func captureNow() -> Bool {
        if case .openFailed = progress.problem { return false }
        guard mirror.state.started, lostNothing() else { return true }
        var capture = SyncCapture(progress: progress, app: app, mirror: mirror, now: now())
        capture.run()
        guard capture.changed.isEmpty || apply(capture.changed) else { return false }
        mirror.state.rows = progress.growingRows
        return (try? mirror.save()) != nil
    }

    /// Fewer answers in SwiftData than before: the store was lost or replaced by an old copy. Reading that as
    /// «the owner removed everything» would wipe the other devices, so the Mac meets the repository anew.
    private func lostNothing() -> Bool {
        guard progress.growingRows < mirror.state.rows else { return true }
        mirror.startOver()
        return false
    }

    private func takeIn(_ incoming: [SyncRecord], shas: [String: String]) throws {
        // First what was done here while the files were on their way, then theirs.
        guard captureNow() else { throw GitHubClient.Failure(code: .storage) }
        var changed = mirror.merge(incoming)
        if !mirror.state.started {
            var capture = SyncCapture(progress: progress, app: app, mirror: mirror, now: now())
            capture.run()
            changed.formUnion(capture.changed)
        }
        guard apply(changed) else {
            // The mirror goes back to what is on disk, so nothing counts as received that was not saved.
            mirror.load()
            throw GitHubClient.Failure(code: .storage)
        }
        mirror.state.rows = progress.growingRows
        for (path, sha) in shas { mirror.state.shas[path] = sha }
        try mirror.save()
    }

    private func apply(_ changed: Set<String>) -> Bool {
        guard !changed.isEmpty else { return true }
        var step = SyncApply(progress: progress, app: app, mirror: mirror)
        guard step.run(changed) else { return false }
        if step.ownTermsChanged {
            Task {
                await app.applyCustomTerms(progress.customTerms())
                progress.content = app.content
            }
        }
        return true
    }

    // MARK: Sending

    private struct Body: Encodable {
        let message = "sync"
        let content: String
        let sha: String?
    }

    private func push(_ mine: Int) async throws {
        guard let key, let repo = mirror.state.repo else { throw Stale() }
        for month in mirror.state.dirty.sorted(by: >) {
            let path = "devices/\(mirror.state.device)/\(month).json"
            let records = mirror.ownRecords(month: month)
            let sha = mirror.state.shas[path]
            guard !records.isEmpty || sha != nil else {
                mirror.state.dirty.remove(month)
                continue
            }
            let file = try SyncFile.encode(device: mirror.state.device, month: month, records: records)
            let body = try JSONEncoder().encode(Body(content: file.base64EncodedString(), sha: sha))
            // Marked again if something changes while the file is on its way.
            mirror.state.dirty.remove(month)
            do {
                let reply = try await client.call("PUT", "/repos/\(repo)/contents/\(path)", key: key, body: body, allow: [409, 422])
                try check(mine)
                guard reply.ok else { throw GitHubClient.Failure(code: .conflict) }
                mirror.state.shas[path] = try reply.decode(GitHubClient.Written.self).content.sha
            } catch {
                if mine == epoch { mirror.state.dirty.insert(month) }
                throw error
            }
        }
    }
}
