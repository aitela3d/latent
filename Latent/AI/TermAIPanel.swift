import SwiftUI

/// «Объяснить через ИИ» on the term page: presets, own question, the saved thread, live streaming.
struct TermAIPanel: View {
    let term: Term

    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(AIService.self) private var ai
    @Environment(Router.self) private var router
    @Environment(Toaster.self) private var toaster
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent
    @State private var question = ""
    @State private var live = ""
    @State private var task: Task<Void, Never>?
    @State private var error: String?
    @State private var lastQuestion: String?

    private var busy: Bool { task != nil }

    var body: some View {
        let _ = progress.revision
        let thread = progress.aiMessages(termId: term.id)
        VStack(alignment: .leading, spacing: Space.m) {
            if !ai.isReady {
                HStack(spacing: Space.s) {
                    Text(Strings.AI.notReady(lang))
                        .font(Typo.body)
                        .foregroundStyle(Palette.text2)
                    Spacer()
                    Button(Strings.AI.openSettings(lang)) { router.go(.settings) }
                        .buttonStyle(.l(.secondary, size: .small))
                }
            } else {
                FlowLayout(spacing: Space.xs) {
                    ForEach(AIPrompts.Preset.allCases, id: \.self) { preset in
                        Button {
                            ask(preset.question(lang, neighbours: neighbours))
                        } label: {
                            Label(preset.title(lang), systemImage: preset.symbol)
                        }
                        .buttonStyle(.l(.secondary, size: .small))
                        .disabled(busy)
                    }
                }
                HStack(spacing: Space.xs) {
                    LTextField(placeholder: Strings.AI.customPlaceholder(lang), text: $question)
                        .onSubmit { askCustom() }
                    if busy {
                        Button(Strings.AI.stop(lang)) { stop() }
                            .buttonStyle(.l(.secondary, size: .small))
                    } else {
                        Button(Strings.AI.send(lang), action: askCustom)
                            .buttonStyle(.l(.primary, size: .small))
                            .disabled(question.trimmed.isEmpty)
                    }
                }
            }
            ForEach(thread, id: \.persistentModelID) { message in
                AIMessageView(termId: term.id, role: message.role, text: message.text, cost: message.costUSD)
            }
            if busy {
                if let lastQuestion {
                    AIMessageView(termId: term.id, role: "user", text: lastQuestion, cost: 0)
                }
                AIMessageView(termId: term.id, role: "assistant", text: live.isEmpty ? "…" : live, cost: 0, live: true)
            }
            if let error {
                HStack(spacing: Space.s) {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .font(Typo.body)
                        .foregroundStyle(Palette.again)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    if let lastQuestion {
                        Button(Strings.AI.retry(lang)) { ask(lastQuestion) }
                            .buttonStyle(.l(.secondary, size: .small))
                    }
                }
            }
            if !thread.isEmpty, !busy {
                HStack {
                    Spacer()
                    Button(Strings.AI.clearThread(lang)) { progress.clearAIThread(termId: term.id) }
                        .buttonStyle(.l(.ghost, size: .small))
                }
            }
        }
        .padding(Space.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface, in: Radii.shape(Radii.l))
        .overlay(Radii.shape(Radii.l).strokeBorder(accent.fill.opacity(0.35), lineWidth: Layout.strokeWidth))
        .onDisappear { task?.cancel() }
    }

    private var neighbours: [String] {
        (term.confusedWith + term.related).prefix(3).compactMap { appState.content.terms[$0]?.primaryName }
    }

    private func askCustom() {
        let text = question.trimmed
        guard !text.isEmpty, !busy else { return }
        question = ""
        ask(text)
    }

    private func ask(_ text: String) {
        guard ai.isReady, let client = ai.client() else {
            error = Strings.AI.notReady(lang)
            return
        }
        let history = progress.aiMessages(termId: term.id).map { (role: $0.role, text: $0.text) }
        let messages = AIPrompts.messages(
            term: term, category: appState.content.category(term.categoryId)?.name(lang), lang: lang,
            history: history, question: text)
        let model = ai.modelId
        let termId = term.id
        error = nil
        live = ""
        lastQuestion = text
        task = Task {
            var answer = ""
            do {
                for try await event in client.stream(model: model, messages: messages, maxTokens: AIService.answerTokens) {
                    switch event {
                    case .text(let piece):
                        answer += piece
                        live = answer
                    case .done(let cost):
                        ai.record(cost: cost)
                        guard !answer.trimmed.isEmpty else { throw OpenRouterClient.Failure.empty }
                        progress.addAIMessage(termId: termId, role: "user", text: text)
                        progress.addAIMessage(termId: termId, role: "assistant", text: answer, cost: cost ?? 0)
                        lastQuestion = nil
                        live = ""
                    }
                }
            } catch is CancellationError {
            } catch {
                self.error = AIService.message(for: error, lang: lang)
            }
            live = ""
            task = nil
        }
    }

    private func stop() {
        task?.cancel()
        task = nil
        live = ""
    }
}

private struct AIMessageView: View {
    let termId: String
    let role: String
    let text: String
    let cost: Double
    var live = false

    @Environment(ProgressStore.self) private var progress
    @Environment(Toaster.self) private var toaster
    @Environment(\.lang) private var lang

    var body: some View {
        if role == "user" {
            Text(text)
                .font(Typo.captionEmphasis)
                .foregroundStyle(Palette.text2)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
        } else {
            VStack(alignment: .leading, spacing: Space.xs) {
                MarkdownView(text, size: 14)
                    .textSelection(.enabled)
                if !live {
                    HStack(spacing: Space.s) {
                        if cost > 0 {
                            Text(Strings.AI.cost(lang, AIService.money(cost)))
                                .font(Typo.caption)
                                .foregroundStyle(Palette.text3)
                        }
                        Spacer()
                        Button {
                            progress.appendToNote(termId, text)
                            toaster.show(Strings.AI.addedToNote(lang))
                        } label: {
                            Label(Strings.AI.toNote(lang), systemImage: "note.text.badge.plus")
                        }
                        .buttonStyle(.l(.ghost, size: .small))
                    }
                }
            }
            .padding(Space.s)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.surface2, in: Radii.shape(Radii.m))
        }
    }
}
