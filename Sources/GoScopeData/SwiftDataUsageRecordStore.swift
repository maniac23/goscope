import Foundation
import GoScopeCore
import SwiftData

/// SwiftData implementation of the usage history port. A replacement is one
/// transaction: rows present in the export are upserted, rows absent from the
/// fetched UTC-day range are deleted, and a failure rolls the whole write back.
public actor SwiftDataUsageRecordStore: UsageRecordStore {
    private let container: ModelContainer

    public init(container: ModelContainer) {
        self.container = container
    }

    public func records(from start: Date, through end: Date) async throws -> [UsageRecord] {
        let descriptor = FetchDescriptor<GoScopeSchemaV1.UsageRecordEntity>(
            predicate: #Predicate { $0.utcDay >= start && $0.utcDay <= end },
            sortBy: [
                SortDescriptor(\.utcDay, order: .forward),
                SortDescriptor(\.userID, order: .forward),
                SortDescriptor(\.provider, order: .forward),
                SortDescriptor(\.model, order: .forward)
            ]
        )
        return try ModelContext(container).fetch(descriptor).map(\.record)
    }

    public func replace(
        with records: [UsageRecord],
        from start: Date,
        through end: Date
    ) async throws {
        let context = ModelContext(container)
        let descriptor = FetchDescriptor<GoScopeSchemaV1.UsageRecordEntity>(
            predicate: #Predicate { $0.utcDay >= start && $0.utcDay <= end }
        )
        let existing = try context.fetch(descriptor)
        var existingByKey: [Key: GoScopeSchemaV1.UsageRecordEntity] = [:]
        for entity in existing {
            existingByKey[Key(entity)] = entity
        }

        var seen: Set<Key> = []
        for record in records where record.utcDay >= start && record.utcDay <= end {
            let key = Key(record)
            guard seen.insert(key).inserted else { continue }
            if let entity = existingByKey[key] {
                entity.apply(record)
            } else {
                context.insert(GoScopeSchemaV1.UsageRecordEntity(record: record))
            }
        }

        for (key, entity) in existingByKey where !seen.contains(key) {
            context.delete(entity)
        }

        try context.save()
    }

    public func prune(before date: Date) async throws {
        let context = ModelContext(container)
        let descriptor = FetchDescriptor<GoScopeSchemaV1.UsageRecordEntity>(
            predicate: #Predicate { $0.utcDay < date }
        )
        for record in try context.fetch(descriptor) {
            context.delete(record)
        }
        try context.save()
    }

    public func deleteAll() async throws {
        let context = ModelContext(container)
        try context.delete(model: GoScopeSchemaV1.UsageRecordEntity.self)
        try context.save()
    }

    private struct Key: Hashable {
        let utcDay: Date
        let userID: String
        let provider: String
        let model: String

        init(_ record: UsageRecord) {
            utcDay = record.utcDay
            userID = record.userID
            provider = record.provider
            model = record.model
        }

        init(_ entity: GoScopeSchemaV1.UsageRecordEntity) {
            utcDay = entity.utcDay
            userID = entity.userID
            provider = entity.provider
            model = entity.model
        }
    }
}

extension GoScopeSchemaV1.UsageRecordEntity {
    public convenience init(record: UsageRecord) {
        self.init(
            utcDay: record.utcDay,
            userID: record.userID,
            provider: record.provider,
            model: record.model,
            requests: record.requests,
            inputTokens: record.inputTokens,
            outputTokens: record.outputTokens,
            cacheReadTokens: record.cacheReadTokens,
            cacheWrite5mTokens: record.cacheWrite5mTokens,
            cacheWrite1hTokens: record.cacheWrite1hTokens,
            costUSD: record.costUSD
        )
    }

    public func apply(_ record: UsageRecord) {
        utcDay = record.utcDay
        userID = record.userID
        provider = record.provider
        model = record.model
        requests = record.requests
        inputTokens = record.inputTokens
        outputTokens = record.outputTokens
        cacheReadTokens = record.cacheReadTokens
        cacheWrite5mTokens = record.cacheWrite5mTokens
        cacheWrite1hTokens = record.cacheWrite1hTokens
        costUSD = record.costUSD
    }

    public var record: UsageRecord {
        UsageRecord(
            utcDay: utcDay,
            userID: userID,
            provider: provider,
            model: model,
            requests: requests,
            inputTokens: inputTokens,
            outputTokens: outputTokens,
            cacheReadTokens: cacheReadTokens,
            cacheWrite5mTokens: cacheWrite5mTokens,
            cacheWrite1hTokens: cacheWrite1hTokens,
            costUSD: costUSD
        )
    }
}
