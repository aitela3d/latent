import SwiftUI

/// A running exam, then its result (SPEC §5.8). Keys: 1–4 choose, esc finishes early.
struct ExamRunView: View {
    let session: ExamSession

    @Environment(ExamCoordinator.self) private var exams
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent
    @FocusState private var focused: Bool

    var body: some View {
        if session.isFinished {
            ExamResultView(session: session)
        } else {
            VStack(spacing: Space.l) {
                header
                if let question = session.current {
                    ExamQuestionCard(question: question) { session.answer($0) }
                        .id(session.index)
                        .transition(.opacity)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, Space.xl)
            .padding(.top, Space.m)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
            .focusable()
            .focusEffectDisabled()
            .focused($focused)
            .onAppear { focused = true }
            .onKeyPress(characters: .decimalDigits) { press in
                guard let digit = Int(press.characters), digit >= 1 else { return .ignored }
                session.answer(digit - 1)
                return .handled
            }
            .onKeyPress(.escape) {
                session.finish()
                return .handled
            }
            .motion(Motion.fade, value: session.index)
        }
    }

    private var header: some View {
        HStack(spacing: Space.s) {
            Button {
                session.finish()
            } label: {
                Image(systemName: "xmark")
            }
            .buttonStyle(.l(.ghost, size: .small))
            .help(Strings.Exam.stop(lang))
            .accessibilityLabel(Strings.Exam.stop(lang))
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Palette.surface2)
                    Capsule()
                        .fill(accent.fill)
                        .frame(width: proxy.size.width * Double(session.index) / Double(max(session.questions.count, 1)))
                }
            }
            .frame(height: 6)
            Text(verbatim: "\(session.index + 1) / \(session.questions.count)")
                .font(Typo.mono(12))
                .foregroundStyle(Palette.text3)
            if let limit = session.timeLimit {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let left = max(limit - context.date.timeIntervalSince(session.startedAt), 0)
                    Text(Duration.seconds(left).formatted(.time(pattern: .minuteSecond)))
                        .font(Typo.mono(12, weight: .semibold))
                        .foregroundStyle(left < 30 ? Palette.again : Palette.text2)
                        // `initial`: the time may have run out while another section was open.
                        .onChange(of: left <= 0, initial: true) { _, over in if over { session.finish() } }
                }
            }
        }
    }
}

private struct ExamQuestionCard: View {
    let question: ExamQuestion
    let choose: (Int) -> Void

    @Environment(\.lang) private var lang

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            switch question {
            case .choice(let quiz):
                Text(kindLabel(quiz.kind).uppercased())
                    .font(Typo.captionEmphasis)
                    .kerning(0.6)
                    .foregroundStyle(Palette.text3)
                Text(quiz.prompt)
                    .font(
                        quiz.kind == .gistToTerm
                            ? .system(size: 17, weight: .semibold)
                            : quiz.promptIsMono ? Typo.mono(28, weight: .bold) : .system(size: 28, weight: .bold)
                    )
                    .foregroundStyle(Palette.text1)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(quiz.options.indices, id: \.self) { index in
                    option(index, quiz.options[index])
                }
            case .trueFalse(_, let title, let mono, let statement, _, _):
                Text(Strings.Exam.trueFalse(lang).uppercased())
                    .font(Typo.captionEmphasis)
                    .kerning(0.6)
                    .foregroundStyle(Palette.text3)
                Text(title)
                    .font(mono ? Typo.mono(28, weight: .bold) : .system(size: 28, weight: .bold))
                    .foregroundStyle(Palette.text1)
                Text(statement)
                    .font(.system(size: 16))
                    .foregroundStyle(Palette.text1)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(Space.m)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Palette.surface2, in: Radii.shape(Radii.m))
                HStack(spacing: Space.s) {
                    option(0, Strings.Exam.yes(lang))
                    option(1, Strings.Exam.no(lang))
                }
            }
        }
        .padding(Space.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .lCard(padding: 0)
    }

    private func option(_ index: Int, _ text: String) -> some View {
        Button {
            choose(index)
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                Text(verbatim: "\(index + 1)")
                    .font(Typo.mono(11))
                    .foregroundStyle(Palette.text3)
                Text(text)
                    .font(Typo.body)
                    .foregroundStyle(Palette.text1)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, Space.m)
            .padding(.vertical, Space.s)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(LCardButtonStyle(padding: 0))
    }

    private func kindLabel(_ kind: QuizQuestion.Kind) -> String {
        switch kind {
        case .termToGist: Strings.Study.quizTermToGist(lang)
        case .gistToTerm: Strings.Study.quizGistToTerm(lang)
        case .expansion: Strings.Study.quizExpansion(lang)
        }
    }
}

private struct ExamResultView: View {
    let session: ExamSession

    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(ExamCoordinator.self) private var exams
    @Environment(Router.self) private var router
    @Environment(Toaster.self) private var toaster
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent
    @Environment(\.motionEnabled) private var motionEnabled
    @State private var ring = 0.0

    var body: some View {
        let wrong = Array(zip(session.questions, session.answers).filter { $0.0.correctIndex != $0.1 })
        let introduced = Set(progress.introducedCards().keys)
        let toAdd = Array(Set(wrong.map(\.0.termId)).subtracting(introduced)).sorted()
        PageScroll(maxWidth: 760) {
            HStack(spacing: Space.l) {
                ZStack {
                    Circle().stroke(Palette.surface2, lineWidth: 12)
                    Circle()
                        .trim(from: 0, to: ring)
                        .stroke(session.passed ? accent.fill : Palette.text3, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text(NumberFormat.percent(session.fraction, lang))
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(Palette.text1)
                }
                .frame(width: 120, height: 120)
                VStack(alignment: .leading, spacing: Space.xs) {
                    ExamVerdictChip(fraction: session.fraction)
                    Text(
                        Strings.Exam.score(
                            lang, NumberFormat.integer(session.score, lang), NumberFormat.integer(session.questions.count, lang))
                    )
                    .font(Typo.title)
                    .foregroundStyle(Palette.text1)
                    Text(scopeName)
                        .font(Typo.body)
                        .foregroundStyle(Palette.text2)
                }
            }
            HStack(spacing: Space.s) {
                Button(Strings.Study.done(lang)) { exams.close() }
                    .buttonStyle(.l(.primary))
                    .keyboardShortcut(.defaultAction)
                Button(Strings.Exam.retake(lang)) {
                    exams.start(
                        session.scope, difficulty: session.difficulty, timed: session.timeLimit != nil,
                        content: appState.content, lang: lang)
                }
                .buttonStyle(.l(.secondary))
                if !toAdd.isEmpty, !toAdd.allSatisfy(appState.priorityTermIds.contains) {
                    Button(Strings.Exam.addMistakes(lang)) {
                        appState.addToStudy(toAdd, introduced: introduced)
                        toaster.show(Strings.Reader.addedMany(lang, NumberFormat.integer(toAdd.count, lang)))
                    }
                    .buttonStyle(.l(.secondary))
                }
            }
            Text(wrong.isEmpty ? Strings.Exam.noMistakes(lang) : Strings.Exam.mistakes(lang))
                .font(Typo.headline)
                .foregroundStyle(Palette.text1)
            ForEach(wrong.indices, id: \.self) { index in
                ExamMistakeRow(question: wrong[index].0, answer: wrong[index].1)
            }
        }
        .onAppear {
            progress.saveExam(session)
            withMotion(motionEnabled, .easeOut(duration: 0.9)) { ring = session.fraction }
        }
    }

    private var scopeName: String {
        let category = appState.content.category(session.scope.categoryId)
        let name = category?.name(lang) ?? session.scope.categoryId
        let hard = session.difficulty == .hard ? " · " + Strings.Exam.hard(lang) : ""
        guard let sub = session.scope.subcategoryId else { return name + hard }
        return name + " · " + (category?.subcategories.first { $0.id == sub }?.name(lang) ?? sub) + hard
    }
}

private struct ExamMistakeRow: View {
    let question: ExamQuestion
    let answer: Int?

    @Environment(AppState.self) private var appState
    @Environment(Router.self) private var router
    @Environment(\.lang) private var lang

    var body: some View {
        let term = appState.content.terms[question.termId]
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(term?.title ?? question.termId)
                    .font(term?.mono == true ? Typo.mono(14, weight: .semibold) : Typo.bodyEmphasis)
                    .foregroundStyle(Palette.text1)
                Spacer()
                Button(Strings.Study.open(lang)) { router.open(.term(question.termId)) }
                    .buttonStyle(.l(.ghost, size: .small))
            }
            Text(Strings.Exam.yourAnswer(lang, text(answer)))
                .font(Typo.caption)
                .foregroundStyle(Palette.again)
            Text(Strings.Exam.rightAnswer(lang, text(question.correctIndex)))
                .font(Typo.caption)
                .foregroundStyle(Palette.good)
        }
        .lCard(padding: Space.s)
    }

    private func text(_ index: Int?) -> String {
        guard let index else { return Strings.Exam.noAnswer(lang) }
        switch question {
        case .choice(let quiz): return quiz.options.indices.contains(index) ? quiz.options[index] : "—"
        case .trueFalse(_, _, _, let statement, _, _):
            return (index == 0 ? Strings.Exam.yes(lang) : Strings.Exam.no(lang)) + " — «" + statement + "»"
        }
    }
}
