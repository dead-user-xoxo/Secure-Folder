import AppKit

func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: a)
}

func render(_ px: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: px, height: px)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let s = CGFloat(px) / 1024
    func r(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> NSRect {
        NSRect(x: x * s, y: y * s, width: w * s, height: h * s)
    }
    func rounded(_ rect: NSRect, _ radius: CGFloat) -> NSBezierPath {
        NSBezierPath(roundedRect: rect, xRadius: radius * s, yRadius: radius * s)
    }

    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
    shadow.shadowOffset = NSSize(width: 0, height: -12 * s)
    shadow.shadowBlurRadius = 24 * s

    NSGraphicsContext.saveGraphicsState()
    shadow.set()
    let tile = rounded(r(100, 100, 824, 824), 185)
    color(18, 18, 20).setFill()
    tile.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(starting: color(8, 8, 10), ending: color(38, 39, 43))!.draw(in: tile, angle: 90)

    color(58, 60, 66).setFill()
    rounded(r(210, 600, 240, 96), 32).fill()
    rounded(r(210, 300, 604, 360), 44).fill()

    NSGraphicsContext.saveGraphicsState()
    shadow.set()
    let front = rounded(r(192, 270, 640, 350), 48)
    color(80, 82, 90).setFill()
    front.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(starting: color(62, 64, 70), ending: color(104, 107, 116))!.draw(in: front, angle: 90)

    let shackle = NSBezierPath()
    shackle.lineWidth = 36 * s
    shackle.lineCapStyle = .round
    shackle.move(to: NSPoint(x: 440 * s, y: 470 * s))
    shackle.line(to: NSPoint(x: 440 * s, y: 520 * s))
    shackle.appendArc(withCenter: NSPoint(x: 512 * s, y: 520 * s), radius: 72 * s, startAngle: 180, endAngle: 0, clockwise: true)
    shackle.line(to: NSPoint(x: 584 * s, y: 470 * s))
    color(205, 208, 214).setStroke()
    shackle.stroke()

    NSGraphicsContext.saveGraphicsState()
    shadow.set()
    let body = rounded(r(392, 312, 240, 190), 38)
    color(236, 238, 242).setFill()
    body.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(starting: color(196, 199, 206), ending: color(250, 251, 253))!.draw(in: body, angle: 90)

    color(20, 20, 22).setFill()
    NSBezierPath(ovalIn: r(490, 400, 44, 44)).fill()
    rounded(r(502, 352, 20, 64), 10).fill()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let outDir = URL(fileURLWithPath: CommandLine.arguments[1])
let iconset = outDir.appendingPathComponent("AppIcon.iconset")
try? FileManager.default.removeItem(at: iconset)
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
for base in [16, 32, 128, 256, 512] {
    try render(base).write(to: iconset.appendingPathComponent("icon_\(base)x\(base).png"))
    try render(base * 2).write(to: iconset.appendingPathComponent("icon_\(base)x\(base)@2x.png"))
}
try render(1024).write(to: outDir.appendingPathComponent("AppIcon-1024.png"))
