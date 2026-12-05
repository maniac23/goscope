import Foundation
import GoScopeCore
import SwiftData

/// SwiftData implementation of the meter history port.
public actor SwiftDataMeterReadingStore: MeterReadingStore {
    private let container: ModelContainer

    public init(container: ModelContainer) {
        self.container = container
    }

    public func save(_ reading: MeterReading) async throws {
        let context = ModelContext(container)
        let observedAt = reading.observedAt
        var descriptor = FetchDescriptor<GoScopeSchemaV1.MeterReadingEntity>(
            predicate: #Predicate { $0.observedAt == observedAt }
        )
        descriptor.fetchLimit = 1

        if let existing = try context.fetch(descriptor).first {
            existing.apply(reading)
        } else {
            context.insert(GoScopeSchemaV1.MeterReadingEntity(reading: reading))
        }
        try context.save()
    }

    public func latest() async throws -> MeterReading? {
        var descriptor = FetchDescriptor<GoScopeSchemaV1.MeterReadingEntity>(
            sortBy: [SortDescriptor(\.observedAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return try ModelContext(container).fetch(descriptor).first?.reading
    }

    public func readings(since date: Date) async throws -> [MeterReading] {
        let descriptor = FetchDescriptor<GoScopeSchemaV1.MeterReadingEntity>(
            predicate: #Predicate { $0.observedAt >= date },
            sortBy: [SortDescriptor(\.observedAt, order: .forward)]
        )
        return try ModelContext(container).fetch(descriptor).map(\.reading)
    }

    public func prune(before date: Date) async throws {
        let context = ModelContext(container)
        let descriptor = FetchDescriptor<GoScopeSchemaV1.MeterReadingEntity>(
            predicate: #Predicate { $0.observedAt < date }
        )
        for reading in try context.fetch(descriptor) {
            context.delete(reading)
        }
        try context.save()
    }

    public func deleteAll() async throws {
        let context = ModelContext(container)
        try context.delete(model: GoScopeSchemaV1.MeterReadingEntity.self)
        try context.save()
    }
}
