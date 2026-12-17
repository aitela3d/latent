import SwiftUI

/// The last opened article that is not finished yet.
struct ContinueReadingCard: View {
    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(\.lang) private var lang

    var body: some View {
        let content = appState.content
        let candidate = progress.allArticleProgress().values
            .filter { $0.completedAt == nil && content.articles[$0.articleId] != nil }
            .max { $0.lastOpened < $1.lastOpened }
        if let candidate, let article = content.articles[candidate.articleId] {
            VStack(alignment: .leading, spacing: Space.s) {
                Text(Strings.Today.continueReading(lang))
                    .font(Typo.headline)
                    .foregroundStyle(Palette.text1)
                ListCard(
                    route: .article(article.id), symbol: "doc.text", title: article.text(lang).title,
                    subtitle: Strings.Reader.readPercent(lang, NumberFormat.percent(candidate.readPercent, lang)),
                    trailing: Strings.Count.minutes(article.text(lang).minutes, lang))
            }
        }
    }
}

/// One studied term per day, the same all day.
struct TermOfDayCard: View {
    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(Router.self) private var router
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    var body: some View {
        let ids = progress.introducedCards().keys.filter { appState.content.terms[$0] != nil }.sorted()
        let dayNumber = StreakCalculator.dayNumber(progress.day.key(for: .now)) ?? 0
        if !ids.isEmpty, let term = appState.content.terms[ids[(dayNumber * 7919) % ids.count]] {
            Button {
                router.open(.term(term.id))
            } label: {
                VStack(alignment: .leading, spacing: Space.xs) {
                    Label(Strings.Today.termOfDay(lang), systemImage: "sparkle")
                        .font(Typo.captionEmphasis)
                        .foregroundStyle(accent.text)
                    Text(term.title)
                        .font(term.mono ? Typo.mono(20, weight: .bold) : .system(size: 20, weight: .bold))
                        .foregroundStyle(Palette.text1)
                    if let expansion = term.expansion {
                        Text(expansion)
                            .font(Typo.caption)
                            .foregroundStyle(Palette.text2)
                    }
                    InlineText(text: term.text(lang).gist, size: 14, color: Palette.text1)
                        .lineLimit(4)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(LCardButtonStyle())
        }
    }
}

/// Learned / mature bars for the focus topics, in the owner's order.
struct FocusProgressCard: View {
    let categories: [StatsData.CategoryProgress]

    @Environment(AppState.self) private var appState
    @Environment(Router.self) private var router
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    var body: some View {
        let byId = Dictionary(categories.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        VStack(alignment: .leading, spacing: Space.s) {
            Text(Strings.Today.focus(lang))
                .font(Typo.headline)
                .foregroundStyle(Palette.text1)
            ForEach(appState.focusCategoryIds, id: \.self) { id in
                if let category = appState.content.category(id) {
                    let item = byId[id]
                    Button {
                        router.open(.category(id))
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: Space.xs) {
                                Image(systemName: category.sfSymbol).foregroundStyle(accent.fill).frame(width: 18)
                                Text(category.name(lang))
                                    .font(Typo.bodyEmphasis)
                                    .foregroundStyle(Palette.text1)
                                    .lineLimit(1)
                                Spacer()
                                Text(
                                    Strings.Stats.learnedOf(
                                        lang, NumberFormat.integer(item?.learned ?? 0, lang),
                                        NumberFormat.integer(item?.total ?? 0, lang))
                                )
                                .font(Typo.caption)
                                .foregroundStyle(Palette.text2)
                            }
                            GeometryReader { proxy in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Palette.surface2)
                                    Capsule()
                                        .fill(accent.fill)
                                        .frame(width: proxy.size.width * fraction(item))
                                }
                            }
                            .frame(height: 5)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .lCard()
    }

    private func fraction(_ item: StatsData.CategoryProgress?) -> Double {
        guard let item, item.total > 0 else { return 0 }
        return Double(item.learned) / Double(item.total)
    }
}

/// Content that failed to load is listed, never hidden (CLAUDE.md: errors in the UI, not a crash).
struct ContentIssuesCard: View {
    @Environment(AppState.self) private var appState
    @Environment(\.lang) private var lang

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Label(Strings.Content.issuesTitle(lang), systemImage: "exclamationmark.triangle")
                .font(Typo.headline)
                .foregroundStyle(Palette.again)
            Text(appState.contentFolderMissing ? Strings.Content.missingFolder(lang) : Strings.Content.issuesHint(lang))
                .font(Typo.body)
                .foregroundStyle(Palette.text2)
            ForEach(appState.content.issues.prefix(20)) { issue in
                Text(verbatim: "\(issue.file): \(issue.message)")
                    .font(Typo.mono(12))
                    .foregroundStyle(Palette.text2)
                    .textSelection(.enabled)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .lCard()
    }
}
