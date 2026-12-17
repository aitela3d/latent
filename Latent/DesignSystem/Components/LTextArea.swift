import SwiftUI

/// Multi-line text on a solid fill with a placeholder; the stroke turns accent while editing.
struct LTextArea: View {
    let placeholder: String
    @Binding var text: String
    var minHeight: CGFloat = 64
    var maxHeight: CGFloat = 220
    var autofocus = false

    @Environment(\.accent) private var accent
    @FocusState private var focused: Bool

    var body: some View {
        ZStack(alignment: .topLeading) {
            if text.isEmpty {
                Text(placeholder)
                    .font(Typo.body)
                    .foregroundStyle(Palette.text3)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1)
                    .allowsHitTesting(false)
            }
            TextEditor(text: $text)
                .font(Typo.body)
                .foregroundStyle(Palette.text1)
                .scrollContentBackground(.hidden)
                .scrollIndicators(.never)
                .focused($focused)
        }
        .frame(minHeight: minHeight, maxHeight: maxHeight)
        .fixedSize(horizontal: false, vertical: true)
        .padding(Space.s)
        .background(Palette.surface2, in: Radii.shape(Radii.m))
        .overlay(
            Radii.shape(Radii.m)
                .strokeBorder(focused ? accent.fill : Palette.stroke, lineWidth: focused ? 1.5 : Layout.strokeWidth))
        .motion(Motion.fade, value: focused)
        .onAppear { if autofocus { focused = true } }
    }
}
