import AppKit
import SwiftUI
import GoScopeCore

enum Palette {
    static let ink = Color(nsColor: .labelColor)
    static let inkSecondary = Color(nsColor: .secondaryLabelColor)
    static let inkTertiary = Color(nsColor: .tertiaryLabelColor)
    static let separator = Color(nsColor: .separatorColor)

    static let meterBlue = Color(nsColor: rgb(0x0A84FF))
    static let meterFill = adaptive(light: 0x0066CC, dark: 0x0A6AD6)
    static let link = adaptive(light: 0x0066CC, dark: 0x4DA3FF)
    static let amber = adaptive(light: 0xFF9500, dark: 0xFF9F0A)
    static let green = adaptive(light: 0x34C759, dark: 0x30D158)
    static let red = adaptive(light: 0xFF3B30, dark: 0xFF453A)
    static let grey = Color(nsColor: .systemGray)
    static let greenInk = adaptive(light: 0x1D7A38, dark: 0x30D158)

    static let cellEmpty = adaptive(light: 0x3C3C43, dark: 0xEBEBF5, lightAlpha: 0.14, darkAlpha: 0.14)
    static let inset = Color(nsColor: rgb(0x787880, 0.10))
    static let noticeAmberBackground = Color(nsColor: rgb(0xFF9500, 0.12))
    static let noticeAmberInk = Color(nsColor: rgb(0x8A5300))
    static let noticeRedBackground = Color(nsColor: rgb(0xFF3B30, 0.10))
    static let noticeRedInk = Color(nsColor: rgb(0xB3261E))

    private static func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
        NSColor(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }

    /// Appearance-aware colour for tokens that need a different ink in each mode.
    /// Chart accents use this so they never borrow a semantic status colour.
    static func adaptive(
        light: UInt32,
        dark: UInt32,
        lightAlpha: CGFloat = 1,
        darkAlpha: CGFloat = 1
    ) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                ? rgb(dark, darkAlpha)
                : rgb(light, lightAlpha)
        })
    }
}

/// Chart-only accents. These are deliberately separate from `Palette`'s
/// semantic status colours: a violet selection is not a warning, and the
/// activity chart's teal is not the green "fresh" state.
enum ChartPalette {
    static let requests = Palette.meterBlue
    static let requestsHover = Palette.meterFill
    static let tokens = Palette.adaptive(light: 0x009E96, dark: 0x3BD1C4)
    static let tokensHover = Palette.adaptive(light: 0x007E78, dark: 0x63E0D2)
    static let peak = Palette.green
    static let peakHover = Palette.adaptive(light: 0x2BA84A, dark: 0x26B94D)
    static let selection = Palette.adaptive(light: 0x6B4FD8, dark: 0xB7A1FF)
    static let rangePillFill = Palette.adaptive(
        light: 0x34C759,
        dark: 0x30D158,
        lightAlpha: 0.14,
        darkAlpha: 0.14
    )

    static let models: [Color] = [requests, tokens, selection, Palette.grey]

    static func model(_ index: Int) -> Color {
        models[min(index, models.count - 1)]
    }
}

extension WarningTone {
    var color: Color {
        switch self {
        case .red: Palette.red
        case .amber: Palette.amber
        case .grey: Palette.grey
        }
    }

    var nsColor: NSColor {
        switch self {
        case .red: NSColor(srgbRed: 255 / 255, green: 59 / 255, blue: 48 / 255, alpha: 1)
        case .amber: NSColor(srgbRed: 255 / 255, green: 149 / 255, blue: 0, alpha: 1)
        case .grey: NSColor.systemGray
        }
    }

}

extension Font {
    static let gsDisplay = Font.system(size: 26, weight: .semibold)
    static let gsHeadline = Font.system(size: 15, weight: .semibold)
    static let gsTitle = Font.system(size: 13, weight: .semibold)
    static let gsBody = Font.system(size: 12, weight: .regular)
    static let gsLabel = Font.system(size: 11, weight: .regular)
    static let gsMicro = Font.system(size: 11, weight: .medium)
    static let gsIcon = Font.system(size: 12, weight: .medium)
    static let gsTileIcon = Font.system(size: 10, weight: .semibold)

    /// Tabular figures for metric values that sit in columns or update in place.
    static func gsNumber(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight).monospacedDigit()
    }
}

// MARK: - Layout tokens

enum Spacing {
    /// An intentional zero gap for rows separated by a divider.
    static let none: CGFloat = 0
    static let gap: CGFloat = 2
    static let micro: CGFloat = 4
    static let tight: CGFloat = 7
    static let base: CGFloat = 9
    static let inset: CGFloat = 14
    static let frame: CGFloat = 16
    /// The gap between top-level groups on a full-width page (History).
    static let section: CGFloat = 22
}

enum Radius {
    static let panel: CGFloat = 12
    static let control: CGFloat = 7
    static let cell: CGFloat = 1
}

// MARK: - Surface

enum SurfaceMetrics {
    static let borderWidth: CGFloat = 0.5
}

private struct PanelSurface: ViewModifier {
    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
    }

    func body(content: Content) -> some View {
        content
            .clipShape(shape)
            .glassEffect(.regular, in: shape)
            .overlay {
                shape.strokeBorder(Palette.separator, lineWidth: SurfaceMetrics.borderWidth)
            }
    }
}

extension View {
    /// The one Liquid Glass plane for the popover shell. Keep data surfaces
    /// (meter tracks, notices, forecast inset) on this plane, not on glass.
    func panelSurface() -> some View {
        modifier(PanelSurface())
    }
}
