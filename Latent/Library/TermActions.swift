import SwiftUI

/// Term page actions (SPEC §5.5): Учить / status, ★ Избранное, Заметка (inline editor that saves itself).
struct TermActions: View {
    let term: Term

    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(Toaster.self) private var toaster
    @Environment(Router.self) private var router
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent
    @Environment(\.motionEnabled) private var motionEnabled
    @State private var editingNote = false
    @State private var showAI = false
    @Environment(AIService.self) private var ai

    var body: some View {
        let _ = progress.revision
        let card = progress.card(term.id)
        let status = TermStatus(card)
        let favorite = card?.isFavorite ?? false
        let note = card?.note ?? ""
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(spacing: Space.xs) {
                if status == .new {
                    let queued = appState.priorityTermIds.contains(term.id)
                    Button {
                        appState.addToStudy([term.id], introduced: Set(progress.introducedCards().keys))
                        toaster.show(Strings.Reader.addedOne(lang))
                    } label: {
                        Label(
                            queued ? Strings.Reader.queued(lang) : Strings.Reader.study(lang),
                            systemImage: queued ? "checkmark" : "plus")
                    }
                    .buttonStyle(.l(.primary, size: .small))
                    .disabled(queued)
                } else {
                    TermStatusChip(status: status)
                }
                if card?.isLeech == true {
                    LChip(text: Strings.Library.leech(lang), symbol: "exclamationmark.triangle")
                }
                Spacer()
                if CustomTerms.isCustom(term.id) {
                    Button {
                        router.push(.editTerm(term.id))
                    } label: {
                        Label(Strings.Library.editTerm(lang), systemImage: "pencil")
                    }
                    .buttonStyle(.l(.secondary, size: .small))
                }
                Button {
                    progress.setFavorite(term.id, !favorite)
                } label: {
                    Image(systemName: favorite ? "star.fill" : "star")
                        .foregroundStyle(favorite ? accent.fill : Palette.text2)
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(.l(.secondary, size: .small))
                .help(favorite ? Strings.Library.unfavorite(lang) : Strings.Library.favorite(lang))
                .accessibilityLabel(favorite ? Strings.Library.unfavorite(lang) : Strings.Library.favorite(lang))
                if ai.enabled {
                    Button {
                        withMotion(motionEnabled, Motion.spring) { showAI.toggle() }
                    } label: {
                        Label(Strings.AI.explain(lang), systemImage: "sparkles")
                    }
                    .buttonStyle(.l(showAI ? .primary : .secondary, size: .small))
                }
                Button {
                    withMotion(motionEnabled, Motion.spring) { editingNote.toggle() }
                } label: {
                    Label(Strings.Library.note(lang), systemImage: note.isEmpty ? "square.and.pencil" : "note.text")
                }
                .buttonStyle(.l(editingNote ? .primary : .secondary, size: .small))
            }
            if editingNote || !note.isEmpty {
                NoteEditor(termId: term.id, initial: note, autofocus: editingNote)
                    .transition(.opacity)
            }
            if showAI, ai.enabled {
                TermAIPanel(term: term)
                    .transition(.opacity)
            }
        }
    }
}

/// The term's note. Saves 0.6 s after typing stops and when it goes away.
struct NoteEditor: View {
    let termId: String
    let initial: String
    var autofocus = false

    @Environment(ProgressStore.self) private var progress
    @Environment(\.lang) private var lang
    @State private var draft = ""
    @State private var loaded = false

    var body: some View {
        VStack(alignment: .trailing, spacing: 4) {
            if loaded {
                LTextArea(
                    placeholder: Strings.Library.notePlaceholder(lang), text: $draft, maxHeight: 180, autofocus: autofocus)
            }
            Text(Strings.Library.noteSaved(lang))
                .font(Typo.caption)
                .foregroundStyle(Palette.text3)
        }
        .onAppear {
            draft = initial
            loaded = true
        }
        // Text added from elsewhere (an AI answer «В заметку») shows up; own typing isn't disturbed.
        .onChange(of: initial) { _, new in
            if new.trimmed != draft.trimmed { draft = new }
        }
        .task(id: draft) {
            guard loaded, draft != initial else { return }
            try? await Task.sleep(for: .milliseconds(600))
            guard !Task.isCancelled else { return }
            commit()
        }
        .onDisappear(perform: commit)
    }

    private func commit() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard loaded, text != (progress.card(termId)?.note ?? "") else { return }
        progress.setNote(termId, text)
    }
}
