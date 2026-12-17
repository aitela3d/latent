import SwiftUI

/// Section «Статьи» (SPEC §5.6): by category, with reading time and read state.
struct ArticlesView: View {
    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(\.lang) private var lang

    var body: some View {
        let _ = progress.revision
        let content = appState.content
        let groups = content.categories.compactMap { category -> (Category, [Article])? in
            let articles = content.articles(in: category.id)
            return articles.isEmpty ? nil : (category, articles)
        }
        let read = progress.allArticleProgress()
        PageScroll(maxWidth: 900) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(Strings.Nav.articles(lang))
                    .font(Typo.largeTitle)
                    .foregroundStyle(Palette.text1)
                Text(Strings.Count.articles(content.articles.count, lang))
                    .font(Typo.body)
                    .foregroundStyle(Palette.text2)
            }
            if groups.isEmpty {
                LEmptyState(
                    symbol: "doc.text", title: Strings.Reader.noArticles(lang), message: Strings.Reader.noArticlesHint(lang))
            }
            ForEach(groups, id: \.0.id) { category, articles in
                VStack(alignment: .leading, spacing: Space.s) {
                    Label(category.name(lang).uppercased(), systemImage: category.sfSymbol)
                        .font(Typo.captionEmphasis)
                        .kerning(0.6)
                        .foregroundStyle(Palette.text3)
                    ForEach(articles) { article in
                        ArticleRow(article: article, progress: read[article.id])
                    }
                }
            }
        }
    }
}

private struct ArticleRow: View {
    let article: Article
    let progress: ArticleProgress?

    @Environment(Router.self) private var router
    @Environment(\.lang) private var lang

    var body: some View {
        let text = article.text(lang)
        Button {
            router.push(.article(article.id))
        } label: {
            HStack(spacing: Space.m) {
                ArticleCover(categoryId: article.categoryId, height: 64)
                    .frame(width: 96)
                VStack(alignment: .leading, spacing: 4) {
                    Text(text.title)
                        .font(Typo.headline)
                        .foregroundStyle(Palette.text1)
                        .lineLimit(2)
                    Text(text.summary)
                        .font(Typo.caption)
                        .foregroundStyle(Palette.text2)
                        .lineLimit(2)
                    HStack(spacing: Space.s) {
                        Text(Strings.Reader.minutes(lang, NumberFormat.integer(text.minutes, lang)))
                        if let state {
                            Text(verbatim: "·")
                            Text(state)
                        }
                    }
                    .font(Typo.caption)
                    .foregroundStyle(Palette.text3)
                }
                Spacer(minLength: 0)
                if progress?.completedAt != nil {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Palette.good)
                        .accessibilityLabel(Strings.Reader.read(lang))
                }
            }
        }
        .buttonStyle(LCardButtonStyle(padding: Space.s))
    }

    private var state: String? {
        guard let progress else { return nil }
        if progress.completedAt != nil { return Strings.Reader.read(lang) }
        guard progress.readPercent >= 0.05 else { return nil }
        return Strings.Reader.readPercent(lang, NumberFormat.percent(progress.readPercent, lang))
    }
}
