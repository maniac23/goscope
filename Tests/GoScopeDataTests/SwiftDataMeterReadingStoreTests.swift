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
