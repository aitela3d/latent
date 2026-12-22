extension Strings {
    /// «Подборка»: an ordered set of terms for one goal.
    enum Track {
        static let caption = LText(ru: "Подборка", en: "Track")
        static let first = LText(ru: "Учить в первую очередь", en: "Study first")
        static let stop = LText(ru: "Вернуть обычный порядок", en: "Back to the usual order")
        static let onlyThis = LText(ru: "Занятие только по подборке", en: "Session with this track only")
        static let open = LText(ru: "Открыть список", en: "Open the list")
        static let active = LText(ru: "Новые термины идут отсюда", en: "New terms come from here")
        static let progress = LText(ru: "Начато %@ из %@ · выучено %@", en: "Started %@ of %@ · learned %@")
        static let estimate = LText(
            ru: "Осталось начать: %@. По %@ новых в день это %@.",
            en: "Left to start: %@. At %@ new per day, that is %@.")
        static let allStarted = LText(
            ru: "Все термины подборки уже в изучении. Дальше новые идут в обычном порядке.",
            en: "You have started every term here. New terms now follow the usual order.")
        static let on = LText(ru: "Подборка включена", en: "Track is on")
        static let off = LText(ru: "Обычный порядок", en: "Usual order")
    }
}
