import AppKit

let width: CGFloat = 660
let height: CGFloat = 400

func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: a)
}

func drawText(_ text: String, size: CGFloat, weight: NSFont.Weight, color: NSColor, centerX: CGFloat, topY: CGFloat, scale: CGFloat) {
    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = .center
    let attrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: size * scale, weight: weight),
        .foregroundColor: color,
        .paragraphStyle: paragraph,
        .kern: 0.3 * scale
    ]
    let string = NSAttributedString(string: text, attributes: attrs)
    let box = string.size()
    let y = (height - topY) * scale - box.height
    string.draw(in: NSRect(x: centerX * scale - 300 * scale, y: y, width: 600 * scale, height: box.height))
}

func render(scale: CGFloat, footer: String) -> Data {
    let px = Int(width * scale)
    let py = Int(height * scale)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: py, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: px, height: py)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let full = NSRect(x: 0, y: 0, width: CGFloat(px), height: CGFloat(py))
    NSGradient(starting: color(16, 16, 18), ending: color(40, 41, 45))!.draw(in: full, angle: 90)

    drawText("Secure Folder", size: 24, weight: .semibold, color: color(240, 241, 244), centerX: width / 2, topY: 34, scale: scale)
    drawText("Drag the app onto the Applications folder to install", size: 12.5, weight: .regular, color: color(160, 163, 170), centerX: width / 2, topY: 68, scale: scale)

    let cardShadow = NSShadow()
    cardShadow.shadowColor = NSColor.black.withAlphaComponent(0.45)
    cardShadow.shadowOffset = NSSize(width: 0, height: -4 * scale)
    cardShadow.shadowBlurRadius = 14 * scale
    for centerX in [CGFloat(170), CGFloat(490)] {
        let rect = NSRect(x: (centerX - 92) * scale, y: (height - 306) * scale, width: 184 * scale, height: 206 * scale)
        let card = NSBezierPath(roundedRect: rect, xRadius: 22 * scale, yRadius: 22 * scale)
        NSGraphicsContext.saveGraphicsState()
        cardShadow.set()
        color(232, 233, 236).setFill()
        card.fill()
        NSGraphicsContext.restoreGraphicsState()
        NSGradient(starting: color(222, 224, 228), ending: color(246, 247, 249))!.draw(in: card, angle: 90)
    }

    let arrowY = (height - 196) * scale
    let arrow = NSBezierPath()
    arrow.lineWidth = 5 * scale
    arrow.lineCapStyle = .round
    arrow.lineJoinStyle = .round
    arrow.move(to: NSPoint(x: 268 * scale, y: arrowY))
    arrow.line(to: NSPoint(x: 392 * scale, y: arrowY))
    arrow.move(to: NSPoint(x: 372 * scale, y: arrowY + 18 * scale))
    arrow.line(to: NSPoint(x: 394 * scale, y: arrowY))
    arrow.line(to: NSPoint(x: 372 * scale, y: arrowY - 18 * scale))
    color(150, 153, 160).setStroke()
    arrow.stroke()

    let line = NSBezierPath(rect: NSRect(x: 40 * scale, y: 50 * scale, width: (width - 80) * scale, height: 1 * scale))
    color(255, 255, 255, 0.08).setFill()
    line.fill()
    drawText(footer, size: 11, weight: .regular, color: color(120, 123, 130), centerX: width / 2, topY: 366, scale: scale)

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let out = URL(fileURLWithPath: CommandLine.arguments[1])
let footer = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : ""
try render(scale: 1, footer: footer).write(to: out.appendingPathComponent("background.png"))
try render(scale: 2, footer: footer).write(to: out.appendingPathComponent("background@2x.png"))
