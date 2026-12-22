import SwiftUI

/// Sidebar + top bar + the current screen.
struct MainShell: View {
    @Environment(Router.self) private var router

    var body: some View {
        HStack(spacing: 0) {
            SidebarView()
            Rectangle()
                .fill(Palette.stroke)
                .frame(width: Layout.strokeWidth)
            VStack(spacing: 0) {
                TopBar()
                ProblemBanner()
                ScreenHost()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(Palette.background)
        }
        .ignoresSafeArea(edges: .top)
        .overlay { LToastOverlay() }
        .overlay { MotivationOverlay() }
        .overlay {
            if router.isSearchPresented {
                SearchOverlay()
                    .transition(.opacity)
            }
        }
        .motion(Motion.fade, value: router.isSearchPresented)
        .environment(
            \.openURL,
            OpenURLAction { url in
                guard url.scheme == MarkdownLite.termScheme, let id = url.host() else { return .systemAction }
                router.push(.term(id))
                return .handled
            })
    }
}

/// Back button, breadcrumb and the search entry point. Lives in the title-bar strip.
private struct TopBar: View {
    @Environment(Router.self) private var router
    @Environment(AppState.self) private var appState
    @Environment(\.lang) private var lang

    var body: some View {
        HStack(spacing: Space.xs) {
            if router.canGoBack {
                Button {
                    router.back()
                } label: {
                    Image(systemName: "chevron.left")
                }
                .buttonStyle(.lIcon)
                .help(Strings.Common.back(lang) + " (⌘[)")
                .accessibilityLabel(Strings.Common.back(lang))
                .transition(.opacity)
            }
            Text(breadcrumb)
                .font(Typo.captionEmphasis)
                .foregroundStyle(Palette.text3)
                .lineLimit(1)
            Spacer()
            Button {
                router.isSearchPresented = true
            } label: {
                HStack(spacing: Space.xs) {
                    Image(systemName: "magnifyingglass")
                    Text(Strings.Common.search(lang))
                    Text(verbatim: "⌘K")
                        .font(Typo.mono(11))
                        .foregroundStyle(Palette.text3)
                }
            }
            .buttonStyle(.l(.secondary, size: .small))
            .accessibilityLabel(Strings.Common.search(lang))
        }
        .padding(.horizontal, Space.m)
        .frame(height: SidebarView.topInset)
        .motion(Motion.fade, value: router.canGoBack)
    }

    private var breadcrumb: String {
        var parts = [router.section.title(lang)]
        if let route = router.current, let title = title(of: route) {
            parts.append(title)
        }
        return parts.joined(separator: "  ›  ")
    }

    private func title(of route: Route) -> String? {
        let content = appState.content
        switch route {
        case .category(let id): return content.category(id)?.name(lang)
        case .track(let id): return content.track(id)?.name(lang)
        case .term(let id): return content.terms[id]?.title
        case .article(let id): return content.articles[id]?.text(lang).title
        case .diagram(let id): return content.diagrams[id]?.title(lang)
        case .editTerm(let id): return id == nil ? Strings.Library.newTerm(lang) : Strings.Library.editTerm(lang)
        }
    }
}

/// Shows the root of the selected section or the pushed screen, with a soft transition.
private struct ScreenHost: View {
    @Environment(Router.self) private var router

    var body: some View {
        ZStack {
            screen
                .environment(\.screenKey, router.screenKey)
                .id(router.screenKey)
                .transition(
                    .asymmetric(
                        insertion: .opacity.combined(with: .offset(y: Motion.screenSlide)),
                        removal: .opacity))
        }
        .motion(Motion.spring, value: router.screenKey)
    }

    @ViewBuilder private var screen: some View {
        switch router.current {
        case .none: SectionRoot(section: router.section)
        case .category(let id): CategoryDetailView(categoryId: id)
        case .track(let id): TrackDetailView(trackId: id)
        case .term(let id): TermDetailView(termId: id)
        case .article(let id): ArticleReaderView(articleId: id)
        case .diagram(let id): DiagramDetailView(diagramId: id)
        case .editTerm(let id): TermEditorView(termId: id)
        }
    }
}

private struct SectionRoot: View {
    let section: AppSection

    var body: some View {
        switch section {
        case .today: TodayView()
        case .categories: CategoriesView()
        case .study: StudyView()
        case .articles: ArticlesView()
        case .diagrams: DiagramLibraryView()
        case .achievements: AchievementsView()
        case .stats: StatsView()
        case .exams: ExamsView()
        case .library: LibraryView()
        case .settings: SettingsView()
        }
    }
}

/// Shown when the progress database can't be opened or saved.
private struct ProblemBanner: View {
    @Environment(ProgressStore.self) private var progress
    @Environment(\.lang) private var lang

    var body: some View {
        if let problem = progress.problem {
            Label(text(problem), systemImage: "exclamationmark.triangle.fill")
                .font(Typo.captionEmphasis)
                .foregroundStyle(Palette.text1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Space.l)
                .padding(.vertical, Space.xs)
                .background(Palette.hard.opacity(0.18))
        }
    }

    private func text(_ problem: ProgressStore.Problem) -> String {
        switch problem {
        case .openFailed: Strings.Backup.openFailed(lang)
        case .saveFailed: Strings.Backup.saveFailed(lang)
        }
    }
}
