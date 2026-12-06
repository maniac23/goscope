import Foundation
import GoScopeCore
import SwiftData

/// Version 1 of the on-disk schema. Both persisted entities ship in the first release.
public enum GoScopeSchemaV1: VersionedSchema {
    public static var versionIdentifier = Schema.Version(1, 0, 0)

    public static var models: [any PersistentModel.Type] {
        [MeterReadingEntity.self, UsageRecordEntity.self]
    }

    @Model
    public final class MeterReadingEntity {
        #Index<MeterReadingEntity>([\.observedAt])

        @Attribute(.unique) public var observedAt: Date

        public var rollingStatus: String
        public var rollingPercent: Int
        public var rollingResetsAt: Date

        public var weeklyStatus: String
        public var weeklyPercent: Int
        public var weeklyResetsAt: Date

        public var monthlyStatus: String
        public var monthlyPercent: Int
        public var monthlyResetsAt: Date

        public init(reading: MeterReading) {
            self.observedAt = reading.observedAt
            self.rollingStatus = Self.statusString(reading.rolling.status)
            self.rollingPercent = reading.rolling.percent
            self.rollingResetsAt = reading.rolling.resetsAt
            self.weeklyStatus = Self.statusString(reading.weekly.status)
            self.weeklyPercent = reading.weekly.percent
            self.weeklyResetsAt = reading.weekly.resetsAt
            self.monthlyStatus = Self.statusString(reading.monthly.status)
            self.monthlyPercent = reading.monthly.percent
            self.monthlyResetsAt = reading.monthly.resetsAt
        }

        public func apply(_ reading: MeterReading) {
            observedAt = reading.observedAt
            rollingStatus = Self.statusString(reading.rolling.status)
            rollingPercent = reading.rolling.percent
            rollingResetsAt = reading.rolling.resetsAt
            weeklyStatus = Self.statusString(reading.weekly.status)
            weeklyPercent = reading.weekly.percent
            weeklyResetsAt = reading.weekly.resetsAt
            monthlyStatus = Self.statusString(reading.monthly.status)
            monthlyPercent = reading.monthly.percent
            monthlyResetsAt = reading.monthly.resetsAt
        }

        public var reading: MeterReading {
            MeterReading(
                observedAt: observedAt,
                rolling: WindowUsage(
                    status: Self.status(rollingStatus),
                    percent: rollingPercent,
                    resetsAt: rollingResetsAt
                ),
                weekly: WindowUsage(
                    status: Self.status(weeklyStatus),
                    percent: weeklyPercent,
                    resetsAt: weeklyResetsAt
                ),
                monthly: WindowUsage(
                    status: Self.status(monthlyStatus),
                    percent: monthlyPercent,
                    resetsAt: monthlyResetsAt
                )
            )
        }

        private static func statusString(_ status: WindowStatus) -> String {
            status == .rateLimited ? "rate-limited" : "ok"
        }

        private static func status(_ string: String) -> WindowStatus {
            WindowStatus(apiValue: string)
        }
    }

    @Model
    public final class UsageRecordEntity {
        #Unique<UsageRecordEntity>([\.utcDay, \.userID, \.provider, \.model])
        #Index<UsageRecordEntity>([\.utcDay])

        public var utcDay: Date
        public var userID: String
        public var provider: String
        public var model: String
        public var requests: Int
        public var inputTokens: Int
        public var outputTokens: Int
        public var cacheReadTokens: Int
        public var cacheWrite5mTokens: Int
        public var cacheWrite1hTokens: Int
        public var costUSD: Double

        public init(
            utcDay: Date,
            userID: String,
            provider: String,
            model: String,
            requests: Int,
            inputTokens: Int,
            outputTokens: Int,
            cacheReadTokens: Int,
            cacheWrite5mTokens: Int,
            cacheWrite1hTokens: Int,
            costUSD: Double
        ) {
            self.utcDay = utcDay
            self.userID = userID
            self.provider = provider
            self.model = model
            self.requests = requests
            self.inputTokens = inputTokens
            self.outputTokens = outputTokens
            self.cacheReadTokens = cacheReadTokens
            self.cacheWrite5mTokens = cacheWrite5mTokens
            self.cacheWrite1hTokens = cacheWrite1hTokens
            self.costUSD = costUSD
        }
    }
}

public enum GoScopeMigrationPlan: SchemaMigrationPlan {
    public static var schemas: [any VersionedSchema.Type] {
        [GoScopeSchemaV1.self]
    }

    public static var stages: [MigrationStage] {
        []
    }
}

public enum GoScopeModelContainer {
    /// The production container: configuration `GoScope`, store `GoScope.store`.
    public static func make(inMemory: Bool = false) throws -> ModelContainer {
        let configuration = ModelConfiguration("GoScope", isStoredInMemoryOnly: inMemory)
        return try ModelContainer(
            for: GoScopeSchemaV1.MeterReadingEntity.self,
            GoScopeSchemaV1.UsageRecordEntity.self,
            migrationPlan: GoScopeMigrationPlan.self,
            configurations: configuration
        )
    }
}
