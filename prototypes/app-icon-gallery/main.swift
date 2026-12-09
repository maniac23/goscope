// App-icon prototype for GoScope.
//
// Question: what should the GoScope app icon look like, and what should change
// between the light and dark system appearance?
//
// Throwaway. Not production code. Production should ship an icon with light and
// dark appearances (Icon Composer on macOS 26, or an asset catalog) instead of
// swapping NSApp.applicationIconImage at runtime; see README.md.
//
// Run: ./build.sh
// Export sheets and 1024 px PNGs: ./build.sh --export

import AppKit
import CoreText

// MARK: - Variants

enum Variant: Int, CaseIterable {
    case forecast, dial, split, windows, reticle

    var letter: String {
        ["A", "B", "C", "D", "E"][rawValue]
    }

    var name: String {
        switch self {
        case .forecast: "Forecast"
        case .dial: "Dial"
        case .split: "Split"
        case .windows: "Two Windows"
        case .reticle: "Reticle"
        }
    }

    var concept: String {
        switch self {
        case .forecast:
            "Usage against the cap: a solid history, a dotted now, and a dashed projection that meets the amber limit line. This is the forecast, not a generic signal."
        case .dial:
            "A 270° allowance dial: track, a filled arc to two-thirds, a knob, and the cap marked in amber. The product reads as a meter first."
        case .split:
            "A diagonal channel cut through a solid tile, the channel in the opposite theme, its lower half filled with the meter. Figure and ground swap; the slash is the progress."
        case .windows:
            "The two rolling windows as a labelled pixel chart: a five-cell 5H row over a seven-cell 7D row, each filled to its share. The labels carry the windows; the lengths carry the durations."
        case .reticle:
            "A scope reticle framing GoScope's two windows: a 5-hour meter above a weekly meter. The name and the product in one mark."
        }
    }

    var tradeoff: String {
        switch self {
        case .forecast:
            "Specific at 128 pt and still reads at 16 as a trace under a cap. The dashed projection and the amber line are the first things to disappear when small."
        case .dial:
            "The most legible at 16 pt and the only one that says \"allowance\" without explanation. Without the amber cap it is still the most generic gauge here."
        case .split:
            "The boldest silhouette in the Dock and a real inversion rather than a tint. A slash is abstract; it can read as \"broken\" before it reads as a scope."
        case .windows:
            "The most literal GoScope mark, and readable at 64 pt where the labels survive. At 16 pt the labels are gone and it is two bars of different lengths."
        case .reticle:
            "The most on-name and the most literal. Two meters inside the brackets are fragile at 16 pt; the brackets survive, the readout may not."
        }
    }

    var reaction: String {
        switch self {
        case .forecast:
            "Tile and grid flip; the trace stays blue and the cap stays amber. The curve is identical in both appearances."
        case .dial:
            "The tile flips paper ↔ charcoal. The track is translucent ink, so it flips with the tile; the filled arc and the amber cap tick stay."
        case .split:
            "Deliberately inverted: light mode is an ink tile with a paper channel, dark mode a paper tile with an ink channel. The meter keeps the accent."
        case .windows:
            "The tile flips; empty cells are translucent ink and flip with it. The filled cells keep the meter blue."
        case .reticle:
            "The tile flips; the brackets and the meter tracks flip with it. The fills keep the meter blue."
        }
    }
}

// MARK: - Palette

enum Appearance {
    case light, dark

    static var current: Appearance {
        let match = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua])
        return match == .darkAqua ? .dark : .light
    }

    var name: String {
        self == .light ? "Light" : "Dark"
    }

    var ink: NSColor {
        switch self {
        case .light: NSColor(srgbRed: 0.114, green: 0.114, blue: 0.122, alpha: 1)
        case .dark: NSColor(srgbRed: 0.961, green: 0.961, blue: 0.969, alpha: 1)
        }
    }

    var softInk: NSColor {
        ink.withAlphaComponent(self == .light ? 0.16 : 0.20)
    }

    var tileTop: NSColor {
        switch self {
        case .light: NSColor(srgbRed: 0.984, green: 0.984, blue: 0.992, alpha: 1)
        case .dark: NSColor(srgbRed: 0.176, green: 0.176, blue: 0.188, alpha: 1)
        }
    }

    var tileBottom: NSColor {
        switch self {
        case .light: NSColor(srgbRed: 0.902, green: 0.902, blue: 0.925, alpha: 1)
        case .dark: NSColor(srgbRed: 0.071, green: 0.071, blue: 0.078, alpha: 1)
        }
    }

    var rim: NSColor {
        switch self {
        case .light: NSColor.black.withAlphaComponent(0.06)
        case .dark: NSColor.white.withAlphaComponent(0.12)
        }
    }

    var contrastTop: NSColor {
        switch self {
        case .light: NSColor(srgbRed: 0.176, green: 0.176, blue: 0.188, alpha: 1)
        case .dark: NSColor(srgbRed: 0.984, green: 0.984, blue: 0.992, alpha: 1)
        }
    }

    var contrastBottom: NSColor {
        switch self {
        case .light: NSColor(srgbRed: 0.063, green: 0.063, blue: 0.071, alpha: 1)
        case .dark: NSColor(srgbRed: 0.894, green: 0.894, blue: 0.918, alpha: 1)
        }
    }

    var contrastMark: NSColor {
        switch self {
        case .light: NSColor(srgbRed: 0.949, green: 0.949, blue: 0.965, alpha: 1)
        case .dark: NSColor(srgbRed: 0.078, green: 0.078, blue: 0.086, alpha: 1)
        }
    }

    var contrastRim: NSColor {
        switch self {
        case .light: NSColor.white.withAlphaComponent(0.14)
        case .dark: NSColor.black.withAlphaComponent(0.08)
        }
    }

    var accent: NSColor {
        switch self {
        case .light: NSColor(srgbRed: 0, green: 0.400, blue: 0.800, alpha: 1)
        case .dark: NSColor(srgbRed: 0.039, green: 0.518, blue: 1.0, alpha: 1)
        }
    }

    var warning: NSColor {
        switch self {
        case .light: NSColor(srgbRed: 1.0, green: 0.584, blue: 0.0, alpha: 1)
        case .dark: NSColor(srgbRed: 1.0, green: 0.624, blue: 0.039, alpha: 1)
        }
    }

    var cellFill: NSColor {
        switch self {
        case .light: NSColor(srgbRed: 0.957, green: 0.957, blue: 0.965, alpha: 1)
        case .dark: NSColor(srgbRed: 0.157, green: 0.157, blue: 0.169, alpha: 1)
        }
    }

    var cellLabel: NSColor {
        switch self {
        case .light: NSColor.black.withAlphaComponent(0.52)
        case .dark: NSColor.white.withAlphaComponent(0.55)
        }
    }

    var wallpaper: [NSColor] {
        switch self {
        case .light:
            [NSColor(srgbRed: 0.847, green: 0.902, blue: 0.960, alpha: 1),
             NSColor(srgbRed: 0.741, green: 0.816, blue: 0.902, alpha: 1)]
        case .dark:
            [NSColor(srgbRed: 0.145, green: 0.176, blue: 0.220, alpha: 1),
             NSColor(srgbRed: 0.043, green: 0.063, blue: 0.090, alpha: 1)]
        }
    }

    var mutedInk: NSColor {
        switch self {
        case .light: NSColor.black.withAlphaComponent(0.55)
        case .dark: NSColor.white.withAlphaComponent(0.55)
        }
    }
}

// MARK: - Icon geometry

private enum IconShape {
    static let canvas: CGFloat = 1024

    /// 824 pt squircle on a 1024 pt canvas, the macOS app-icon proportion.
    static let tile = squirclePath(center: CGPoint(x: 512, y: 512), half: 412, exponent: 5)
}

func squirclePath(center: CGPoint, half: CGFloat, exponent: CGFloat) -> CGPath {
    let path = CGMutablePath()
    let steps = 360
    for step in 0...steps {
        let angle = CGFloat(step) / CGFloat(steps) * 2 * .pi
        let cosine = cos(angle)
        let sine = sin(angle)
        let x = center.x + half * copysign(pow(abs(cosine), 2 / exponent), cosine)
        let y = center.y + half * copysign(pow(abs(sine), 2 / exponent), sine)
        if step == 0 {
            path.move(to: CGPoint(x: x, y: y))
        } else {
            path.addLine(to: CGPoint(x: x, y: y))
        }
    }
    path.closeSubpath()
    return path
}

// MARK: - Icon drawing
//
// Everything is drawn in a 1024 × 1024 logical box, y-down. Callers pass a
// target rect; the box is scaled to it, so the same code is crisp at 16 pt,
// in the Dock at 56 pt, or in a 1024 px export.

func drawAppIcon(_ variant: Variant, appearance: Appearance, in rect: NSRect) {
    guard let context = NSGraphicsContext.current?.cgContext else { return }
    let flipped = NSGraphicsContext.current?.isFlipped ?? false
    let scale = rect.width / IconShape.canvas

    context.saveGState()
    if flipped {
        context.translateBy(x: rect.minX, y: rect.minY)
        context.scaleBy(x: scale, y: scale)
    } else {
        context.translateBy(x: rect.minX, y: rect.maxY)
        context.scaleBy(x: scale, y: -scale)
    }
    drawIconBody(variant, appearance: appearance, context: context)
    context.restoreGState()
}

private func drawIconBody(_ variant: Variant, appearance: Appearance, context: CGContext) {
    if variant == .split {
        drawTile(
            context,
            top: appearance.contrastTop,
            bottom: appearance.contrastBottom,
            rim: appearance.contrastRim
        )
    } else {
        drawTile(
            context,
            top: appearance.tileTop,
            bottom: appearance.tileBottom,
            rim: appearance.rim
        )
    }

    switch variant {
    case .forecast: drawForecast(context, appearance)
    case .dial: drawDial(context, appearance)
    case .split: drawSplit(context, appearance)
    case .windows: drawWindows(context, appearance)
    case .reticle: drawReticle(context, appearance)
    }
}

private func drawTile(_ context: CGContext, top: NSColor, bottom: NSColor, rim: NSColor) {
    let path = IconShape.tile

    context.saveGState()
    context.setShadow(
        offset: CGSize(width: 0, height: 16),
        blur: 30,
        color: NSColor.black.withAlphaComponent(0.30).cgColor
    )
    context.addPath(path)
    context.setFillColor(top.cgColor)
    context.fillPath()
    context.restoreGState()

    context.saveGState()
    context.addPath(path)
    context.clip()
    let space = CGColorSpaceCreateDeviceRGB()
    if let gradient = CGGradient(
        colorsSpace: space,
        colors: [top.cgColor, bottom.cgColor] as CFArray,
        locations: [0, 1]
    ) {
        context.drawLinearGradient(
            gradient,
            start: CGPoint(x: 512, y: 100),
            end: CGPoint(x: 512, y: 924),
            options: []
        )
    }
    context.restoreGState()

    context.addPath(path)
    context.setStrokeColor(rim.cgColor)
    context.setLineWidth(3)
    context.strokePath()
}

// A — usage against the cap, with a projection.
private func drawForecast(_ context: CGContext, _ appearance: Appearance) {
    let left: CGFloat = 206
    let right: CGFloat = 818
    let baseline: CGFloat = 704
    let limit: CGFloat = 352

    context.setStrokeColor(appearance.softInk.cgColor)
    context.setLineWidth(6)
    for y in [480.0, 592.0] {
        context.move(to: CGPoint(x: left, y: y))
        context.addLine(to: CGPoint(x: right, y: y))
        context.strokePath()
    }

    context.move(to: CGPoint(x: left, y: limit))
    context.addLine(to: CGPoint(x: right, y: limit))
    context.setStrokeColor(appearance.warning.cgColor)
    context.setLineWidth(34)
    context.strokePath()
    context.move(to: CGPoint(x: right, y: limit - 34))
    context.addLine(to: CGPoint(x: right, y: limit + 34))
    context.setLineWidth(34)
    context.strokePath()

    context.move(to: CGPoint(x: left, y: baseline))
    context.addLine(to: CGPoint(x: right, y: baseline))
    context.setStrokeColor(appearance.softInk.cgColor)
    context.setLineWidth(8)
    context.strokePath()

    let step = (right - left) / 6
    for tick in 0...6 {
        let x = left + CGFloat(tick) * step
        context.move(to: CGPoint(x: x, y: baseline + 6))
        context.addLine(to: CGPoint(x: x, y: baseline + 28))
        context.setLineWidth(6)
        context.strokePath()
    }

    let solid = [
        CGPoint(x: 206, y: 636),
        CGPoint(x: 286, y: 636),
        CGPoint(x: 330, y: 470),
        CGPoint(x: 404, y: 470),
        CGPoint(x: 452, y: 660),
        CGPoint(x: 532, y: 660),
        CGPoint(x: 578, y: 392),
        CGPoint(x: 656, y: 392),
    ]

    let area = CGMutablePath()
    area.move(to: CGPoint(x: solid[0].x, y: baseline))
    for point in solid {
        area.addLine(to: point)
    }
    area.addLine(to: CGPoint(x: solid[solid.count - 1].x, y: baseline))
    area.closeSubpath()
    context.addPath(area)
    context.setFillColor(appearance.accent.withAlphaComponent(0.16).cgColor)
    context.fillPath()

    let trace = CGMutablePath()
    trace.move(to: solid[0])
    for point in solid.dropFirst() {
        trace.addLine(to: point)
    }
    context.addPath(trace)
    context.setStrokeColor(appearance.accent.cgColor)
    context.setLineWidth(58)
    context.setLineCap(.round)
    context.setLineJoin(.round)
    context.strokePath()

    let now = solid[solid.count - 1]
    context.saveGState()
    context.setLineDash(phase: 0, lengths: [58, 40])
    context.move(to: now)
    context.addLine(to: CGPoint(x: 806, y: 300))
    context.setStrokeColor(appearance.accent.cgColor)
    context.setLineWidth(44)
    context.setLineCap(.round)
    context.strokePath()
    context.restoreGState()

    let tip = CGPoint(x: 806, y: 300)
    let dx: CGFloat = 150
    let dy: CGFloat = -92
    let length = sqrt(dx * dx + dy * dy)
    let ux = dx / length
    let uy = dy / length
    let base = CGPoint(x: tip.x - ux * 62, y: tip.y - uy * 62)
    let nx = -uy
    let ny = ux
    let head = CGMutablePath()
    head.move(to: tip)
    head.addLine(to: CGPoint(x: base.x + nx * 30, y: base.y + ny * 30))
    head.addLine(to: CGPoint(x: base.x - nx * 30, y: base.y - ny * 30))
    head.closeSubpath()
    context.addPath(head)
    context.setFillColor(appearance.accent.cgColor)
    context.fillPath()

    context.setFillColor(appearance.accent.cgColor)
    context.fillEllipse(in: CGRect(x: now.x - 32, y: now.y - 32, width: 64, height: 64))
}

// B — a 270° dial.
private func drawDial(_ context: CGContext, _ appearance: Appearance) {
    let center = CGPoint(x: 512, y: 512)
    let radius: CGFloat = 250
    let start: CGFloat = 135
    let sweep: CGFloat = 270
    let progress: CGFloat = 0.68

    strokeArc(
        context,
        center: center,
        radius: radius,
        start: start,
        end: start + sweep,
        color: appearance.softInk,
        width: 64
    )
    strokeArc(
        context,
        center: center,
        radius: radius,
        start: start,
        end: start + sweep * progress,
        color: appearance.accent,
        width: 64
    )

    for tick in 0...10 {
        let isCap = tick == 10
        let angle = start + sweep * CGFloat(tick) / 10
        let inner = point(center: center, radius: radius + 54, angle: angle)
        let outer = point(center: center, radius: radius + (isCap ? 96 : 82), angle: angle)
        let path = CGMutablePath()
        path.move(to: inner)
        path.addLine(to: outer)
        context.addPath(path)
        context.setStrokeColor((isCap ? appearance.warning : appearance.softInk).cgColor)
        context.setLineWidth(isCap ? 14 : 9)
        context.setLineCap(.butt)
        context.strokePath()
    }

    let knobCenter = point(center: center, radius: radius, angle: start + sweep * progress)
    context.setFillColor(appearance.accent.cgColor)
    context.fillEllipse(in: CGRect(x: knobCenter.x - 30, y: knobCenter.y - 30, width: 60, height: 60))
    context.setFillColor(appearance.tileBottom.cgColor)
    context.fillEllipse(in: CGRect(x: knobCenter.x - 12, y: knobCenter.y - 12, width: 24, height: 24))
}

// C — a diagonal channel cut through the tile, with the meter in the channel.
private func drawSplit(_ context: CGContext, _ appearance: Appearance) {
    context.saveGState()
    context.addPath(IconShape.tile)
    context.clip()

    let start = CGPoint(x: 88, y: 872)
    let end = CGPoint(x: 936, y: 152)

    context.move(to: start)
    context.addLine(to: end)
    context.setStrokeColor(appearance.contrastMark.cgColor)
    context.setLineWidth(190)
    context.setLineCap(.butt)
    context.strokePath()

    let low = CGPoint(
        x: start.x + (end.x - start.x) * 0.10,
        y: start.y + (end.y - start.y) * 0.10
    )
    let high = CGPoint(
        x: start.x + (end.x - start.x) * 0.62,
        y: start.y + (end.y - start.y) * 0.62
    )

    context.move(to: low)
    context.addLine(to: high)
    context.setStrokeColor(appearance.accent.cgColor)
    context.setLineWidth(88)
    context.strokePath()

    context.restoreGState()
}

// D — the two rolling windows, labelled on a shared start.
private func drawWindows(_ context: CGContext, _ appearance: Appearance) {
    let cell: CGFloat = 76
    let gap: CGFloat = 14
    let leftEdge: CGFloat = 260
    let rows: [(y: CGFloat, cells: Int, filled: Int, label: String)] = [
        (410, 5, 3, "5H"),
        (542, 7, 3, "7D"),
    ]

    for row in rows {
        for index in 0..<row.cells {
            let rect = CGRect(
                x: leftEdge + CGFloat(index) * (cell + gap),
                y: row.y,
                width: cell,
                height: cell
            )
            let color = index < row.filled ? appearance.accent : appearance.softInk
            context.setFillColor(color.cgColor)
            context.fill(rect)
        }

        drawIconLabel(
            row.label,
            rightEdge: 240,
            baseline: row.y + cell / 2 + 20,
            size: 58,
            color: appearance.ink.withAlphaComponent(0.62),
            context: context
        )
    }
}

// E — a scope reticle around the two windows.
private func drawReticle(_ context: CGContext, _ appearance: Appearance) {
    let inset: CGFloat = 238
    let arm: CGFloat = 206
    let stroke: CGFloat = 62
    let left = inset
    let top = inset
    let right = IconShape.canvas - inset
    let bottom = IconShape.canvas - inset

    let brackets = CGMutablePath()
    brackets.move(to: CGPoint(x: left, y: top + arm))
    brackets.addLine(to: CGPoint(x: left, y: top))
    brackets.addLine(to: CGPoint(x: left + arm, y: top))
    brackets.move(to: CGPoint(x: right - arm, y: top))
    brackets.addLine(to: CGPoint(x: right, y: top))
    brackets.addLine(to: CGPoint(x: right, y: top + arm))
    brackets.move(to: CGPoint(x: right, y: bottom - arm))
    brackets.addLine(to: CGPoint(x: right, y: bottom))
    brackets.addLine(to: CGPoint(x: right - arm, y: bottom))
    brackets.move(to: CGPoint(x: left + arm, y: bottom))
    brackets.addLine(to: CGPoint(x: left, y: bottom))
    brackets.addLine(to: CGPoint(x: left, y: bottom - arm))

    context.addPath(brackets)
    context.setStrokeColor(appearance.ink.cgColor)
    context.setLineWidth(stroke)
    context.setLineCap(.round)
    context.setLineJoin(.round)
    context.strokePath()

    let tracks: [(y: CGFloat, width: CGFloat, fill: CGFloat)] = [(424, 280, 0.70), (536, 400, 0.45)]
    for track in tracks {
        let rect = CGRect(x: 688 - track.width, y: track.y, width: track.width, height: 64)
        let path = CGPath(roundedRect: rect, cornerWidth: 32, cornerHeight: 32, transform: nil)
        context.addPath(path)
        context.setFillColor(appearance.softInk.cgColor)
        context.fillPath()

        context.saveGState()
        context.addPath(path)
        context.clip()
        context.setFillColor(appearance.accent.cgColor)
        context.fill(CGRect(x: rect.minX, y: rect.minY, width: rect.width * track.fill, height: rect.height))
        context.restoreGState()
    }
}

// MARK: - Shape helpers

private func drawIconLabel(
    _ text: String,
    rightEdge: CGFloat,
    baseline: CGFloat,
    size: CGFloat,
    color: NSColor,
    context: CGContext
) {
    let attributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.monospacedSystemFont(ofSize: size, weight: .bold),
        .foregroundColor: color,
        .kern: 2,
    ]
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes))
    var ascent: CGFloat = 0
    var descent: CGFloat = 0
    var leading: CGFloat = 0
    let width = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, &leading))

    context.saveGState()
    context.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
    context.textPosition = CGPoint(x: rightEdge - width, y: baseline)
    CTLineDraw(line, context)
    context.restoreGState()
}

private func strokeArc(
    _ context: CGContext,
    center: CGPoint,
    radius: CGFloat,
    start: CGFloat,
    end: CGFloat,
    color: NSColor,
    width: CGFloat
) {
    context.addPath(arcPath(center: center, radius: radius, start: start, end: end))
    context.setStrokeColor(color.cgColor)
    context.setLineWidth(width)
    context.setLineCap(.round)
    context.strokePath()
}

private func arcPath(center: CGPoint, radius: CGFloat, start: CGFloat, end: CGFloat) -> CGPath {
    let path = CGMutablePath()
    let steps = max(12, Int(abs(end - start) / 2))
    for step in 0...steps {
        let angle = (start + (end - start) * CGFloat(step) / CGFloat(steps)) * .pi / 180
        let point = CGPoint(
            x: center.x + radius * cos(angle),
            y: center.y + radius * sin(angle)
        )
        if step == 0 {
            path.move(to: point)
        } else {
            path.addLine(to: point)
        }
    }
    return path
}

private func point(center: CGPoint, radius: CGFloat, angle: CGFloat) -> CGPoint {
    let radians = angle * .pi / 180
    return CGPoint(x: center.x + radius * cos(radians), y: center.y + radius * sin(radians))
}

// MARK: - Images

func iconImage(_ variant: Variant, on appearance: Appearance) -> NSImage {
    NSImage(size: NSSize(width: IconShape.canvas, height: IconShape.canvas), flipped: true) { rect in
        drawAppIcon(variant, appearance: appearance, in: rect)
        return true
    }
}

// MARK: - Text helpers

func drawText(
    _ string: String,
    topLeft: NSPoint,
    width: CGFloat,
    size: CGFloat,
    weight: NSFont.Weight = .regular,
    color: NSColor,
    alignment: NSTextAlignment = .left,
    tracking: CGFloat? = nil
) {
    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = alignment
    paragraph.lineBreakMode = .byWordWrapping
    var attributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: size, weight: weight),
        .foregroundColor: color,
        .paragraphStyle: paragraph,
    ]
    if let tracking {
        attributes[.kern] = tracking
    }
    let text = NSAttributedString(string: string, attributes: attributes)
    let height = text.boundingRect(
        with: NSSize(width: width, height: 2000),
        options: [.usesLineFragmentOrigin]
    ).height
    text.draw(
        with: NSRect(x: topLeft.x, y: topLeft.y, width: width, height: ceil(height) + 2),
        options: [.usesLineFragmentOrigin]
    )
}

func drawPill(
    _ rect: NSRect,
    fill: NSColor? = nil,
    stroke: NSColor? = nil,
    radius: CGFloat = 8
) {
    let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
    if let fill {
        fill.setFill()
        path.fill()
    }
    if let stroke {
        stroke.setStroke()
        path.lineWidth = 1
        path.stroke()
    }
}

func drawStockIcon(
    _ symbol: String,
    symbolColor: NSColor,
    top: NSColor,
    bottom: NSColor,
    in rect: NSRect
) {
    let path = NSBezierPath(
        roundedRect: rect,
        xRadius: rect.width * 0.2237,
        yRadius: rect.width * 0.2237
    )
    NSGradient(starting: top, ending: bottom)?.draw(in: path, angle: -90)

    let configuration = NSImage.SymbolConfiguration(pointSize: rect.width * 0.5, weight: .semibold)
        .applying(NSImage.SymbolConfiguration(paletteColors: [symbolColor]))
    guard let image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?
        .withSymbolConfiguration(configuration) else { return }
    let side = rect.width * 0.52
    image.draw(
        in: NSRect(x: rect.midX - side / 2, y: rect.midY - side / 2, width: side, height: side),
        from: .zero,
        operation: .sourceOver,
        fraction: 1
    )
}

// MARK: - Live Dock demo

final class DockDemo {
    private var original: NSImage?
    private var token: NSObjectProtocol?

    var variant: Variant = .forecast {
        didSet { refreshIfEnabled() }
    }

    var isEnabled = true {
        didSet {
            if isEnabled { apply() } else { restore() }
        }
    }

    init() {
        original = NSApp.applicationIconImage
        token = DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name("AppleInterfaceThemeChangedNotification"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.refreshIfEnabled()
        }
        apply()
    }

    deinit {
        if let token {
            DistributedNotificationCenter.default().removeObserver(token)
        }
    }

    func refreshIfEnabled() {
        if isEnabled { apply() }
    }

    private func apply() {
        NSApp.applicationIconImage = iconImage(variant, on: .current)
    }

    private func restore() {
        NSApp.applicationIconImage = original
    }
}

// MARK: - Gallery

final class GalleryView: NSView {
    var variant: Variant = .forecast {
        didSet { variantChanged() }
    }

    private let prevButton = NSButton()
    private let nextButton = NSButton()
    private let adoptToggle = NSButton(
        checkboxWithTitle: "Adopt in the Dock (live)",
        target: nil,
        action: nil
    )
    private let demo = DockDemo()
    private var themeToken: NSObjectProtocol?

    weak var delegate: GalleryViewDelegate?

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true

        for (button, symbol, action) in [
            (prevButton, "chevron.left", #selector(previousVariant)),
            (nextButton, "chevron.right", #selector(nextVariant)),
        ] {
            button.isBordered = false
            button.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
            button.imagePosition = .imageOnly
            button.contentTintColor = .windowBackgroundColor
            button.target = self
            button.action = action
            addSubview(button)
        }

        adoptToggle.target = self
        adoptToggle.action = #selector(toggleAdopt)
        adoptToggle.font = .systemFont(ofSize: 11)
        adoptToggle.state = .on
        addSubview(adoptToggle)

        demo.variant = variant
        demo.isEnabled = true

        themeToken = DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name("AppleInterfaceThemeChangedNotification"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.needsDisplay = true
        }
    }

    required init?(coder: NSCoder) { fatalError() }

    deinit {
        if let themeToken {
            DistributedNotificationCenter.default().removeObserver(themeToken)
        }
    }

    override func layout() {
        super.layout()
        let pill = NSRect(x: (bounds.width - 400) / 2, y: 786, width: 400, height: 40)
        prevButton.frame = NSRect(x: pill.minX + 6, y: pill.minY + 6, width: 28, height: 28)
        nextButton.frame = NSRect(x: pill.maxX - 34, y: pill.minY + 6, width: 28, height: 28)
        adoptToggle.frame = NSRect(x: 24, y: 795, width: 260, height: 20)
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.windowBackgroundColor.setFill()
        bounds.fill()

        let width = bounds.width
        let margin: CGFloat = 24

        drawText(
            "App icon prototype",
            topLeft: NSPoint(x: margin, y: 18),
            width: 600,
            size: 21,
            weight: .semibold,
            color: .labelColor
        )
        drawText(
            "Five candidates, each with a light and a dark treatment. Flip with ← →; jump with 1–5.",
            topLeft: NSPoint(x: margin, y: 50),
            width: width - margin * 2 - 220,
            size: 12,
            color: .secondaryLabelColor
        )

        let system = Appearance.current
        drawText(
            "SYSTEM · \(system.name.uppercased())",
            topLeft: NSPoint(x: width - margin - 214, y: 22),
            width: 214,
            size: 9.5,
            weight: .semibold,
            color: .tertiaryLabelColor,
            alignment: .right,
            tracking: 0.6
        )

        let patchWidth = (width - margin * 2 - 16) / 2
        drawDock(
            in: NSRect(x: margin, y: 82, width: patchWidth, height: 118),
            appearance: .light
        )
        drawDock(
            in: NSRect(x: margin + patchWidth + 16, y: 82, width: patchWidth, height: 118),
            appearance: .dark
        )

        let card = NSRect(x: margin, y: 214, width: width - margin * 2, height: 552)
        drawCard(in: card)
        drawSwitcher()
        drawFooter()
    }

    // MARK: Dock simulation

    private func drawDock(in rect: NSRect, appearance: Appearance) {
        NSGraphicsContext.saveGraphicsState()
        let clip = NSBezierPath(roundedRect: rect, xRadius: 12, yRadius: 12)
        clip.addClip()

        NSGradient(colors: appearance.wallpaper)?.draw(in: rect, angle: 90)

        let blobs: [(CGFloat, CGFloat, CGFloat, NSColor)] = appearance == .light
            ? [(0.18, 0.30, 0.36, NSColor(srgbRed: 0.98, green: 0.78, blue: 0.50, alpha: 0.42)),
               (0.62, 0.22, 0.30, NSColor(srgbRed: 0.42, green: 0.70, blue: 0.95, alpha: 0.40)),
               (0.88, 0.45, 0.26, NSColor(srgbRed: 0.98, green: 0.62, blue: 0.72, alpha: 0.34))]
            : [(0.20, 0.34, 0.38, NSColor(srgbRed: 0.93, green: 0.55, blue: 0.28, alpha: 0.30)),
               (0.58, 0.20, 0.30, NSColor(srgbRed: 0.35, green: 0.66, blue: 0.95, alpha: 0.26)),
               (0.86, 0.42, 0.26, NSColor(srgbRed: 0.72, green: 0.36, blue: 0.82, alpha: 0.26))]
        for (fx, fy, fr, color) in blobs {
            let blob = NSRect(
                x: rect.minX + rect.width * fx - rect.width * fr,
                y: rect.minY + rect.height * fy - rect.width * fr,
                width: rect.width * fr * 2,
                height: rect.width * fr * 2
            )
            color.setFill()
            NSBezierPath(ovalIn: blob).fill()
        }

        let pillWidth: CGFloat = 404
        let pill = NSRect(
            x: rect.midX - pillWidth / 2,
            y: rect.maxY - 88,
            width: pillWidth,
            height: 76
        )
        let pillFill = appearance == .light
            ? NSColor.white.withAlphaComponent(0.40)
            : NSColor.white.withAlphaComponent(0.10)
        let pillStroke = appearance == .light
            ? NSColor.white.withAlphaComponent(0.60)
            : NSColor.white.withAlphaComponent(0.18)
        drawPill(pill, fill: pillFill, stroke: pillStroke, radius: 18)

        let iconSize: CGFloat = 56
        let gap: CGFloat = 12
        let slotWidth = iconSize + gap
        let total = CGFloat(5) * iconSize + CGFloat(4) * gap
        let startX = rect.midX - total / 2
        let iconY = pill.minY + 10

        let stock: [(Int, String, NSColor, NSColor, NSColor)] = [
            (0, "face.smiling.fill", .white,
             NSColor(srgbRed: 0.42, green: 0.74, blue: 1.0, alpha: 1),
             NSColor(srgbRed: 0.05, green: 0.42, blue: 0.95, alpha: 1)),
            (1, "safari", NSColor(srgbRed: 0.04, green: 0.52, blue: 1.0, alpha: 1),
             NSColor.white, NSColor(srgbRed: 0.91, green: 0.91, blue: 0.93, alpha: 1)),
            (3, "terminal.fill", .white,
             NSColor(srgbRed: 0.22, green: 0.22, blue: 0.24, alpha: 1),
             NSColor(srgbRed: 0.08, green: 0.08, blue: 0.09, alpha: 1)),
            (4, "gearshape.fill", .white,
             NSColor(srgbRed: 0.58, green: 0.58, blue: 0.61, alpha: 1),
             NSColor(srgbRed: 0.42, green: 0.42, blue: 0.45, alpha: 1)),
        ]

        // Stock icons use the same 824/1024 tile margin as the candidate, so the
        // Dock comparison is size-for-size.
        let stockInset = iconSize * 100 / IconShape.canvas
        for (slot, symbol, symbolColor, top, bottom) in stock {
            let frame = NSRect(
                x: startX + CGFloat(slot) * slotWidth,
                y: iconY,
                width: iconSize,
                height: iconSize
            ).insetBy(dx: stockInset, dy: stockInset)
            drawStockIcon(symbol, symbolColor: symbolColor, top: top, bottom: bottom, in: frame)
        }

        let currentFrame = NSRect(
            x: startX + 2 * slotWidth,
            y: iconY,
            width: iconSize,
            height: iconSize
        )
        drawAppIcon(variant, appearance: appearance, in: currentFrame)

        drawText(
            "DOCK · \(appearance.name.uppercased())",
            topLeft: NSPoint(x: rect.minX + 14, y: rect.minY + 10),
            width: 200,
            size: 9,
            weight: .semibold,
            color: appearance.mutedInk,
            tracking: 0.6
        )
        drawText(
            "current icon at 56 pt",
            topLeft: NSPoint(x: rect.minX + 14, y: rect.minY + 26),
            width: 200,
            size: 9,
            color: appearance.mutedInk.withAlphaComponent(0.7)
        )

        NSGraphicsContext.restoreGraphicsState()
    }

    // MARK: Variant card

    private func drawCard(in rect: NSRect) {
        drawPill(
            rect,
            fill: NSColor.controlBackgroundColor,
            stroke: NSColor.separatorColor.withAlphaComponent(0.5),
            radius: 14
        )

        let dividerX = rect.minX + 354
        NSColor.separatorColor.withAlphaComponent(0.5).setFill()
        NSRect(x: dividerX, y: rect.minY + 18, width: 1, height: rect.height - 36).fill()

        drawVariantCopy(in: rect)
        drawMatrix(in: rect)
        drawSizeLadder(in: rect)
    }

    private func drawVariantCopy(in card: NSRect) {
        let leftX = card.minX + 20
        drawText(
            variant.letter,
            topLeft: NSPoint(x: leftX, y: card.minY + 22),
            width: 24,
            size: 13,
            weight: .semibold,
            color: .tertiaryLabelColor
        )
        drawText(
            variant.name,
            topLeft: NSPoint(x: leftX + 24, y: card.minY + 18),
            width: 290,
            size: 17,
            weight: .semibold,
            color: .labelColor
        )
        drawText(
            variant.concept,
            topLeft: NSPoint(x: leftX, y: card.minY + 52),
            width: 300,
            size: 11.5,
            color: .labelColor
        )
        drawText(
            variant.tradeoff,
            topLeft: NSPoint(x: leftX, y: card.minY + 146),
            width: 300,
            size: 10.5,
            color: .secondaryLabelColor
        )

        NSColor.separatorColor.withAlphaComponent(0.5).setFill()
        NSRect(x: leftX, y: card.minY + 246, width: 296, height: 1).fill()

        drawText(
            "THEME REACTION",
            topLeft: NSPoint(x: leftX, y: card.minY + 258),
            width: 200,
            size: 9,
            weight: .semibold,
            color: .tertiaryLabelColor,
            tracking: 0.6
        )
        drawText(
            variant.reaction,
            topLeft: NSPoint(x: leftX, y: card.minY + 276),
            width: 300,
            size: 10.5,
            color: .secondaryLabelColor
        )

        drawText(
            "AT 128 PT",
            topLeft: NSPoint(x: leftX, y: card.minY + 360),
            width: 200,
            size: 9,
            weight: .semibold,
            color: .tertiaryLabelColor,
            tracking: 0.6
        )
        for (index, appearance) in [Appearance.light, .dark].enumerated() {
            let chip = NSRect(
                x: leftX + CGFloat(index) * 148,
                y: card.minY + 376,
                width: 140,
                height: 140
            )
            drawPill(chip, fill: appearance.cellFill, radius: 12)
            drawAppIcon(
                variant,
                appearance: appearance,
                in: NSRect(x: chip.minX + 10, y: chip.minY + 8, width: 120, height: 120)
            )
            drawText(
                appearance.name,
                topLeft: NSPoint(x: chip.minX, y: chip.maxY + 5),
                width: chip.width,
                size: 9,
                color: .tertiaryLabelColor,
                alignment: .center
            )
        }
    }

    private func drawMatrix(in card: NSRect) {
        let rightX = card.minX + 372
        let rightMax = card.maxX - 18
        let labelWidth: CGFloat = 46
        let columnWidth = (rightMax - rightX - labelWidth) / CGFloat(Variant.allCases.count)
        let chipWidth = columnWidth - 10
        let headerY = card.minY + 14

        for (column, candidate) in Variant.allCases.enumerated() {
            let x = rightX + labelWidth + CGFloat(column) * columnWidth
            let selected = candidate == variant
            drawText(
                "\(candidate.letter)  \(candidate.name)",
                topLeft: NSPoint(x: x, y: headerY),
                width: chipWidth,
                size: 10.5,
                weight: selected ? .semibold : .medium,
                color: selected ? .labelColor : .secondaryLabelColor,
                alignment: .center
            )
            if selected {
                NSColor.controlAccentColor.setFill()
                NSBezierPath(
                    roundedRect: NSRect(x: x + chipWidth / 2 - 11, y: headerY + 16, width: 22, height: 2),
                    xRadius: 1,
                    yRadius: 1
                ).fill()
            }

            for (row, appearance) in [Appearance.light, .dark].enumerated() {
                let chip = NSRect(
                    x: x + 5,
                    y: headerY + 26 + CGFloat(row) * 100,
                    width: chipWidth,
                    height: 92
                )
                drawPill(chip, fill: appearance.cellFill, radius: 12)
                drawAppIcon(
                    candidate,
                    appearance: appearance,
                    in: NSRect(x: chip.midX - 38, y: chip.minY + 8, width: 76, height: 76)
                )
            }
        }

        for (row, label) in ["LIGHT", "DARK"].enumerated() {
            drawText(
                label,
                topLeft: NSPoint(x: rightX, y: card.minY + 76 + CGFloat(row) * 100),
                width: labelWidth - 8,
                size: 9,
                weight: .semibold,
                color: .tertiaryLabelColor,
                tracking: 0.6
            )
        }
    }

    private func drawSizeLadder(in card: NSRect) {
        let rightX = card.minX + 372
        let labelWidth: CGFloat = 46
        let contentX = rightX + labelWidth
        let contentWidth = card.maxX - 18 - contentX
        let sizes: [CGFloat] = [16, 32, 64, 128]
        let slotWidth = contentWidth / CGFloat(sizes.count)

        drawText(
            "CURRENT VARIANT · TRUE SIZE",
            topLeft: NSPoint(x: contentX, y: card.minY + 238),
            width: 400,
            size: 9,
            weight: .semibold,
            color: .tertiaryLabelColor,
            tracking: 0.6
        )

        for (row, appearance) in [Appearance.light, .dark].enumerated() {
            let rowY = card.minY + 254 + CGFloat(row) * 146
            drawText(
                appearance.name.uppercased(),
                topLeft: NSPoint(x: rightX, y: rowY + 2),
                width: labelWidth - 8,
                size: 9,
                weight: .semibold,
                color: .tertiaryLabelColor,
                tracking: 0.6
            )

            for (column, size) in sizes.enumerated() {
                let slotMinX = contentX + CGFloat(column) * slotWidth
                let iconX = slotMinX + (slotWidth - size) / 2
                let iconY = rowY + 128 - size
                drawAppIcon(
                    variant,
                    appearance: appearance,
                    in: NSRect(x: iconX, y: iconY, width: size, height: size)
                )
                drawText(
                    "\(Int(size)) pt",
                    topLeft: NSPoint(x: slotMinX, y: rowY + 132),
                    width: slotWidth,
                    size: 9,
                    color: .tertiaryLabelColor,
                    alignment: .center
                )
            }
        }
    }

    // MARK: Switcher and footer

    private func drawSwitcher() {
        let width = bounds.width
        let pill = NSRect(x: (width - 400) / 2, y: 786, width: 400, height: 40)
        drawPill(pill, fill: NSColor.labelColor, stroke: nil, radius: 20)
        let labelColor = NSColor.windowBackgroundColor

        drawText(
            "\(variant.letter) · \(variant.name)",
            topLeft: NSPoint(x: pill.minX + 40, y: pill.minY + 7),
            width: pill.width - 80,
            size: 13,
            weight: .semibold,
            color: labelColor,
            alignment: .center
        )
        drawText(
            "\(variant.rawValue + 1) of \(Variant.allCases.count)",
            topLeft: NSPoint(x: pill.minX + 40, y: pill.minY + 24),
            width: pill.width - 80,
            size: 9,
            color: labelColor.withAlphaComponent(0.6),
            alignment: .center
        )
    }

    private func drawFooter() {
        drawText(
            "GoScope is menu-bar-only: this icon appears in Finder, About, Settings and notifications. The Dock here is a judging aid.",
            topLeft: NSPoint(x: 24, y: 842),
            width: bounds.width - 48,
            size: 10,
            color: .tertiaryLabelColor
        )
    }

    // MARK: Actions

    private func variantChanged() {
        demo.variant = variant
        needsDisplay = true
        delegate?.galleryDidChange(variant: variant)
    }

    @objc private func previousVariant() {
        variant = Variant(rawValue: (variant.rawValue + Variant.allCases.count - 1) % Variant.allCases.count)!
    }

    @objc private func nextVariant() {
        variant = Variant(rawValue: (variant.rawValue + 1) % Variant.allCases.count)!
    }

    @objc private func toggleAdopt() {
        demo.isEnabled = adoptToggle.state == .on
    }

    func handleKey(_ event: NSEvent) -> Bool {
        switch event.keyCode {
        case 123:
            previousVariant()
            return true
        case 124:
            nextVariant()
            return true
        default:
            break
        }
        if let characters = event.charactersIgnoringModifiers,
           let value = Int(characters),
           value >= 1, value <= Variant.allCases.count {
            variant = Variant(rawValue: value - 1)!
            return true
        }
        return false
    }
}

protocol GalleryViewDelegate: AnyObject {
    func galleryDidChange(variant: Variant)
}

// MARK: - Export

final class IconSheetView: NSView {
    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        NSColor(srgbRed: 0.957, green: 0.957, blue: 0.965, alpha: 1).setFill()
        bounds.fill()

        let margin: CGFloat = 30
        let ink = NSColor(srgbRed: 0.114, green: 0.114, blue: 0.122, alpha: 1)
        let secondary = ink.withAlphaComponent(0.52)

        drawText(
            "GoScope app icons — light and dark",
            topLeft: NSPoint(x: margin, y: 22),
            width: 700,
            size: 16,
            weight: .semibold,
            color: ink
        )
        drawText(
            "824 pt squircle on a 1024 pt canvas. One-shot previews at 128 pt; the ladder is at true size.",
            topLeft: NSPoint(x: margin, y: 46),
            width: 800,
            size: 10,
            color: secondary
        )

        let rowHeight: CGFloat = 210
        let firstRowY: CGFloat = 82

        for (row, candidate) in Variant.allCases.enumerated() {
            let rowY = firstRowY + CGFloat(row) * rowHeight

            drawText(
                candidate.letter,
                topLeft: NSPoint(x: margin, y: rowY + 54),
                width: 20,
                size: 11,
                weight: .semibold,
                color: secondary
            )
            drawText(
                candidate.name,
                topLeft: NSPoint(x: margin + 22, y: rowY + 50),
                width: 190,
                size: 14,
                weight: .semibold,
                color: ink
            )
            drawText(
                candidate.reaction,
                topLeft: NSPoint(x: margin + 22, y: rowY + 72),
                width: 200,
                size: 9,
                color: secondary
            )

            for (column, appearance) in [Appearance.light, .dark].enumerated() {
                let chip = NSRect(
                    x: margin + 236 + CGFloat(column) * 156,
                    y: rowY + 30,
                    width: 148,
                    height: 148
                )
                drawPill(chip, fill: appearance.cellFill, radius: 14)
                drawAppIcon(
                    candidate,
                    appearance: appearance,
                    in: NSRect(x: chip.minX + 10, y: chip.minY + 8, width: 128, height: 128)
                )
                drawText(
                    appearance.name.uppercased(),
                    topLeft: NSPoint(x: chip.minX, y: chip.maxY + 6),
                    width: chip.width,
                    size: 9,
                    weight: .semibold,
                    color: secondary,
                    alignment: .center,
                    tracking: 0.6
                )
            }

            let ladderX = margin + 566
            let ladderWidth: CGFloat = 680
            let sizes: [CGFloat] = [16, 32, 64]
            let slotWidth = ladderWidth / CGFloat(sizes.count)

            for (column, size) in sizes.enumerated() {
                drawText(
                    "\(Int(size)) pt",
                    topLeft: NSPoint(x: ladderX + CGFloat(column) * slotWidth, y: rowY + 6),
                    width: slotWidth,
                    size: 8.5,
                    color: secondary,
                    alignment: .center
                )
            }

            for (appearanceRow, appearance) in [Appearance.light, .dark].enumerated() {
                let baseline = rowY + 96 + CGFloat(appearanceRow) * 78
                drawText(
                    appearanceRow == 0 ? "L" : "D",
                    topLeft: NSPoint(x: ladderX - 18, y: baseline - 16),
                    width: 12,
                    size: 9,
                    weight: .semibold,
                    color: secondary,
                    alignment: .center
                )
                for (column, size) in sizes.enumerated() {
                    let slotMinX = ladderX + CGFloat(column) * slotWidth
                    let iconX = slotMinX + (slotWidth - size) / 2
                    drawAppIcon(
                        candidate,
                        appearance: appearance,
                        in: NSRect(x: iconX, y: baseline - size, width: size, height: size)
                    )
                }
            }

            if row < Variant.allCases.count - 1 {
                NSColor.black.withAlphaComponent(0.08).setFill()
                NSRect(x: margin, y: rowY + rowHeight - 12, width: bounds.width - margin * 2, height: 1).fill()
            }
        }
    }
}

func renderPNG(view: NSView, scale: CGFloat, to url: URL) {
    let pixelWidth = Int(view.bounds.width * scale)
    let pixelHeight = Int(view.bounds.height * scale)
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixelWidth,
        pixelsHigh: pixelHeight,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else { return }
    rep.size = view.bounds.size
    view.cacheDisplay(in: view.bounds, to: rep)
    guard let data = rep.representation(using: .png, properties: [:]) else { return }
    try? data.write(to: url)
}

func renderIconPNG(_ variant: Variant, appearance: Appearance, pixels: Int, to url: URL) {
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixels,
        pixelsHigh: pixels,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ), let context = NSGraphicsContext(bitmapImageRep: rep) else { return }
    rep.size = NSSize(width: pixels, height: pixels)

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    drawAppIcon(
        variant,
        appearance: appearance,
        in: NSRect(x: 0, y: 0, width: CGFloat(pixels), height: CGFloat(pixels))
    )
    NSGraphicsContext.restoreGraphicsState()

    guard let data = rep.representation(using: .png, properties: [:]) else { return }
    try? data.write(to: url)
}

func exportEverything(to directory: URL) {
    try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let iconsDirectory = directory.appendingPathComponent("icons", isDirectory: true)
    try? FileManager.default.createDirectory(at: iconsDirectory, withIntermediateDirectories: true)

    for variant in Variant.allCases {
        for appearance in [Appearance.light, .dark] {
            let name = "\(variant.letter)-\(appearance.name.lowercased()).png"
            renderIconPNG(
                variant,
                appearance: appearance,
                pixels: 1024,
                to: iconsDirectory.appendingPathComponent(name)
            )
        }
    }

    let sheetSize = NSSize(width: 1280, height: 82 + 5 * 210 + 20)
    let sheet = IconSheetView(frame: NSRect(origin: .zero, size: sheetSize))
    renderPNG(view: sheet, scale: 2, to: directory.appendingPathComponent("app-icon-sheet.png"))
}

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate, GalleryViewDelegate {
    private var window: NSWindow!
    private var gallery: GalleryView!
    private var keyMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let size = NSSize(width: 1280, height: 880)
        gallery = GalleryView(frame: NSRect(origin: .zero, size: size))
        gallery.delegate = self

        window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "GoScope — App Icon Prototype"
        window.setContentSize(size)
        gallery.frame = NSRect(origin: .zero, size: size)
        window.contentView = gallery
        window.contentMinSize = size
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, self.window.isKeyWindow else { return event }
            if event.modifierFlags.intersection([.command, .control, .option]).isEmpty,
               self.gallery.handleKey(event) {
                return nil
            }
            return event
        }

        if let exportIndex = CommandLine.arguments.firstIndex(of: "--export"),
           CommandLine.arguments.count > exportIndex + 1 {
            let directory = URL(fileURLWithPath: CommandLine.arguments[exportIndex + 1])
            exportEverything(to: directory)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
                guard let self else { return }
                self.window.layoutIfNeeded()
                self.gallery.layoutSubtreeIfNeeded()
                self.gallery.displayIfNeeded()
                renderPNG(
                    view: self.gallery,
                    scale: 2,
                    to: directory.appendingPathComponent("app-icon-gallery.png")
                )
                print("exported to \(directory.path)")
                NSApp.terminate(nil)
            }
        }
    }

    func galleryDidChange(variant: Variant) {
        window.title = "GoScope — App Icon Prototype — \(variant.letter) \(variant.name)"
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
