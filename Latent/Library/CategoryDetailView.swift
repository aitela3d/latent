import SwiftUI

/// Category page: header + tabs Термины / Статьи / Схемы / Экзамен (SPEC §5.4).
/// State chips, state filter, «В фокус» and «Учить сейчас» arrive with the study engine (A2).
struct CategoryDetailView: View {
    let categoryId: String

    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(StudyCoordinator.self) private var study
    @Environment(Router.self) private var router
    @Environment(\.lang) private var lang
    @State private var tab: Tab = .terms

    enum Tab: Hashable { case terms, articles, diagrams, exam }

    var body: some View {
        if let category = appState.content.category(categoryId) {
            PageScroll(maxWidth: 900) {
                header(category)
                ForEach(appState.content.tracks.filter { $0.categoryId == category.id }) { TrackCard(track: $0) }
                LTabs(
                    options: [
                        LSegmentOption(value: Tab.terms, title: Strings.Categories.tabTerms(lang)),
                        LSegmentOption(value: Tab.articles, title: Strings.Categories.tabArticles(lang)),
                        LSegmentOption(value: Tab.diagrams, title: Strings.Categories.tabDiagrams(lang)),
                        LSegmentOption(value: Tab.exam, title: Strings.Categories.tabExam(lang)),
                    ], selection: $tab)
                switch tab {
                case .terms: CategoryTermsTab(category: category)
                case .articles: CategoryArticlesTab(categoryId: category.id)
                case .diagrams: CategoryDiagramsTab(categoryId: category.id)
                case .exam:
                    VStack(spacing: Space.s) {
                        ForEach(ExamBuilder.scopes(for: category, content: appState.content)) { scope in
                            ExamScopeRow(scope: scope)
                        }
                    }
                }
            }
            .remembers("tab", $tab)
        } else {
            LEmptyState(
                symbol: "questionmark.folder", title: Strings.Common.notFound(lang),
                message: Strings.Common.notFoundHint(lang))
        }
    }

    private func header(_ category: Category) -> some View {
        HStack(alignment: .top, spacing: Space.m) {
            CategoryIcon(symbol: category.sfSymbol, size: 56)
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(category.name(lang))
                    .font(Typo.largeTitle)
                    .foregroundStyle(Palette.text1)
                Text(category.description(lang))
                    .font(Typo.body)
                    .foregroundStyle(Palette.text2)
                    .fixedSize(horizontal: false, vertical: true)
                if !appState.content.terms(in: category.id).isEmpty {
                    HStack(spacing: Space.s) {
                        Button {
                            study.start(app: appState, progress: progress, scope: category.id)
                            router.go(.study)
                        } label: {
                            Label(Strings.Study.startCategory(lang), systemImage: "play.fill")
                        }
                        .buttonStyle(.l(.primary, size: .small))
                        let inFocus = appState.focusCategoryIds.contains(category.id)
                        Button {
                            if inFocus {
                                appState.focusCategoryIds.removeAll { $0 == category.id }
                            } else {
                                appState.focusCategoryIds.append(category.id)
                            }
                        } label: {
                            Label(
                                Strings.Categories.focus(lang),
                                systemImage: inFocus ? "checkmark.circle.fill" : "plus.circle")
                        }
                        .buttonStyle(.l(inFocus ? .secondary : .ghost, size: .small))
                    }
                    .padding(.top, Space.xs)
                }
            }
        }
    }
}

// MARK: - Terms

private struct CategoryTermsTab: View {
    let category: Category

    @Environment(AppState.self) private var appState
    @Environment(\.lang) private var lang
    @State private var level = 0
    @State private var alphabetical = false

    var body: some View {
        let content = appState.content
        let groups = category.subcategories.compactMap { sub -> (Subcategory, [Term])? in
            let terms = filtered(content.terms(in: category.id, sub.id))
            return terms.isEmpty ? nil : (sub, terms)
        }
        VStack(alignment: .leading, spacing: Space.l) {
            HStack {
                LSegmented(
                    options: [LSegmentOption(value: 0, title: Strings.Categories.allLevels(lang))]
                        + (1...3).map { LSegmentOption(value: $0, title: Strings.Term.level($0)(lang)) },
                    selection: $level, size: .small)
                Spacer()
                LSegmented(
                    options: [
                        LSegmentOption(value: false, title: Strings.Categories.sortCurriculum(lang)),
                        LSegmentOption(value: true, title: Strings.Categories.sortAlphabet(lang)),
                    ], selection: $alphabetical, size: .small)
            }
            if content.terms(in: category.id).isEmpty {
                LEmptyState(
                    symbol: "text.book.closed", title: Strings.Categories.noTerms(lang),
                    message: Strings.Categories.noTermsHint(lang))
            } else if groups.isEmpty {
                LEmptyState(
                    symbol: "line.3.horizontal.decrease", title: Strings.Categories.noMatches(lang), message: "")
            } else {
                ForEach(groups, id: \.0.id) { sub, terms in
                    VStack(alignment: .leading, spacing: Space.xs) {
                        HStack(spacing: Space.xs) {
                            Text(sub.name(lang).uppercased())
                                .font(Typo.captionEmphasis)
                                .kerning(0.6)
                                .foregroundStyle(Palette.text3)
                            Text(verbatim: NumberFormat.integer(terms.count, lang))
                                .font(Typo.caption)
                                .foregroundStyle(Palette.text3)
                        }
                        .padding(.leading, Space.xxs)
                        VStack(spacing: 0) {
                            ForEach(Array(terms.enumerated()), id: \.element.id) { index, term in
                                if index > 0 { LDivider().padding(.horizontal, Space.s) }
                                TermRow(term: term)
                            }
                        }
                        .lCard(padding: Space.xxs)
                    }
                }
            }
        }
        .remembers("level", $level)
        .remembers("alphabetical", $alphabetical)
    }

    private func filtered(_ terms: [Term]) -> [Term] {
        let byLevel = level == 0 ? terms : terms.filter { $0.level == level }
        guard alphabetical else { return byLevel }
        return byLevel.sorted { $0.primaryName.localizedCaseInsensitiveCompare($1.primaryName) == .orderedAscending }
    }
}

/// Names, small expansion, level dots. Opens the term page.
struct TermRow: View {
    let term: Term

    @Environment(Router.self) private var router
    @Environment(ProgressStore.self) private var progress
    @Environment(\.lang) private var lang
    @State private var hovering = false

    var body: some View {
        let _ = progress.revision
        Button {
            router.push(.term(term.id))
        } label: {
            HStack(spacing: Space.m) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(term.title)
                        .font(term.mono ? Typo.mono(14, weight: .semibold) : Typo.bodyEmphasis)
                        .foregroundStyle(Palette.text1)
                    if let subtitle = term.expansion ?? (lang == .ru ? term.translation : nil) {
                        Text(subtitle)
                            .font(Typo.caption)
                            .foregroundStyle(Palette.text3)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: Space.m)
                TermStatusChip(status: TermStatus(progress.card(term.id)))
                LevelDots(level: term.level)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Palette.text3)
            }
            .padding(.horizontal, Space.s)
            .padding(.vertical, Space.s)
            .background(hovering ? Palette.hover : .clear, in: Radii.shape(Radii.m))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .motion(Motion.fade, value: hovering)
        .accessibilityLabel(term.title)
        .accessibilityValue(Strings.Term.level(term.level)(lang))
    }
}

// MARK: - Articles & diagrams

private struct CategoryArticlesTab: View {
    let categoryId: String
    @Environment(AppState.self) private var appState
    @Environment(\.lang) private var lang

    var body: some View {
        let articles = appState.content.articles(in: categoryId)
        if articles.isEmpty {
            LEmptyState(symbol: "doc.text", title: Strings.Categories.noArticles(lang), message: "")
        } else {
            VStack(spacing: Space.s) {
                ForEach(articles) { article in
                    ListCard(
                        route: .article(article.id), symbol: "doc.text", title: article.text(lang).title,
                        subtitle: article.text(lang).summary,
                        trailing: Strings.Count.minutes(article.text(lang).minutes, lang))
                }
            }
        }
    }
}

private struct CategoryDiagramsTab: View {
    let categoryId: String
    @Environment(AppState.self) private var appState
    @Environment(\.lang) private var lang

    var body: some View {
        let diagrams = appState.content.diagrams(in: categoryId)
        if diagrams.isEmpty {
            LEmptyState(
                symbol: "point.3.filled.connected.trianglepath.dotted", title: Strings.Categories.noDiagrams(lang),
                message: "")
        } else {
            VStack(spacing: Space.s) {
                ForEach(diagrams) { diagram in
                    ListCard(
                        route: .diagram(diagram.id), symbol: "point.3.filled.connected.trianglepath.dotted",
                        title: diagram.title(lang), subtitle: diagram.caption(lang), trailing: nil)
                }
            }
        }
    }
}

/// A card row that opens a route: articles, diagrams, search results.
struct ListCard: View {
    let route: Route
    let symbol: String
    let title: String
    let subtitle: String
    let trailing: String?

    @Environment(Router.self) private var router
    @Environment(\.accent) private var accent

    var body: some View {
        Button {
            router.push(route)
        } label: {
            HStack(spacing: Space.m) {
                Image(systemName: symbol)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(accent.fill)
                    .frame(width: 36, height: 36)
                    .background(accent.tint, in: Radii.shape(Radii.s))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(Typo.bodyEmphasis)
                        .foregroundStyle(Palette.text1)
                    Text(subtitle)
                        .font(Typo.caption)
                        .foregroundStyle(Palette.text2)
                        .lineLimit(2)
                }
                Spacer(minLength: Space.m)
                if let trailing {
                    Text(trailing)
                        .font(Typo.caption)
                        .foregroundStyle(Palette.text3)
                }
            }
        }
        .buttonStyle(LCardButtonStyle(padding: Space.s))
    }
}

/// Новый / Учу / Знаю / Освоен (SPEC §5.4). «Освоен» = review with stability ≥ 21 days.
enum TermStatus: Sendable {
    case new, learning, known, mastered

    static let matureDays = 21.0

    init(_ card: StudyCard?) {
        guard let card else {
            self = .new
            return
        }
        switch card.state {
        case .new: self = .new
        case .learning, .relearning: self = .learning
        case .review: self = card.stability >= Self.matureDays ? .mastered : .known
        }
    }

    var title: LText {
        switch self {
        case .new: Strings.Categories.statusNew
        case .learning: Strings.Categories.statusLearning
        case .known: Strings.Categories.statusKnown
        case .mastered: Strings.Categories.statusMastered
        }
    }
}

struct TermStatusChip: View {
    let status: TermStatus
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    var body: some View {
        if status != .new {
            Text(status.title(lang))
                .font(Typo.captionEmphasis)
                .foregroundStyle(color)
                .padding(.horizontal, Space.xs)
                .frame(height: 20)
                .background(color.opacity(0.14), in: Capsule())
        }
    }

    private var color: Color {
        switch status {
        case .new: Palette.text3
        case .learning: Palette.hard
        case .known: accent.text
        case .mastered: Palette.good
        }
    }
}
