import Foundation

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

    public static func statusWord(connection: ConnectionState, reading: MeterReading?, now: Date) -> String {
        switch connection {
        case .notConnected: return "not connected"
        case .checking: return "checking"
        case .connected:
            if reading == nil { return "no readings yet" }
            return statusItem(connection: connection, reading: reading, now: now).word
        case .noUsageAccess, .offline:
            return statusItem(connection: connection, reading: reading, now: now).word
        case .rejected:
            return "key rejected"
        }
    }

    /// The status item's accessibility label combines the product name with the
    /// state word, so a screen reader never depends on the warning dot's colour.
    public static func statusItemAccessibilityLabel(
        connection: ConnectionState,
        reading: MeterReading?,
        now: Date
    ) -> String {
        "GoScope, \(statusWord(connection: connection, reading: reading, now: now))"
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

        switch connection {
        case .rejected:
            return MeterHeaderDisplay(word: "Key rejected", freshness: freshnessText, tone: .red)
        case .noUsageAccess:
            return MeterHeaderDisplay(word: "No usage access", freshness: freshnessText, tone: .amber)
        case .notConnected, .checking, .connected, .offline:
            break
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
        return MeterHeaderDisplay(
            word: nil,
            freshness: freshnessText,
            tone: nil,
            isFresh: true
        )
    }
}
