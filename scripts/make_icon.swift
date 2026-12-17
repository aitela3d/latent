// Renders the app icon (SPEC §8: dark graphite rounded square, a centred bold rounded "L" in off-white,
// a small four-pointed sparkle at the upper right in burgundy) into
// Latent/Resources/Assets.xcassets/AppIcon.appiconset at all macOS sizes.
// The body follows Apple's 824/1024 grid with continuous corners, so macOS 26+ shows it as is
// instead of shrinking it onto a grey plate. Usage: swift scripts/make_icon.swift
import AppKit
import CoreGraphics
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let catalog = root.appendingPathComponent("Latent/Resources/Assets.xcassets")
let iconSet = catalog.appendingPathComponent("AppIcon.appiconset")

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

/// Four-pointed star with concave sides.
func sparkle(center: CGPoint, radius: CGFloat) -> CGPath {
    let path = CGMutablePath()
    let pinch = radius * 0.16
    let tips = [
        CGPoint(x: center.x, y: center.y + radius), CGPoint(x: center.x + radius, y: center.y),
        CGPoint(x: center.x, y: center.y - radius), CGPoint(x: center.x - radius, y: center.y),
    ]
    path.move(to: tips[0])
    for index in 0..<4 {
        let next = tips[(index + 1) % 4]
        let control = CGPoint(
            x: center.x + (tips[index].x + next.x - 2 * center.x) * 0.5 * pinch / radius,
            y: center.y + (tips[index].y + next.y - 2 * center.y) * 0.5 * pinch / radius)
        path.addQuadCurve(to: next, control: control)
    }
    path.closeSubpath()
    return path
}

func render(pixels: Int) -> CGImage? {
    let s = CGFloat(pixels)
    guard let space = CGColorSpace(name: CGColorSpace.sRGB),
        let ctx = CGContext(
            data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0, space: space,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { return nil }
    ctx.interpolationQuality = .high
    ctx.setShouldAntialias(true)

    let inset = s * 100 / 1024
    let body = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let squircle = RoundedRectangle(cornerRadius: body.width * 0.225, style: .continuous).path(in: body).cgPath

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.012), blur: s * 0.03, color: color(0x000000, 0.45))
    ctx.addPath(squircle)
    ctx.setFillColor(color(0x232326))
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(squircle)
    ctx.clip()
    if let gradient = CGGradient(
        colorsSpace: space, colors: [color(0x3A3A3F), color(0x1B1B1E)] as CFArray, locations: [0, 1])
    {
        ctx.drawLinearGradient(
            gradient, start: CGPoint(x: body.midX, y: body.maxY), end: CGPoint(x: body.midX, y: body.minY), options: [])
    }
    ctx.setStrokeColor(color(0xFFFFFF, 0.08))
    ctx.setLineWidth(max(1, s * 0.004))
    ctx.addPath(squircle)
    ctx.strokePath()
    ctx.restoreGState()

    // The "L", optically centred (slightly left, the sparkle balances the upper right).
    let size = body.width * 0.62
    let base = NSFont.systemFont(ofSize: size, weight: .heavy)
    let font = base.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: size) } ?? base
    let text = NSAttributedString(
        string: "L", attributes: [.font: font, .foregroundColor: NSColor(srgbRed: 0.95, green: 0.94, blue: 0.92, alpha: 1)])
    let line = CTLineCreateWithAttributedString(text)
    let bounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
    ctx.textPosition = CGPoint(
        x: body.midX - bounds.width / 2 - bounds.minX - body.width * 0.03,
        y: body.midY - bounds.height / 2 - bounds.minY)
    CTLineDraw(line, ctx)

    // Burgundy sparkle at the upper right of the letter.
    let star = sparkle(
        center: CGPoint(x: body.midX + body.width * 0.2, y: body.midY + body.width * 0.2),
        radius: body.width * (pixels <= 32 ? 0.15 : 0.11))
    ctx.addPath(star)
    ctx.setFillColor(color(0xC04A5E))
    ctx.fillPath()

    return ctx.makeImage()
}

func writePNG(_ image: CGImage, to url: URL) -> Bool {
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
    else { return false }
    CGImageDestinationAddImage(dest, image, nil)
    return CGImageDestinationFinalize(dest)
}

try? FileManager.default.createDirectory(at: iconSet, withIntermediateDirectories: true)
let info = ["author": "xcode", "version": 1] as [String: Any]
if let data = try? JSONSerialization.data(withJSONObject: ["info": info], options: [.prettyPrinted, .sortedKeys]) {
    try? data.write(to: catalog.appendingPathComponent("Contents.json"))
}
var images: [[String: String]] = []
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = points * scale
        let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
        guard let image = render(pixels: pixels), writePNG(image, to: iconSet.appendingPathComponent(name)) else {
            FileHandle.standardError.write(Data("failed to render \(name)\n".utf8))
            exit(1)
        }
        images.append(["filename": name, "idiom": "mac", "scale": "\(scale)x", "size": "\(points)x\(points)"])
    }
}
let contents: [String: Any] = ["images": images, "info": info]
if let data = try? JSONSerialization.data(withJSONObject: contents, options: [.prettyPrinted, .sortedKeys]) {
    try? data.write(to: iconSet.appendingPathComponent("Contents.json"))
}
print("Icon written to \(iconSet.path)")
