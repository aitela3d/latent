import SwiftUI

/// Grid of the categories (SPEC §5.4) with learned / mature progress and exam badges.
struct CategoriesView: View {
    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(Router.self) private var router
    @Environment(\.lang) private var lang
    @State private var stats: [String: StatsData.CategoryProgress] = [:]

    private let columns = [GridItem(.adaptive(minimum: 250, maximum: 400), spacing: Space.m)]

    var body: some View {
        let content = appState.content
        PageScroll(maxWidth: 1100) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(Strings.Nav.categories(lang))
                    .font(Typo.largeTitle)
                    .foregroundStyle(Palette.text1)
                Text(Strings.Categories.subtitle(lang, Strings.Count.terms(content.activeTermCount, lang)))
                    .font(Typo.body)
                    .foregroundStyle(Palette.text2)
            }
            if content.categories.isEmpty {
                LEmptyState(
                    symbol: "square.grid.2x2", title: Strings.Common.noContent(lang),
                    message: Strings.Common.noContentHint(lang))
            }
            LazyVGrid(columns: columns, alignment: .leading, spacing: Space.m) {
                ForEach(content.categories) { category in
                    Button {
                        router.push(.category(category.id))
                    } label: {
                        CategoryCard(category: category, stats: stats[category.id])
                    }
                    .buttonStyle(.lCard)
                }
            }
        }
        .task(id: progress.revision) {
            let list = progress.categoryProgress(content: appState.content)
            stats = Dictionary(list.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        }
    }
}

private struct CategoryCard: View {
    let category: Category
    let stats: StatsData.CategoryProgress?
    @Environment(AppState.self) private var appState
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    var body: some View {
        let content = appState.content
        let termCount = content.terms(in: category.id).count
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(alignment: .top) {
                CategoryIcon(symbol: category.sfSymbol)
                Spacer()
                if termCount == 0 {
                    LChip(text: Strings.Categories.soon(lang))
                } else if let best = stats?.examBest, best >= ExamBuilder.passMark {
                    ExamVerdictChip(fraction: best)
                }
            }
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(category.name(lang))
                    .font(Typo.headline)
                    .foregroundStyle(Palette.text1)
                    .lineLimit(2, reservesSpace: true)
                Text(category.description(lang))
                    .font(Typo.caption)
                    .foregroundStyle(Palette.text2)
                    .lineLimit(2, reservesSpace: true)
            }
            Text(counts(termCount))
                .font(Typo.caption)
                .foregroundStyle(Palette.text3)
            if let stats, stats.total > 0 {
                VStack(alignment: .leading, spacing: 4) {
                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Palette.surface2)
                            Capsule()
                                .fill(accent.fill.opacity(0.45))
                                .frame(width: proxy.size.width * Double(stats.learned) / Double(stats.total))
                            Capsule()
                                .fill(accent.fill)
                                .frame(width: proxy.size.width * Double(stats.mature) / Double(stats.total))
                        }
                    }
                    .frame(height: 5)
                    Text(
                        Strings.Categories.progress(
                            lang, NumberFormat.percent(Double(stats.learned) / Double(stats.total), lang),
                            NumberFormat.percent(Double(stats.mature) / Double(stats.total), lang)))
                        .font(Typo.caption)
                        .foregroundStyle(Palette.text2)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func counts(_ termCount: Int) -> String {
        let content = appState.content
        var parts = [Strings.Count.terms(termCount, lang)]
        let articles = content.articles(in: category.id).count
        let diagrams = content.diagrams(in: category.id).count
        if articles > 0 { parts.append(Strings.Count.articles(articles, lang)) }
        if diagrams > 0 { parts.append(Strings.Count.diagrams(diagrams, lang)) }
        return parts.joined(separator: " · ")
    }
}
