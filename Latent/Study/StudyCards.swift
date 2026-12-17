import SwiftUI

/// «Знакомство»: the full card for a new term (SPEC §5.3). Asked again a few cards later.
struct IntroCard: View {
    @Bindable var session: StudySession
    let termId: String

    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent
    @Environment(\.motionEnabled) private var motionEnabled

    var body: some View {
        if let term = session.content.terms[termId] {
            let text = term.text(lang)
            VStack(alignment: .leading, spacing: Space.l) {
                LChip(text: Strings.Study.introLabel(lang), symbol: "sparkles", tinted: true)
                TermNames(term: term, lang: lang, large: true)
                InlineText(text: text.gist, size: 19, weight: .medium)
                if session.introDeeper {
                    MarkdownView(text.deeper, size: 15)
                        .transition(.opacity)
                }
                if !text.example.isEmpty {
                    VStack(alignment: .leading, spacing: Space.xs) {
                        Text(Strings.Term.example(lang).uppercased())
                            .font(Typo.captionEmphasis)
                            .kerning(0.6)
                            .foregroundStyle(Palette.text3)
                        MarkdownView(text.example, size: 15)
                    }
                }
                HStack(spacing: Space.s) {
                    if !text.deeper.isEmpty {
                        Button {
                            withMotion(motionEnabled) { session.introDeeper.toggle() }
                        } label: {
                            Text(verbatim: Strings.Term.deeper(lang) + "  D")
                        }
                        .buttonStyle(.l(.ghost))
                    }
                    Spacer()
                    Button(Strings.Study.gotIt(lang)) { session.continueIntro() }
                        .buttonStyle(.l(.primary, size: .large))
                }
            }
            .lCard(padding: Space.xl)
        }
    }
}

/// Classic flashcard: names on the front, Space flips, 1–4 rate.
struct ClassicCard: View {
    @Bindable var session: StudySession
    let termId: String

    @Environment(\.lang) private var lang
    @Environment(\.motionEnabled) private var motionEnabled

    var body: some View {
        if let term = session.content.terms[termId] {
            VStack(spacing: Space.l) {
                ZStack {
                    front(term)
                        .opacity(session.flipped ? 0 : 1)
                    back(term)
                        .opacity(session.flipped ? 1 : 0)
                        .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                }
                .frame(maxWidth: .infinity, minHeight: 300)
                .lCard(padding: Space.xl)
                .rotation3DEffect(.degrees(session.flipped ? 180 : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.4)
                .onTapGesture {
                    withMotion(motionEnabled, Motion.flip) { session.flip() }
                }
                if session.flipped {
                    RatingBar(session: session, termId: termId)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                } else {
                    Button {
                        withMotion(motionEnabled, Motion.flip) { session.flip() }
                    } label: {
                        Text(Strings.Study.showAnswer(lang))
                    }
                    .buttonStyle(.l(.secondary, size: .large))
                    Text(Strings.Study.spaceHint(lang))
                        .font(Typo.caption)
                        .foregroundStyle(Palette.text3)
                }
            }
        }
    }

    private func front(_ term: Term) -> some View {
        VStack(spacing: Space.m) {
            if let category = session.content.category(term.categoryId) {
                LChip(text: category.name(lang), symbol: category.sfSymbol, tinted: true)
            }
            Text(term.title)
                .font(term.mono ? Typo.mono(36, weight: .bold) : .system(size: 36, weight: .bold))
                .foregroundStyle(Palette.text1)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func back(_ term: Term) -> some View {
        let text = term.text(lang)
        return VStack(alignment: .leading, spacing: Space.m) {
            TermNames(term: term, lang: lang, large: false)
            InlineText(text: text.gist, size: 17, weight: .medium)
            if !text.example.isEmpty {
                MarkdownView(text.example, size: 14)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Names, expansion and (RU UI) translation.
struct TermNames: View {
    let term: Term
    let lang: Lang
    let large: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(term.title)
                .font(large ? Typo.termTitle(mono: term.mono) : (term.mono ? Typo.mono(22, weight: .bold) : Typo.title))
                .foregroundStyle(Palette.text1)
            if let expansion = term.expansion {
                Text(expansion)
                    .font(.system(size: large ? 17 : 15, weight: .medium))
                    .foregroundStyle(Palette.text2)
            }
            if lang == .ru, let translation = term.translation {
                Text(translation)
                    .font(Typo.body)
                    .foregroundStyle(Palette.text3)
            }
        }
    }
}

/// Снова / Трудно / Хорошо / Легко with the next interval on each button.
private struct RatingBar: View {
    @Bindable var session: StudySession
    let termId: String
    @Environment(\.lang) private var lang

    var body: some View {
        // The same moment the answer will be scheduled at, so labels match and don't change on redraw.
        let now = session.previewTime
        let card = session.progress.card(termId)?.srs ?? .new(now: now)
        let preview = session.scheduler.preview(card, now: now)
        HStack(spacing: Space.s) {
            ForEach(Grade.allCases, id: \.self) { grade in
                Button {
                    session.rate(grade)
                } label: {
                    VStack(spacing: 2) {
                        Text(Strings.Study.grade(grade)(lang))
                            .font(Typo.bodyEmphasis)
                        Text(preview[grade].map { IntervalFormat.short(from: now, to: $0.due, lang) } ?? "—")
                            .font(Typo.caption)
                            .opacity(0.8)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Space.xs)
                }
                .buttonStyle(GradeButtonStyle(color: color(grade), key: grade.rawValue))
            }
        }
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

/// Tinted answer button with its key number in the corner.
struct GradeButtonStyle: ButtonStyle {
    let color: Color
    let key: Int

    func makeBody(configuration: Configuration) -> some View {
        GradeButtonBody(configuration: configuration, color: color, key: key)
    }
}

private struct GradeButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let color: Color
    let key: Int
    @State private var hovering = false

    var body: some View {
        configuration.label
            .foregroundStyle(color)
            .background(color.opacity(configuration.isPressed ? 0.28 : hovering ? 0.2 : 0.13), in: Radii.shape(Radii.m))
            .overlay(alignment: .topTrailing) {
                Text(verbatim: "\(key)")
                    .font(Typo.mono(10, weight: .semibold))
                    .foregroundStyle(color.opacity(0.7))
                    .padding(6)
            }
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .onHover { hovering = $0 }
            .contentShape(Radii.shape(Radii.m))
    }
}
