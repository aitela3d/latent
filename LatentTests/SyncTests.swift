import Foundation
import SwiftData
import Testing

@testable import Latent

/// The exchange between devices on a simulated server (SPEC §4.1).
@MainActor
struct SyncTests {
    private let hub = SyncHub()

    // MARK: The same cards as in the web app

    private struct Series: Decodable {
        struct Step: Decodable {
            let grade: Int
            let now: Int
            let card: SyncCard
        }
        let retention: Double
        let steps: [Step]
    }
    private struct Fold: Decodable {
        let card: SyncCard?
        let introducedAt: Int?
        let last: String?
        let records: [SyncRecord]
    }

    private func fixture<T: Decodable>(_ name: String, _ type: T.Type) throws -> T {
        let url = try #require(Bundle(for: SyncHub.self).url(forResource: name, withExtension: "json"))
        return try JSONDecoder().decode(type, from: Data(contentsOf: url))
    }

    @Test func cardsMatchTheSharedFixtures() throws {
        for series in try fixture("cards", [Series].self) {
            let scheduler = Scheduler(desiredRetention: series.retention)
            var card: SRSCard?
            for step in series.steps {
                let now = SyncTime.date(step.now)
                let next = scheduler.review(card ?? .new(now: now), grade: try #require(Grade(rawValue: step.grade)), now: now)
                #expect(SyncCard(next) == step.card)
                card = SyncCard(next).srs
            }
        }
    }

    @Test func foldsMatchTheSharedFixtures() throws {
        for fold in try fixture("folds", [Fold].self) {
            let result = CardLog.fold(fold.records.shuffled())
            #expect(result.card.map(SyncCard.init) == fold.card)
            #expect(result.last == fold.last)
            #expect(result.introducedAt == fold.introducedAt)
        }
    }

    // MARK: Two devices

    @Test func answersTravelBothWays() async throws {
        let a = SyncMac(hub)
        for term in ["lora", "cfg", "vae"] { a.answer(term, .easy) }
        a.answer("lora", .again)
        a.progress.recordPractice(termId: "cfg", correct: true, mode: .match, elapsedMs: 2000, now: a.time.date.addingTimeInterval(5))
        a.progress.setFavorite("cfg", true)
        a.progress.setNote("vae", "моя заметка")
        a.app.newPerDay = 15
        await a.connect()
        #expect(await a.sync.sync())

        let b = SyncMac(hub, at: a.time.date.addingTimeInterval(60))
        await b.connect()
        #expect(await b.sync.sync())
        for term in ["lora", "cfg", "vae"] { #expect(b.srs(term) == a.srs(term)) }
        #expect(try b.progress.context.fetchCount(FetchDescriptor<ReviewEntry>()) == 5)
        #expect(b.progress.card("cfg")?.isFavorite == true)
        #expect(b.progress.card("vae")?.note == "моя заметка")
        #expect(b.app.newPerDay == 15)
        let (left, right) = (a.progress.stat(for: a.time.date), b.progress.stat(for: a.time.date))
        #expect(right.newIntroduced == 3)
        #expect(left.newIntroduced == right.newIntroduced && left.reviews == right.reviews)
        #expect(left.correct == right.correct && left.secondsStudied == right.secondsStudied && left.xp == right.xp)
        #expect(b.progress.events.isEmpty)

        b.time.date = a.time.date.addingTimeInterval(120)
        b.answer("lora", .good)
        b.progress.setFavorite("cfg", false)
        #expect(await b.sync.sync())
        a.time.date = b.time.date.addingTimeInterval(30)
        let untouched = a.progress.card("cfg")?.srs
        #expect(await a.sync.sync())
        #expect(a.srs("lora") == b.srs("lora"))
        #expect(a.progress.card("cfg")?.srs == untouched)
        #expect(a.progress.card("cfg")?.isFavorite == false)
        // Nothing new: nothing is sent, nothing is counted twice.
        hub.log = []
        let xp = a.progress.totalXP()
        #expect(await a.sync.sync())
        #expect(!hub.log.contains { $0.hasPrefix("PUT") })
        #expect(a.progress.totalXP() == xp)
    }

    @Test func answersToOneTermWithoutNetworkEndInOneCard() async throws {
        let a = SyncMac(hub)
        a.answer("lora", .easy)
        await a.connect()
        await a.sync.sync()
        let b = SyncMac(hub, at: a.time.date.addingTimeInterval(60))
        await b.connect()
        await b.sync.sync()
        for (index, mac) in [a, b, a].enumerated() {
            mac.time.date = Date(timeIntervalSince1970: 1_800_000_000.123 + Double(index + 1) * 20 * 86_400)
            mac.answer("lora", index == 1 ? .again : .good)
        }
        for mac in [a, b, a, b] { #expect(await mac.sync.sync(force: true)) }
        #expect(a.srs("lora") == b.srs("lora"))
        #expect(a.progress.card("lora")?.lapses == 1)
        #expect(try a.progress.context.fetchCount(FetchDescriptor<ReviewEntry>()) == 4)
        #expect(try b.progress.context.fetchCount(FetchDescriptor<ReviewEntry>()) == 4)
    }

    @Test func tenAnswersOnTwoDevicesMakeADay() async throws {
        let a = SyncMac(hub)
        let b = SyncMac(hub, at: a.time.date.addingTimeInterval(400))
        for i in 0..<6 { a.answer("a\(i)", .again) }
        for i in 0..<6 { b.answer("b\(i)", .again) }
        #expect(!a.progress.stat(for: a.time.date).goalMet)
        for mac in [a, b] { await mac.connect() }
        for mac in [a, b, a] { #expect(await mac.sync.sync()) }
        #expect(a.progress.stat(for: a.time.date).goalMet)
        #expect(b.progress.stat(for: a.time.date).goalMet)
        #expect(a.progress.stat(for: a.time.date).xp == b.progress.stat(for: a.time.date).xp)
    }

    @Test func readingOwnTermsAndExamsTravel() async throws {
        let a = SyncMac(hub)
        let now = a.time.date
        a.progress.openArticle("agents-harness", now: now)
        a.progress.updateArticle("agents-harness", fraction: 0.95, secondsOpen: 40, now: now)
        a.progress.completeDiagram("agent-loop-cycle", now: now)
        a.progress.context.insert(ExamResult(scopeId: "weights", date: now, score: 9, total: 10, wrongTermIds: ["q8-0"], difficulty: "normal"))
        a.progress.save()
        var draft = CustomTermDraft(record: CustomTerm(termId: "x", categoryId: "agents", names: ["Моё"], now: now))
        draft.gistRU = "Суть"
        let id = a.progress.saveCustomTerm(draft, termId: nil, now: now)
        a.app.trackId = "self-checking-pipelines"
        await a.connect()
        await a.sync.sync()
        let b = SyncMac(hub, at: now.addingTimeInterval(60))
        await b.connect()
        await b.sync.sync()
        #expect(b.progress.articleProgress("agents-harness")?.completedAt != nil)
        #expect(b.progress.diagramDone("agent-loop-cycle"))
        #expect(b.progress.examResults().map(\.score) == [9])
        #expect(b.progress.customTermRecord(id)?.gistRU == "Суть")
        #expect(b.app.trackId == "self-checking-pipelines")
        a.time.date = now.addingTimeInterval(300)
        a.progress.deleteCustomTerm(id)
        a.app.trackId = nil
        await a.sync.sync()
        await b.sync.sync()
        #expect(b.progress.customTermRecord(id) == nil)
        #expect(b.app.trackId == nil)
    }

    // MARK: The first meeting

    @Test func firstMeetingAddsAndNeverReplaces() async throws {
        let phone = SyncMac(hub)
        phone.answer("lora", .easy)
        phone.progress.setNote("lora", "с телефона")
        phone.progress.setNote("cfg", "только телефон")
        phone.app.newPerDay = 5
        await phone.connect()
        await phone.sync.sync()

        let mac = SyncMac(hub, at: phone.time.date.addingTimeInterval(-40 * 86_400))
        for i in 0..<12 { mac.answer("old\(i)", .easy) }
        mac.answer("lora", .easy)
        mac.progress.setNote("lora", "с мака")
        mac.progress.setFavorite("vae", true)
        mac.app.newPerDay = 20
        mac.app.maxReviewsPerDay = 100
        mac.time.date = phone.time.date.addingTimeInterval(600)
        let before = Dictionary(uniqueKeysWithValues: (0..<12).map { ("old\($0)", mac.srs("old\($0)")) })
        await mac.connect()
        #expect(await mac.sync.sync())
        // The old cards are the same to the last digit, the backup lies next to the daily ones.
        for (term, card) in before { #expect(mac.srs(term) == card) }
        let backups = try FileManager.default.contentsOfDirectory(atPath: mac.progress.locations.backups.path(percentEncoded: false))
        #expect(backups.contains { $0.hasPrefix("before-sync-") })
        #expect(mac.progress.card("lora")?.note == "с телефона\n\nс мака")
        #expect(mac.progress.card("cfg")?.note == "только телефон")
        #expect(mac.progress.card("vae")?.isFavorite == true)
        #expect(mac.app.newPerDay == 5)
        #expect(mac.app.maxReviewsPerDay == 100)
        #expect(mac.progress.card("lora")?.reps == 2)
        await phone.sync.sync()
        #expect(phone.srs("lora") == mac.srs("lora"))
        #expect(phone.progress.card("lora")?.note == "с телефона\n\nс мака")
        #expect(phone.app.maxReviewsPerDay == 100)
        #expect(phone.progress.allCards().filter { $0.state != .new }.count == 13)
    }

    @Test func answersWithCutTimesAreNotCountedTwice() async throws {
        let a = SyncMac(hub)
        a.answer("lora", .easy)
        a.answer("cfg", .again)
        await a.connect()
        await a.sync.sync()
        // A Mac restored from a backup of an older version: the same answers, whole seconds.
        let b = SyncMac(hub, at: a.time.date.addingTimeInterval(60))
        for entry in try a.progress.context.fetch(FetchDescriptor<ReviewEntry>()) {
            b.progress.context.insert(
                ReviewEntry(
                    termId: entry.termId, date: Date(timeIntervalSince1970: entry.date.timeIntervalSince1970.rounded(.down)),
                    rating: entry.rating, mode: entry.mode, elapsedMs: entry.elapsedMs, scheduledDays: entry.scheduledDays,
                    stateBefore: entry.stateBefore, isPractice: false))
            b.progress.cardOrNew(entry.termId, now: entry.date).srs = try #require(a.progress.card(entry.termId)).srs
        }
        b.progress.save()
        await b.connect()
        #expect(await b.sync.sync())
        #expect(try b.progress.context.fetchCount(FetchDescriptor<ReviewEntry>()) == 2)
        #expect(b.srs("lora") == a.srs("lora"))
        #expect(await a.sync.sync())
        #expect(try a.progress.context.fetchCount(FetchDescriptor<ReviewEntry>()) == 2)
    }

    // MARK: Troubles

    @Test func offMeansOff() async {
        let a = SyncMac(hub)
        a.answer("lora")
        await a.sync.start()
        a.sync.noteLocalChange()
        a.sync.becameActive()
        a.sync.resignedActive()
        await a.sync.finish()
        #expect(await a.sync.sync() == false)
        #expect(hub.log.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: a.progress.locations.root.appending(path: SyncService.folderName).path(percentEncoded: false)))
    }

    @Test func aPublicRepositoryIsRefused() async {
        hub.isPrivate = false
        let a = SyncMac(hub)
        #expect(await a.sync.connect(SyncHub.key) == .isPublic)
        #expect(a.sync.phase == .off)
        hub.isPrivate = true
        await a.connect()
        await a.sync.sync()
        // Opened to everybody later: noticed within the hour, nothing more is sent.
        hub.isPrivate = false
        a.time.date.addTimeInterval(4000)
        a.answer("lora")
        hub.log = []
        #expect(await a.sync.sync() == false)
        #expect(a.sync.error == .isPublic)
        #expect(a.sync.needsOwner)
        #expect(await a.sync.sync(pushOnly: true) == false)
        #expect(!hub.log.contains { $0.hasPrefix("PUT") })
    }

    @Test func wrongKeysAreExplained() async {
        let a = SyncMac(hub)
        #expect(await a.sync.connect("short") == .token)
        #expect(await a.sync.connect(String(repeating: "x", count: 40)) == .token)
        hub.fail(404, on: "GET")
        hub.offline = true
        #expect(await a.sync.connect(SyncHub.key) == .offline)
        #expect(a.sync.phase == .off)
    }

    @Test func lostConnectionAndConflictLoseNothing() async throws {
        let a = SyncMac(hub)
        a.answer("lora")
        await a.connect()
        await a.sync.sync()
        hub.offline = true
        a.answer("cfg")
        #expect(await a.sync.sync() == false)
        #expect(a.sync.error == .offline)
        #expect(!a.sync.needsOwner)
        hub.offline = false
        hub.fail(409, on: "PUT")
        #expect(await a.sync.sync(force: true))
        #expect(a.sync.error == nil)
        let file = try #require(hub.files.keys.first)
        #expect(hub.text(file).contains("r:cfg:"))
        #expect(!hub.text(file).contains(SyncHub.key))
    }

    @Test func damagedAndNewerFiles() async throws {
        let good = #"{"v":1,"device":"p","month":"2026-12","records":[{"id":"f:lora","type":"favorite","updatedAt":1790000000000,"payload":{"term":"lora","on":true}},{"id":"zz","type":"unknown","payload":{}},5]}"#
        hub.files = [
            "devices/p/2026-12.json": Data(good.utf8), "devices/q/2026-12.json": Data("{broken".utf8),
            "README.md": Data("hi".utf8), "devices/../x/2026-12.json": Data(good.utf8),
        ]
        let a = SyncMac(hub)
        await a.connect()
        #expect(await a.sync.sync())
        #expect(a.progress.card("lora")?.isFavorite == true)
        hub.files["devices/n/2027-01.json"] = Data(#"{"v":2,"device":"n","month":"2027-01","records":"other"}"#.utf8)
        #expect(await a.sync.sync() == false)
        #expect(a.sync.error == .newer)
    }

    @Test func aLostStoreDoesNotWipeTheOthers() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "latent-sync-\(UUID().uuidString)", directoryHint: .isDirectory)
        let a = SyncMac(hub, folder: folder)
        a.answer("lora", .easy)
        a.progress.setFavorite("lora", true)
        await a.connect()
        await a.sync.sync()
        let card = a.srs("lora")
        // The same Mac with an empty store and the old records next to it.
        let again = SyncMac(hub, at: a.time.date.addingTimeInterval(60), folder: folder)
        _ = again.keys.store.save(SyncHub.key)
        await again.sync.start()
        #expect(again.sync.error == nil)
        #expect(again.srs("lora") == card)
        #expect(again.progress.card("lora")?.isFavorite == true)
    }

    @Test func aRestartContinuesAndADamagedMirrorHeals() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "latent-sync-\(UUID().uuidString)", directoryHint: .isDirectory)
        let a = SyncMac(hub, folder: folder)
        a.answer("lora", .easy)
        await a.connect()
        await a.sync.sync()
        let other = SyncMirror(folder: folder.appending(path: SyncService.folderName))
        other.load()
        #expect(other.records == a.sync.mirror.records)
        #expect(other.state == a.sync.mirror.state)
        #expect(!other.needsFullScan)
        for file in try FileManager.default.contentsOfDirectory(at: folder.appending(path: SyncService.folderName), includingPropertiesForKeys: nil)
        where file.lastPathComponent.hasPrefix("records-") { try Data("[".utf8).write(to: file) }
        other.load()
        #expect(other.records.isEmpty)
        #expect(other.needsFullScan && other.state.shas.isEmpty)
    }

    @Test func importMergesAndDisconnectKeepsProgress() async throws {
        let a = SyncMac(hub)
        a.answer("lora", .easy)
        let backup = try a.progress.exportData(settings: a.app.settingsSnapshot, now: a.time.date)
        a.answer("cfg", .easy)
        await a.connect()
        await a.sync.sync()
        _ = try a.progress.importData(backup, currentSettings: a.app.settingsSnapshot)
        #expect(a.progress.card("cfg") == nil)
        a.sync.progressReplaced()
        #expect(await a.sync.sync(force: true))
        #expect(a.progress.card("cfg")?.state == .review)
        #expect(try a.progress.context.fetchCount(FetchDescriptor<ReviewEntry>()) == 2)
        a.sync.disconnect()
        #expect(a.sync.phase == .off)
        #expect(a.keys.store.read() == nil)
        #expect(a.progress.card("lora")?.state == .review)
    }

    @Test func backupsKeepMilliseconds() throws {
        var random = SeededRandom(seed: 5)
        for _ in 0..<2000 {
            let date = Date(timeIntervalSince1970: Double.random(in: 1_700_000_000...2_100_000_000, using: &random))
            let data = try BackupFile.encoder.encode([date])
            #expect(SyncTime.ms(try BackupFile.decoder.decode([Date].self, from: data)[0]) == SyncTime.ms(date))
        }
        let old = try BackupFile.decoder.decode([Date].self, from: Data(#"["2026-12-16T08:30:05Z"]"#.utf8))
        #expect(old[0].timeIntervalSince1970 == 1_797_409_805)
    }
}
