import SwiftUI

/// Create / edit one of the owner's own terms (SPEC §5.10). termId nil = new term.
struct TermEditorView: View {
    let termId: String?

    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(Router.self) private var router
    @Environment(Toaster.self) private var toaster
    @Environment(\.lang) private var lang
    @State private var draft = CustomTermDraft()
    @State private var loaded = false
    @State private var confirmDelete = false
    @State private var filling: Task<Void, Never>?
    @State private var fillError: String?
    @Environment(AIService.self) private var ai

    var body: some View {
        PageScroll(maxWidth: 760) {
            HStack {
                Text(termId == nil ? Strings.Library.newTerm(lang) : Strings.Library.editTerm(lang))
                    .font(Typo.largeTitle)
                    .foregroundStyle(Palette.text1)
                Spacer()
                if ai.enabled {
                    Button(action: fill) {
                        Label(filling == nil ? Strings.AI.fill(lang) : Strings.AI.filling(lang), systemImage: "sparkles")
                    }
                    .buttonStyle(.l(.secondary, size: .small))
                    .disabled(filling != nil || draft.nameList.isEmpty)
                }
            }
            if let fillError {
                Label(fillError, systemImage: "exclamationmark.triangle")
                    .font(Typo.body)
                    .foregroundStyle(Palette.again)
            }
            if loaded { form }
        }
        .onAppear(perform: load)
        .onDisappear { filling?.cancel() }
        .alert(Strings.Library.deleteTitle(lang, draft.nameList.first ?? ""), isPresented: $confirmDelete) {
            Button(Strings.Library.delete(lang), role: .destructive, action: delete)
            Button(Strings.Library.cancel(lang), role: .cancel) {}
        } message: {
            Text(Strings.Library.deleteMessage(lang))
        }
    }

    @ViewBuilder private var form: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            field(Strings.Library.names(lang)) {
                LTextField(placeholder: Strings.Library.namesHint(lang), text: $draft.names)
            }
            HStack(alignment: .top, spacing: Space.m) {
                field(Strings.Library.expansion(lang)) { LTextField(placeholder: "", text: $draft.expansion) }
                field(Strings.Library.translation(lang)) { LTextField(placeholder: "", text: $draft.translation) }
            }
            field(Strings.Library.category(lang)) {
                FlowLayout(spacing: Space.xs) {
                    ForEach(categoryChoices, id: \.id) { choice in
                        FilterChip(title: choice.name, symbol: choice.symbol, selected: draft.categoryId == choice.id) {
                            draft.categoryId = choice.id
                        }
                    }
                }
            }
            field(Strings.Library.level(lang)) {
                LSegmented(
                    options: (1...3).map { LSegmentOption(value: $0, title: Strings.Term.level($0)(lang)) },
                    selection: $draft.level, size: .small)
            }
        }
        .lCard(padding: Space.l)
        textBlock(
            Strings.Library.russian(lang), gist: $draft.gistRU, deeper: $draft.deeperRU, core: $draft.coreRU,
            example: $draft.exampleRU)
        textBlock(
            Strings.Library.english(lang), gist: $draft.gistEN, deeper: $draft.deeperEN, core: $draft.coreEN,
            example: $draft.exampleEN)
        HStack(spacing: Space.s) {
            Button(Strings.Library.save(lang), action: save)
                .buttonStyle(.l(.primary))
                .keyboardShortcut("s", modifiers: .command)
                .disabled(!draft.isValid)
            Button(Strings.Library.cancel(lang)) { router.back() }
                .buttonStyle(.l(.secondary))
                .keyboardShortcut(.cancelAction)
            if !draft.isValid {
                Text(Strings.Library.required(lang))
                    .font(Typo.caption)
                    .foregroundStyle(Palette.text3)
            }
            Spacer()
            if termId != nil {
                Button(Strings.Library.delete(lang)) { confirmDelete = true }
                    .buttonStyle(.l(.ghost))
            }
        }
    }

    private var categoryChoices: [(id: String, name: String, symbol: String)] {
        let bundled = appState.content.categories.filter { $0.id != CustomTerms.categoryId }
        return bundled.map { ($0.id, $0.name(lang), $0.sfSymbol) }
            + [(CustomTerms.categoryId, Strings.Library.myTerms(lang), CustomTerms.category.sfSymbol)]
    }

    private func field<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            Text(title)
                .font(Typo.captionEmphasis)
                .foregroundStyle(Palette.text2)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func textBlock(
        _ title: String, gist: Binding<String>, deeper: Binding<String>, core: Binding<String>, example: Binding<String>
    ) -> some View {
        VStack(alignment: .leading, spacing: Space.m) {
            Text(title)
                .font(Typo.headline)
                .foregroundStyle(Palette.text1)
            field(Strings.Term.gist(lang)) { LTextArea(placeholder: "", text: gist, minHeight: 44) }
            field(Strings.Term.deeper(lang)) { LTextArea(placeholder: "", text: deeper) }
            field(Strings.Term.core(lang)) { LTextArea(placeholder: "", text: core) }
            field(Strings.Library.example(lang)) { LTextArea(placeholder: "", text: example, minHeight: 44) }
        }
        .lCard(padding: Space.l)
    }

    /// Fills only empty fields in both languages; the owner reviews before saving (SPEC §5.10).
    private func fill() {
        guard ai.isReady, let client = ai.client() else {
            fillError = Strings.AI.notReady(lang)
            return
        }
        let category = categoryChoices.first { $0.id == draft.categoryId }?.name ?? draft.categoryId
        let messages = AIPrompts.fillMessages(draft, category: category)
        let model = ai.modelId
        fillError = nil
        filling = Task {
            do {
                let result = try await client.complete(model: model, messages: messages, maxTokens: AIService.fillTokens)
                ai.record(cost: result.cost)
                guard !result.text.trimmed.isEmpty else { throw OpenRouterClient.Failure.empty }
                let count = AIPrompts.apply(fillJSON: result.text, to: &draft)
                toaster.show(count > 0 ? Strings.AI.filled(lang, "\(count)") : Strings.AI.fillNothing(lang))
            } catch is CancellationError {
            } catch {
                fillError = AIService.message(for: error, lang: lang)
            }
            filling = nil
        }
    }

    private func load() {
        guard !loaded else { return }
        if let termId, let record = progress.customTermRecord(termId) {
            draft = CustomTermDraft(record: record)
        }
        loaded = true
    }

    private func save() {
        guard draft.isValid else { return }
        let isNew = termId == nil
        let id = progress.saveCustomTerm(draft, termId: termId)
        Task {
            await appState.applyCustomTerms(progress.customTerms())
            progress.content = appState.content
            router.back()
            if isNew { router.push(.term(id)) }
            toaster.show(Strings.Library.saved(lang))
        }
    }

    private func delete() {
        guard let termId else { return }
        progress.deleteCustomTerm(termId)
        Task {
            await appState.applyCustomTerms(progress.customTerms())
            progress.content = appState.content
            router.go(.library)
            toaster.show(Strings.Library.deleted(lang))
        }
    }
}
