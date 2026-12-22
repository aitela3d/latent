import SwiftUI

/// Section «Сегодня» (SPEC §5.2): the session card, streak + level, today ring, continue reading,
/// term of the day, focus topics, the last 7 days. Content problems stay visible here.
struct TodayView: View {
    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(StudyCoordinator.self) private var coordinator
    @Environment(Router.self) private var router
    @Environment(\.lang) private var lang
    @State private var data: StatsData?

    var body: some View {
        let _ = progress.revision
        let plan = StudySession.plan(app: appState, progress: progress, limited: false)
        let due = plan.filter { !$0.isNew }.count
        let fresh = plan.count - due
        let answers = progress.answersToday()
        let streak = progress.streak()
        PageScroll(maxWidth: 1000) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(greeting)
                    .font(Typo.largeTitle)
                    .foregroundStyle(Palette.text1)
                Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(lang.locale)))
                    .font(Typo.body)
                    .foregroundStyle(Palette.text2)
            }
            if appState.contentFolderMissing || !appState.content.issues.isEmpty {
                ContentIssuesCard()
            }
            HStack(alignment: .top, spacing: Space.m) {
                SessionCard(due: due, fresh: fresh)
                VStack(spacing: Space.m) {
                    TodayRing(done: answers, remaining: plan.count, streak: streak)
                    LevelStrip(xp: data?.xp ?? progress.totalXP())
                }
                .frame(width: 320)
            }
            HStack(alignment: .top, spacing: Space.m) {
                VStack(spacing: Space.m) {
                    if let track = appState.activeTrack { TrackCard(track: track) }
                    ContinueReadingCard()
                    TermOfDayCard()
                }
                VStack(alignment: .leading, spacing: Space.m) {
                    FocusProgressCard(categories: data?.categories ?? [])
                    VStack(alignment: .leading, spacing: Space.s) {
                        Text(Strings.Stats.week(lang))
                            .font(Typo.headline)
                            .foregroundStyle(Palette.text1)
                        WeekStrip(activity: data?.activity ?? [:], day: progress.day)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .lCard()
                }
            }
        }
        .task(id: progress.revision) {
            data = progress.statsData(content: appState.content)
        }
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: .now)
        let base: String
        switch hour {
        case 5..<12: base = Strings.Today.morning(lang)
        case 12..<18: base = Strings.Today.day(lang)
        case 18..<23: base = Strings.Today.evening(lang)
        default: base = Strings.Today.night(lang)
        }
        let name = appState.userName.trimmingCharacters(in: .whitespaces)
        return name.isEmpty ? base : base + ", " + name
    }
}

private struct SessionCard: View {
    let due: Int
    let fresh: Int

    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(StudyCoordinator.self) private var coordinator
    @Environment(Router.self) private var router
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    /// Rough minutes: ~10 s per review, ~45 s per new term (introduction + two asks).
    private var minutes: Int { max(Int((Double(due) * 10 + Double(fresh) * 45) / 60 + 0.5), 1) }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            Text(Strings.Today.sessionTitle(lang))
                .font(Typo.headline)
                .foregroundStyle(Palette.text2)
            HStack(spacing: Space.l) {
                number(due, Strings.Study.due(lang))
                number(fresh, Strings.Study.newToday(lang))
                if due + fresh > 0 {
                    number(nil, Strings.Today.estimate(lang, NumberFormat.integer(minutes, lang)))
                }
            }
            if coordinator.session != nil {
                Button {
                    router.go(.study)
                } label: {
                    Label(Strings.Today.resume(lang), systemImage: "play.fill")
                }
                .buttonStyle(.l(.primary, size: .large))
                .keyboardShortcut(.defaultAction)
            } else if due + fresh > 0 {
                Button {
                    coordinator.start(app: appState, progress: progress)
                    router.go(.study)
                } label: {
                    Label(Strings.Study.start(lang), systemImage: "play.fill")
                }
                .buttonStyle(.l(.primary, size: .large))
                .keyboardShortcut(.defaultAction)
            } else {
                Label(Strings.Today.allDone(lang), systemImage: "checkmark.circle.fill")
                    .font(Typo.bodyEmphasis)
                    .foregroundStyle(Palette.good)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .lCard(padding: Space.l)
    }

    private func number(_ value: Int?, _ title: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            if let value {
                Text(NumberFormat.integer(value, lang))
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(Palette.text1)
                    .contentTransition(.numericText(value: Double(value)))
            }
            Text(title)
                .font(value == nil ? .system(size: 20, weight: .semibold, design: .rounded) : Typo.caption)
                .foregroundStyle(value == nil ? Palette.text1 : Palette.text2)
        }
        .frame(minHeight: 60, alignment: .bottomLeading)
    }
}

private struct TodayRing: View {
    let done: Int
    let remaining: Int
    let streak: Streak

    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent
    @Environment(\.motionEnabled) private var motionEnabled

    var body: some View {
        let total = max(done + remaining, 1)
        let fraction = Double(done) / Double(total)
        HStack(spacing: Space.m) {
            ZStack {
                Circle().stroke(Palette.surface2, lineWidth: 8)
                Circle()
                    .trim(from: 0, to: fraction)
                    .stroke(accent.fill, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Image(systemName: streak.todayCounted ? "flame.fill" : "flame")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(streak.todayCounted ? accent.fill : Palette.text3)
            }
            .frame(width: 62, height: 62)
            .motion(Motion.counter, value: fraction)
            VStack(alignment: .leading, spacing: 2) {
                Text(Strings.Count.days(streak.current, lang))
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(Palette.text1)
                    .contentTransition(.numericText(value: Double(streak.current)))
                Text(streak.todayCounted ? Strings.Motivation.todayCounted(lang) : Strings.Motivation.todayNotCounted(lang))
                    .font(Typo.caption)
                    .foregroundStyle(streak.todayCounted ? Palette.good : Palette.text2)
                Text(Strings.Today.ring(lang, NumberFormat.integer(done, lang), NumberFormat.integer(done + remaining, lang)))
                    .font(Typo.caption)
                    .foregroundStyle(Palette.text3)
            }
            Spacer(minLength: 0)
        }
        .lCard()
    }
}

private struct LevelStrip: View {
    let xp: Int

    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    var body: some View {
        let level = LevelCurve.progress(for: xp)
        VStack(alignment: .leading, spacing: Space.xs) {
            HStack {
                Text(Strings.Motivation.level(lang, NumberFormat.integer(level.level, lang)))
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(Palette.text1)
                Spacer()
                Text(Strings.Motivation.xp(lang, NumberFormat.integer(xp, lang)))
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Palette.text2)
                    .contentTransition(.numericText(value: Double(xp)))
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Palette.surface2)
                    Capsule()
                        .fill(accent.fill)
                        .frame(width: max(proxy.size.width * Double(level.inLevel) / Double(max(level.span, 1)), 6))
                }
            }
            .frame(height: 6)
        }
        .lCard()
    }
}
