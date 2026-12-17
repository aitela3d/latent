import SwiftUI

/// Text tabs with a sliding accent underline (category page).
struct LTabs<Value: Hashable>: View {
    let options: [LSegmentOption<Value>]
    @Binding var selection: Value

    @Namespace private var namespace
    @Environment(\.accent) private var accent
    @Environment(\.motionEnabled) private var motionEnabled

    var body: some View {
        HStack(spacing: Space.l) {
            ForEach(options) { option in
                let selected = option.value == selection
                Button {
                    withMotion(motionEnabled) { selection = option.value }
                } label: {
                    Text(option.title)
                        .font(Typo.bodyEmphasis)
                        .foregroundStyle(selected ? Palette.text1 : Palette.text2)
                        .fixedSize()
                        .padding(.bottom, Space.s)
                        .overlay(alignment: .bottom) {
                            if selected {
                                Capsule().fill(accent.fill).frame(height: 2)
                                    .matchedGeometryEffect(id: "underline", in: namespace)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
            Spacer(minLength: 0)
        }
        .background(alignment: .bottom) { LDivider() }
    }
}

/// Three dots, filled up to the term level (1–3).
struct LevelDots: View {
    let level: Int
    @Environment(\.accent) private var accent

    var body: some View {
        HStack(spacing: 3) {
            ForEach(1...3, id: \.self) { index in
                Circle()
                    .fill(index <= level ? accent.fill : Palette.surface2)
                    .frame(width: 6, height: 6)
            }
        }
        .accessibilityHidden(true)
    }
}

/// The category's SF Symbol in an accent-tinted rounded square.
struct CategoryIcon: View {
    let symbol: String
    var size: CGFloat = 40
    @Environment(\.accent) private var accent

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.45, weight: .medium))
            .symbolRenderingMode(.hierarchical)
            .foregroundStyle(accent.fill)
            .frame(width: size, height: size)
            .background(accent.tint, in: Radii.shape(size * 0.3))
            .accessibilityHidden(true)
    }
}
