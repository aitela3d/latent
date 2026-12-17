import SwiftUI

/// Quiz (term ⇄ gist) and Expansion: four options, keys 1–4, feedback, then «Дальше».
struct QuizCard: View {
    @Bindable var session: StudySession
    let question: QuizQuestion

    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    var body: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            Text(title.uppercased())
                .font(Typo.captionEmphasis)
                .kerning(0.6)
                .foregroundStyle(Palette.text3)
            Group {
                if question.kind == .gistToTerm {
                    Text(question.prompt)
                        .font(.system(size: 19, weight: .medium))
                } else {
                    Text(question.prompt)
                        .font(question.promptIsMono ? Typo.mono(32, weight: .bold) : .system(size: 32, weight: .bold))
                }
            }
            .foregroundStyle(Palette.text1)
            .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: Space.s) {
                ForEach(Array(question.options.enumerated()), id: \.offset) { index, option in
                    Button {
                        session.choose(index)
                    } label: {
                        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                            Text(verbatim: "\(index + 1)")
                                .font(Typo.mono(12, weight: .semibold))
                                .foregroundStyle(Palette.text3)
                            Text(option)
                                .font(question.kind == .gistToTerm ? Typo.bodyEmphasis : Typo.body)
                                .foregroundStyle(Palette.text1)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                            if let mark = mark(index) {
                                Image(systemName: mark.symbol).foregroundStyle(mark.color)
                            }
                        }
                        .padding(Space.m)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(background(index), in: Radii.shape(Radii.m))
                        .overlay(Radii.shape(Radii.m).strokeBorder(stroke(index), lineWidth: 1))
                        .contentShape(Radii.shape(Radii.m))
                    }
                    .buttonStyle(.plain)
                    .disabled(session.quizChoice != nil)
                }
            }
            if let choice = session.quizChoice {
                HStack {
                    let correct = choice == question.correctIndex
                    Label(
                        correct ? Strings.Study.correct(lang) : Strings.Study.wrong(lang),
                        systemImage: correct ? "checkmark.circle.fill" : "xmark.circle.fill"
                    )
                    .font(Typo.bodyEmphasis)
                    .foregroundStyle(correct ? Palette.good : Palette.again)
                    Spacer()
                    Button(Strings.Study.next(lang)) { session.next() }
                        .buttonStyle(.l(.primary, size: .large))
                }
                .transition(.opacity)
            }
        }
        .lCard(padding: Space.xl)
    }

    private var title: String {
        switch question.kind {
        case .termToGist: Strings.Study.quizTermToGist(lang)
        case .gistToTerm: Strings.Study.quizGistToTerm(lang)
        case .expansion: Strings.Study.quizExpansion(lang)
        }
    }

    private func mark(_ index: Int) -> (symbol: String, color: Color)? {
        guard let choice = session.quizChoice else { return nil }
        if index == question.correctIndex { return ("checkmark.circle.fill", Palette.good) }
        if index == choice { return ("xmark.circle.fill", Palette.again) }
        return nil
    }

    private func background(_ index: Int) -> Color {
        guard let choice = session.quizChoice else { return Palette.surface2 }
        if index == question.correctIndex { return Palette.good.opacity(0.14) }
        if index == choice { return Palette.again.opacity(0.14) }
        return Palette.surface2
    }

    private func stroke(_ index: Int) -> Color {
        guard let choice = session.quizChoice else { return .clear }
        if index == question.correctIndex { return Palette.good.opacity(0.5) }
        if index == choice { return Palette.again.opacity(0.5) }
        return .clear
    }
}

/// Match warm-up: tap a term, then its gist. Practice only.
struct MatchBoard: View {
    @Bindable var session: StudySession
    let pairs: [StudySession.MatchPair]

    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent
    @Environment(\.motionEnabled) private var motionEnabled

    @State private var leftOrder: [String] = []
    @State private var rightOrder: [String] = []
    @State private var selected: String?
    @State private var matched: Set<String> = []
    @State private var mistakes: Set<String> = []
    @State private var wrongFlash: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(Strings.Study.matchTitle(lang))
                    .font(Typo.title)
                    .foregroundStyle(Palette.text1)
                Text(Strings.Study.matchHint(lang))
                    .font(Typo.caption)
                    .foregroundStyle(Palette.text3)
            }
            HStack(alignment: .top, spacing: Space.m) {
                VStack(spacing: Space.s) {
                    ForEach(leftOrder, id: \.self) { id in
                        if let pair = pair(id) {
                            tile(pair.term, mono: pair.mono, id: id, isLeft: true)
                        }
                    }
                }
                .frame(width: 200)
                VStack(spacing: Space.s) {
                    ForEach(rightOrder, id: \.self) { id in
                        if let pair = pair(id) {
                            tile(pair.gist, mono: false, id: id, isLeft: false)
                        }
                    }
                }
            }
            HStack {
                Spacer()
                Button(Strings.Study.skip(lang)) { session.skipMatch() }
                    .buttonStyle(.l(.ghost))
            }
        }
        .lCard(padding: Space.xl)
        .onAppear {
            leftOrder = pairs.map(\.termId).shuffled()
            rightOrder = pairs.map(\.termId).shuffled()
        }
    }

    private func pair(_ id: String) -> StudySession.MatchPair? { pairs.first { $0.termId == id } }

    private func tile(_ text: String, mono: Bool, id: String, isLeft: Bool) -> some View {
        let done = matched.contains(id)
        let isSelected = isLeft && selected == id
        let flashing = !isLeft && wrongFlash == id
        return Button {
            tap(id, isLeft: isLeft)
        } label: {
            Text(text)
                .font(mono ? Typo.mono(13, weight: .semibold) : (isLeft ? Typo.bodyEmphasis : Typo.caption))
                .foregroundStyle(done ? Palette.good : Palette.text1)
                .multilineTextAlignment(.leading)
                .lineLimit(isLeft ? 2 : 4)
                .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                .padding(.horizontal, Space.s)
                .background(
                    done ? Palette.good.opacity(0.12)
                        : flashing ? Palette.again.opacity(0.16) : isSelected ? accent.tint : Palette.surface2,
                    in: Radii.shape(Radii.m)
                )
                .overlay(Radii.shape(Radii.m).strokeBorder(isSelected ? accent.fill : .clear, lineWidth: 1.5))
                .contentShape(Radii.shape(Radii.m))
        }
        .buttonStyle(.plain)
        .disabled(done)
    }

    private func tap(_ id: String, isLeft: Bool) {
        if isLeft {
            selected = id
            return
        }
        guard let chosen = selected else { return }
        if chosen == id {
            withMotion(motionEnabled) {
                matched.insert(id)
                selected = nil
            }
            if matched.count == pairs.count { session.finishMatch(mistakes: mistakes) }
        } else {
            mistakes.insert(chosen)
            withMotion(motionEnabled, Motion.fade) { wrongFlash = id }
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(450))
                withMotion(motionEnabled, Motion.fade) { wrongFlash = nil }
            }
        }
    }
}
