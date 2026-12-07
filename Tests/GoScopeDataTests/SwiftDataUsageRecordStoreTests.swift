import Foundation
import SwiftData
import Testing
import GoScopeCore
import GoScopeTestSupport
@testable import GoScopeData

@Suite("SwiftData usage history adapter")
struct SwiftDataUsageRecordStoreTests {
    private func makeStore() throws -> (SwiftDataUsageRecordStore, ModelContainer) {
        let container = try GoScopeModelContainer.make(inMemory: true)
        return (SwiftDataUsageRecordStore(container: container), container)
    }

    @Test("records round-trip and read back in UTC-day order")
    func recordsRoundTrip() async throws {
        let (store, _) = try makeStore()
        let later = Builders.usageRecord(day: "2026-12-03", model: "later")
        let earlier = Builders.usageRecord(day: "2026-12-01", model: "earlier")

        try await store.replace(
            with: [later, earlier],
            from: Builders.utcDay("2026-12-01"),
            through: Builders.utcDay("2026-12-31")
        )

        let records = try await store.records(
            from: Builders.utcDay("2026-11-01"),
            through: Builders.utcDay("2026-12-31")
        )
        #expect(records == [earlier, later])
    }

    @Test("a replacement deletes rows missing from the fetched range only")
    func replacementDeletesAbsentRowsInRange() async throws {
        let (store, _) = try makeStore()
        let inside = Builders.usageRecord(day: "2026-12-03", model: "removed")
        let outside = Builders.usageRecord(day: "2026-11-01", model: "kept")
        let replacement = Builders.usageRecord(day: "2026-12-02", model: "new")
        try await store.replace(
            with: [inside, outside],
            from: Builders.utcDay("2026-11-01"),
            through: Builders.utcDay("2026-12-31")
        )

        try await store.replace(
            with: [replacement],
            from: Builders.utcDay("2026-12-01"),
            through: Builders.utcDay("2026-12-31")
        )

        let records = try await store.records(
            from: Builders.utcDay("2026-11-01"),
            through: Builders.utcDay("2026-12-31")
        )
        #expect(records == [outside, replacement])
    }

    @Test("replacing the same identity updates it without duplicating")
    func replacementUpsertsSameIdentity() async throws {
        let (store, container) = try makeStore()
        let original = Builders.usageRecord(day: "2026-12-03", requests: 1, costUSD: 0.01)
        let updated = Builders.usageRecord(day: "2026-12-03", requests: 9, costUSD: 0.9)

        try await store.replace(
            with: [original],
            from: Builders.utcDay("2026-12-01"),
            through: Builders.utcDay("2026-12-31")
        )
        try await store.replace(
            with: [updated],
            from: Builders.utcDay("2026-12-01"),
            through: Builders.utcDay("2026-12-31")
        )

        let records = try await store.records(
            from: Builders.utcDay("2026-12-01"),
            through: Builders.utcDay("2026-12-31")
        )
        #expect(records == [updated])
        #expect(try ModelContext(container).fetchCount(
            FetchDescriptor<GoScopeSchemaV1.UsageRecordEntity>()
        ) == 1)
    }

    @Test("pruning removes only records before the cutoff")
    func pruningUsesCutoff() async throws {
        let (store, _) = try makeStore()
        let old = Builders.usageRecord(day: "2026-11-01")
        let recent = Builders.usageRecord(day: "2026-12-01")
        try await store.replace(
            with: [old, recent],
            from: Builders.utcDay("2026-10-01"),
            through: Builders.utcDay("2026-12-31")
        )

        try await store.prune(before: Builders.utcDay("2026-11-05"))

        #expect(try await store.records(
            from: Builders.utcDay("2026-10-01"),
            through: Builders.utcDay("2026-12-31")
        ) == [recent])
    }

    @Test("deleting all clears usage history")
    func deleteAllClearsHistory() async throws {
        let (store, _) = try makeStore()
        try await store.replace(
            with: [Builders.usageRecord(day: "2026-12-01")],
            from: Builders.utcDay("2026-11-01"),
            through: Builders.utcDay("2026-12-31")
        )

        try await store.deleteAll()

        #expect(try await store.records(
            from: .distantPast,
            through: .distantFuture
        ).isEmpty)
    }
}
