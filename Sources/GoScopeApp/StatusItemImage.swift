import AppKit
import GoScopeCore

/// Draws the menu-bar mark: the OpenCode O, whose counter carries the warning
/// tone. The label comes from `StatusItemPresentation`, so colour never carries
/// a state on its own.
enum StatusItemImageFactory {
    static let size = NSSize(width: 20, height: 18)

    /// The O is 4:5 with a quarter-width stroke; the box is centred in 20 × 18.
    private static let mark = NSRect(x: 3.44, y: 0.8, width: 13.12, height: 16.4)
    private static let stroke = mark.width / 4
    private static let counter = mark.insetBy(dx: stroke, dy: stroke)
    /// The counter's lower two-thirds.
    private static let shade = NSRect(
        x: counter.minX,
        y: counter.minY,
        width: counter.width,
        height: counter.height * 2 / 3
    )

    static func make(tone: WarningTone?) -> NSImage {
        let image = NSImage(size: size, flipped: false) { _ in
            let ink = NSColor.labelColor

            ink.setFill()
            for rect in frameRects {
                NSBezierPath(rect: rect).fill()
            }

            (tone?.nsColor ?? StatusItemInk.faintCounter).setFill()
            NSBezierPath(rect: shade).fill()
            return true
        }
        image.isTemplate = tone == nil
        return image
    }

    /// Four rects, not a ring, so the counter stays open.
    private static var frameRects: [NSRect] {
        let horizontal = NSRect(x: mark.minX, y: mark.minY, width: mark.width, height: stroke)
        let vertical = NSRect(
            x: mark.minX,
            y: mark.minY + stroke,
            width: stroke,
            height: mark.height - 2 * stroke
        )
        return [
            horizontal.offsetBy(dx: 0, dy: mark.height - stroke),
            vertical,
            vertical.offsetBy(dx: mark.width - stroke, dy: 0),
            horizontal,
        ]
    }
}
