import SwiftUI

/// Section «Экзамены» (SPEC §5.8): every category (and large subcategory) with its best result.
struct ExamsView: View {
    @Environment(ExamCoordinator.self) private var exams

    var body: some View {
        if let session = exams.session {
            ExamRunView(session: session)
        } else {
            ExamListView()
        }
    }
}

private struct ExamListView: View {
    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(\.lang) private var lang

    var body: some View {
        let _ = progress.revision
        let content = appState.content
        PageScroll(maxWidth: 860) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(Strings.Nav.exams(lang))
                    .font(Typo.largeTitle)
                    .foregroundStyle(Palette.text1)
                Text(Strings.Exam.subtitle(lang))
                    .font(Typo.body)
                    .foregroundStyle(Palette.text2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if content.categories.isEmpty {
                LEmptyState(symbol: "checkmark.seal", title: Strings.Exam.empty(lang), message: "")
            }
            VStack(spacing: Space.s) {
                ForEach(content.categories) { category in
                    ForEach(ExamBuilder.scopes(for: category, content: content)) { scope in
                        ExamScopeRow(scope: scope)
                    }
                }
            }
            ExamHistory(results: Array(progress.examResults().prefix(12)))
        }
    }
}

/// A scope with its best result, difficulty and timer options and «Начать».
struct ExamScopeRow: View {
    let scope: ExamScope

    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(ExamCoordinator.self) private var exams
    @Environment(Router.self) private var router
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent
    @State private var difficulty = ExamDifficulty.normal
    @State private var timed = false

    var body: some View {
        let content = appState.content
        let category = content.category(scope.categoryId)
        let available = ExamBuilder.isAvailable(scope, difficulty: difficulty, content: content)
        let count = min(ExamBuilder.eligibleTerms(scope, difficulty: difficulty, content: content).count, scope.questionTarget)
        let best = progress.bestExamScore(scopeId: scope.id)
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(spacing: Space.s) {
                Image(systemName: category?.sfSymbol ?? "checkmark.seal")
                    .foregroundStyle(accent.fill)
                    .frame(width: 22)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title(category))
                        .font(Typo.headline)
                        .foregroundStyle(Palette.text1)
                    Text(available ? Strings.Exam.questions(lang, NumberFormat.integer(count, lang))
                        : Strings.Exam.tooFew(lang, Strings.Count.terms(ExamBuilder.minimumTerms, lang)))
                        .font(Typo.caption)
                        .foregroundStyle(Palette.text3)
                }
                Spacer()
                if let best { ExamVerdictChip(fraction: best, prefix: true) }
            }
            if available {
                HStack(spacing: Space.s) {
                    LSegmented(
                        options: [
                            LSegmentOption(value: ExamDifficulty.normal, title: Strings.Exam.normal(lang)),
                            LSegmentOption(value: ExamDifficulty.hard, title: Strings.Exam.hard(lang)),
                        ], selection: $difficulty, size: .small)
                    .help(Strings.Exam.hardHint(lang))
                    Toggle(Strings.Exam.timer(lang), isOn: $timed)
                        .toggleStyle(.lSwitch)
                        .font(Typo.caption)
                        .foregroundStyle(Palette.text2)
                        .fixedSize()
                    Spacer()
                    Button {
                        exams.start(scope, difficulty: difficulty, timed: timed, content: content, lang: lang)
                        router.go(.exams)
                    } label: {
                        Label(Strings.Exam.start(lang), systemImage: "play.fill")
                    }
                    .buttonStyle(.l(.primary, size: .small))
                }
            }
        }
        .lCard()
        .opacity(available ? 1 : 0.6)
    }

    private func title(_ category: Category?) -> String {
        let name = category?.name(lang) ?? scope.categoryId
        guard let sub = scope.subcategoryId else { return name }
        let subName = category?.subcategories.first { $0.id == sub }?.name(lang) ?? sub
        return name + " · " + Strings.Exam.section(lang, subName)
    }
}

/// «Отлично» / «Сдано» / «Не сдано» with the percentage.
struct ExamVerdictChip: View {
    let fraction: Double
    var prefix = false

    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    var body: some View {
        let percent = NumberFormat.percent(fraction, lang)
        let verdict =
            fraction >= ExamBuilder.excellentMark
            ? Strings.Exam.excellent(lang) : fraction >= ExamBuilder.passMark ? Strings.Exam.passed(lang) : Strings.Exam.failed(lang)
        let passed = fraction >= ExamBuilder.passMark
        HStack(spacing: 4) {
            Image(systemName: passed ? "checkmark.seal.fill" : "xmark.seal")
            Text(verdict + " · " + (prefix ? Strings.Exam.best(lang, percent) : percent))
        }
        .font(Typo.captionEmphasis)
        .foregroundStyle(passed ? accent.text : Palette.text2)
        .padding(.horizontal, Space.xs)
        .frame(height: 24)
        .background(passed ? accent.tint : Palette.surface2, in: Capsule())
    }
}

private struct ExamHistory: View {
    let results: [ExamResult]

    @Environment(AppState.self) private var appState
    @Environment(\.lang) private var lang

    var body: some View {
        if !results.isEmpty {
            VStack(alignment: .leading, spacing: Space.s) {
                Text(Strings.Exam.history(lang))
                    .font(Typo.headline)
                    .foregroundStyle(Palette.text1)
                VStack(spacing: Space.xs) {
                    ForEach(results, id: \.persistentModelID) { result in
                        HStack(spacing: Space.s) {
                            Text(result.date.formatted(.dateTime.day().month(.abbreviated).hour().minute().locale(lang.locale)))
                                .font(Typo.caption)
                                .foregroundStyle(Palette.text3)
                                .frame(width: 110, alignment: .leading)
                            Text(name(result.scopeId))
                                .font(Typo.body)
                                .foregroundStyle(Palette.text1)
                                .lineLimit(1)
                            if result.difficulty == ExamDifficulty.hard.rawValue {
                                LChip(text: Strings.Exam.hard(lang))
                            }
                            Spacer()
                            ExamVerdictChip(fraction: result.total > 0 ? Double(result.score) / Double(result.total) : 0)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .lCard()
        }
    }

    private func name(_ scopeId: String) -> String {
        guard let scope = ExamScope(id: scopeId), let category = appState.content.category(scope.categoryId) else {
            return scopeId
        }
        guard let sub = scope.subcategoryId else { return category.name(lang) }
        return category.name(lang) + " · " + (category.subcategories.first { $0.id == sub }?.name(lang) ?? sub)
    }
}
