import Foundation
import GoScopeCore

/// A session-only history store used when the on-disk container cannot be opened.
/// It exists so a container failure degrades to "no history persistence", not a crash.
public actor TransientMeterReadingStore: MeterReadingStore {
    private var readings: [MeterReading] = []

    public init() {}

    public func save(_ reading: MeterReading) async throws {
        if let index = readings.firstIndex(where: { $0.observedAt == reading.observedAt }) {
            readings[index] = reading
        } else {
            readings.append(reading)
        }
    }

    public func latest() async throws -> MeterReading? {
        readings.max { $0.observedAt < $1.observedAt }
    }

    public func readings(since date: Date) async throws -> [MeterReading] {
        readings.filter { $0.observedAt >= date }
    }

    public func prune(before date: Date) async throws {
        readings.removeAll { $0.observedAt < date }
    }

    public func deleteAll() async throws {
        readings.removeAll()
    }
}
