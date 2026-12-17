import SwiftUI

/// The term page (SPEC §5.5): header, badges, depth switcher Суть · Глубже · К ядру, then sections.
/// Actions (study, favourite, note) live in `TermActions`; «Объяснить через ИИ» joins with OpenRouter (A5).
struct TermDetailView: View {
    let termId: String

    @Environment(AppState.self) private var appState
    @Environment(\.lang) private var lang
    @Environment(\.motionEnabled) private var motionEnabled
    @State private var depth: Depth = .gist
    @State private var peek = false
    @FocusState private var focused: Bool

    enum Depth: Hashable, CaseIterable {
        case gist, deeper, core

        var title: LText {
            switch self {
            case .gist: Strings.Term.gist
            case .deeper: Strings.Term.deeper
            case .core: Strings.Term.core
            }
        }
    }

    var body: some View {
        if let term = appState.content.terms[termId] {
            let contentLang = peek ? lang.other : lang
            PageScroll(maxWidth: 760, spacing: Space.xl) {
                TermHeader(term: term, contentLang: contentLang, peek: $peek)
                TermActions(term: term)
                depthBlock(term, contentLang)
                TermSections(term: term, contentLang: contentLang)
            }
            .focusable()
            .focusEffectDisabled()
            .focused($focused)
            .onAppear {
                focused = true
                appState.noteViewed(term.id)
            }
            .onKeyPress(phases: .down) { press in
                // Only while the page itself has focus: typing D in the note must stay text.
                guard focused, press.modifiers.isEmpty, ["d", "в"].contains(press.characters.lowercased()) else {
                    return .ignored
                }
                goDeeper(term)
                return .handled
            }
        } else {
            LEmptyState(
                symbol: "questionmark.text.page", title: Strings.Common.notFound(lang),
                message: Strings.Common.notFoundHint(lang))
        }
    }

    private func depths(_ term: Term) -> [Depth] {
        // Own terms may leave Глубже / К ядру empty; bundled terms always have Глубже.
        [.gist] + (term.ru.deeper.isEmpty ? [] : [.deeper]) + (term.ru.core == nil ? [] : [.core])
    }

    private func goDeeper(_ term: Term) {
        let available = depths(term)
        let index = available.firstIndex(of: depth) ?? 0
        withMotion(motionEnabled) { depth = available[(index + 1) % available.count] }
    }

    private func depthBlock(_ term: Term, _ contentLang: Lang) -> some View {
        let text = term.text(contentLang)
        return VStack(alignment: .leading, spacing: Space.s) {
            HStack {
                LSegmented(
                    options: depths(term).map { LSegmentOption(value: $0, title: $0.title(lang)) },
                    selection: $depth, accented: true)
                Spacer()
                Text(Strings.Term.depthHint(lang))
                    .font(Typo.caption)
                    .foregroundStyle(Palette.text3)
            }
            Group {
                switch depth {
                case .gist:
                    InlineText(text: text.gist, size: 19, weight: .medium)
                case .deeper:
                    MarkdownView(text.deeper, size: 15)
                case .core:
                    MarkdownView(text.core ?? Strings.Term.noCore(lang), size: 15)
                }
            }
            .id(depth)
            .transition(.opacity)
            .frame(maxWidth: .infinity, alignment: .leading)
            .lCard(padding: Space.l)
        }
        .motion(Motion.spring, value: depth)
    }
}

private struct TermHeader: View {
    let term: Term
    let contentLang: Lang
    @Binding var peek: Bool

    @Environment(AppState.self) private var appState
    @Environment(\.lang) private var lang

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            HStack(alignment: .top, spacing: Space.m) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(term.title)
                        .font(Typo.termTitle(mono: term.mono))
                        .foregroundStyle(Palette.text1)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                    if let expansion = term.expansion {
                        Text(expansion)
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(Palette.text2)
                    }
                    if contentLang == .ru, let translation = term.translation {
                        Text(translation)
                            .font(Typo.body)
                            .foregroundStyle(Palette.text3)
                    }
                }
                Spacer(minLength: Space.m)
                peekButton
            }
            badges
        }
    }

    private var peekButton: some View {
        Button {
            peek.toggle()
        } label: {
            HStack(spacing: Space.xxs) {
                Image(systemName: "character.bubble")
                Text(verbatim: lang.other.rawValue.uppercased())
            }
        }
        .buttonStyle(.l(peek ? .primary : .secondary, size: .small))
        .help(peek ? Strings.Term.peeking(lang) : Strings.Term.peek(lang))
        .accessibilityLabel(Strings.Term.peek(lang))
        .accessibilityAddTraits(peek ? .isSelected : [])
    }

    private var badges: some View {
        FlowLayout(spacing: Space.xs) {
            if let category = appState.content.category(term.categoryId) {
                LChip(text: category.name(lang), symbol: category.sfSymbol, tinted: true)
            }
            HStack(spacing: Space.xs) {
                LevelDots(level: term.level)
                Text(Strings.Term.level(term.level)(lang))
                    .font(Typo.captionEmphasis)
                    .foregroundStyle(Palette.text2)
            }
            .padding(.horizontal, Space.xs)
            .frame(height: 22)
            .background(Palette.surface2, in: Capsule())
            if term.volatility == .volatile, let asOf = term.asOf {
                LChip(
                    text: Strings.Term.volatile(lang, NumberFormat.monthYear(asOf, lang)), symbol: "clock.arrow.circlepath")
            }
            if term.isFallback(contentLang) {
                LChip(text: "RU", symbol: "exclamationmark.circle")
                    .help(Strings.Term.fallbackBadge(lang))
            }
        }
    }
}
