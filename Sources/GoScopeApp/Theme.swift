import AppKit
import SwiftUI
import GoScopeCore

enum Palette {
    static let ink = Color(nsColor: .labelColor)
    static let inkSecondary = Color(nsColor: .secondaryLabelColor)
    static let inkTertiary = Color(nsColor: .tertiaryLabelColor)
    static let separator = Color(nsColor: .separatorColor)

    static let meterBlue = Color(nsColor: NSColor(srgbRed: 0.04, green: 0.52, blue: 1.00, alpha: 1))
    static let meterFill = adaptive(
        light: NSColor(srgbRed: 0.00, green: 0.40, blue: 0.80, alpha: 1),
        dark: NSColor(srgbRed: 0.04, green: 0.42, blue: 0.84, alpha: 1)
    )
    static let link = adaptive(
        light: NSColor(srgbRed: 0.00, green: 0.40, blue: 0.80, alpha: 1),
        dark: NSColor(srgbRed: 0.30, green: 0.64, blue: 1.00, alpha: 1)
    )
    static let amber = adaptive(
        light: NSColor(srgbRed: 1.00, green: 0.58, blue: 0.00, alpha: 1),
        dark: NSColor(srgbRed: 1.00, green: 0.62, blue: 0.04, alpha: 1)
    )
    static let green = adaptive(
        light: NSColor(srgbRed: 0.20, green: 0.78, blue: 0.35, alpha: 1),
        dark: NSColor(srgbRed: 0.19, green: 0.82, blue: 0.35, alpha: 1)
    )
    static let red = adaptive(
        light: NSColor(srgbRed: 1.00, green: 0.23, blue: 0.19, alpha: 1),
        dark: NSColor(srgbRed: 1.00, green: 0.27, blue: 0.23, alpha: 1)
    )
    static let grey = Color(nsColor: .systemGray)

    static let cellEmpty = adaptive(
        light: NSColor(srgbRed: 0.235, green: 0.235, blue: 0.263, alpha: 0.14),
        dark: NSColor(srgbRed: 0.92, green: 0.92, blue: 0.96, alpha: 0.14)
    )
    static let inset = adaptive(
        light: NSColor(srgbRed: 0.47, green: 0.47, blue: 0.50, alpha: 0.10),
        dark: NSColor(srgbRed: 0.47, green: 0.47, blue: 0.50, alpha: 0.16)
    )
    static let noticeAmberBackground = Color(nsColor: NSColor(srgbRed: 1.00, green: 0.58, blue: 0.00, alpha: 0.12))
    static let noticeAmberInk = Color(nsColor: NSColor(srgbRed: 0.54, green: 0.33, blue: 0.00, alpha: 1))
    static let noticeRedBackground = Color(nsColor: NSColor(srgbRed: 1.00, green: 0.23, blue: 0.19, alpha: 0.10))
    static let noticeRedInk = Color(nsColor: NSColor(srgbRed: 0.70, green: 0.15, blue: 0.12, alpha: 1))

    private static func adaptive(light: NSColor, dark: NSColor) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
        })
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
}

extension Font {
    static let gsDisplay = Font.system(size: 26, weight: .semibold)
    static let gsHeadline = Font.system(size: 15, weight: .semibold)
    static let gsTitle = Font.system(size: 13, weight: .semibold)
    static let gsBody = Font.system(size: 12, weight: .regular)
    static let gsLabel = Font.system(size: 11, weight: .regular)
    static let gsMicro = Font.system(size: 11, weight: .medium)
}
