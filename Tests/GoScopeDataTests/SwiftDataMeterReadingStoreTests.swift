import Foundation
import SwiftData
import Testing
import GoScopeCore
import GoScopeTestSupport
@testable import GoScopeData

@Suite("SwiftData meter history adapter")
struct SwiftDataMeterReadingStoreTests {
    private func makeStore() throws -> (SwiftDataMeterReadingStore, ModelContainer) {
        let container = try GoScopeModelContainer.make(inMemory: true)
        return (SwiftDataMeterReadingStore(container: container), container)
    }

    private func rowCount(_ container: ModelContainer) throws -> Int {
        try ModelContext(container).fetchCount(
            FetchDescriptor<GoScopeSchemaV1.MeterReadingEntity>()
        )
    }

    @Test("schema v1 loads with an empty migration plan")
    func schemaV1Loads() throws {
        #expect(GoScopeSchemaV1.models.count == 2)
        #expect(GoScopeMigrationPlan.stages.isEmpty)
        #expect(GoScopeSchemaV1.versionIdentifier == Schema.Version(1, 0, 0))

        let (_, container) = try makeStore()
        #expect(try rowCount(container) == 0)
    }

    @Test("schema v1 declares the documented indexes and unique constraints")
    func schemaConstraints() throws {
        let (_, container) = try makeStore()

        let meter = try #require(
            container.schema.entities.first { $0.name == "MeterReadingEntity" }
        )
        #expect(meter.uniquenessConstraints == [["observedAt"]])
        #expect(meter.indices == [["binary", "observedAt"]])

        let usage = try #require(
            container.schema.entities.first { $0.name == "UsageRecordEntity" }
        )
        #expect(usage.uniquenessConstraints == [["utcDay", "userID", "provider", "model"]])
        #expect(usage.indices == [["binary", "utcDay"]])
    }

    @Test("an empty store loads cleanly with no reading")
    func emptyStoreLoadsCleanly() async throws {
        let (store, _) = try makeStore()

        #expect(try await store.latest() == nil)
        #expect(try await store.readings(since: .distantPast).isEmpty)
    }

    @Test("insert round-trips the observation time and all three windows")
    func insertRoundTripsEveryWindow() async throws {
        let (store, _) = try makeStore()
        let observedAt = Builders.defaultDate
        let reading = Builders.reading(
            observedAt: observedAt,
            rolling: Builders.window(
                percent: 97,
                status: .rateLimited,
                resetsAt: observedAt.addingTimeInterval(3_600)
            ),
            weekly: Builders.window(
                percent: 42,
                resetsAt: observedAt.addingTimeInterval(86_400)
            ),
            monthly: Builders.window(
                percent: 77,
                resetsAt: observedAt.addingTimeInterval(2_592_000)
            )
        )

        try await store.save(reading)

        #expect(try await store.latest() == reading)
    }

    @Test("reads since a date are ordered oldest first")
    func readsAreOrderedOldestFirst() async throws {
        let (store, _) = try makeStore()
        let oldest = Builders.reading(observedAt: Builders.defaultDate.addingTimeInterval(-120))
        let middle = Builders.reading(observedAt: Builders.defaultDate.addingTimeInterval(-60))
        let newest = Builders.reading(observedAt: Builders.defaultDate)

        // Insert out of order so the result proves the adapter sorts.
        try await store.save(newest)
        try await store.save(oldest)
        try await store.save(middle)

        let readings = try await store.readings(since: .distantPast)
        #expect(readings.map(\.observedAt) == [oldest.observedAt, middle.observedAt, newest.observedAt])
        #expect(try await store.latest() == newest)
    }

    @Test("saves and returns the latest reading")
    func saveAndLatest() async throws {
        let (store, _) = try makeStore()
        let older = Builders.reading(
            observedAt: Builders.defaultDate.addingTimeInterval(-600),
            monthly: Builders.window(percent: 40)
        )
        let newer = Builders.reading(
            observedAt: Builders.defaultDate,
            monthly: Builders.window(percent: 51)
        )

        try await store.save(older)
        try await store.save(newer)

        let latest = try await store.latest()
        #expect(latest == newer)
    }

    @Test("saving the same observed-at replaces the row")
    func saveReplacesSameInstant() async throws {
        let (store, container) = try makeStore()
        let first = Builders.reading(observedAt: Builders.defaultDate, monthly: Builders.window(percent: 10))
        let second = Builders.reading(observedAt: Builders.defaultDate, monthly: Builders.window(percent: 20))

        try await store.save(first)
        try await store.save(second)

        #expect(try rowCount(container) == 1)
        #expect(try await store.latest()?.monthly.percent == 20)
    }

    @Test("reads only readings since a date")
    func readsSinceDate() async throws {
        let (store, _) = try makeStore()
        let old = Builders.reading(observedAt: Builders.defaultDate.addingTimeInterval(-3_600))
        let recent = Builders.reading(observedAt: Builders.defaultDate)
        try await store.save(old)
        try await store.save(recent)

        let readings = try await store.readings(since: Builders.defaultDate.addingTimeInterval(-60))
        #expect(readings == [recent])
    }

    @Test("prune deletes readings older than the cutoff and keeps the boundary")
    func pruneBoundary() async throws {
        let (store, container) = try makeStore()
        let cutoff = Builders.defaultDate
        let before = Builders.reading(observedAt: cutoff.addingTimeInterval(-1))
        let atCutoff = Builders.reading(observedAt: cutoff)
        try await store.save(before)
        try await store.save(atCutoff)

        try await store.prune(before: cutoff)

        #expect(try rowCount(container) == 1)
        #expect(try await store.latest() == atCutoff)
    }

    @Test("delete all removes every reading")
    func deleteAll() async throws {
        let (store, container) = try makeStore()
        try await store.save(Builders.reading(observedAt: Builders.defaultDate))
        try await store.save(Builders.reading(observedAt: Builders.defaultDate.addingTimeInterval(60)))

        try await store.deleteAll()

        #expect(try rowCount(container) == 0)
        #expect(try await store.latest() == nil)
    }
}
