import Foundation

/// The three allowance windows the OpenCode Go meter reports.
public enum UsageWindow: String, CaseIterable, Sendable {
    case rolling
    case weekly
    case monthly

    public var label: String {
        switch self {
        case .rolling: "5-hour"
        case .weekly: "Weekly"
        case .monthly: "Monthly"
        }
    }

    public var accessibleLabel: String {
        switch self {
        case .rolling: "5-hour window"
        case .weekly: "Weekly window"
        case .monthly: "Monthly window"
        }
    }
}

public enum WindowStatus: Equatable, Sendable {
    case ok
    case rateLimited

    /// Unknown status strings are treated as `ok` by the parser.
    public init(apiValue: String) {
        self = apiValue == "rate-limited" ? .rateLimited : .ok
    }
}

/// One window in one meter response.
public struct WindowUsage: Equatable, Sendable {
    public let status: WindowStatus
    public let percent: Int
    public let resetsAt: Date

    public init(status: WindowStatus, percent: Int, resetsAt: Date) {
        self.status = status
        self.percent = percent
        self.resetsAt = resetsAt
    }

    /// A rate-limited window is treated as at its limit for display and status.
    public var displayedPercent: Int {
        status == .rateLimited ? 100 : percent
    }

    public var isAtLimit: Bool {
        status == .rateLimited || percent >= 100
    }

    /// Monthly near limit is 85–99% and not already at a limit.
    public var isNearLimit: Bool {
        !isAtLimit && (85...99).contains(percent)
    }
}

/// The parsed contents of one successful meter response, before observation time is stamped.
public struct MeterPayload: Equatable, Sendable {
    public let rolling: WindowUsage
    public let weekly: WindowUsage
    public let monthly: WindowUsage

    public init(rolling: WindowUsage, weekly: WindowUsage, monthly: WindowUsage) {
        self.rolling = rolling
        self.weekly = weekly
        self.monthly = monthly
    }
}

/// A timestamped snapshot of all three allowance windows.
public struct MeterReading: Equatable, Sendable {
    public let observedAt: Date
    public let rolling: WindowUsage
    public let weekly: WindowUsage
    public let monthly: WindowUsage

    public init(observedAt: Date, payload: MeterPayload) {
        self.observedAt = observedAt
        self.rolling = payload.rolling
        self.weekly = payload.weekly
        self.monthly = payload.monthly
    }

    public init(observedAt: Date, rolling: WindowUsage, weekly: WindowUsage, monthly: WindowUsage) {
        self.observedAt = observedAt
        self.rolling = rolling
        self.weekly = weekly
        self.monthly = monthly
    }

    public subscript(window: UsageWindow) -> WindowUsage {
        switch window {
        case .rolling: rolling
        case .weekly: weekly
        case .monthly: monthly
        }
    }

    public var windowsAtLimit: [UsageWindow] {
        UsageWindow.allCases.filter { self[$0].isAtLimit }
    }

    public var windowAtLimit: UsageWindow? {
        windowsAtLimit.first
    }
}

/// The user-visible connection state for the stored key.
public enum ConnectionState: Equatable, Sendable {
    case notConnected
    case checking
    case connected
    case rejected
    case noUsageAccess
    case offline
}

/// Local retention: meter readings and usage records are pruned after thirty days.
public enum RetentionPolicy {
    public static let days = 30
    public static let interval: TimeInterval = TimeInterval(days) * 86_400
}

/// The meter is refreshed about every five minutes, with a little drift allowed.
public enum MeterCadence {
    public static let interval: TimeInterval = 5 * 60
    /// Slack for the timer's late fire and for a tick that observes the previous
    /// response landing just after its target. Launch and wake catch-up stay exact.
    public static let tolerance: TimeInterval = 30
}

/// The result of the last completed key check, persisted outside the Keychain.
public enum ConnectionOutcome: String, Sendable {
    case connected
    case rejected
    case noUsageAccess
    case offline
}

/// Why a check finished without a new reading while the last one was kept.
public enum RefreshFailure: Equatable, Sendable {
    /// The request never reached OpenCode Go.
    case unreachable
    /// OpenCode Go answered, but not with a usable reading.
    case unusableResponse
}

public enum AppearancePreference: String, CaseIterable, Sendable {
    case system
    case light
    case dark

    public var label: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    /// The `NSAppearance.Name` raw value for an explicit preference, or `nil`
    /// to follow the system. Core cannot import AppKit, so the name is a value
    /// the app resolves; keeping the mapping here makes it testable. The status
    /// item never uses this and always follows the system.
    public var appearanceName: String? {
        switch self {
        case .system: nil
        case .light: "NSAppearanceNameAqua"
        case .dark: "NSAppearanceNameDarkAqua"
        }
    }
}

/// Freshness of the latest meter reading, using the 15-minute threshold.
public enum MeterFreshness: Equatable, Sendable {
    case none
    case fresh(Date)
    case stale(Date)

    public var readingDate: Date? {
        switch self {
        case .none: nil
        case .fresh(let date), .stale(let date): date
        }
    }

    public var isStale: Bool {
        if case .stale = self { return true }
        return false
    }
}

public enum WarningTone: Equatable, Sendable {
    case red
    case amber
    case grey
}

/// What the status item communicates without ever showing a number.
public enum StatusItemState: Equatable, Sendable {
    case none
    case rejected
    case limit
    case noUsageAccess
    case stale
    case offline
    case nearLimit

    public var warningTone: WarningTone? {
        switch self {
        case .none: nil
        case .rejected, .limit: .red
        case .noUsageAccess, .stale, .nearLimit: .amber
        case .offline: .grey
        }
    }

    public var word: String {
        switch self {
        case .none: "up to date"
        case .rejected: "key rejected"
        case .limit: "at limit"
        case .noUsageAccess: "no usage access"
        case .stale: "stale"
        case .offline: "offline"
        case .nearLimit: "near limit"
        }
    }
}
