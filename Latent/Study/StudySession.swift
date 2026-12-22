import Foundation
import Observation

/// One study session (SPEC §5.3). Progress is saved after every answer, so leaving early loses nothing.
@MainActor @Observable
final class StudySession {
    enum Step: Equatable {
        case intro(String)
        case classic(String)
        case quiz(QuizQuestion)
        case match([MatchPair])
        case summary
    }

    struct MatchPair: Hashable, Sendable {
        let termId: String
        let term: String
        let mono: Bool
        let gist: String
    }

    struct Stats {
        var answered = 0
        var correct = 0
        var newIntroduced = 0
        var reviewed = 0
        var againByTerm: [String: Int] = [:]
        var startedAt: Date
        var finishedAt: Date?

        var accuracy: Double { answered == 0 ? 0 : Double(correct) / Double(answered) }
        var hardest: [String] {
            againByTerm.filter { $0.value > 0 }.sorted { ($0.value, $1.key) > ($1.value, $0.key) }.prefix(5).map(\.key)
        }
    }

    /// Learning cards come back after this many other cards.
    static let reaskGap = 3
    static let matchSize = 5
    /// Longer pauses don't count as study time.
    static let maxCountedSeconds: TimeInterval = 120

    private(set) var step: Step = .summary
    private(set) var stats: Stats
    private(set) var completedSteps = 0
    var flipped = false
    var introDeeper = false
    private(set) var quizChoice: Int?

    /// Flip / correct / wrong cues (SPEC §8).
    @ObservationIgnored var sound: @MainActor (SoundCue) -> Void = { _ in }
    @ObservationIgnored private var queue: [QueueBuilder.Item]
    @ObservationIgnored private var later: [(termId: String, notBefore: Int)] = []
    @ObservationIgnored private var stepCount = 0
    @ObservationIgnored private var shownAt: Date
    /// The moment the interval labels are computed for the current card. Answers are scheduled at
    /// this same moment, so the label on a grade button is exactly the interval the card gets
    /// (FSRS fuzz is seeded by the review time; a different time could pick another day in the range).
    @ObservationIgnored private(set) var previewTime: Date
    /// After a long pause the labels are stale anyway: schedule from the real time instead.
    static let previewTolerance: TimeInterval = 15 * 60
    @ObservationIgnored private var matchOffered = false
    @ObservationIgnored private var reviewedIds: [String] = []
    @ObservationIgnored private var rng: SeededRandom
    @ObservationIgnored private let clock: () -> Date

    let content: ContentStore
    let progress: ProgressStore
    let scheduler: Scheduler
    let lang: Lang
    let classicOnly: Bool

    init(
        queue: [QueueBuilder.Item], content: ContentStore, progress: ProgressStore, scheduler: Scheduler, lang: Lang,
        classicOnly: Bool, seed: UInt64 = UInt64.random(in: 1...UInt64.max), clock: @escaping () -> Date = { .now }
    ) {
        self.queue = queue
        self.content = content
        self.progress = progress
        self.scheduler = scheduler
        self.lang = lang
        self.classicOnly = classicOnly
        self.clock = clock
        rng = SeededRandom(seed: seed)
        let now = clock()
        shownAt = now
        previewTime = now
        stats = Stats(startedAt: now)
        advance()
    }

    /// Steps still ahead (queue + re-asks + the current one), for the progress bar.
    var remaining: Int { queue.count + later.count + (step == .summary ? 0 : 1) }
    var isFinished: Bool { step == .summary }

    // MARK: Actions

    func continueIntro() {
        guard case .intro(let id) = step else { return }
        later.append((id, stepCount + Self.reaskGap))
        completedSteps += 1
        advance()
    }

    func flip() {
        guard case .classic = step, !flipped else { return }
        flipped = true
        sound(.flip)
    }

    /// Classic answer (keys 1–4).
    func rate(_ grade: Grade) {
        guard case .classic(let id) = step, flipped else { return }
        sound(grade == .again ? .wrong : .correct)
        record(id, grade: grade, mode: .classic)
        completedSteps += 1
        advance()
    }

    /// Quiz / Expansion answer. The view shows feedback, then calls `next()`.
    func choose(_ index: Int) {
        guard case .quiz(let question) = step, quizChoice == nil, question.options.indices.contains(index) else {
            return
        }
        quizChoice = index
        let correct = index == question.correctIndex
        sound(correct ? .correct : .wrong)
        let grade = QuizBuilder.grade(correct: correct, seconds: elapsedSeconds)
        record(question.termId, grade: grade, mode: question.kind == .expansion ? .expansion : .quiz)
    }

    func next() {
        guard case .quiz = step, quizChoice != nil else { return }
        completedSteps += 1
        advance()
    }

    /// Match results: logged as practice, FSRS untouched.
    func finishMatch(mistakes: Set<String>) {
        guard case .match(let pairs) = step else { return }
        let share = Int(elapsedSeconds * 1000) / max(pairs.count, 1)
        for pair in pairs {
            progress.recordPractice(
                termId: pair.termId, correct: !mistakes.contains(pair.termId), mode: .match, elapsedMs: share,
                now: clock())
        }
        finish()
    }

    func skipMatch() {
        guard case .match = step else { return }
        finish()
    }

    /// Esc / «Завершить»: everything answered is already saved.
    func end() { finish() }

    // MARK: Flow

    private var scheduleTime: Date? {
        clock().timeIntervalSince(previewTime) <= Self.previewTolerance ? previewTime : nil
    }

    private var elapsedSeconds: TimeInterval {
        min(max(clock().timeIntervalSince(shownAt), 0), Self.maxCountedSeconds)
    }

    private func record(_ termId: String, grade: Grade, mode: StudyMode) {
        let stateBefore = progress.card(termId)?.state ?? .new
        let after = progress.record(
            termId: termId, grade: grade, mode: mode, elapsedMs: Int(elapsedSeconds * 1000), scheduler: scheduler,
            now: clock(), scheduleAt: scheduleTime)
        stats.answered += 1
        if grade != .again { stats.correct += 1 }
        if grade == .again { stats.againByTerm[termId, default: 0] += 1 }
        switch stateBefore {
        case .new: stats.newIntroduced += 1
        case .review:
            stats.reviewed += 1
            reviewedIds.append(termId)
        case .learning, .relearning: break
        }
        if after.state == .learning || after.state == .relearning {
            later.append((termId, stepCount + Self.reaskGap))
        }
    }

    private func advance() {
        flipped = false
        introDeeper = false
        quizChoice = nil
        stepCount += 1
        shownAt = clock()
        previewTime = shownAt

        if let index = later.firstIndex(where: { $0.notBefore <= stepCount }) {
            let id = later.remove(at: index).termId
            if content.terms[id] != nil { return show(.classic(id)) }
        }
        while !queue.isEmpty {
            let item = queue.removeFirst()
            guard let term = content.terms[item.termId], !term.retired else { continue }
            if item.isNew { return show(.intro(term.id)) }
            return show(reviewStep(for: term))
        }
        if !later.isEmpty {
            let id = later.removeFirst().termId
            if content.terms[id] != nil { return show(.classic(id)) }
            return advance()
        }
        if !matchOffered, let pairs = matchPairs() {
            matchOffered = true
            return show(.match(pairs))
        }
        finish()
    }

    private func show(_ next: Step) {
        step = next
    }

    private func reviewStep(for term: Term) -> Step {
        let state = progress.card(term.id)?.state ?? .review
        switch ModePicker.mode(for: state, term: term, classicOnly: classicOnly, rng: &rng) {
        case .quiz:
            let kind: QuizQuestion.Kind = Bool.random(using: &rng) ? .termToGist : .gistToTerm
            if let question = QuizBuilder.question(for: term, kind: kind, content: content, lang: lang, rng: &rng) {
                return .quiz(question)
            }
        case .expansion:
            if let question = QuizBuilder.question(
                for: term, kind: .expansion, content: content, lang: lang, rng: &rng)
            {
                return .quiz(question)
            }
        default: break
        }
        return .classic(term.id)
    }

    /// Five review-state terms: from this session first, then other known cards.
    private func matchPairs() -> [MatchPair]? {
        var ids: [String] = []
        for id in reviewedIds where !ids.contains(id) { ids.append(id) }
        if ids.count < Self.matchSize {
            let known = progress.introducedCards().filter { $0.value.state == .review }.map(\.key).sorted()
            for id in known.shuffled(using: &rng) where !ids.contains(id) { ids.append(id) }
        }
        let terms = ids.compactMap { content.terms[$0] }.prefix(Self.matchSize)
        guard terms.count == Self.matchSize else { return nil }
        return terms.map {
            MatchPair(
                termId: $0.id, term: $0.primaryName, mono: $0.mono,
                gist: AnswerMask.gist(of: $0, content: content, lang: lang))
        }
    }

    private func finish() {
        guard step != .summary || stats.finishedAt == nil else { return }
        stats.finishedAt = clock()
        step = .summary
    }
}

extension StudySession {
    /// Builds today's queue from the settings and the owner's progress.
    static func plan(
        app: AppState, progress: ProgressStore, scope categoryId: String? = nil, terms: [String]? = nil,
        extraNew: Int = 0, limited: Bool = true,
        now: Date = .now
    ) -> [QueueBuilder.Item] {
        let cards = progress.introducedCards()
        let stat = progress.stat(for: now)
        let scope = terms.map(Set.init) ?? categoryId.map { Set(app.content.terms(in: $0).map(\.id)) }
        let input = QueueBuilder.Input(
            now: now, dayEnd: progress.day.end(of: now), cards: cards, suspended: progress.suspendedIds(),
            newCandidates: QueueBuilder.newCandidates(
                content: app.content, focus: app.focusCategoryIds, introduced: Set(cards.keys),
                priority: app.priorityTermIds, track: terms ?? app.activeTrack?.termIds ?? []),
            newRemaining: max(app.newPerDay - stat.newIntroduced, 0) + extraNew,
            reviewRemaining: max(app.maxReviewsPerDay - stat.reviews, 0),
            sessionLimit: limited ? app.sessionSize.limit : nil, scope: scope)
        return QueueBuilder.build(input)
    }
}
