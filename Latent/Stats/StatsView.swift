import SwiftUI

/// Section «Статистика» (SPEC §5.11).
struct StatsView: View {
    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent
    @State private var data: StatsData?

    var body: some View {
        PageScroll(maxWidth: 1000) {
            Text(Strings.Nav.stats(lang))
                .font(Typo.largeTitle)
                .foregroundStyle(Palette.text1)
            if let data {
                hero(data)
                ChartCard(title: Strings.Stats.heatmap(lang), height: 7 * 14) {
                    ScrollView(.horizontal) {
                        ActivityHeatmap(activity: data.activity, day: progress.day)
                    }
                    .defaultScrollAnchor(.trailing)
                    .scrollIndicators(.never)
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 400), spacing: Space.m)], spacing: Space.m) {
                    ChartCard(title: Strings.Stats.reviews30(lang)) {
                        VStack(alignment: .leading, spacing: Space.xs) {
                            ReviewsChart(days: data.last30)
                            ChartLegend(items: [
                                (accent.fill, Strings.Stats.newSeries(lang)),
                                (accent.fill.opacity(0.45), Strings.Stats.reviewSeries(lang)),
                            ])
                        }
                    }
                    ChartCard(title: Strings.Stats.forecast(lang)) { ForecastChart(points: data.forecast) }
                    ChartCard(title: Strings.Stats.weekly(lang)) { WeeklyMinutesChart(points: data.weeklyMinutes) }
                    ChartCard(title: Strings.Stats.buttons(lang)) { ButtonsChart(buttons: data.buttons) }
                    ChartCard(title: Strings.Stats.retentionTrend(lang)) {
                        if data.retentionTrend.count >= 2 {
                            RetentionChart(points: data.retentionTrend)
                        } else {
                            ChartPlaceholder()
                        }
                    }
                    ChartCard(title: Strings.Stats.states(lang)) { StatesDonut(states: data.states) }
                }
                categories(data)
                HStack(spacing: Space.m) {
                    StatTile(
                        value: NumberFormat.integer(data.articlesRead, lang), title: Strings.Stats.articlesRead(lang),
                        symbol: "doc.text")
                    StatTile(
                        value: NumberFormat.integer(data.diagramsDone, lang), title: Strings.Stats.diagramsDone(lang),
                        symbol: "point.3.filled.connected.trianglepath.dotted")
                    StatTile(
                        value: NumberFormat.integer(data.examsPassed, lang), title: Strings.Stats.examsPassed(lang),
                        symbol: "checkmark.seal")
                }
            }
        }
        .task(id: progress.revision) {
            data = progress.statsData(content: appState.content)
        }
    }

    private func hero(_ data: StatsData) -> some View {
        let level = LevelCurve.progress(for: data.xp)
        return HStack(spacing: Space.m) {
            StatTile(
                value: Strings.Count.days(data.streak.current, lang),
                title: Strings.Motivation.streak(lang) + " · "
                    + Strings.Stats.best(lang, Strings.Count.days(data.streak.best, lang)),
                symbol: "flame.fill")
            StatTile(
                value: NumberFormat.integer(level.level, lang),
                title: Strings.Stats.levelXP(lang, NumberFormat.integer(data.xp, lang)), symbol: "star.fill")
            StatTile(
                value: NumberFormat.integer(data.learned, lang), title: Strings.Stats.learned(lang), symbol: "leaf.fill")
            StatTile(
                value: data.retention30.map { NumberFormat.percent($0, lang) } ?? "—",
                title: Strings.Stats.retention(lang), symbol: "brain.head.profile")
        }
    }

    private func categories(_ data: StatsData) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text(Strings.Stats.categories(lang))
                .font(Typo.headline)
                .foregroundStyle(Palette.text1)
            VStack(spacing: Space.s) {
                ForEach(data.categories) { item in
                    CategoryProgressRow(item: item)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .lCard()
    }
}

private struct CategoryProgressRow: View {
    let item: StatsData.CategoryProgress

    @Environment(AppState.self) private var appState
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    var body: some View {
        let category = appState.content.category(item.id)
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: Space.xs) {
                if let category {
                    Image(systemName: category.sfSymbol).foregroundStyle(accent.fill).frame(width: 18)
                }
                Text(category?.name(lang) ?? item.id)
                    .font(Typo.bodyEmphasis)
                    .foregroundStyle(Palette.text1)
                Spacer()
                Text(detail)
                    .font(Typo.caption)
                    .foregroundStyle(Palette.text2)
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Palette.surface2)
                    Capsule()
                        .fill(accent.fill.opacity(0.45))
                        .frame(width: proxy.size.width * fraction(item.learned))
                    Capsule()
                        .fill(accent.fill)
                        .frame(width: proxy.size.width * fraction(item.mature))
                }
            }
            .frame(height: 6)
        }
    }

    private func fraction(_ value: Int) -> Double { item.total == 0 ? 0 : Double(value) / Double(item.total) }

    private var detail: String {
        var parts = [
            Strings.Stats.learnedOf(lang, NumberFormat.integer(item.learned, lang), NumberFormat.integer(item.total, lang)),
            Strings.Stats.matureCount(lang, NumberFormat.integer(item.mature, lang)),
        ]
        if let best = item.examBest { parts.append(Strings.Stats.examScore(lang, NumberFormat.percent(best, lang))) }
        return parts.joined(separator: " · ")
    }
}

/// Shown until there is enough history to draw a trend.
struct ChartPlaceholder: View {
    @Environment(\.lang) private var lang

    var body: some View {
        VStack(spacing: Space.xs) {
            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(.system(size: 22))
                .foregroundStyle(Palette.text3)
            Text(Strings.Stats.noData(lang))
                .font(Typo.caption)
                .foregroundStyle(Palette.text3)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
