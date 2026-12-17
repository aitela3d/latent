import SwiftUI

struct LSegmentOption<Value: Hashable>: Identifiable {
    let value: Value
    let title: String
    var id: Value { value }
}

/// Segmented control with a sliding indicator (no system glass).
/// `accented: true` paints the indicator in the accent tint (the term depth switcher).
struct LSegmented<Value: Hashable>: View {
    let options: [LSegmentOption<Value>]
    @Binding var selection: Value
    var accented = false
    var size: LButtonStyle.Size = .regular

    @Namespace private var namespace
    @Environment(\.accent) private var accent
    @Environment(\.motionEnabled) private var motionEnabled

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options) { option in
                segment(option)
            }
        }
        .padding(3)
        .background(Palette.surface2, in: Radii.shape(Radii.s + 2))
        .accessibilityElement(children: .contain)
    }

    private func segment(_ option: LSegmentOption<Value>) -> some View {
        let selected = option.value == selection
        return Button {
            withMotion(motionEnabled) { selection = option.value }
        } label: {
            Text(option.title)
                .font(size == .small ? Typo.captionEmphasis : Typo.bodyEmphasis)
                .foregroundStyle(selected ? (accented ? accent.text : Palette.text1) : Palette.text2)
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, size == .small ? Space.s : Space.m)
                .frame(height: size == .small ? 24 : 28)
                .background {
                    if selected {
                        Radii.shape(Radii.s)
                            .fill(accented ? accent.tint : Palette.raised)
                            .overlay(Radii.shape(Radii.s).strokeBorder(Palette.stroke, lineWidth: Layout.strokeWidth))
                            .matchedGeometryEffect(id: "indicator", in: namespace)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
