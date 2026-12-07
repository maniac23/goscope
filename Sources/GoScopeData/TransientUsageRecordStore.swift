import Foundation
import GoScopeCore

/// Session-only usage history used when the on-disk container cannot be opened.
/// A container failure degrades to "no history persistence", not a crash.
public actor TransientUsageRecordStore: UsageRecordStore {
    private var records: [UsageRecord] = []

    public init() {}

    public func records(from start: Date, through end: Date) async throws -> [UsageRecord] {
        records
            .filter { $0.utcDay >= start && $0.utcDay <= end }
            .sorted()
    }

    public func replace(
        with newRecords: [UsageRecord],
        from start: Date,
        through end: Date
    ) async throws {
        records.removeAll { $0.utcDay >= start && $0.utcDay <= end }
        records.append(contentsOf: newRecords.filter { $0.utcDay >= start && $0.utcDay <= end })
    }

    public func prune(before date: Date) async throws {
        records.removeAll { $0.utcDay < date }
    }

    public func deleteAll() async throws {
        records.removeAll()
    }
}
