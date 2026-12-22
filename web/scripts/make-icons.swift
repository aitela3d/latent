// The phone icon: the design of scripts/make_icon.swift without margins, because phones cut the corners themselves.
// Usage: swift web/scripts/make-icons.swift
import AppKit
import ImageIO
import UniformTypeIdentifiers

let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("public")
let space = CGColorSpace(name: CGColorSpace.sRGB)!
func color(_ hex: UInt32) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
}
func sparkle(_ c: CGPoint, _ r: CGFloat) -> CGPath {
    let path = CGMutablePath()
    let tips = [CGPoint(x: c.x, y: c.y + r), CGPoint(x: c.x + r, y: c.y), CGPoint(x: c.x, y: c.y - r), CGPoint(x: c.x - r, y: c.y)]
    path.move(to: tips[0])
    for i in 0..<4 {
        let next = tips[(i + 1) % 4]
        path.addQuadCurve(to: next, control: CGPoint(x: c.x + (tips[i].x + next.x - 2 * c.x) * 0.08, y: c.y + (tips[i].y + next.y - 2 * c.y) * 0.08))
    }
    path.closeSubpath()
    return path
}
for (name, pixels) in [("apple-touch-icon", 180), ("icon-192", 192), ("icon-512", 512)] {
    let s = CGFloat(pixels)
    let ctx = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    let plate = CGGradient(colorsSpace: space, colors: [color(0x3A3A3F), color(0x1B1B1E)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(plate, start: CGPoint(x: 0, y: s), end: .zero, options: [])
    let size = s * 0.58
    let base = NSFont.systemFont(ofSize: size, weight: .heavy)
    let font = base.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: size) } ?? base
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: "L", attributes: [.font: font, .foregroundColor: NSColor(srgbRed: 0.95, green: 0.94, blue: 0.92, alpha: 1)]))
    let box = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
    ctx.textPosition = CGPoint(x: s / 2 - box.width / 2 - box.minX - s * 0.03, y: s / 2 - box.height / 2 - box.minY)
    CTLineDraw(line, ctx)
    ctx.addPath(sparkle(CGPoint(x: s * 0.68, y: s * 0.67), s * 0.1))
    ctx.setFillColor(color(0xC04A5E))
    ctx.fillPath()
    let file = CGImageDestinationCreateWithURL(folder.appendingPathComponent("\(name).png") as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(file, ctx.makeImage()!, nil)
    CGImageDestinationFinalize(file)
}
