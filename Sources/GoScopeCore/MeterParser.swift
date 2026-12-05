import Foundation

public enum MeterParseError: Error, Equatable, Sendable {
    case malformed
    case missingWindow(UsageWindow)
    case invalidPercent(UsageWindow)
    case invalidResetInstant(UsageWindow)
}

/// Parses the OpenCode Go meter response.
///
/// The parser is deliberately strict about the three windows, integer percentages,
/// and reset instants, and deliberately lenient about everything else: unknown
/// fields are ignored and unknown status values are treated as `ok`.
public struct MeterParser: Sendable {
    private let log: any LogSink

    public init(log: any LogSink = NoopLogSink()) {
        self.log = log
    }

    public func parse(_ data: Data) throws -> MeterPayload {
        let object: Any
        do {
            object = try JSONSerialization.jsonObject(with: data)
        } catch {
            throw MeterParseError.malformed
        }

        guard
            let root = object as? [String: Any],
            let usage = root["usage"] as? [String: Any]
        else {
            throw MeterParseError.malformed
        }

        return MeterPayload(
            rolling: try window(.rolling, from: usage),
            weekly: try window(.weekly, from: usage),
            monthly: try window(.monthly, from: usage)
        )
    }

    private func window(_ window: UsageWindow, from usage: [String: Any]) throws -> WindowUsage {
        guard let raw = usage[window.rawValue] as? [String: Any] else {
            throw MeterParseError.missingWindow(window)
        }

        guard let percent = integerPercent(raw["percent"]) else {
            throw MeterParseError.invalidPercent(window)
        }

        guard
            let resetString = raw["resetsAt"] as? String,
            let reset = Self.parseInstant(resetString)
        else {
            throw MeterParseError.invalidResetInstant(window)
        }

        let statusValue = raw["status"] as? String ?? "ok"
        if statusValue != "ok" && statusValue != "rate-limited" {
            log.log(.info, source: "meter", message: "unknown status treated as ok")
        }
        return WindowUsage(
            status: WindowStatus(apiValue: statusValue),
            percent: percent,
            resetsAt: reset
        )
    }

    private func integerPercent(_ value: Any?) -> Int? {
        guard let number = value as? NSNumber else { return nil }
        if CFGetTypeID(number) == CFBooleanGetTypeID() { return nil }
        let double = number.doubleValue
        guard double.isFinite, double == double.rounded(), (0...100).contains(double) else {
            return nil
        }
        return Int(double)
    }

    static func parseInstant(_ string: String) -> Date? {
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: string) {
            return date
        }

        let plain = ISO8601DateFormatter()
        plain.formatOptions = [.withInternetDateTime]
        return plain.date(from: string)
    }
}
