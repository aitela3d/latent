import SwiftUI

extension EnvironmentValues {
    /// Key of the screen a view belongs to (`Router.screenKey` when it was opened).
    @Entry var screenKey = ""
}

extension View {
    /// Keeps the scroll offset for «Назад»: opening a card from a long list or an article and
    /// coming back lands on the same place.
    func remembersScroll() -> some View { modifier(ScrollMemory()) }

    /// Keeps a tab or filter for «Назад».
    func remembers<Value: Hashable>(_ name: String, _ value: Binding<Value>) -> some View {
        modifier(ValueMemory(name: name, value: value))
    }
}

private struct ScrollMemory: ViewModifier {
    @Environment(Router.self) private var router: Router?
    @Environment(\.screenKey) private var screenKey
    @State private var position = ScrollPosition()
    @State private var ready = false

    func body(content: Content) -> some View {
        content
            .scrollPosition($position)
            .onScrollGeometryChange(for: Double.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, offset in
                if ready { router?.remember("scroll", offset, on: screenKey) }
            }
            .task {
                if let offset: Double = router?.recall("scroll", on: screenKey), offset > 1 {
                    position.scrollTo(y: offset)
                }
                ready = true
            }
    }
}

private struct ValueMemory<Value: Hashable>: ViewModifier {
    let name: String
    @Binding var value: Value
    @Environment(Router.self) private var router: Router?
    @Environment(\.screenKey) private var screenKey

    func body(content: Content) -> some View {
        content
            .onAppear {
                if let saved: Value = router?.recall(name, on: screenKey) { value = saved }
            }
            .onChange(of: value) { _, new in router?.remember(name, new, on: screenKey) }
    }
}
