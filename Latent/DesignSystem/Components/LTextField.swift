import SwiftUI

/// Single-line text field on a solid fill; the stroke turns accent while editing.
struct LTextField: View {
    let placeholder: String
    @Binding var text: String
    var symbol: String?
    /// Hides the text (API keys).
    var secure = false

    @FocusState private var focused: Bool
    @Environment(\.accent) private var accent

    var body: some View {
        HStack(spacing: Space.xs) {
            if let symbol {
                Image(systemName: symbol)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Palette.text3)
            }
            Group {
                if secure {
                    SecureField(placeholder, text: $text)
                } else {
                    TextField(placeholder, text: $text)
                }
            }
            .textFieldStyle(.plain)
            .font(Typo.body)
            .foregroundStyle(Palette.text1)
            .focused($focused)
        }
        .padding(.horizontal, Space.s)
        .frame(height: 32)
        .background(Palette.surface2, in: Radii.shape(Radii.s))
        .overlay(
            Radii.shape(Radii.s)
                .strokeBorder(focused ? accent.fill : Palette.stroke, lineWidth: focused ? 1.5 : Layout.strokeWidth)
        )
        .motion(Motion.fade, value: focused)
    }
}
