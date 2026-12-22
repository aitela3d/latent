import Observation
import SwiftUI

/// Holds the running session so it survives switching sections.
@MainActor @Observable
final class StudyCoordinator {
    var session: StudySession?
    /// Total XP when the session started, for «Опыт за занятие».
    private(set) var xpAtStart = 0
    /// Plays a sound cue; wired to `SoundPlayer` by `RootView`.
    @ObservationIgnored var sound: @MainActor (SoundCue) -> Void = { _ in }

    func start(app: AppState, progress: ProgressStore, scope: String? = nil, terms: [String]? = nil, extraNew: Int = 0) {
        let queue = StudySession.plan(app: app, progress: progress, scope: scope, terms: terms, extraNew: extraNew)
        xpAtStart = progress.totalXP()
        session = StudySession(
            queue: queue, content: app.content, progress: progress,
            scheduler: Scheduler(desiredRetention: app.desiredRetention), lang: app.lang,
            classicOnly: app.classicOnly)
        session?.sound = sound
    }

    func close() { session = nil }
}

/// «10 мин», «3 дн», «2 мес», «1 г».
enum IntervalFormat {
    static func short(from start: Date, to end: Date, _ lang: Lang) -> String {
        let minutes = max(end.timeIntervalSince(start) / 60, 1)
        let days = minutes / 1440
        let value: (Double) -> String = { NumberFormat.integer(Int($0.rounded()), lang) }
        if minutes < 60 { return Strings.Interval.minutes(lang, value(minutes)) }
        if days < 1 { return Strings.Interval.hours(lang, value(minutes / 60)) }
        if days < 30 { return Strings.Interval.days(lang, value(days)) }
        if days < 365 { return Strings.Interval.months(lang, value(days / 30.4)) }
        return Strings.Interval.years(lang, value(days / 365))
    }
}

/// Section «Учить»: the start screen, the running session or its summary.
struct StudyView: View {
    @Environment(StudyCoordinator.self) private var coordinator

    var body: some View {
        if let session = coordinator.session {
            SessionView(session: session)
        } else {
            StudyStartView()
        }
    }
}

private struct StudyStartView: View {
    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(StudyCoordinator.self) private var coordinator
    @Environment(\.lang) private var lang

    var body: some View {
        let _ = progress.revision
        let plan = StudySession.plan(app: appState, progress: progress, limited: false)
        let due = plan.filter { !$0.isNew }.count
        let fresh = plan.filter(\.isNew).count
        let moreAvailable = !QueueBuilder.newCandidates(
            content: appState.content, focus: appState.focusCategoryIds,
            introduced: Set(progress.introducedCards().keys)
        ).isEmpty
        PageScroll(maxWidth: 720) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(Strings.Nav.study(lang))
                    .font(Typo.largeTitle)
                    .foregroundStyle(Palette.text1)
                Text(Strings.Study.subtitle(lang))
                    .font(Typo.body)
                    .foregroundStyle(Palette.text2)
            }
            HStack(spacing: Space.m) {
                StatTile(value: NumberFormat.integer(due, lang), title: Strings.Study.due(lang), symbol: "arrow.clockwise")
                StatTile(value: NumberFormat.integer(fresh, lang), title: Strings.Study.newToday(lang), symbol: "sparkles")
            }
            if due + fresh > 0 {
                Button {
                    coordinator.start(app: appState, progress: progress)
                } label: {
                    Label(Strings.Study.start(lang), systemImage: "play.fill")
                }
                .buttonStyle(.l(.primary, size: .large))
                .keyboardShortcut(.defaultAction)
            } else {
                VStack(alignment: .leading, spacing: Space.m) {
                    LEmptyState(
                        symbol: "checkmark.circle", title: Strings.Study.allDone(lang),
                        message: Strings.Study.allDoneHint(lang))
                    if moreAvailable {
                        Button(Strings.Study.moreNew(lang)) {
                            coordinator.start(app: appState, progress: progress, extraNew: 5)
                        }
                        .buttonStyle(.l(.secondary))
                    }
                }
            }
            Text(Strings.Study.focus(lang, focusNames))
                .font(Typo.caption)
                .foregroundStyle(Palette.text3)
        }
    }

    private var focusNames: String {
        let track = appState.activeTrack.map { Strings.Track.caption(lang) + " «" + $0.name(lang) + "»" }
        return ([track].compactMap { $0 } + appState.focusCategoryIds.compactMap { appState.content.category($0)?.name(lang) })
            .joined(separator: " → ")
    }
}

struct StatTile: View {
    let value: String
    let title: String
    let symbol: String
    @Environment(\.accent) private var accent

    var body: some View {
        HStack(spacing: Space.m) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(accent.fill)
                .frame(width: 40, height: 40)
                .background(accent.tint, in: Radii.shape(Radii.m))
            VStack(alignment: .leading, spacing: 0) {
                Text(value)
                    .font(Typo.number(28))
                    .foregroundStyle(Palette.text1)
                    .contentTransition(.numericText())
                Text(title)
                    .font(Typo.caption)
                    .foregroundStyle(Palette.text2)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
        .lCard(padding: Space.m)
    }
}

/// The running session: header with progress, the current step, keyboard handling.
private struct SessionView: View {
    @Bindable var session: StudySession
    @Environment(StudyCoordinator.self) private var coordinator
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent
    @Environment(\.motionEnabled) private var motionEnabled
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 0) {
            if !session.isFinished { header }
            ScrollView {
                stepView
                    .frame(maxWidth: 720)
                    .frame(maxWidth: .infinity)
                    .padding(Space.xl)
            }
            .scrollEdgeEffectHidden(true, for: .all)
        }
        .focusable()
        .focusEffectDisabled()
        .focused($focused)
        .onAppear { focused = true }
        .onChange(of: session.step) { focused = true }
        .onKeyPress(phases: .down) { handle($0) }
        .motion(Motion.spring, value: session.step)
    }

    private var header: some View {
        let total = session.completedSteps + session.remaining
        let fraction = total == 0 ? 0 : Double(session.completedSteps) / Double(total)
        return HStack(spacing: Space.m) {
            Button {
                session.end()
            } label: {
                Image(systemName: "xmark")
            }
            .buttonStyle(.lIcon)
            .help(Strings.Study.end(lang) + " (esc)")
            .accessibilityLabel(Strings.Study.end(lang))
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Palette.surface2)
                    Capsule().fill(accent.fill).frame(width: max(proxy.size.width * fraction, 6))
                }
            }
            .frame(height: 6)
            .motion(Motion.spring, value: fraction)
            Text(verbatim: "\(NumberFormat.integer(session.completedSteps, lang)) / \(NumberFormat.integer(total, lang))")
                .font(Typo.mono(12))
                .foregroundStyle(Palette.text3)
        }
        .padding(.horizontal, Space.xl)
        .padding(.vertical, Space.s)
    }

    @ViewBuilder
    private var stepView: some View {
        switch session.step {
        case .intro(let id): IntroCard(session: session, termId: id).id("intro-\(id)-\(session.completedSteps)")
        case .classic(let id): ClassicCard(session: session, termId: id).id("classic-\(id)-\(session.completedSteps)")
        case .quiz(let question): QuizCard(session: session, question: question).id(question)
        case .match(let pairs): MatchBoard(session: session, pairs: pairs)
        case .summary: SessionSummaryView(session: session)
        }
    }

    private func handle(_ press: KeyPress) -> KeyPress.Result {
        if press.key == .escape {
            if session.isFinished { coordinator.close() } else { session.end() }
            return .handled
        }
        let key = press.characters.lowercased()
        let digit = Int(key)
        switch session.step {
        case .intro:
            if key == "d" || key == "в" {
                withMotion(motionEnabled) { session.introDeeper.toggle() }
                return .handled
            }
            if press.key == .space || press.key == .return {
                session.continueIntro()
                return .handled
            }
        case .classic:
            if !session.flipped, press.key == .space || press.key == .return {
                withMotion(motionEnabled, Motion.flip) { session.flip() }
                return .handled
            }
            if session.flipped, let digit, let grade = Grade(rawValue: digit) {
                session.rate(grade)
                return .handled
            }
        case .quiz:
            if session.quizChoice == nil, let digit, (1...4).contains(digit) {
                session.choose(digit - 1)
                return .handled
            }
            if session.quizChoice != nil, press.key == .space || press.key == .return {
                session.next()
                return .handled
            }
        case .match, .summary:
            break
        }
        return .ignored
    }
}
