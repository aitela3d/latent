import SwiftUI

/// Section «Достижения»: level + XP, streak, and every badge (locked ones grey).
struct AchievementsView: View {
    @Environment(ProgressStore.self) private var progress
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    var body: some View {
        let _ = progress.revision
        let unlocked = progress.unlockedAchievements()
        let xp = progress.totalXP()
        let level = LevelCurve.progress(for: xp)
        let streak = progress.streak()
        PageScroll(maxWidth: 1000) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(Strings.Nav.achievements(lang))
                    .font(Typo.largeTitle)
                    .foregroundStyle(Palette.text1)
                Text(
                    Strings.Motivation.achievementsCount(
                        lang, NumberFormat.integer(unlocked.count, lang), NumberFormat.integer(Achievement.all.count, lang))
                )
                .font(Typo.body)
                .foregroundStyle(Palette.text2)
            }
            HStack(spacing: Space.m) {
                LevelCard(level: level.level, inLevel: level.inLevel, span: level.span, total: xp)
                StatTile(
                    value: Strings.Count.days(streak.current, lang),
                    title: Strings.Motivation.streak(lang) + " · "
                        + (streak.todayCounted ? Strings.Motivation.todayCounted(lang) : Strings.Motivation.todayNotCounted(lang)),
                    symbol: "flame.fill")
                StatTile(
                    value: Strings.Count.days(streak.best, lang), title: Strings.Motivation.bestStreak(lang),
                    symbol: "trophy.fill")
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: Space.m)], spacing: Space.m) {
                ForEach(Achievement.all) { achievement in
                    AchievementCard(achievement: achievement, unlockedAt: unlocked[achievement.id])
                }
            }
        }
    }
}

private struct LevelCard: View {
    let level: Int
    let inLevel: Int
    let span: Int
    let total: Int

    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            HStack(alignment: .firstTextBaseline) {
                Text(Strings.Motivation.level(lang, NumberFormat.integer(level, lang)))
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(Palette.text1)
                    .contentTransition(.numericText(value: Double(level)))
                Spacer()
                Text(Strings.Motivation.xp(lang, NumberFormat.integer(total, lang)))
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(Palette.text2)
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Palette.surface2)
                    Capsule()
                        .fill(accent.fill)
                        .frame(width: max(proxy.size.width * Double(inLevel) / Double(max(span, 1)), 6))
                }
            }
            .frame(height: 8)
            Text(
                Strings.Motivation.toNextLevel(
                    lang, NumberFormat.integer(max(span - inLevel, 0), lang), NumberFormat.integer(level + 1, lang))
            )
            .font(Typo.caption)
            .foregroundStyle(Palette.text3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .lCard()
    }
}

private struct AchievementCard: View {
    let achievement: Achievement
    let unlockedAt: Date?

    @Environment(\.lang) private var lang

    var body: some View {
        HStack(spacing: Space.s) {
            LBadge(symbol: achievement.symbol, unlocked: unlockedAt != nil, size: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(achievement.title(lang))
                    .font(Typo.headline)
                    .foregroundStyle(unlockedAt != nil ? Palette.text1 : Palette.text2)
                Text(achievement.detail(lang))
                    .font(Typo.caption)
                    .foregroundStyle(Palette.text2)
                    .fixedSize(horizontal: false, vertical: true)
                Text(status)
                    .font(Typo.caption)
                    .foregroundStyle(Palette.text3)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .lCard(padding: Space.s)
        .accessibilityElement(children: .combine)
    }

    private var status: String {
        guard let unlockedAt else { return Strings.Motivation.locked(lang) }
        return Strings.Motivation.unlockedOn(
            lang, unlockedAt.formatted(.dateTime.day().month(.abbreviated).year().locale(lang.locale)))
    }
}
