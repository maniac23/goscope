// PROTOTYPE — throwaway harness for the Overview redesign exploration.
// Tokens mirror Sources/GoScopeApp/Theme.swift and DESIGN.md. Do not import
// this file into the app target.

import AppKit
import SwiftUI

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

    static let cellEmpty = adaptive(light: 0x3C3C43, dark: 0xEBEBF5, lightAlpha: 0.14, darkAlpha: 0.14)
    static let inset = Color(nsColor: rgb(0x787880, 0.10))
    static let noticeAmberBackground = Color(nsColor: rgb(0xFF9500, 0.12))
    static let noticeAmberInk = adaptive(light: 0x8A5300, dark: 0xFFB340)
    static let noticeRedBackground = Color(nsColor: rgb(0xFF3B30, 0.10))
    static let noticeRedInk = adaptive(light: 0xB3261E, dark: 0xFF7B72)

    private static func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
        NSColor(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }

    private static func adaptive(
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

extension Font {
    static let gsDisplay = Font.system(size: 26, weight: .semibold)
    static let gsHeadline = Font.system(size: 15, weight: .semibold)
    static let gsTitle = Font.system(size: 13, weight: .semibold)
    static let gsBody = Font.system(size: 12, weight: .regular)
    static let gsLabel = Font.system(size: 11, weight: .regular)
    static let gsMicro = Font.system(size: 11, weight: .medium)
    static let gsIcon = Font.system(size: 12, weight: .medium)

    static func gsNumber(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight).monospacedDigit()
    }
}

enum Spacing {
    static let none: CGFloat = 0
    static let gap: CGFloat = 2
    static let micro: CGFloat = 4
    static let tight: CGFloat = 7
    static let base: CGFloat = 9
    static let inset: CGFloat = 14
    static let frame: CGFloat = 16
    static let section: CGFloat = 22
}

enum Radius {
    static let panel: CGFloat = 12
    static let control: CGFloat = 7
    static let cell: CGFloat = 1
}

enum SurfaceMetrics {
    static let borderWidth: CGFloat = 0.5
}

struct Hairline: View {
    var color: Color = Palette.separator

    var body: some View {
        Rectangle()
            .fill(color)
            .frame(height: SurfaceMetrics.borderWidth)
            .accessibilityHidden(true)
    }
}

enum Num {
    static func percent(_ value: Int) -> String {
        "\(value)%"
    }
}
