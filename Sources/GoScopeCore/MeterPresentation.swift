import Foundation

/// Formats a window reset in the viewer's local time zone. The weekly window
/// also calls out its Monday 00:00 UTC anchor.
public struct ResetTimeFormat: Equatable, Sendable {
    public let timeZone: TimeZone
    public let locale: Locale

    public init(timeZone: TimeZone = .current, locale: Locale = .current) {
        self.timeZone = timeZone
        self.locale = locale
    }

    public func text(for window: UsageWindow, resetsAt: Date) -> String {
        switch window {
        case .rolling:
            return "Resets \(formatDate(resetsAt, pattern: "HH:mm", in: timeZone, locale: locale))"
        case .weekly:
            let local = formatDate(resetsAt, pattern: "EEE HH:mm", in: timeZone, locale: locale)
            let anchor = formatDate(resetsAt, pattern: "EEE HH:mm", in: Self.utc, locale: locale)
            return "Resets \(local) local · anchor \(anchor) UTC"
        case .monthly:
            let local = formatDate(
                resetsAt,
                pattern: "EEE, MMM d, HH:mm",
                in: timeZone,
                locale: locale
            )
            return "Resets \(local) local"
        }
    }

    private static let utc = TimeZone(secondsFromGMT: 0)!
}

/// Formats how old the latest reading is. A reading from an earlier day shows
/// its date instead of a relative time, even when the clock says it is recent.
public struct FreshnessFormat: Equatable, Sendable {
    public let timeZone: TimeZone
    public let locale: Locale

    public init(timeZone: TimeZone = .current, locale: Locale = .current) {
        self.timeZone = timeZone
        self.locale = locale
    }

    public func text(observedAt: Date, now: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        calendar.locale = locale

        if !calendar.isDate(observedAt, inSameDayAs: now) {
            return "Updated \(formatDate(observedAt, pattern: "MMM d, HH:mm", in: timeZone, locale: locale))"
        }

        let seconds = max(0, now.timeIntervalSince(observedAt))
        if seconds < 60 {
            return "Updated just now"
        }
        let minutes = Int(seconds / 60)
        if minutes < 60 {
            return "Updated \(minutes) min ago"
        }
        return "Updated \(minutes / 60) hr ago"
    }

    /// An absolute qualifier for a claim made from a stale reading.
    public func asOfText(observedAt: Date, now: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        calendar.locale = locale

        if !calendar.isDate(observedAt, inSameDayAs: now) {
            return "As of \(formatDate(observedAt, pattern: "MMM d, HH:mm", in: timeZone, locale: locale))"
        }
        return "As of \(formatDate(observedAt, pattern: "HH:mm", in: timeZone, locale: locale))"
    }
}

private func formatDate(
    _ date: Date,
    pattern: String,
    in timeZone: TimeZone,
    locale: Locale
) -> String {
    let formatter = DateFormatter()
    formatter.locale = locale
    formatter.timeZone = timeZone
    formatter.dateFormat = pattern
    return formatter.string(from: date)
}

/// The header's dot colour and word. Every colour is paired with words so the
/// state survives without colour, including for VoiceOver.
public struct MeterHeaderDisplay: Equatable, Sendable {
    public let word: String?
    public let freshness: String?
    public let tone: WarningTone?
    public let isFresh: Bool

    public init(word: String?, freshness: String?, tone: WarningTone?, isFresh: Bool = false) {
        self.word = word
        self.freshness = freshness
        self.tone = tone
        self.isFresh = isFresh
    }

    public var text: String {
        [word, freshness].compactMap { $0 }.joined(separator: " · ")
    }

    public var accessibilityLabel: String {
        text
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
        let state = attentionWord.map { ", \($0.lowercased())" } ?? ""
        return "\(window.accessibleLabel), \(percent) percent used\(state). \(resetText)."
    }

    /// Only the monthly window uses the attention colours: amber near the
    /// limit and red at it. A rate-limited rolling or weekly window is named by
    /// the at-limit notice instead, so the monthly row keeps its meaning.
    public var attentionTone: WarningTone? {
        guard window == .monthly else { return nil }
        if isAtLimit { return .red }
        if isNearLimit { return .amber }
        return nil
    }

    /// The word that keeps the monthly attention colour from standing alone.
    public var attentionWord: String? {
        guard window == .monthly else { return nil }
        if isAtLimit { return "At limit" }
        if isNearLimit { return "Near limit" }
        return nil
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

/// A connection problem with plain copy, the key suffix, and the two places a
/// person can fix it: Settings for the key, the OpenCode Console for the plan.
public struct ConnectionNotice: Equatable, Sendable {
    public enum Link: Equatable, Sendable {
        case settings
        case console
    }

    public let tone: WarningTone
    public let title: String
    public let detail: String
    public let keyEnding: String?
    public let links: [Link]

    public static func derive(
        connection: ConnectionState,
        keySuffix: String?
    ) -> ConnectionNotice? {
        let keyEnding = keySuffix.map { "Key ending \($0)" }
        switch connection {
        case .rejected:
            return ConnectionNotice(
                tone: .red,
                title: "Key rejected",
                detail: "OpenCode Go didn’t accept the stored key. Your key and history are still here. Add a new Read only key in Settings, or check the key in the OpenCode Console.",
                keyEnding: keyEnding,
                links: [.settings, .console]
            )
        case .noUsageAccess:
            return ConnectionNotice(
                tone: .amber,
                title: "No usage access",
                detail: "The key is valid, but the plan can’t read Go usage. Check that the account has an active Go plan and that the key has usage access in the OpenCode Console.",
                keyEnding: keyEnding,
                links: [.settings, .console]
            )
        case .notConnected, .checking, .connected, .offline:
            return nil
        }
    }

    public var accessibilityLabel: String {
        [title, keyEnding, detail].compactMap { $0 }.joined(separator: ". ")
    }
}

/// The state for a reading with at least one window at its limit. It names the
/// blocking windows so the reader never has to infer them from a red track.
public struct LimitNotice: Equatable, Sendable {
    public let title: String
    public let detail: String
    public let windows: [UsageWindow]
    public let freshness: String?

    public static func derive(
        reading: MeterReading?,
        now: Date,
        format: FreshnessFormat = FreshnessFormat()
    ) -> LimitNotice? {
        guard let reading else { return nil }
        let windows = reading.windowsAtLimit
        guard !windows.isEmpty else { return nil }

        let detail: String
        if windows.count == UsageWindow.allCases.count {
            detail = "All three windows are at their limits. New requests are refused until they reset."
        } else if windows.count == 1, let window = windows.first {
            detail = "The \(window.label.lowercased()) window is at its limit. New requests that need it are refused until it resets."
        } else {
            detail = "The \(windowList(windows)) windows are at their limits. New requests that need them are refused until they reset."
        }

        let freshness = StatusDerivation.freshness(reading: reading, now: now).isStale
            ? format.asOfText(observedAt: reading.observedAt, now: now)
            : nil
        let qualifiedDetail = freshness.map { "\($0). \(detail)" } ?? detail

        return LimitNotice(
            title: "At limit",
            detail: qualifiedDetail,
            windows: windows,
            freshness: freshness
        )
    }

    public var accessibilityLabel: String {
        "\(title). \(detail)"
    }

    private static func windowList(_ windows: [UsageWindow]) -> String {
        let labels = windows.map { $0.label.lowercased() }
        guard let last = labels.last else { return "" }
        guard labels.count > 1 else { return last }
        return labels.dropLast().joined(separator: ", ") + " and " + last
    }
}

public enum PopoverAction: Equatable, Sendable {
    case addKey
    case refresh
    case openSettings

    public var title: String {
        switch self {
        case .addKey: "Add Key"
        case .refresh: "Refresh"
        case .openSettings: "Open Settings"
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
        action: .openSettings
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
    case atLimit(LimitNotice, [MeterRowDisplay])
    case unavailable

    public static func derive(
        connection: ConnectionState,
        reading: MeterReading?,
        now: Date,
        resetFormat: ResetTimeFormat = ResetTimeFormat(),
        freshnessFormat: FreshnessFormat = FreshnessFormat()
    ) -> PopoverMeterContent {
        if connection == .notConnected {
            return .noKey(.noKey)
        }
        if let reading {
            let rows = MeterRowDisplay.rows(for: reading, resetFormat: resetFormat)
            // Rejected wins over limit, while limit wins over no access and
            // offline, the same order as the status item.
            let connectionShowsLimit = connection == .connected
                || connection == .noUsageAccess
                || connection == .offline
            if connectionShowsLimit,
               let limit = LimitNotice.derive(
                   reading: reading,
                   now: now,
                   format: freshnessFormat
               ) {
                return .atLimit(limit, rows)
            }
            return .rows(rows)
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
