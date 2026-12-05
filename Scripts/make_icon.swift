// Draws the Never Sleep app icon: one bold open eye on a bright field.
// usage: swift Scripts/make_icon.swift <out-1024.png>
// The concept artwork is Assets/icon-source.png. This redraws it as exact
// geometry so the mark is symmetric and centered to the pixel, on the macOS
// icon shape (an 824 pt rounded square on a 1024 pt canvas).
import AppKit

let args = CommandLine.arguments
guard args.count == 2 else {
    FileHandle.standardError.write("usage: make_icon.swift <out.png>\n".data(using: .utf8)!)
    exit(2)
}

func color(_ hex: UInt32) -> NSColor {
    NSColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: 1
    )
}

let size = 1024
guard let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
) else { exit(1) }

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

// Field: white easing into a pale mist, with a hairline so it holds its edge on white.
let body = NSRect(x: 100, y: 100, width: 824, height: 824)
let shape = NSBezierPath(roundedRect: body, xRadius: 185, yRadius: 185)
NSGraphicsContext.saveGraphicsState()
shape.addClip()
NSGradient(starting: color(0xFFFFFF), ending: color(0xEDF2F6))?.draw(in: body, angle: -90)
color(0xDCE3E9).setStroke()
shape.lineWidth = 6 // half of it is clipped away, leaving a 3 px inner hairline
shape.stroke()
NSGraphicsContext.restoreGraphicsState()

// The eye: two identical arcs meeting in points, around one solid iris.
let center = NSPoint(x: 512, y: 512)
let halfWidth: CGFloat = 268
let halfHeight: CGFloat = 126
let radius = (halfWidth * halfWidth + halfHeight * halfHeight) / (2 * halfHeight)
let sweep = asin(halfWidth / radius) * 180 / .pi

color(0x1C6A94).setFill()
NSBezierPath(ovalIn: NSRect(x: center.x - 116, y: center.y - 116, width: 232, height: 232)).fill()

color(0xFFFFFF).setFill()
NSBezierPath(ovalIn: NSRect(x: center.x + 34, y: center.y + 38, width: 30, height: 30)).fill()

let eye = NSBezierPath()
eye.appendArc(
    withCenter: NSPoint(x: center.x, y: center.y + halfHeight - radius),
    radius: radius, startAngle: 90 + sweep, endAngle: 90 - sweep, clockwise: true
)
eye.appendArc(
    withCenter: NSPoint(x: center.x, y: center.y - halfHeight + radius),
    radius: radius, startAngle: 270 + sweep, endAngle: 270 - sweep, clockwise: true
)
eye.close()
eye.lineWidth = 46
eye.lineJoinStyle = .miter
eye.miterLimit = 10
color(0x121820).setStroke()
eye.stroke()

NSGraphicsContext.restoreGraphicsState()

guard let png = rep.representation(using: .png, properties: [:]) else { exit(1) }
try png.write(to: URL(fileURLWithPath: args[1]))
