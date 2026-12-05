import Foundation

public enum StatusDerivation {
    /// A meter reading is stale after fifteen minutes.
    public static let meterStaleAfter: TimeInterval = 15 * 60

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
}
