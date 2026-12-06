import AppKit
import GoScopeCore

/// Draws the menu-bar icon. The warning dot is the only coloured part, and the
/// label comes from `StatusItemPresentation`, so colour never carries a state
/// on its own.
enum StatusItemImageFactory {
    static let size = NSSize(width: 20, height: 18)
    static let dotRect = NSRect(x: 13, y: 1, width: 5, height: 5)

    static func make(tone: WarningTone?) -> NSImage {
        let image = NSImage(size: size, flipped: false) { _ in
            let configuration = NSImage.SymbolConfiguration(pointSize: 14, weight: .regular)
            let symbol = (NSImage(
                systemSymbolName: "chart.bar.fill",
                accessibilityDescription: nil
            ) ?? NSImage(
                systemSymbolName: "chart.bar",
                accessibilityDescription: nil
            ))?.withSymbolConfiguration(
                configuration.applying(NSImage.SymbolConfiguration(paletteColors: [.labelColor]))
            )

            symbol?.draw(in: NSRect(x: 1, y: 1, width: 16, height: 16))

            if let tone {
                tone.nsColor.setFill()
                NSBezierPath(ovalIn: dotRect).fill()
            }
            return true
        }
        image.isTemplate = tone == nil
        return image
    }
}
