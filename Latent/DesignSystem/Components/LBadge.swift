import SwiftUI

/// Achievement badge: an SF Symbol in an accent-tinted rounded hexagon; grey with a lock when locked.
struct LBadge: View {
    let symbol: String
    var unlocked = true
    var size: CGFloat = 56

    @Environment(\.accent) private var accent

    var body: some View {
        ZStack {
            RoundedHexagon(cornerRadius: size * 0.12)
                .fill(unlocked ? accent.tint : Palette.surface2)
            RoundedHexagon(cornerRadius: size * 0.12)
                .strokeBorder(unlocked ? accent.fill : Palette.strokeStrong, lineWidth: unlocked ? 1.5 : 1)
            Image(systemName: symbol)
                .font(.system(size: size * 0.38, weight: .semibold))
                .foregroundStyle(unlocked ? accent.fill : Palette.text3)
            if !unlocked {
                Image(systemName: "lock.fill")
                    .font(.system(size: size * 0.16, weight: .bold))
                    .foregroundStyle(Palette.text2)
                    .padding(size * 0.06)
                    .background(Palette.surface, in: Circle())
                    .overlay(Circle().strokeBorder(Palette.strokeStrong, lineWidth: Layout.strokeWidth))
                    .offset(x: size * 0.3, y: size * 0.3)
            }
        }
        .frame(width: size, height: size * 1.06)
        .accessibilityHidden(true)
    }
}

/// A pointy-top hexagon with rounded corners.
struct RoundedHexagon: InsettableShape {
    var cornerRadius: CGFloat
    var inset: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let frame = rect.insetBy(dx: inset, dy: inset)
        let center = CGPoint(x: frame.midX, y: frame.midY)
        let radius = min(frame.width / 2 / cos(.pi / 6), frame.height / 2)
        let points = (0..<6).map { index -> CGPoint in
            let angle = Double(index) * .pi / 3 - .pi / 2
            return CGPoint(x: center.x + radius * cos(angle), y: center.y + radius * sin(angle))
        }
        var path = Path()
        for index in 0..<6 {
            let previous = points[(index + 5) % 6]
            let current = points[index]
            let next = points[(index + 1) % 6]
            let start = CGPoint(x: (previous.x + current.x) / 2, y: (previous.y + current.y) / 2)
            if index == 0 { path.move(to: start) }
            path.addArc(tangent1End: current, tangent2End: next, radius: cornerRadius)
        }
        path.closeSubpath()
        return path
    }

    func inset(by amount: CGFloat) -> RoundedHexagon {
        var shape = self
        shape.inset += amount
        return shape
    }
}
