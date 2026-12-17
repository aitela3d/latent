import SwiftUI

/// End of a session: accuracy, counts, time, hardest terms (SPEC §5.3). XP and streak join in A4.
struct SessionSummaryView: View {
    let session: StudySession

    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(SoundPlayer.self) private var sounds
    @Environment(StudyCoordinator.self) private var coordinator
    @Environment(Router.self) private var router
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent
    @State private var xpShown = 0
    @State private var finished = false

    var body: some View {
        let stats = session.stats
        let _ = progress.revision
        let streak = progress.streak()
        VStack(alignment: .leading, spacing: Space.l) {
            HStack(spacing: Space.m) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(accent.fill)
                Text(Strings.Study.summaryTitle(lang))
                    .font(Typo.largeTitle)
                    .foregroundStyle(Palette.text1)
            }
            Grid(horizontalSpacing: Space.m, verticalSpacing: Space.m) {
                GridRow {
                    StatTile(
                        value: NumberFormat.percent(stats.accuracy, lang), title: Strings.Study.accuracy(lang),
                        symbol: "target")
                    StatTile(value: minutes(stats), title: Strings.Study.time(lang), symbol: "clock")
                }
                GridRow {
                    StatTile(
                        value: NumberFormat.integer(stats.reviewed, lang), title: Strings.Study.reviewed(lang),
                        symbol: "arrow.clockwise")
                    StatTile(
                        value: NumberFormat.integer(stats.newIntroduced, lang), title: Strings.Study.learnedNew(lang),
                        symbol: "sparkles")
                }
                GridRow {
                    StatTile(
                        value: Strings.Motivation.xpGained(lang, NumberFormat.integer(xpShown, lang)),
                        title: Strings.Motivation.xpEarned(lang), symbol: "star.fill")
                        .contentTransition(.numericText(value: Double(xpShown)))
                    StatTile(
                        value: Strings.Count.days(streak.current, lang),
                        title: streak.todayCounted
                            ? Strings.Motivation.todayCounted(lang) : Strings.Motivation.todayNotCounted(lang),
                        symbol: "flame.fill")
                }
            }
            if !stats.hardest.isEmpty {
                VStack(alignment: .leading, spacing: Space.xs) {
                    Text(Strings.Study.hardest(lang).uppercased())
                        .font(Typo.captionEmphasis)
                        .kerning(0.6)
                        .foregroundStyle(Palette.text3)
                    VStack(spacing: 0) {
                        ForEach(stats.hardest.compactMap { session.content.terms[$0] }) { term in
                            HStack {
                                Text(term.title)
                                    .font(term.mono ? Typo.mono(14, weight: .semibold) : Typo.bodyEmphasis)
                                    .foregroundStyle(Palette.text1)
                                Spacer()
                                Button(Strings.Study.open(lang)) { router.open(.term(term.id)) }
                                    .buttonStyle(.l(.ghost, size: .small))
                            }
                            .padding(.vertical, Space.xs)
                        }
                    }
                    .lCard(padding: Space.s)
                }
            }
            HStack(spacing: Space.s) {
                Button(Strings.Study.done(lang)) { coordinator.close() }
                    .buttonStyle(.l(.primary, size: .large))
                    .keyboardShortcut(.defaultAction)
                Button(Strings.Study.again2(lang)) { coordinator.start(app: appState, progress: progress) }
                    .buttonStyle(.l(.secondary, size: .large))
            }
        }
        .onAppear {
            guard !finished else { return }
            finished = true
            sounds.play(.sessionDone)
            progress.sessionFinished(answered: stats.answered, correct: stats.correct)
            let gained = max(progress.totalXP() - coordinator.xpAtStart, 0)
            withMotion(true, Motion.counter) { xpShown = gained }
        }
    }

    private func minutes(_ stats: StudySession.Stats) -> String {
        let seconds = (stats.finishedAt ?? .now).timeIntervalSince(stats.startedAt)
        return Strings.Interval.minutes(lang, NumberFormat.integer(max(Int((seconds / 60).rounded()), 1), lang))
    }
}
