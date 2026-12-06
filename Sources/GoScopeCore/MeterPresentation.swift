import Foundation

/// Formats a window reset in the viewer's local time zone. The weekly window
/// also calls out its Monday 00:00 UTC anchor.
public struct ResetTimeFormat: Equatable, Sendable {
    public var timeZone: TimeZone
    public var locale: Locale

    public init(timeZone: TimeZone = .current, locale: Locale = .current) {
        self.timeZone = timeZone
        self.locale = locale
    }

    public func text(for window: UsageWindow, resetsAt: Date) -> String {
        switch window {
        case .rolling:
            return "Resets \(format(resetsAt, in: timeZone, pattern: "HH:mm"))"
        case .weekly:
            let utc = format(resetsAt, in: Self.utc, pattern: "EEE HH:mm")
            if timeZone.secondsFromGMT(for: resetsAt) == 0 {
                return "Resets \(utc) UTC"
            }
            let local = format(resetsAt, in: timeZone, pattern: "EEE HH:mm")
            return "Resets \(local) local · \(utc) UTC"
        case .monthly:
            let local = format(resetsAt, in: timeZone, pattern: "EEE, MMM d, HH:mm")
            return "Resets \(local) local"
        }
    }

    private static let utc = TimeZone(secondsFromGMT: 0)!

    private func format(_ date: Date, in zone: TimeZone, pattern: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = zone
        formatter.dateFormat = pattern
        return formatter.string(from: date)
    }
}

/// The twenty-cell, five-percent scale shared by all three windows.
public enum MeterCells {
    public static let count = 20
    public static let step = 5

    /// How much of each cell is filled, from 0 to 1. The last cell can be
    /// partially filled so the track reflects the exact integer percentage.
    public static func fractions(percent: Int) -> [Double] {
        let clamped = min(max(percent, 0), 100)
        return (0..<count).map { index in
            let filled = Double(clamped - index * step) / Double(step)
            return min(max(filled, 0), 1)
        }
    }
}

/// Everything a single meter row renders, derived outside the app target so it
/// can be tested deterministically.
public struct MeterRowDisplay: Equatable, Sendable {
    public let window: UsageWindow
    public let percent: Int
    public let isAtLimit: Bool
    public let isNearLimit: Bool
    public let cells: [Double]
    public let resetText: String

    public init(
        window: UsageWindow,
        usage: WindowUsage,
        resetFormat: ResetTimeFormat = ResetTimeFormat()
    ) {
        self.window = window
        self.percent = usage.displayedPercent
        self.isAtLimit = usage.isAtLimit
        self.isNearLimit = usage.isNearLimit
        self.cells = MeterCells.fractions(percent: usage.displayedPercent)
        self.resetText = resetFormat.text(for: window, resetsAt: usage.resetsAt)
    }

    public var accessibilityLabel: String {
        "\(window.accessibleLabel), \(percent) percent used. \(resetText)."
    }

    public static func rows(
        for reading: MeterReading,
        resetFormat: ResetTimeFormat = ResetTimeFormat()
    ) -> [MeterRowDisplay] {
        UsageWindow.allCases.map {
            MeterRowDisplay(window: $0, usage: reading[$0], resetFormat: resetFormat)
        }
    }
}

public enum PopoverAction: Equatable, Sendable {
    case addKey
    case refresh

    public var title: String {
        switch self {
        case .addKey: "Add Key"
        case .refresh: "Refresh"
        }
    }
}

public struct MeterMessage: Equatable, Sendable {
    public let title: String
    public let detail: String
    public let action: PopoverAction?

    public static let noKey = MeterMessage(
        title: "No key",
        detail: "Add a read-only key to see your allowance. It stays in the macOS Keychain.",
        action: .addKey
    )

    public static let checking = MeterMessage(
        title: "Checking…",
        detail: "Trying OpenCode Go.",
        action: nil
    )

    public static let noReadings = MeterMessage(
        title: "No readings yet",
        detail: "GoScope checks your Go allowance every few minutes. The first reading will appear here.",
        action: .refresh
    )
}

/// What the popover shows below its header and above its footer.
public enum PopoverMeterContent: Equatable, Sendable {
    case noKey(MeterMessage)
    case checking(MeterMessage)
    case noReadings(MeterMessage)
    case rows([MeterRowDisplay])
    case unavailable

    public static func derive(
        connection: ConnectionState,
        reading: MeterReading?,
        resetFormat: ResetTimeFormat = ResetTimeFormat()
    ) -> PopoverMeterContent {
        if connection == .notConnected {
            return .noKey(.noKey)
        }
        if let reading {
            return .rows(MeterRowDisplay.rows(for: reading, resetFormat: resetFormat))
        }
        switch connection {
        case .checking:
            return .checking(.checking)
        case .connected:
            return .noReadings(.noReadings)
        default:
            return .unavailable
        }
    }
}
