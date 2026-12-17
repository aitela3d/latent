import Foundation

/// What we send to the model (SPEC §5.13). Answer language = UI language.
enum AIPrompts {
    enum Preset: String, CaseIterable, Sendable {
        case simpler, analogy, example, compare

        var title: LText {
            switch self {
            case .simpler: Strings.AI.presetSimpler
            case .analogy: Strings.AI.presetAnalogy
            case .example: Strings.AI.presetExample
            case .compare: Strings.AI.presetCompare
            }
        }

        var symbol: String {
            switch self {
            case .simpler: "text.badge.checkmark"
            case .analogy: "lightbulb"
            case .example: "wrench.and.screwdriver"
            case .compare: "arrow.left.arrow.right"
            }
        }

        /// The question as stored in the thread.
        func question(_ lang: Lang, neighbours: [String]) -> String {
            switch self {
            case .simpler: Strings.AI.askSimpler(lang)
            case .analogy: Strings.AI.askAnalogy(lang)
            case .example: Strings.AI.askExample(lang)
            case .compare:
                neighbours.isEmpty
                    ? Strings.AI.askCompareAny(lang) : Strings.AI.askCompare(lang, neighbours.joined(separator: ", "))
            }
        }
    }

    /// Not UI text, so it lives here rather than in Strings.
    static func system(_ lang: Lang) -> String {
        switch lang {
        case .ru:
            """
            Ты объясняешь термины из мира ИИ человеку, который работает с ИИ-генерацией и 3D, но не программист. \
            Пиши точно, коротко и простым языком, без воды и без вступлений. Формат: короткие абзацы, \
            при необходимости список; **жирный** для ключевых слов. Не придумывай названия, версии, цифры и флаги: \
            если не уверен в факте, так и скажи — «не уверен». Отвечай по-русски.
            """
        case .en:
            """
            You explain AI terms to a creator who works with AI generation and 3D but is not a programmer. \
            Be precise, brief and plain — no filler, no preamble. Format: short paragraphs, a list when useful; \
            **bold** for key words. Never invent names, versions, numbers or flags: if you are not sure of a fact, \
            say "not sure". Answer in English.
            """
        }
    }

    /// The term's data in the current language.
    static func context(for term: Term, category: String?, lang: Lang) -> String {
        let text = term.text(lang)
        var lines = ["Term: " + term.title]
        if let expansion = term.expansion { lines.append("Expansion: " + expansion) }
        if lang == .ru, let translation = term.translation { lines.append("Translation: " + translation) }
        if let category { lines.append("Category: " + category) }
        lines.append("Gist: " + plain(text.gist))
        if !text.deeper.isEmpty { lines.append("Deeper: " + plain(text.deeper)) }
        if let core = text.core { lines.append("Core: " + plain(core)) }
        return lines.joined(separator: "\n")
    }

    /// System + context, the last turns of the thread, then the new question.
    static func messages(
        term: Term, category: String?, lang: Lang, history: [(role: String, text: String)], question: String
    ) -> [OpenRouterClient.Message] {
        var messages: [OpenRouterClient.Message] = [
            .init(role: "system", content: system(lang) + "\n\n" + context(for: term, category: category, lang: lang))
        ]
        messages += history.suffix(6).map { .init(role: $0.role, content: $0.text) }
        messages.append(.init(role: "user", content: question))
        return messages
    }

    private static func plain(_ text: String) -> String {
        MarkdownLite.plainText(text, label: { $0 })
    }

    // MARK: «Заполнить через ИИ»

    static let fillKeys = [
        "expansion", "translation", "gist_ru", "deeper_ru", "core_ru", "example_ru",
        "gist_en", "deeper_en", "core_en", "example_en",
    ]

    static let fillSystem = """
        Ты помогаешь заполнить карточку термина из мира ИИ для словаря-тренажёра. Пользователь пришлёт названия \
        термина, категорию и уже заполненные поля. Верни ТОЛЬКО JSON-объект с ключами: \
        expansion, translation, gist_ru, deeper_ru, core_ru, example_ru, gist_en, deeper_en, core_en, example_en.
        Правила:
        - expansion — полная английская расшифровка, только если название — аббревиатура; иначе "".
        - translation — устоявшийся русский перевод, если он есть; иначе "".
        - gist — суть в 1–2 предложениях. deeper — 60–160 слов: как работает и зачем. \
        core — 120–320 слов глубже, до механизма; для простого термина "". example — конкретный пример из практики.
        - *_ru — естественный русский язык, *_en — естественный английский.
        - Не выдумывай названия, версии, цифры и флаги. Если не уверен — пиши осторожно или оставь поле "".
        - Уже заполненные поля не повторяй и не переписывай.
        """

    static func fillMessages(_ draft: CustomTermDraft, category: String) -> [OpenRouterClient.Message] {
        let known = [
            ("names", draft.nameList.joined(separator: ", ")), ("category", category), ("level", "\(draft.level)"),
            ("expansion", draft.expansion), ("translation", draft.translation), ("gist_ru", draft.gistRU),
            ("deeper_ru", draft.deeperRU), ("core_ru", draft.coreRU), ("example_ru", draft.exampleRU),
            ("gist_en", draft.gistEN), ("deeper_en", draft.deeperEN), ("core_en", draft.coreEN),
            ("example_en", draft.exampleEN),
        ].filter { !$0.1.trimmed.isEmpty }.map { "\($0.0): \($0.1)" }.joined(separator: "\n")
        return [
            .init(role: "system", content: fillSystem),
            .init(role: "user", content: known),
        ]
    }

    /// Fills only the empty fields of `draft` from the model's JSON. Returns how many were filled.
    @discardableResult
    static func apply(fillJSON text: String, to draft: inout CustomTermDraft) -> Int {
        guard let start = text.firstIndex(of: "{"), let end = text.lastIndex(of: "}"), start < end,
            let object = try? JSONSerialization.jsonObject(with: Data(text[start...end].utf8)) as? [String: Any]
        else { return 0 }
        var filled = 0
        func take(_ key: String, _ field: WritableKeyPath<CustomTermDraft, String>) {
            guard draft[keyPath: field].trimmed.isEmpty, let value = (object[key] as? String)?.trimmed, !value.isEmpty
            else { return }
            draft[keyPath: field] = value
            filled += 1
        }
        take("expansion", \.expansion)
        take("translation", \.translation)
        take("gist_ru", \.gistRU)
        take("deeper_ru", \.deeperRU)
        take("core_ru", \.coreRU)
        take("example_ru", \.exampleRU)
        take("gist_en", \.gistEN)
        take("deeper_en", \.deeperEN)
        take("core_en", \.coreEN)
        take("example_en", \.exampleEN)
        return filled
    }
}
