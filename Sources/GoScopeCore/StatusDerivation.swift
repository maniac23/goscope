import Foundation

/// The status item's visible state, its spoken word, and its accessibility label.
public struct StatusItemPresentation: Equatable, Sendable {
    public let state: StatusItemState
    public let word: String

    public var accessibilityLabel: String {
        "GoScope, \(word). Opens GoScope."
    }
}

public enum StatusDerivation {
    /// A meter reading is stale after fifteen minutes.
    public static let meterStaleAfter: TimeInterval = 15 * 60

    /// How often the popover re-renders relative freshness.
    public static let headerRefreshInterval: TimeInterval = 30

    public static func freshness(reading: MeterReading?, now: Date) -> MeterFreshness {
        guard let reading else { return .none }
        let age = now.timeIntervalSince(reading.observedAt)
        return age >= meterStaleAfter ? .stale(reading.observedAt) : .fresh(reading.observedAt)
    }

    /// Status-item precedence: rejected, limit, no access, stale, offline, near limit, none.
    /// Setup and transient states sit outside the precedence and show no dot.
    public static func statusItem(
        connection: ConnectionState,
        reading: MeterReading?,
        now: Date
    ) -> StatusItemState {
        switch connection {
        case .notConnected, .checking:
            return .none
        case .rejected:
            return .rejected
        case .connected, .noUsageAccess, .offline:
            break
        }

        if reading?.windowAtLimit != nil {
            return .limit
        }

        if connection == .noUsageAccess {
            return .noUsageAccess
        }

        if freshness(reading: reading, now: now).isStale {
            return .stale
        }

        if connection == .offline {
            return .offline
        }

        if let monthly = reading?.monthly, monthly.isNearLimit {
            return .nearLimit
        }

        return .none
    }

    /// Everything the status item needs, derived once from the same inputs.
    public static func statusItemPresentation(
        connection: ConnectionState,
        reading: MeterReading?,
        now: Date
    ) -> StatusItemPresentation {
        let state = statusItem(connection: connection, reading: reading, now: now)
        let word: String = switch connection {
        case .notConnected: "not connected"
        case .checking: "checking"
        case .connected where reading == nil: "no readings yet"
        case .connected, .noUsageAccess, .offline: state.word
        case .rejected: "key rejected"
        }

        return StatusItemPresentation(state: state, word: word)
    }

    public static func statusWord(connection: ConnectionState, reading: MeterReading?, now: Date) -> String {
        statusItemPresentation(connection: connection, reading: reading, now: now).word
    }

    /// The status item's accessibility label combines the product name with the
    /// state word and the control's purpose, so a screen reader never depends on
    /// the warning dot's colour.
    public static func statusItemAccessibilityLabel(
        connection: ConnectionState,
        reading: MeterReading?,
        now: Date
    ) -> String {
        statusItemPresentation(connection: connection, reading: reading, now: now)
            .accessibilityLabel
    }

    /// The popover header. Offline is shown while the last reading is fresh;
    /// stale takes over once it is not, matching the status item.
    public static func header(
        connection: ConnectionState,
        reading: MeterReading?,
        isRefreshing: Bool,
        now: Date,
        format: FreshnessFormat = FreshnessFormat()
    ) -> MeterHeaderDisplay {
        if connection == .notConnected {
            return MeterHeaderDisplay(word: "Not connected", freshness: nil, tone: nil)
        }

        let freshnessText = reading.map { format.text(observedAt: $0.observedAt, now: now) }

        if isRefreshing || connection == .checking {
            return MeterHeaderDisplay(
                word: reading == nil ? "Checking…" : "Refreshing…",
                freshness: freshnessText,
                tone: nil
            )
        }

        if connection == .rejected {
            return MeterHeaderDisplay(word: "Key rejected", freshness: freshnessText, tone: .red)
        }
        if reading?.windowAtLimit != nil {
            return MeterHeaderDisplay(word: "At limit", freshness: freshnessText, tone: .red)
        }
        if connection == .noUsageAccess {
            return MeterHeaderDisplay(word: "No usage access", freshness: freshnessText, tone: .amber)
        }

        guard let reading else {
            switch connection {
            case .offline:
                return MeterHeaderDisplay(word: "Offline", freshness: nil, tone: .grey)
            default:
                return MeterHeaderDisplay(word: "No readings yet", freshness: nil, tone: nil)
            }
        }

        if freshness(reading: reading, now: now).isStale {
            return MeterHeaderDisplay(word: "Stale", freshness: freshnessText, tone: .amber)
        }
        if connection == .offline {
            return MeterHeaderDisplay(word: "Offline", freshness: freshnessText, tone: .grey)
        }
        if reading.monthly.isNearLimit {
            return MeterHeaderDisplay(word: "Near limit", freshness: freshnessText, tone: .amber)
        }
        return MeterHeaderDisplay(
            word: nil,
            freshness: freshnessText,
            tone: nil,
            isFresh: true
        )
    }
}
