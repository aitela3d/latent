import SwiftUI

/// Centered icon + title + hint, with an optional action. Used for empty lists and unfinished sections.
struct LEmptyState<Action: View>: View {
    let symbol: String
    let title: String
    let message: String
    @ViewBuilder var action: () -> Action

    @Environment(\.accent) private var accent

    var body: some View {
        VStack(spacing: Space.s) {
            Image(systemName: symbol)
                .font(.system(size: 34, weight: .regular))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(accent.fill)
                .frame(width: 72, height: 72)
                .background(accent.tint, in: Radii.shape(Radii.xl))
                .padding(.bottom, Space.xs)
            Text(title)
                .font(Typo.title)
                .foregroundStyle(Palette.text1)
            Text(message)
                .font(Typo.body)
                .foregroundStyle(Palette.text2)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 380)
            action()
                .padding(.top, Space.xs)
        }
        .padding(Space.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

extension LEmptyState where Action == EmptyView {
    init(symbol: String, title: String, message: String) {
        self.init(symbol: symbol, title: title, message: message) { EmptyView() }
    }
}
