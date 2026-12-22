import SwiftUI

/// A vertically scrolling page with a centred, width-limited column. No scroll-edge glass.
struct PageScroll<Content: View>: View {
    var maxWidth: CGFloat = 760
    var spacing: CGFloat = Space.l
    @ViewBuilder var content: () -> Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: spacing) {
                content()
            }
            .frame(maxWidth: maxWidth, alignment: .leading)
            .padding(.horizontal, Space.xl)
            .padding(.top, Space.s)
            .padding(.bottom, Space.xxl)
            .frame(maxWidth: .infinity)
        }
        .scrollEdgeEffectHidden(true, for: .all)
        .remembersScroll()
    }
}

/// A titled group of rows inside one card, separated by hairlines.
struct SettingsSection<Content: View>: View {
    let title: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text(title.uppercased())
                .font(Typo.captionEmphasis)
                .foregroundStyle(Palette.text3)
                .kerning(0.6)
                .padding(.leading, Space.xxs)
            VStack(alignment: .leading, spacing: 0) {
                Group(subviews: content()) { subviews in
                    ForEach(Array(subviews.enumerated()), id: \.offset) { index, subview in
                        if index > 0 { LDivider() }
                        subview
                    }
                }
            }
            .lCard(padding: Space.m)
        }
    }
}

/// Title (+ hint) on the left, a control on the right.
struct SettingsRow<Control: View>: View {
    let title: String
    var hint: String?
    @ViewBuilder var control: () -> Control

    var body: some View {
        HStack(alignment: .center, spacing: Space.l) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(Typo.bodyEmphasis)
                    .foregroundStyle(Palette.text1)
                if let hint {
                    Text(hint)
                        .font(Typo.caption)
                        .foregroundStyle(Palette.text2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: Space.m)
            control()
                .fixedSize()
        }
        .padding(.vertical, Space.s)
    }
}

struct LDivider: View {
    var body: some View {
        Rectangle()
            .fill(Palette.stroke)
            .frame(height: Layout.strokeWidth)
    }
}
