import Charts
import SwiftUI

/// A titled card around a chart.
struct ChartCard<Content: View>: View {
    let title: String
    var height: CGFloat = 170
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text(title)
                .font(Typo.headline)
                .foregroundStyle(Palette.text1)
            content()
                .frame(height: height)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .lCard()
    }
}

/// Grows chart values from zero once, respecting the motion setting.
private struct GrowIn: ViewModifier {
    @Binding var shown: Bool
    @Environment(\.motionEnabled) private var motionEnabled

    func body(content: Content) -> some View {
        content.onAppear {
            guard !shown else { return }
            withMotion(motionEnabled, .easeOut(duration: 0.7)) { shown = true }
        }
    }
}

private extension View {
    func growIn(_ shown: Binding<Bool>) -> some View { modifier(GrowIn(shown: shown)) }

    func chartStyle(_ lang: Lang) -> some View {
        self
            .environment(\.locale, lang.locale)
            .chartLegend(.hidden)
            .font(Typo.caption)
            .foregroundStyle(Palette.text3)
    }
}

struct ReviewsChart: View {
    let days: [StatsData.DayCount]
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent
    @State private var shown = false

    var body: some View {
        Chart(days) { day in
            BarMark(
                x: .value("day", day.day, unit: .day), y: .value("count", shown ? day.review : 0))
            .foregroundStyle(accent.fill.opacity(0.45))
            BarMark(x: .value("day", day.day, unit: .day), y: .value("count", shown ? day.new : 0))
                .foregroundStyle(accent.fill)
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: 7)) { _ in
                AxisValueLabel(format: .dateTime.day().month(.abbreviated))
            }
        }
        .chartStyle(lang)
        .growIn($shown)
    }
}

/// Legend chips: colour + label.
struct ChartLegend: View {
    let items: [(Color, String)]

    var body: some View {
        HStack(spacing: Space.m) {
            ForEach(items.indices, id: \.self) { index in
                HStack(spacing: Space.xxs) {
                    RoundedRectangle(cornerRadius: 2).fill(items[index].0).frame(width: 10, height: 10)
                    Text(items[index].1).font(Typo.caption).foregroundStyle(Palette.text2)
                }
            }
        }
    }
}

struct ForecastChart: View {
    let points: [StatsData.Point]
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent
    @State private var shown = false

    var body: some View {
        Chart(points) { point in
            BarMark(x: .value("day", point.date, unit: .day), y: .value("due", shown ? point.value : 0))
                .foregroundStyle(accent.fill.opacity(0.8))
                .cornerRadius(3)
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: 3)) { _ in
                AxisValueLabel(format: .dateTime.day().month(.abbreviated))
            }
        }
        .chartStyle(lang)
        .growIn($shown)
    }
}

struct WeeklyMinutesChart: View {
    let points: [StatsData.Point]
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent
    @State private var shown = false

    var body: some View {
        Chart(points) { point in
            BarMark(x: .value("week", point.date, unit: .weekOfYear), y: .value("minutes", shown ? point.value : 0))
                .foregroundStyle(accent.fill.opacity(0.8))
                .cornerRadius(3)
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .weekOfYear, count: 2)) { _ in
                AxisValueLabel(format: .dateTime.day().month(.abbreviated))
            }
        }
        .chartStyle(lang)
        .growIn($shown)
    }
}

struct ButtonsChart: View {
    let buttons: [Grade: Int]
    @Environment(\.lang) private var lang
    @State private var shown = false

    var body: some View {
        let grades: [Grade] = [.again, .hard, .good, .easy]
        Chart(grades, id: \.self) { grade in
            BarMark(x: .value("count", shown ? buttons[grade] ?? 0 : 0), y: .value("grade", Strings.Study.grade(grade)(lang)))
                .foregroundStyle(color(grade))
                .cornerRadius(3)
                .annotation(position: .trailing) {
                    Text(NumberFormat.integer(buttons[grade] ?? 0, lang))
                        .font(Typo.caption)
                        .foregroundStyle(Palette.text2)
                }
        }
        .chartXAxis(.hidden)
        .chartStyle(lang)
        .growIn($shown)
    }

    private func color(_ grade: Grade) -> Color {
        switch grade {
        case .again: Palette.again
        case .hard: Palette.hard
        case .good: Palette.good
        case .easy: Palette.easy
        }
    }
}

struct RetentionChart: View {
    let points: [StatsData.Point]
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    var body: some View {
        Chart(points) { point in
            LineMark(x: .value("week", point.date, unit: .weekOfYear), y: .value("retention", point.value))
                .foregroundStyle(accent.fill)
                .interpolationMethod(.catmullRom)
            PointMark(x: .value("week", point.date, unit: .weekOfYear), y: .value("retention", point.value))
                .foregroundStyle(accent.fill)
                .symbolSize(30)
        }
        .chartYScale(domain: 0.5...1)
        .chartYAxis {
            AxisMarks(values: [0.5, 0.75, 1]) { value in
                AxisGridLine().foregroundStyle(Palette.stroke)
                AxisValueLabel { Text(NumberFormat.percent(value.as(Double.self) ?? 0, lang)) }
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .weekOfYear, count: 2)) { _ in
                AxisValueLabel(format: .dateTime.day().month(.abbreviated))
            }
        }
        .chartStyle(lang)
    }
}

struct StatesDonut: View {
    let states: StatsData.States
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent
    @State private var shown = false

    var body: some View {
        let slices: [(String, Int, Color)] = [
            (Strings.Stats.stateNew(lang), states.new, Palette.strokeStrong),
            (Strings.Stats.stateLearning(lang), states.learning, Palette.hard),
            (Strings.Stats.stateYoung(lang), states.young, accent.fill.opacity(0.5)),
            (Strings.Stats.stateMature(lang), states.mature, accent.fill),
        ]
        HStack(spacing: Space.l) {
            Chart(slices.indices, id: \.self) { index in
                SectorMark(
                    angle: .value("count", shown ? max(slices[index].1, 0) : (index == 0 ? 1 : 0)),
                    innerRadius: .ratio(0.62), angularInset: 1.5
                )
                .cornerRadius(3)
                .foregroundStyle(slices[index].2)
            }
            .chartLegend(.hidden)
            .frame(width: 150)
            .growIn($shown)
            VStack(alignment: .leading, spacing: Space.xs) {
                ForEach(slices.indices, id: \.self) { index in
                    HStack(spacing: Space.xs) {
                        RoundedRectangle(cornerRadius: 3).fill(slices[index].2).frame(width: 12, height: 12)
                        Text(slices[index].0).font(Typo.body).foregroundStyle(Palette.text2)
                        Spacer(minLength: Space.s)
                        Text(NumberFormat.integer(slices[index].1, lang))
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(Palette.text1)
                            .contentTransition(.numericText(value: Double(slices[index].1)))
                    }
                }
            }
        }
    }
}
