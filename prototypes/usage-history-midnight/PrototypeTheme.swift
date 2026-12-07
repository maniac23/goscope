// PROTOTYPE — throwaway harness for the Usage History redesign exploration.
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
    static let greenInk = adaptive(light: 0x1D7A38, dark: 0x30D158)
    static let red = adaptive(light: 0xFF3B30, dark: 0xFF453A)
    static let grey = Color(nsColor: .systemGray)

    // Chart-only categorical accents. They extend the semantic palette for data
    // marks; ink, status, and warning colours keep their existing meaning.
    static let teal = adaptive(light: 0x0B7A75, dark: 0x3AD2C4)
    static let violet = adaptive(light: 0x6B4FD8, dark: 0xB7A1FF)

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

enum ChartPalette {
    static let requests = Palette.meterBlue
    static let tokens = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? NSColor(srgbRed: 0.23, green: 0.82, blue: 0.77, alpha: 1)
            : NSColor(srgbRed: 0.00, green: 0.62, blue: 0.59, alpha: 1)
    })
    static let peak = Palette.green
    static let selection = Palette.violet
    static let models: [Color] = [Palette.meterBlue, tokens, Palette.violet, Palette.grey]

    static func model(_ index: Int) -> Color {
        models[min(index, models.count - 1)]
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

// MARK: - Formatting

enum Num {
    private static let usLocale = Locale(identifier: "en_US")

    static func integer(_ value: Int) -> String {
        value.formatted(.number.locale(usLocale).grouping(.automatic))
    }

    /// 12.8K, 102.3M. Keeps one decimal below 100 and drops it above.
    static func compact(_ value: Int) -> String {
        let magnitude = Double(value)
        switch magnitude {
        case 1_000_000...:
            let millions = magnitude / 1_000_000
            return millions >= 100
                ? String(format: "%.0fM", millions)
                : String(format: "%.1fM", millions)
        case 1_000...:
            let thousands = magnitude / 1_000
            return thousands >= 100
                ? String(format: "%.0fK", thousands)
                : String(format: "%.1fK", thousands)
        default:
            return integer(value)
        }
    }

    /// Axis labels drop the decimal at whole millions: 20M, 15M, 10M.
    static func axisCompact(_ value: Int) -> String {
        if value == 0 { return "0" }
        if value >= 1_000_000 {
            return String(format: "%.0fM", Double(value) / 1_000_000)
        }
        if value >= 1_000 {
            return String(format: "%.0fK", Double(value) / 1_000)
        }
        return integer(value)
    }

    static func money(_ value: Double) -> String {
        value.formatted(
            .currency(code: "USD").locale(Locale(identifier: "en_US"))
        )
    }

    static func percent(_ value: Double) -> String {
        value.formatted(.percent.locale(usLocale).precision(.fractionLength(0)))
    }

    static func dayLong(_ date: Date) -> String {
        date.formatted(
            .dateTime.locale(usLocale).weekday(.abbreviated).month(.abbreviated).day()
        )
    }

    static func dayShort(_ date: Date) -> String {
        date.formatted(.dateTime.locale(usLocale).month(.abbreviated).day())
    }

    static func weekday(_ date: Date) -> String {
        date.formatted(.dateTime.locale(usLocale).weekday(.abbreviated))
    }

    static func tableDate(_ date: Date) -> String {
        date.formatted(
            .dateTime.locale(usLocale).weekday(.abbreviated).month(.abbreviated).day()
        )
    }
}
