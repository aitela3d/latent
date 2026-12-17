import SwiftUI

/// Answers per day as accent-intensity squares: columns are weeks, rows are weekdays.
struct ActivityHeatmap: View {
    let activity: [String: Int]
    let day: StudyDay
    var weeks = 53
    var cell: CGFloat = 11
    var gap: CGFloat = 3

    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    var body: some View {
        let columns = grid()
        let maxCount = max(activity.values.max() ?? 0, 1)
        HStack(alignment: .top, spacing: gap) {
            ForEach(columns.indices, id: \.self) { column in
                VStack(spacing: gap) {
                    ForEach(columns[column].indices, id: \.self) { row in
                        if let date = columns[column][row] {
                            let count = activity[day.key(for: date)] ?? 0
                            RoundedRectangle(cornerRadius: 2.5)
                                .fill(color(count: count, max: maxCount))
                                .frame(width: cell, height: cell)
                                .help(tooltip(date: date, count: count))
                        } else {
                            Color.clear.frame(width: cell, height: cell)
                        }
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Strings.Stats.heatmap(lang))
    }

    /// Weeks × 7 dates ending today; days after today are empty.
    private func grid() -> [[Date?]] {
        let calendar = day.calendar
        let today = day.start(of: .now)
        let weekday = (calendar.component(.weekday, from: today) - calendar.firstWeekday + 7) % 7
        guard let lastWeekStart = calendar.date(byAdding: .day, value: -weekday, to: today) else { return [] }
        return (0..<weeks).reversed().map { back in
            (0..<7).map { offset in
                guard let start = calendar.date(byAdding: .weekOfYear, value: -back, to: lastWeekStart),
                    let date = calendar.date(byAdding: .day, value: offset, to: start), date <= today
                else { return nil }
                return date
            }
        }
    }

    private func color(count: Int, max: Int) -> Color {
        guard count > 0 else { return Palette.surface2 }
        let level = Double(count) / Double(max)
        let opacity = level > 0.75 ? 1 : level > 0.5 ? 0.75 : level > 0.25 ? 0.5 : 0.28
        return accent.fill.opacity(opacity)
    }

    private func tooltip(date: Date, count: Int) -> String {
        date.formatted(.dateTime.day().month(.abbreviated).locale(lang.locale)) + " — "
            + Strings.Count.answers(count, lang)
    }
}

/// The last seven days as a row of labelled squares (Today screen).
struct WeekStrip: View {
    let activity: [String: Int]
    let day: StudyDay

    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    var body: some View {
        let today = day.start(of: .now)
        HStack(spacing: Space.xs) {
            ForEach((0..<7).reversed(), id: \.self) { back in
                let date = day.calendar.date(byAdding: .day, value: -back, to: today) ?? today
                let count = activity[day.key(for: date)] ?? 0
                VStack(spacing: 4) {
                    RoundedRectangle(cornerRadius: 5)
                        .fill(count > 0 ? accent.fill.opacity(min(0.3 + Double(count) / 60, 1)) : Palette.surface2)
                        .frame(width: 26, height: 26)
                        .overlay {
                            if back == 0 {
                                RoundedRectangle(cornerRadius: 5).strokeBorder(accent.fill, lineWidth: 1.5)
                            }
                        }
                    Text(Strings.Stats.weekdayShort(day.calendar.component(.weekday, from: date), lang))
                        .font(Typo.caption)
                        .foregroundStyle(Palette.text3)
                }
                .help(
                    date.formatted(.dateTime.day().month(.abbreviated).locale(lang.locale)) + " — "
                        + Strings.Count.answers(count, lang))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Strings.Stats.week(lang))
    }
}
