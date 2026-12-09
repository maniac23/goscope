// Status-icon prototype for GoScope.
//
// Question: which custom menu-bar mark should represent GoScope, and how should
// it carry the warning state — a badge dot, a coloured piece of the mark, or the
// whole mark?
//
// Throwaway. Not production code. Production must adopt template images where
// possible and rebuild on appearance changes; see README.md.
//
// Run: ./build.sh
// Export contact sheets: ./build.sh --export

import AppKit

// MARK: - State mirror
//
// Mirrors StatusItemState.warningTone in GoScopeCore. Kept inline so the
// prototype builds without the package.

enum Tone {
    case red, amber, grey
}

enum PState: Int, CaseIterable {
    case none, nearLimit, limit, rejected, noUsageAccess, stale, offline

    var word: String {
        switch self {
        case .none: "up to date"
        case .nearLimit: "near limit"
        case .limit: "at limit"
        case .rejected: "key rejected"
        case .noUsageAccess: "no usage access"
        case .stale: "stale"
        case .offline: "offline"
        }
    }

    var chip: String {
        self == .none ? "fine" : word
    }

    var tone: Tone? {
        switch self {
        case .none: nil
        case .rejected, .limit: .red
        case .noUsageAccess, .stale, .nearLimit: .amber
        case .offline: .grey
        }
    }
}

enum Variant: Int, CaseIterable {
    case shade, base, corner, meter, prompt

    var letter: String {
        ["A", "B", "C", "D", "E"][rawValue]
    }

    var name: String {
        switch self {
        case .shade: "Shade O"
        case .base: "Base O"
        case .corner: "Corner O"
        case .meter: "Meter O"
        case .prompt: "Prompt"
        }
    }

    var concept: String {
        switch self {
        case .shade:
            "The OpenCode O itself: counter shade in the lower two-thirds, carrying the state instead of the logo's grey."
        case .base:
            "The bottom stroke of the O is the state. The frame stays whole; the colour reads as a base line."
        case .corner:
            "The top-right corner of the stroke is the state. Smallest colour area; the O is otherwise untouched."
        case .meter:
            "A level bar inside the O's counter. The O is the window, the bar is the allowance."
        case .prompt:
            "A terminal prompt: chevron and block cursor, the cursor carrying the state. The only non-O mark."
        }
    }

    var tradeoff: String {
        switch self {
        case .shade:
            "Closest to the brand, and the largest colour patch. But it recolours the official counter shade, which the brand rules forbid, and reads as \"OpenCode\", not \"GoScope\"."
        case .base:
            "A 3.3 pt bar at 18 pt: visible, but it can read as an underline rather than a state."
        case .corner:
            "A 3.3 pt square. It can look like a dust speck on the frame at 1x."
        case .meter:
            "Most \"meter\", least like the logo. The bar is 2.2 pt tall and sits alone in the counter."
        case .prompt:
            "Reads as \"a terminal app\" more than OpenCode. Clear at 1x, but the least specific to the product."
        }
    }
}

/// The OpenCode O: 4:5, stroke = a quarter of the width, square corners.
private enum OMark {
    static let height: CGFloat = 16.4
    static let width: CGFloat = height * 4 / 5
    static let x: CGFloat = (20 - width) / 2
    static let y: CGFloat = 0.8
    static let stroke: CGFloat = width / 4

    static var rect: CGRect { CGRect(x: x, y: y, width: width, height: height) }
    static var counter: CGRect { rect.insetBy(dx: stroke, dy: stroke) }
}

func toneColor(_ tone: Tone, on appearance: Appearance) -> NSColor {
    switch (tone, appearance) {
    case (.red, .light): NSColor(srgbRed: 1.0, green: 59 / 255, blue: 48 / 255, alpha: 1)
    case (.red, .dark): NSColor(srgbRed: 1.0, green: 69 / 255, blue: 58 / 255, alpha: 1)
    case (.amber, .light): NSColor(srgbRed: 1.0, green: 149 / 255, blue: 0, alpha: 1)
    case (.amber, .dark): NSColor(srgbRed: 1.0, green: 159 / 255, blue: 10 / 255, alpha: 1)
    case (.grey, .light): NSColor(srgbRed: 142 / 255, green: 142 / 255, blue: 147 / 255, alpha: 1)
    case (.grey, .dark): NSColor(srgbRed: 152 / 255, green: 152 / 255, blue: 157 / 255, alpha: 1)
    }
}

enum Appearance {
    case light, dark

    var ink: NSColor {
        switch self {
        case .light: NSColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.88)
        case .dark: NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.92)
        }
    }

    var faintInk: NSColor {
        switch self {
        case .light: NSColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.24)
        case .dark: NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.26)
        }
    }

    var mutedInk: NSColor {
        switch self {
        case .light: NSColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.45)
        case .dark: NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.45)
        }
    }

    var cellFill: NSColor {
        switch self {
        case .light: NSColor(srgbRed: 0.965, green: 0.965, blue: 0.973, alpha: 1)
        case .dark: NSColor(srgbRed: 0.145, green: 0.149, blue: 0.161, alpha: 1)
        }
    }

    var cellLabel: NSColor {
        switch self {
        case .light: NSColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.52)
        case .dark: NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.55)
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

    var barTint: NSColor {
        switch self {
        case .light: NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.46)
        case .dark: NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.07)
        }
    }

    static var current: Appearance {
        let match = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua])
        return match == .darkAqua ? .dark : .light
    }
}

// MARK: - Icon drawing
//
// Everything is drawn in a 20 × 18 pt logical box, y-up. Callers pass a target
// rect; the box is scaled to it, so the same code is crisp at 1×, 5× or 8×.

func drawIcon(_ variant: Variant, tone: Tone?, on appearance: Appearance, in rect: NSRect) {
    guard let ctx = NSGraphicsContext.current?.cgContext else { return }
    ctx.saveGState()
    ctx.translateBy(x: rect.minX, y: rect.maxY)
    let scale = rect.width / 20
    ctx.scaleBy(x: scale, y: -scale)

    let ink = appearance.ink
    let faint = appearance.faintInk
    let accent = tone.map { toneColor($0, on: appearance) }

    let frame = OMark.rect
    let stroke = OMark.stroke
    let counter = OMark.counter

    switch variant {
    case .shade:
        fillO(ctx, color: ink)
        fillRect(
            ctx,
            CGRect(x: counter.minX, y: counter.minY, width: counter.width, height: counter.height * 2 / 3),
            color: accent ?? faint
        )

    case .base:
        fillO(ctx, color: ink, base: accent)

    case .corner:
        fillO(ctx, color: ink)
        fillRect(
            ctx,
            CGRect(
                x: frame.maxX - stroke,
                y: frame.maxY - stroke,
                width: stroke,
                height: stroke
            ),
            color: accent ?? ink
        )

    case .meter:
        fillO(ctx, color: ink)
        fillRect(
            ctx,
            CGRect(x: counter.minX, y: counter.minY + 1.8, width: counter.width, height: 2.2),
            color: accent ?? faint
        )

    case .prompt:
        ctx.setLineWidth(2.6)
        ctx.setLineCap(.square)
        ctx.setLineJoin(.miter)
        ctx.setStrokeColor(ink.cgColor)
        ctx.move(to: CGPoint(x: 3.6, y: 13.6))
        ctx.addLine(to: CGPoint(x: 8.8, y: 9))
        ctx.addLine(to: CGPoint(x: 3.6, y: 4.4))
        ctx.strokePath()
        fillRect(
            ctx,
            CGRect(x: 11.4, y: 4.4, width: 5.2, height: 2.6),
            color: accent ?? ink
        )
    }

    ctx.restoreGState()
}

/// The pixel O: top, sides and bottom, so the counter is transparent without
/// punching a hole in the surrounding card.
private func fillO(_ ctx: CGContext, color: NSColor, base: NSColor? = nil) {
    let rect = OMark.rect
    let stroke = OMark.stroke
    fillRect(ctx, CGRect(x: rect.minX, y: rect.maxY - stroke, width: rect.width, height: stroke), color: color)
    fillRect(ctx, CGRect(x: rect.minX, y: rect.minY + stroke, width: stroke, height: rect.height - 2 * stroke), color: color)
    fillRect(ctx, CGRect(x: rect.maxX - stroke, y: rect.minY + stroke, width: stroke, height: rect.height - 2 * stroke), color: color)
    fillRect(ctx, CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: stroke), color: base ?? color)
}

private func fillRect(_ ctx: CGContext, _ rect: CGRect, color: NSColor) {
    ctx.setFillColor(color.cgColor)
    ctx.fill(rect)
}

private func fillBar(
    _ ctx: CGContext,
    x: CGFloat,
    y: CGFloat,
    w: CGFloat,
    h: CGFloat,
    color: NSColor,
    radius: CGFloat = 1.2
) {
    let path = NSBezierPath(roundedRect: CGRect(x: x, y: y, width: w, height: h), xRadius: radius, yRadius: radius)
    color.setFill()
    path.fill()
}

func iconImage(_ variant: Variant, tone: Tone?, on appearance: Appearance) -> NSImage {
    let image = NSImage(size: NSSize(width: 20, height: 18), flipped: false) { _ in
        drawIcon(variant, tone: tone, on: appearance, in: NSRect(x: 0, y: 0, width: 20, height: 18))
        return true
    }
    image.isTemplate = tone == nil
    return image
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
    text.draw(with: NSRect(x: topLeft.x, y: topLeft.y, width: width, height: ceil(height) + 2), options: [.usesLineFragmentOrigin])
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

// MARK: - Root view

final class GalleryView: NSView {
    var variant: Variant = .shade {
        didSet { variantChanged() }
    }
    var state: PState = .nearLimit {
        didSet { stateChanged() }
    }

    private let prevButton = NSButton()
    private let nextButton = NSButton()
    private var stateButtons: [NSButton] = []
    private let liveToggle = NSButton(checkboxWithTitle: "Show in the real menu bar", target: nil, action: nil)
    private let demo = StatusItemDemo()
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

        for state in PState.allCases {
            let button = NSButton(title: state.chip, target: self, action: #selector(selectState(_:)))
            button.bezelStyle = .rounded
            button.setButtonType(.pushOnPushOff)
            button.font = .systemFont(ofSize: 11, weight: .medium)
            button.tag = state.rawValue
            addSubview(button)
            stateButtons.append(button)
        }

        liveToggle.target = self
        liveToggle.action = #selector(toggleLive)
        liveToggle.font = .systemFont(ofSize: 11)
        liveToggle.state = .on
        addSubview(liveToggle)

        syncButtons()
        demo.update(variant: variant, state: state)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func layout() {
        super.layout()
        let width = bounds.width
        let pill = NSRect(x: (width - 380) / 2, y: 726, width: 380, height: 40)
        prevButton.frame = NSRect(x: pill.minX + 6, y: pill.minY + 6, width: 28, height: 28)
        nextButton.frame = NSRect(x: pill.maxX - 34, y: pill.minY + 6, width: 28, height: 28)

        let chipWidth: CGFloat = 118
        let gap: CGFloat = 8
        let total = CGFloat(PState.allCases.count) * chipWidth + CGFloat(PState.allCases.count - 1) * gap
        let startX = (width - total) / 2
        for (index, button) in stateButtons.enumerated() {
            button.frame = NSRect(x: startX + CGFloat(index) * (chipWidth + gap), y: 778, width: chipWidth, height: 26)
        }

        liveToggle.frame = NSRect(x: 24, y: 822, width: 240, height: 18)
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.windowBackgroundColor.setFill()
        bounds.fill()

        let width = bounds.width
        let margin: CGFloat = 24

        // Header
        drawText(
            "Status icon prototype",
            topLeft: NSPoint(x: margin, y: 18),
            width: 600,
            size: 21,
            weight: .semibold,
            color: .labelColor
        )
        drawText(
            "Five OpenCode-family candidates at true size. Flip with ← →, pick a state with 1–7.",
            topLeft: NSPoint(x: margin, y: 50),
            width: width - margin * 2 - 220,
            size: 12,
            color: .secondaryLabelColor
        )
        drawReferenceMark(width: width)

        // Simulated menu bars
        let patchWidth = (width - margin * 2 - 16) / 2
        drawMenuBarPatch(
            in: NSRect(x: margin, y: 82, width: patchWidth, height: 114),
            appearance: .light,
            showsCurrent: true
        )
        drawMenuBarPatch(
            in: NSRect(x: margin + patchWidth + 16, y: 82, width: patchWidth, height: 114),
            appearance: .dark,
            showsCurrent: true
        )

        drawCard(in: NSRect(x: margin, y: 218, width: width - margin * 2, height: 476))
        drawSwitcher()
        drawFooter()
    }

    private func drawReferenceMark(width: CGFloat) {
        let chip = NSRect(x: width - 24 - 214, y: 10, width: 214, height: 46)
        drawPill(chip, stroke: NSColor.separatorColor.withAlphaComponent(0.6), radius: 9)
        drawIcon(.shade, tone: nil, on: .light, in: NSRect(x: chip.minX + 10, y: chip.minY + 10, width: 17.6, height: 22))
        drawText(
            "OpenCode logo",
            topLeft: NSPoint(x: chip.minX + 38, y: chip.minY + 10),
            width: 150,
            size: 10.5,
            weight: .medium,
            color: .secondaryLabelColor
        )
        drawText(
            "4:5 · quarter-width stroke",
            topLeft: NSPoint(x: chip.minX + 38, y: chip.minY + 25),
            width: 170,
            size: 8.5,
            color: .tertiaryLabelColor
        )
    }

    // MARK: Simulated menu bar

    private func drawMenuBarPatch(in rect: NSRect, appearance: Appearance, showsCurrent: Bool) {
        NSGraphicsContext.saveGraphicsState()
        let clip = NSBezierPath(roundedRect: rect, xRadius: 12, yRadius: 12)
        clip.addClip()

        let gradient = NSGradient(colors: appearance.wallpaper)
        gradient?.draw(in: rect, angle: 90)

        // Soft blobs stand in for a photograph behind the translucent bar.
        let blobs: [(CGFloat, CGFloat, CGFloat, NSColor)] = appearance == .light
            ? [(0.18, 0.30, 0.36, NSColor(srgbRed: 0.98, green: 0.78, blue: 0.50, alpha: 0.42)),
               (0.62, 0.22, 0.30, NSColor(srgbRed: 0.42, green: 0.70, blue: 0.95, alpha: 0.40)),
               (0.88, 0.45, 0.26, NSColor(srgbRed: 0.98, green: 0.62, blue: 0.72, alpha: 0.34))]
            : [(0.20, 0.34, 0.38, NSColor(srgbRed: 0.93, green: 0.55, blue: 0.28, alpha: 0.30)),
               (0.58, 0.20, 0.30, NSColor(srgbRed: 0.35, green: 0.66, blue: 0.95, alpha: 0.26)),
               (0.86, 0.42, 0.26, NSColor(srgbRed: 0.72, green: 0.36, blue: 0.82, alpha: 0.26))]
        for (fx, fy, fr, color) in blobs {
            let blobRect = NSRect(
                x: rect.minX + rect.width * fx - rect.width * fr,
                y: rect.minY + rect.height * fy - rect.width * fr,
                width: rect.width * fr * 2,
                height: rect.width * fr * 2
            )
            color.setFill()
            NSBezierPath(ovalIn: blobRect).fill()
        }

        let barHeight: CGFloat = 28
        let barRect = NSRect(x: rect.minX, y: rect.minY, width: rect.width, height: barHeight)
        appearance.barTint.setFill()
        barRect.fill()
        appearance.mutedInk.withAlphaComponent(0.18).setFill()
        NSRect(x: rect.minX, y: barRect.maxY - 0.5, width: rect.width, height: 0.5).fill()

        let ink = appearance.ink
        let iconY = rect.minY + (barHeight - 18) / 2
        var x = rect.maxX - 16

        // Clock
        drawText(
            "Wed 9:41",
            topLeft: NSPoint(x: x - 62, y: rect.minY + 7),
            width: 62,
            size: 11.5,
            weight: .medium,
            color: ink,
            alignment: .right
        )
        x -= 62 + 14

        // A few stock items so the prototype sits among real neighbours.
        for symbol in ["switch.2", "battery.100", "wifi"] {
            let configuration = NSImage.SymbolConfiguration(pointSize: 13, weight: .medium)
                .applying(NSImage.SymbolConfiguration(paletteColors: [ink]))
            let image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?
                .withSymbolConfiguration(configuration)
            let side: CGFloat = 20
            image?.draw(
                in: NSRect(x: x - side, y: iconY + (18 - 14) / 2, width: 18, height: 14),
                from: .zero,
                operation: .sourceOver,
                fraction: 1
            )
            x -= side + 10
        }
        x -= 6

        // The five candidates, A leftmost so the letters read in order.
        for variant in Variant.allCases.reversed() {
            let selected = variant == self.variant
            let iconRect = NSRect(x: x - 24, y: iconY, width: 20, height: 18)
            if selected {
                appearance.ink.withAlphaComponent(0.12).setFill()
                NSBezierPath(roundedRect: iconRect.insetBy(dx: -3, dy: -3), xRadius: 5, yRadius: 5).fill()
            }
            drawIcon(variant, tone: state.tone, on: appearance, in: iconRect)
            drawText(
                variant.letter,
                topLeft: NSPoint(x: iconRect.minX, y: rect.minY + barHeight + 10),
                width: 20,
                size: 10,
                weight: selected ? .semibold : .regular,
                color: appearance.mutedInk,
                alignment: .center
            )
            x -= 34
        }

        // Caption
        drawText(
            appearance == .light ? "Light wallpaper" : "Dark wallpaper",
            topLeft: NSPoint(x: rect.minX + 14, y: rect.maxY - 28),
            width: 200,
            size: 10,
            weight: .medium,
            color: appearance.mutedInk
        )

        NSGraphicsContext.restoreGraphicsState()
    }

    // MARK: Variant card

    private func drawCard(in rect: NSRect) {
        drawPill(rect, fill: NSColor.controlBackgroundColor, stroke: NSColor.separatorColor.withAlphaComponent(0.5), radius: 14)

        let dividerX = rect.minX + 330
        NSColor.separatorColor.withAlphaComponent(0.5).setFill()
        NSRect(x: dividerX, y: rect.minY + 18, width: 1, height: rect.height - 36).fill()

        // Left column
        let leftX = rect.minX + 20
        drawText(
            variant.letter,
            topLeft: NSPoint(x: leftX, y: rect.minY + 20),
            width: 24,
            size: 13,
            weight: .semibold,
            color: .tertiaryLabelColor
        )
        drawText(
            variant.name,
            topLeft: NSPoint(x: leftX + 24, y: rect.minY + 16),
            width: 260,
            size: 17,
            weight: .semibold,
            color: .labelColor
        )
        drawText(
            variant.concept,
            topLeft: NSPoint(x: leftX, y: rect.minY + 48),
            width: 280,
            size: 12,
            color: .labelColor
        )
        drawText(
            variant.tradeoff,
            topLeft: NSPoint(x: leftX, y: rect.minY + 132),
            width: 280,
            size: 11,
            color: .secondaryLabelColor
        )

        drawText(
            "AT 5×",
            topLeft: NSPoint(x: leftX, y: rect.minY + 208),
            width: 100,
            size: 9,
            weight: .medium,
            color: .tertiaryLabelColor,
            tracking: 0.6
        )
        for (index, appearance) in [Appearance.light, .dark].enumerated() {
            let chip = NSRect(x: leftX, y: rect.minY + 226 + CGFloat(index) * 114, width: 286, height: 104)
            drawPill(chip, fill: appearance.cellFill, radius: 10)
            drawIcon(
                variant,
                tone: state.tone,
                on: appearance,
                in: NSRect(x: chip.minX + 18, y: chip.midY - 45, width: 100, height: 90)
            )
            drawText(
                appearance == .light ? "Light menu bar" : "Dark menu bar",
                topLeft: NSPoint(x: chip.minX + 140, y: chip.midY - 16),
                width: 130,
                size: 11.5,
                weight: .medium,
                color: appearance == .light
                    ? NSColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.78)
                    : NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.82)
            )
            drawText(
                state.word,
                topLeft: NSPoint(x: chip.minX + 140, y: chip.midY + 2),
                width: 130,
                size: 10,
                color: appearance == .light
                    ? NSColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.45)
                    : NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.45)
            )
        }

        // Matrix: two appearances × seven states.
        let matrixX = dividerX + 18
        let available = rect.maxX - 18 - matrixX
        let labelColumn: CGFloat = 56
        let gap: CGFloat = 7
        let cellWidth = (available - labelColumn - gap * 6) / 7
        let cellHeight: CGFloat = 200

        for (row, appearance) in [Appearance.light, .dark].enumerated() {
            let rowY = rect.minY + 26 + CGFloat(row) * (cellHeight + 12)
            drawText(
                appearance == .light ? "LIGHT" : "DARK",
                topLeft: NSPoint(x: matrixX, y: rowY + 6),
                width: labelColumn - 8,
                size: 9,
                weight: .semibold,
                color: .tertiaryLabelColor,
                tracking: 0.6
            )
            for (column, state) in PState.allCases.enumerated() {
                let cell = NSRect(
                    x: matrixX + labelColumn + CGFloat(column) * (cellWidth + gap),
                    y: rowY,
                    width: cellWidth,
                    height: cellHeight
                )
                drawPill(cell, fill: appearance.cellFill, radius: 10)
                drawText(
                    state.word,
                    topLeft: NSPoint(x: cell.minX + 6, y: cell.minY + 8),
                    width: cell.width - 12,
                    size: 9.5,
                    weight: .medium,
                    color: appearance.cellLabel,
                    alignment: .center
                )
                drawIcon(
                    variant,
                    tone: state.tone,
                    on: appearance,
                    in: NSRect(x: cell.midX - 10, y: cell.minY + 30, width: 20, height: 18)
                )
                drawIcon(
                    variant,
                    tone: state.tone,
                    on: appearance,
                    in: NSRect(x: cell.midX - 40, y: cell.minY + 66, width: 80, height: 72)
                )
                drawText(
                    "1× · 4×",
                    topLeft: NSPoint(x: cell.minX + 6, y: cell.maxY - 22),
                    width: cell.width - 12,
                    size: 8.5,
                    color: appearance.cellLabel,
                    alignment: .center
                )
            }
        }
    }

    // MARK: Switcher and footer

    private func drawSwitcher() {
        let width = bounds.width
        let pill = NSRect(x: (width - 380) / 2, y: 726, width: 380, height: 40)
        drawPill(pill, fill: NSColor.labelColor, stroke: nil, radius: 20)
        let labelColor = NSColor.windowBackgroundColor

        drawText(
            "\(variant.letter) · \(variant.name)",
            topLeft: NSPoint(x: pill.minX + 40, y: pill.minY + 9),
            width: pill.width - 80,
            size: 13,
            weight: .semibold,
            color: labelColor,
            alignment: .center
        )
        drawText(
            "\(variant.rawValue + 1) of \(Variant.allCases.count)",
            topLeft: NSPoint(x: pill.minX + 40, y: pill.minY + 25),
            width: pill.width - 80,
            size: 9,
            color: labelColor.withAlphaComponent(0.6),
            alignment: .center
        )
    }

    private func drawFooter() {
        drawText(
            "← → change variant   ·   1–7 change state",
            topLeft: NSPoint(x: bounds.width - 24 - 360, y: 826),
            width: 360,
            size: 10,
            color: .tertiaryLabelColor,
            alignment: .right
        )
    }

    // MARK: Actions

    private func variantChanged() {
        stateButtons.forEach { $0.state = .off }
        syncButtons()
        demo.update(variant: variant, state: state)
        needsDisplay = true
        delegate?.galleryDidChange(variant: variant)
    }

    private func stateChanged() {
        syncButtons()
        demo.update(variant: variant, state: state)
        needsDisplay = true
    }

    private func syncButtons() {
        for button in stateButtons {
            button.state = button.tag == state.rawValue ? .on : .off
        }
    }

    @objc private func previousVariant() {
        variant = Variant(rawValue: (variant.rawValue + Variant.allCases.count - 1) % Variant.allCases.count)!
    }

    @objc private func nextVariant() {
        variant = Variant(rawValue: (variant.rawValue + 1) % Variant.allCases.count)!
    }

    @objc private func selectState(_ sender: NSButton) {
        state = PState(rawValue: sender.tag) ?? .none
    }

    @objc private func toggleLive() {
        demo.isEnabled = liveToggle.state == .on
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
           value >= 1, value <= PState.allCases.count {
            state = PState(rawValue: value - 1)!
            return true
        }
        return false
    }
}

protocol GalleryViewDelegate: AnyObject {
    func galleryDidChange(variant: Variant)
}

// MARK: - Real status item demo

final class StatusItemDemo {
    var isEnabled = true {
        didSet { if isEnabled { start() } else { stop() } }
    }

    private var statusItem: NSStatusItem?
    private var timer: Timer?
    private var variant: Variant = .shade
    private var state: PState = .none

    init() {
        start()
    }

    deinit {
        stop()
    }

    func update(variant: Variant, state: PState) {
        self.variant = variant
        self.state = state
        render()
    }

    private func start() {
        install()
        timer?.invalidate()
        // Re-render on a slow tick so a menu-bar appearance change is picked up.
        // A production image would rebuild on an effective-appearance change.
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            self?.render()
        }
        RunLoop.main.add(timer!, forMode: .common)
    }

    private func stop() {
        timer?.invalidate()
        timer = nil
        if let statusItem {
            NSStatusBar.system.removeStatusItem(statusItem)
        }
        statusItem = nil
    }

    private func install() {
        guard statusItem == nil else { return }
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.imagePosition = .imageOnly
        item.button?.toolTip = "GoScope status icon prototype"
        item.button?.target = self
        item.button?.action = #selector(clicked)
        statusItem = item
        render()
    }

    private func render() {
        guard let button = statusItem?.button else { return }
        button.image = iconImage(variant, tone: state.tone, on: .current)
        button.setAccessibilityLabel("GoScope prototype, \(state.word)")
    }

    @objc private func clicked() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.windows.first?.makeKeyAndOrderFront(nil)
    }
}

// MARK: - Export

final class IconSheetView: NSView {
    let scheme: Appearance
    init(appearance: Appearance, frame: NSRect) {
        self.scheme = appearance
        super.init(frame: frame)
    }
    required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        let background = scheme == .light
            ? NSColor(white: 1, alpha: 1)
            : NSColor(srgbRed: 0.09, green: 0.09, blue: 0.10, alpha: 1)
        background.setFill()
        bounds.fill()

        let margin: CGFloat = 30
        let labelWidth: CGFloat = 200
        let cellWidth: CGFloat = 170
        let labelColor = scheme == .light ? NSColor.black : NSColor.white
        let secondary = labelColor.withAlphaComponent(0.55)

        drawText(
            "GoScope status icons — \(scheme == .light ? "light" : "dark") menu bar",
            topLeft: NSPoint(x: margin, y: 22),
            width: 700,
            size: 16,
            weight: .semibold,
            color: labelColor
        )
        drawText(
            "8× rendering. 20 × 18 pt box, 4:5 O with a quarter-width stroke, colours from DESIGN.md.",
            topLeft: NSPoint(x: margin, y: 46),
            width: 700,
            size: 10,
            color: secondary
        )

        let headerY: CGFloat = 80
        for (column, state) in PState.allCases.enumerated() {
            drawText(
                state.word,
                topLeft: NSPoint(x: margin + labelWidth + CGFloat(column) * cellWidth, y: headerY),
                width: cellWidth,
                size: 10,
                weight: .medium,
                color: secondary,
                alignment: .center
            )
        }

        for (row, variant) in Variant.allCases.enumerated() {
            let rowY = 116 + CGFloat(row) * 152
            drawText(
                variant.letter,
                topLeft: NSPoint(x: margin, y: rowY + 18),
                width: 20,
                size: 11,
                weight: .semibold,
                color: secondary
            )
            drawText(
                variant.name,
                topLeft: NSPoint(x: margin + 22, y: rowY + 14),
                width: labelWidth - 30,
                size: 13,
                weight: .semibold,
                color: labelColor
            )
            for (column, state) in PState.allCases.enumerated() {
                let cell = NSRect(
                    x: margin + labelWidth + CGFloat(column) * cellWidth,
                    y: rowY,
                    width: cellWidth,
                    height: 144
                )
                let chip = scheme == .light
                    ? NSColor(srgbRed: 0.955, green: 0.955, blue: 0.965, alpha: 1)
                    : NSColor(srgbRed: 0.16, green: 0.16, blue: 0.18, alpha: 1)
                drawPill(cell.insetBy(dx: 5, dy: 4), fill: chip, radius: 10)
                drawIcon(
                    variant,
                    tone: state.tone,
                    on: scheme,
                    in: NSRect(x: cell.midX - 70, y: cell.midY - 65, width: 140, height: 126)
                )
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

func exportIconSheets(to directory: URL) {
    try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    for appearance in [Appearance.light, .dark] {
        let size = NSSize(width: 30 * 2 + 200 + 7 * 170, height: 116 + 5 * 152 + 20)
        let view = IconSheetView(appearance: appearance, frame: NSRect(origin: .zero, size: size))
        let name = appearance == .light ? "status-icons-light-8x.png" : "status-icons-dark-8x.png"
        renderPNG(view: view, scale: 2, to: directory.appendingPathComponent(name))
    }
}

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate, GalleryViewDelegate {
    private var window: NSWindow!
    private var gallery: GalleryView!
    private var keyMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let size = NSSize(width: 1240, height: 860)
        gallery = GalleryView(frame: NSRect(origin: .zero, size: size))
        gallery.delegate = self

        window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "GoScope — Status Icon Prototype"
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
            exportIconSheets(to: directory)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
                guard let self else { return }
                self.window.layoutIfNeeded()
                self.gallery.layoutSubtreeIfNeeded()
                self.gallery.displayIfNeeded()
                renderPNG(
                    view: self.gallery,
                    scale: 2,
                    to: directory.appendingPathComponent("status-icon-gallery.png")
                )
                print("exported to \(directory.path)")
                NSApp.terminate(nil)
            }
        }
    }

    func galleryDidChange(variant: Variant) {
        window.title = "GoScope — Status Icon Prototype — \(variant.letter) \(variant.name)"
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
