import SwiftUI

// MARK: - Switch

/// Our own on/off switch. Use `Toggle(isOn:) { label }.toggleStyle(.lSwitch)`.
struct LSwitchStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        LSwitchBody(configuration: configuration)
    }
}

extension ToggleStyle where Self == LSwitchStyle {
    static var lSwitch: LSwitchStyle { LSwitchStyle() }
}

private struct LSwitchBody: View {
    let configuration: ToggleStyle.Configuration
    @Environment(\.accent) private var accent
    @Environment(\.motionEnabled) private var motionEnabled
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.labelsVisibility) private var labelsVisibility

    var body: some View {
        HStack(spacing: Space.s) {
            if labelsVisibility != .hidden {
                configuration.label
                Spacer(minLength: 0)
            }
            Capsule()
                .fill(configuration.isOn ? accent.fill : Palette.surface2)
                .overlay(Capsule().strokeBorder(Palette.stroke, lineWidth: Layout.strokeWidth))
                .frame(width: 38, height: 22)
                .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                    Circle()
                        .fill(configuration.isOn ? accent.onFill : Palette.text2)
                        .frame(width: 16, height: 16)
                        .padding(3)
                }
                .onTapGesture { withMotion(motionEnabled) { configuration.isOn.toggle() } }
                .opacity(isEnabled ? 1 : 0.4)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(configuration.isOn ? "1" : "0")
        .accessibilityAction { configuration.isOn.toggle() }
    }
}

// MARK: - Slider

/// Horizontal slider with an accent fill. Arrow keys work through the accessibility adjust action.
struct LSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    var step: Double = 0
    var accessibilityLabel: String = ""

    @Environment(\.accent) private var accent
    @State private var dragging = false

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let fraction = (value - range.lowerBound) / (range.upperBound - range.lowerBound)
            let x = CGFloat(min(max(fraction, 0), 1)) * (width - 16)
            ZStack(alignment: .leading) {
                Capsule().fill(Palette.surface2).frame(height: 6)
                Capsule().fill(accent.fill).frame(width: x + 8, height: 6)
                Circle()
                    .fill(Palette.raised)
                    .overlay(Circle().strokeBorder(Palette.strokeStrong, lineWidth: Layout.strokeWidth))
                    .frame(width: 16, height: 16)
                    .scaleEffect(dragging ? 1.12 : 1)
                    .offset(x: x)
            }
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        dragging = true
                        set(fraction: Double((gesture.location.x - 8) / max(width - 16, 1)))
                    }
                    .onEnded { _ in dragging = false }
            )
        }
        .frame(height: 22)
        .accessibilityElement()
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(String(format: "%.2f", value))
        .accessibilityAdjustableAction { direction in
            let delta = step > 0 ? step : (range.upperBound - range.lowerBound) / 20
            switch direction {
            case .increment: value = min(value + delta, range.upperBound)
            case .decrement: value = max(value - delta, range.lowerBound)
            @unknown default: break
            }
        }
    }

    private func set(fraction: Double) {
        var newValue = range.lowerBound + min(max(fraction, 0), 1) * (range.upperBound - range.lowerBound)
        if step > 0 {
            newValue = (newValue / step).rounded() * step
        }
        value = min(max(newValue, range.lowerBound), range.upperBound)
    }
}

// MARK: - Stepper

/// − value + with our icon buttons.
struct LStepper: View {
    @Binding var value: Int
    let range: ClosedRange<Int>
    var step = 1
    var format: (Int) -> String = { "\($0)" }
    var accessibilityLabel: String = ""

    var body: some View {
        HStack(spacing: 2) {
            Button {
                value = max(value - step, range.lowerBound)
            } label: {
                Image(systemName: "minus")
            }
            .buttonStyle(.lIcon)
            .disabled(value <= range.lowerBound)
            Text(format(value))
                .font(Typo.number(14))
                .foregroundStyle(Palette.text1)
                .monospacedDigit()
                .contentTransition(.numericText(value: Double(value)))
                .frame(minWidth: 44)
            Button {
                value = min(value + step, range.upperBound)
            } label: {
                Image(systemName: "plus")
            }
            .buttonStyle(.lIcon)
            .disabled(value >= range.upperBound)
        }
        .padding(2)
        .background(Palette.surface2, in: Radii.shape(Radii.s + 2))
        .motion(Motion.fade, value: value)
        .accessibilityElement()
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(format(value))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min(value + step, range.upperBound)
            case .decrement: value = max(value - step, range.lowerBound)
            @unknown default: break
            }
        }
    }
}
