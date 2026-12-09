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
    /// A forecast cell keeps the amber outline and a translucent amber wash so
    /// it reads as a projection rather than measured usage.
    static let forecastCellFill = adaptive(
        light: 0xFF9500,
        dark: 0xFF9F0A,
        lightAlpha: 0.20,
        darkAlpha: 0.24
    )
    static let inset = Color(nsColor: rgb(0x787880, 0.10))
    static let selectedRow = adaptive(
        light: 0x0A84FF,
        dark: 0x0A84FF,
        lightAlpha: 0.09,
        darkAlpha: 0.18
    )
    static let shareTrack = adaptive(
        light: 0x3C3C43,
        dark: 0xEBEBF5,
        lightAlpha: 0.12,
        darkAlpha: 0.20
    )
    static let groupHeader = adaptive(
        light: 0x3C3C43,
        dark: 0xEBEBF5,
        lightAlpha: 0.05,
        darkAlpha: 0.08
    )
    static let freeTagFill = adaptive(
        light: 0x1D7A38,
        dark: 0x30D158,
        lightAlpha: 0.08,
        darkAlpha: 0.14
    )
    static let freeTagStroke = adaptive(
        light: 0x1D7A38,
        dark: 0x30D158,
        lightAlpha: 0.35,
        darkAlpha: 0.50
    )

    /// Overview allowance cards. The wash and its hairline are the only
    /// gradients outside the filled-cell sheen; every stop is Meter Blue or
    /// Meter Fill, so the card introduces no new hue.
    static let allowanceWashTop = adaptive(
        light: 0x0A84FF,
        dark: 0x0A84FF,
        lightAlpha: 0.09,
        darkAlpha: 0.20
    )
    static let allowanceWashMid = adaptive(
        light: 0x0066CC,
        dark: 0x0A6AD6,
        lightAlpha: 0.025,
        darkAlpha: 0.06
    )
    static let allowanceBorderTop = adaptive(
        light: 0x0A84FF,
        dark: 0x0A84FF,
        lightAlpha: 0.22,
        darkAlpha: 0.34
    )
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
    static let tokens = Palette.adaptive(light: 0x009E96, dark: 0x3BD1C4)
    static let peak = Palette.green
    static let selection = Palette.adaptive(light: 0x6B4FD8, dark: 0xB7A1FF)
    /// Tint washes used inside chart cards. Named here so the view does not
    /// invent one-off alpha values.
    static let iconTileWash = 0.13
    static let modelShareBar = 0.92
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

/// Menu-bar mark tokens. The mark draws into an `NSImage`, so these stay
/// `NSColor` rather than SwiftUI `Color`.
enum StatusItemInk {
    /// The brand's faint counter. A template image carries only alpha, so the
    /// same value serves light and dark and the system manages the contrast.
    static let faintCounter = NSColor.labelColor.withAlphaComponent(0.24)
}

extension MeterIndicator {
    var color: Color {
        switch self {
        case .refreshing: Palette.meterBlue
        case .fresh: Palette.green
        case .warning(let tone): tone.color
        case .idle: Palette.inkTertiary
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

    /// The Overview allowance card readout.
    static let gsMeterReadout = Font.gsNumber(44)

    /// The menu bar popover's meter-card readout.
    static let gsPopoverReadout = Font.gsNumber(30)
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

/// The shared hit target for icon-only toolbar and footer buttons.
enum IconButtonMetrics {
    static let target: CGFloat = 28
}

enum SurfaceMetrics {
    static let borderWidth: CGFloat = 0.5

    /// The popover's drawn shadow. The window takes none: its contact edge
    /// reads as a hard dark line where it meets the glass.
    static let popoverShadowRadius: CGFloat = 12
    /// Matches the radius, so the blur dies out at the shell's top edge. The
    /// window has no room above, and a shadow clipped there draws a hard line.
    static let popoverShadowOffsetY: CGFloat = 12
    static let popoverShadowOpacity: Double = 0.20
    /// Transparent room to the sides and below the glass for the blur. The top
    /// takes none, so the window never covers the status item above it.
    static let popoverShadowMargin: CGFloat = 20
    /// How far the shadow's mask extends past the shell so the blur is not
    /// clipped at its edge.
    static var popoverShadowBleed: CGFloat { popoverShadowMargin * 2 }
}

/// Geometry shared by every twenty-cell meter track.
enum MeterCellTokens {
    /// The amber outline on a forecast cell.
    static let forecastRingWidth: CGFloat = 1
}

/// Geometry and the one fill sheen for the Overview allowance cards.
enum AllowanceCardTokens {
    static let minHeight: CGFloat = 158
    static let trackHeight: CGFloat = 14
    /// The top of a filled cell's top-to-bottom sheen, below the flat tone.
    static let cellSheenTop: CGFloat = 0.68
}

/// Fixed geometry for the menu bar popover's meter cards and footer.
enum PopoverMetrics {
    /// The left column that holds a card's label and readout.
    static let cardReadoutColumn: CGFloat = 82
    /// The popover's card track height; shorter than the Overview track.
    static let cardTrackHeight: CGFloat = 8
}

/// Fixed geometry for the Overview header and its lower split.
enum OverviewMetrics {
    static let statusDot: CGFloat = 6
    /// Content width at which the forecast and ledger sit side by side.
    static let splitWidth: CGFloat = 640
    static let ledgerWidth: CGFloat = 300
    static let ledgerIcon: CGFloat = 14
}

/// Fixed geometry for the Models ledger and its 288 pt detail rail.
enum ModelsMetrics {
    struct LedgerLayout {
        let rankWidth: CGFloat
        let requestsWidth: CGFloat
        let tokensWidth: CGFloat
        let shareWidth: CGFloat
        let priceWidth: CGFloat
        let shareTrackWidth: CGFloat
        let columnSpacing: CGFloat
    }

    static let railWidth: CGFloat = 288
    static let trendHeight: CGFloat = 76
    static let shareTrackWidth: CGFloat = 48
    static let rankWidth: CGFloat = 26
    static let requestsWidth: CGFloat = 72
    static let tokensWidth: CGFloat = 70
    static let shareWidth: CGFloat = 110
    static let priceWidth: CGFloat = 88
    static let rangeWidth: CGFloat = 160
    static let controlHeight: CGFloat = 26
    static let searchWidth: CGFloat = 250
    static let familyWidth: CGFloat = 142
    static let groupingWidth: CGFloat = 162
    static let mixHeight: CGFloat = 8
    static let mixDot: CGFloat = 6
    static let mixPercentWidth: CGFloat = 34
    static let trendBarMaxWidth: CGFloat = 22
    static let trendMissingHeight: CGFloat = 3
    static let regularMinimumLedgerWidth: CGFloat = 560
    static let selectedBarWidth: CGFloat = 2
    static let freeTagHorizontal: CGFloat = 5
    static let freeTagVertical: CGFloat = 1

    /// The ledger keeps its full column geometry beside the rail, but compresses
    /// the numeric columns at the 980 pt minimum window so the model name keeps
    /// a readable width.
    static let regularLayout = LedgerLayout(
        rankWidth: rankWidth,
        requestsWidth: requestsWidth,
        tokensWidth: tokensWidth,
        shareWidth: shareWidth,
        priceWidth: priceWidth,
        shareTrackWidth: shareTrackWidth,
        columnSpacing: Spacing.base
    )

    static let compactLayout = LedgerLayout(
        rankWidth: 20,
        requestsWidth: 58,
        tokensWidth: 56,
        shareWidth: 66,
        priceWidth: 60,
        shareTrackWidth: 26,
        columnSpacing: Spacing.tight
    )

    static func ledgerLayout(forLedgerWidth width: CGFloat) -> LedgerLayout {
        width < regularMinimumLedgerWidth ? compactLayout : regularLayout
    }
}

/// Fixed geometry for the Forecasts page chart and meta grid.
enum ForecastMetrics {
    static let chartHeight: CGFloat = 220
    static let plotLeading: CGFloat = 52
    static let plotTrailing: CGFloat = 14
    static let plotTop: CGFloat = 14
    static let plotBottom: CGFloat = 28
    static let pointDiameter: CGFloat = 4
    static let observedLineWidth: CGFloat = 2
    static let projectionLineWidth: CGFloat = 1.5
    static let markerLineWidth: CGFloat = 1
    static let gridLineWidth: CGFloat = 0.5
    static let projectionDash: [CGFloat] = [5, 4]
    static let markerDash: [CGFloat] = [3, 3]
    static let axisLabelWidth: CGFloat = 40
    static let markerLabelY: CGFloat = 12
    static let projectionLabelOffset: CGFloat = 10
    static let legendSwatchWidth: CGFloat = 14
    static let legendSwatchHeight: CGFloat = 2
    static let legendBandHeight: CGFloat = 8
    static let confidenceChipHorizontal: CGFloat = 7
    static let confidenceChipVertical: CGFloat = 2
}

private struct PanelSurface: ViewModifier {
    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
    }

    func body(content: Content) -> some View {
        content
            .clipShape(shape)
            .glassEffect(.regular, in: shape)
    }
}

/// The soft shadow behind the popover's glass shape. The filled shape is masked
/// out after its shadow renders, so only the halo outside the glass remains and
/// the translucent glass never samples a dark backing.
struct PanelShadow: View {
    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
    }

    var body: some View {
        shape
            .fill(.black)
            .shadow(
                color: .black.opacity(SurfaceMetrics.popoverShadowOpacity),
                radius: SurfaceMetrics.popoverShadowRadius,
                x: 0,
                y: SurfaceMetrics.popoverShadowOffsetY
            )
            .mask {
                GeometryReader { proxy in
                    Rectangle()
                        .padding(-SurfaceMetrics.popoverShadowBleed)
                        .overlay {
                            shape
                                .frame(width: proxy.size.width, height: proxy.size.height)
                                .blendMode(.destinationOut)
                        }
                        .compositingGroup()
                }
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
