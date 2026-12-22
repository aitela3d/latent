import Foundation

/// The Mac's copy of all sync records plus the state of the exchange, in `Application Support/Latent/Sync/`.
/// SwiftData stays the main store: the mirror says what has already been told to the other devices.
@MainActor
final class SyncMirror {
    struct State: Codable, Equatable {
        var schema = SyncRecord.schema
        /// Names this Mac's files in the repository.
        var device = UUID().uuidString.lowercased()
        var repo: String?
        var branch = "main"
        var etag: String?
        /// Repository files already read or written, path → sha.
        var shas: [String: String] = [:]
        /// Months whose own file has to be sent.
        var dirty: Set<String> = []
        /// Milliseconds since 1970, like every moment here.
        var lastSync: Int?
        /// False until this Mac's progress and the repository have met once.
        var started = false
        /// Up to when local answers are already in the records.
        var capturedAt = 0
        /// Rows of SwiftData that only ever grow. Fewer now means the store was lost or replaced.
        var rows = 0
        /// Fingerprint of all records: a mismatch after loading means that some were lost.
        var sum = 0
    }

    private(set) var records: [String: SyncRecord] = [:]
    var state = State()
    /// Answers must be compared from the very beginning, not only the recent ones.
    var needsFullScan = false
    private var idsByTerm: [String: Set<String>] = [:]
    private var unsaved: Set<String> = []
    private let folder: URL

    init(folder: URL) {
        self.folder = folder
    }

    // MARK: Records

    func records(ofTerm term: String) -> [SyncRecord] { (idsByTerm[term] ?? []).compactMap { records[$0] } }

    private func hold(_ record: SyncRecord) {
        if let old = records[record.id] {
            state.sum &-= Self.stamp(old)
            unsaved.insert(old.month)
        }
        records[record.id] = record
        state.sum &+= Self.stamp(record)
        unsaved.insert(record.month)
        if record.kind == .review || record.kind == .base, let term = record.payload.term {
            idsByTerm[term, default: []].insert(record.id)
        }
    }

    /// A change made on this Mac. It is always later than the version it replaces, even if another clock runs ahead.
    func put(_ id: String, _ kind: SyncRecord.Kind, _ payload: SyncPayload, at: Int, deleted: Bool = false) {
        let old = records[id]
        let record = SyncRecord(
            id: id, kind: kind, updatedAt: max(at, (old?.updatedAt ?? 0) + 1), deleted: deleted, dev: state.device,
            payload: payload)
        if let old, old.dev == state.device { state.dirty.insert(old.month) }
        state.dirty.insert(record.month)
        hold(record)
    }

    /// Takes records of other devices (or this Mac's own ones after a loss). Returns the ids that changed.
    func merge(_ incoming: [SyncRecord]) -> Set<String> {
        var changed: Set<String> = []
        for record in incoming {
            if let old = records[record.id], SyncRecord.newer(old, record) == old { continue }
            hold(record)
            changed.insert(record.id)
        }
        return changed
    }

    /// The content of this Mac's file for one month.
    func ownRecords(month: String) -> [SyncRecord] {
        records.values.filter { $0.dev == state.device && $0.month == month }
            .sorted { ($0.updatedAt, $0.id) < ($1.updatedAt, $1.id) }
    }

    private func markOwnDirty() {
        for record in records.values where record.dev == state.device { state.dirty.insert(record.month) }
    }

    /// Another repository: everything read so far has to be read again, everything own has to be sent.
    func startExchange(repo: String, branch: String) {
        if state.repo != repo {
            state.shas = [:]
            state.lastSync = nil
            markOwnDirty()
        }
        state.repo = repo
        state.branch = branch
        state.etag = nil
    }

    /// Forgets what was exchanged but stays connected: progress on this Mac was replaced, so both sides meet anew.
    func startOver() {
        var fresh = State()
        fresh.repo = state.repo
        fresh.branch = state.branch
        clear()
        state = fresh
        needsFullScan = true
    }

    /// Back to «sync was never on».
    func erase() {
        clear()
        state = State()
    }

    private func clear() {
        records = [:]
        idsByTerm = [:]
        unsaved = []
        try? FileManager.default.removeItem(at: folder)
    }

    // MARK: Disk

    private static func stamp(_ record: SyncRecord) -> Int { record.updatedAt % 2_147_483_647 + 1 }
    private var stateFile: URL { folder.appending(path: "state.json") }
    private static let prefix = "records-"

    /// Only months that changed are written. The state goes last: if the app dies in between, the fingerprint
    /// doesn't match and the exchange is checked from the start.
    func save() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var months: [String: [SyncRecord]] = [:]
        for record in records.values where unsaved.contains(record.month) { months[record.month, default: []].append(record) }
        let encoder = SyncFile.encoder
        for month in unsaved {
            let list = (months[month] ?? []).sorted { $0.id < $1.id }
            try encoder.encode(list).write(to: folder.appending(path: "\(Self.prefix)\(month).json"), options: .atomic)
        }
        try encoder.encode(state).write(to: stateFile, options: .atomic)
        unsaved = []
    }

    func load() {
        guard let data = try? Data(contentsOf: stateFile), let saved = try? JSONDecoder().decode(State.self, from: data)
        else { return }
        records = [:]
        idsByTerm = [:]
        state = saved
        let expected = saved.sum
        state.sum = 0
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        for file in files where file.lastPathComponent.hasPrefix(Self.prefix) {
            guard let data = try? Data(contentsOf: file) else { continue }
            for record in SyncFile.records(data) {
                // A version that has moved to another month may still lie in the old file.
                if let old = records[record.id], SyncRecord.newer(old, record) == old { continue }
                hold(record)
            }
        }
        unsaved = []
        if state.sum != expected {
            state.shas = [:]
            state.etag = nil
            needsFullScan = true
            markOwnDirty()
        }
    }
}

/// `devices/<device>/<month>.json`, the same file for both apps.
struct SyncFile: Codable, Sendable {
    var v = SyncRecord.schema
    var device: String
    var month: String
    var records: [SyncRecord]

    enum Problem: Error { case newer }

    static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return encoder
    }

    /// The path already says whose records these are.
    static func encode(device: String, month: String, records: [SyncRecord]) throws -> Data {
        let anonymous = records.map { record in
            var copy = record
            copy.dev = ""
            return copy
        }
        return try encoder.encode(SyncFile(device: device, month: month, records: anonymous))
    }

    /// One damaged record must not stop the others.
    private struct Lossy: Decodable {
        let record: SyncRecord?
        init(from decoder: Decoder) throws { record = try? SyncRecord(from: decoder) }
    }

    private struct Envelope: Decodable {
        let v: Int
        let records: [Lossy]
    }

    private struct Version: Decodable { let v: Int }

    static func records(_ data: Data) -> [SyncRecord] {
        ((try? JSONDecoder().decode([Lossy].self, from: data)) ?? []).compactMap(\.record)
    }

    /// Nil when the file is broken; throws when it was written by a newer version of the app.
    static func decode(_ data: Data, device: String) throws -> [SyncRecord]? {
        guard let version = try? JSONDecoder().decode(Version.self, from: data) else { return nil }
        guard version.v <= SyncRecord.schema else { throw Problem.newer }
        guard let file = try? JSONDecoder().decode(Envelope.self, from: data) else { return nil }
        return file.records.compactMap(\.record).map { record in
            guard record.dev.isEmpty else { return record }
            var copy = record
            copy.dev = device
            return copy
        }
    }
}
