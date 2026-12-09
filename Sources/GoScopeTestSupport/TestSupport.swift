import Foundation
import GoScopeCore

public enum Fixtures {
    public static func data(named name: String, extension ext: String) throws -> Data {
        guard let url = Bundle.module.url(forResource: name, withExtension: ext) else {
            throw FixtureError.missing("\(name).\(ext)")
        }
        return try Data(contentsOf: url)
    }

    public static func meter() throws -> Data {
        try data(named: "meter", extension: "json")
    }

    public static func models() throws -> Data {
        try data(named: "models", extension: "json")
    }

    public static func usageExport() throws -> Data {
        try data(named: "usage-export", extension: "csv")
    }
}

public enum FixtureError: Error, Equatable {
    case missing(String)
}

/// Shared presentation formats and dates for the meter and dashboard suites.
public enum PresentationFixtures {
    public static let utc = ResetTimeFormat(
        timeZone: TimeZone(identifier: "UTC")!,
        locale: Locale(identifier: "en_US")
    )
    public static let tokyo = ResetTimeFormat(
        timeZone: TimeZone(identifier: "Asia/Tokyo")!,
        locale: Locale(identifier: "en_US")
    )
    public static let newYork = ResetTimeFormat(
        timeZone: TimeZone(identifier: "America/New_York")!,
        locale: Locale(identifier: "en_US")
    )
    public static let freshnessUTC = FreshnessFormat(
        timeZone: TimeZone(identifier: "UTC")!,
        locale: Locale(identifier: "en_US")
    )

    public static func date(_ value: String) -> Date {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: value)!
    }
}

public final class ManualClock: Clock {
    public var current: Date

    public init(_ current: Date = Date(timeIntervalSince1970: 1_800_000_000)) {
        self.current = current
    }

    public func now() -> Date {
        current
    }

    public func advance(by interval: TimeInterval) {
        current = current.addingTimeInterval(interval)
    }
}

public final class FakeCredentialStore: CredentialStore {
    public var storedKey: String?
    public var saveCount = 0
    public var deleteCount = 0
    public var readError: Error?
    public var deleteError: Error?

    public init(storedKey: String? = nil) {
        self.storedKey = storedKey
    }

    public func readKey() throws -> String? {
        if let readError { throw readError }
        return storedKey
    }

    public func saveKey(_ key: String) throws {
        storedKey = key
        saveCount += 1
    }

    public func deleteKey() throws {
        if let deleteError { throw deleteError }
        storedKey = nil
        deleteCount += 1
    }
}

public enum LoginItemFailure: Error, Equatable {
    case registration
    case removal
}

@MainActor
public final class FakeLoginItemService: LoginItemService {
    public var status: LoginItemStatus
    public var statusAfterRegister: LoginItemStatus
    public var statusAfterUnregister: LoginItemStatus
    public var registerError: (any Error)?
    public var unregisterError: (any Error)?
    public var registerCount = 0
    public var unregisterCount = 0
    public var openSystemSettingsCount = 0

    public init(
        status: LoginItemStatus = .notRegistered,
        statusAfterRegister: LoginItemStatus = .enabled,
        statusAfterUnregister: LoginItemStatus = .notRegistered
    ) {
        self.status = status
        self.statusAfterRegister = statusAfterRegister
        self.statusAfterUnregister = statusAfterUnregister
    }

    public func register() throws {
        registerCount += 1
        if let registerError { throw registerError }
        status = statusAfterRegister
    }

    public func unregister() throws {
        unregisterCount += 1
        if let unregisterError { throw unregisterError }
        status = statusAfterUnregister
    }

    public func openSystemSettings() {
        openSystemSettingsCount += 1
    }
}

public final class FakePreferenceStore: PreferenceStore {
    public var lastCheckAt: Date?
    public var lastCheckOutcome: ConnectionOutcome?
    public var lastSuccessAt: Date?
    public var lastExportAt: Date?
    public var exportPausedUntil: Date?
    public var forecastPeriodAnchor: ForecastPeriodAnchor?
    public var appearance: AppearancePreference

    public init(
        lastCheckAt: Date? = nil,
        lastCheckOutcome: ConnectionOutcome? = nil,
        lastSuccessAt: Date? = nil,
        lastExportAt: Date? = nil,
        exportPausedUntil: Date? = nil,
        forecastPeriodAnchor: ForecastPeriodAnchor? = nil,
        appearance: AppearancePreference = .system
    ) {
        self.lastCheckAt = lastCheckAt
        self.lastCheckOutcome = lastCheckOutcome
        self.lastSuccessAt = lastSuccessAt
        self.lastExportAt = lastExportAt
        self.exportPausedUntil = exportPausedUntil
        self.forecastPeriodAnchor = forecastPeriodAnchor
        self.appearance = appearance
    }
}

public final class RecordingLogSink: LogSink, @unchecked Sendable {
    public struct Event: Equatable, Sendable {
        public let level: LogLevel
        public let source: String
        public let message: String
    }

    private let lock = NSLock()
    private var stored: [Event] = []

    public init() {}

    public var events: [Event] {
        lock.lock()
        defer { lock.unlock() }
        return stored
    }

    public func log(_ level: LogLevel, source: String, message: String) {
        lock.lock()
        stored.append(Event(level: level, source: source, message: message))
        lock.unlock()
    }
}

public enum HistoryFailure: Error {
    case save
    case delete
}

public actor InMemoryMeterReadingStore: MeterReadingStore {
    private var readings: [MeterReading] = []
    private var saveFailure: (any Error)?
    private var deleteFailure: (any Error)?
    public private(set) var pruneCount = 0

    public init(_ readings: [MeterReading] = []) {
        self.readings = readings
    }

    public func failSaves() {
        saveFailure = HistoryFailure.save
    }

    public func failDeletes() {
        deleteFailure = HistoryFailure.delete
    }

    public func clearDeleteFailure() {
        deleteFailure = nil
    }

    public func save(_ reading: MeterReading) async throws {
        if let saveFailure { throw saveFailure }
        if let index = readings.firstIndex(where: { $0.observedAt == reading.observedAt }) {
            readings[index] = reading
        } else {
            readings.append(reading)
        }
        readings.sort { $0.observedAt < $1.observedAt }
    }

    public func latest() async throws -> MeterReading? {
        readings.last
    }

    public func readings(since date: Date) async throws -> [MeterReading] {
        readings.filter { $0.observedAt >= date }
    }

    public func prune(before date: Date) async throws {
        pruneCount += 1
        readings.removeAll { $0.observedAt < date }
    }

    public func deleteAll() async throws {
        if let deleteFailure { throw deleteFailure }
        readings.removeAll()
    }

    public func snapshot() -> [MeterReading] {
        readings
    }
}

public actor InMemoryUsageRecordStore: UsageRecordStore {
    private var stored: [UsageRecord] = []
    public private(set) var replaceCount = 0
    public private(set) var pruneCount = 0
    public private(set) var deleteCount = 0
    private var writeFailure: (any Error)?
    private var deleteFailure: (any Error)?

    public init(_ records: [UsageRecord] = []) {
        stored = records
    }

    public func failWrites() {
        writeFailure = HistoryFailure.save
    }

    public func failDeletes() {
        deleteFailure = HistoryFailure.delete
    }

    public func clearDeleteFailure() {
        deleteFailure = nil
    }

    public func records(from start: Date, through end: Date) async throws -> [UsageRecord] {
        stored
            .filter { $0.utcDay >= start && $0.utcDay <= end }
            .sorted()
    }

    public func replace(
        with records: [UsageRecord],
        from start: Date,
        through end: Date
    ) async throws {
        if let writeFailure { throw writeFailure }
        replaceCount += 1
        stored.removeAll { $0.utcDay >= start && $0.utcDay <= end }
        stored.append(contentsOf: records.filter { $0.utcDay >= start && $0.utcDay <= end })
    }

    public func prune(before date: Date) async throws {
        pruneCount += 1
        stored.removeAll { $0.utcDay < date }
    }

    public func deleteAll() async throws {
        if let deleteFailure { throw deleteFailure }
        deleteCount += 1
        stored.removeAll()
    }

    public func snapshot() -> [UsageRecord] {
        stored
    }
}

public enum HTTPStub {
    public static func response(
        for request: URLRequest,
        status: Int = 200,
        headers: [String: String] = [:]
    ) -> HTTPURLResponse {
        response(url: request.url!, status: status, headers: headers)
    }

    public static func response(
        url: URL,
        status: Int = 200,
        headers: [String: String] = [:]
    ) -> HTTPURLResponse {
        HTTPURLResponse(
            url: url,
            statusCode: status,
            httpVersion: "HTTP/1.1",
            headerFields: headers
        )!
    }

    /// The response every store suite expects from the three fake endpoints.
    /// Pass `exportHeaders: [:]` when a test needs an export with no headers.
    public static func fixtureResponse(
        for request: URLRequest,
        modelsStatus: Int = 200,
        exportStatus: Int = 200,
        exportData: Data? = nil,
        exportHeaders: [String: String]? = nil
    ) throws -> (Data, HTTPURLResponse) {
        let path = request.url?.path ?? ""
        if path.contains("models") {
            let data = modelsStatus == 200 ? try Fixtures.models() : Data()
            return (
                data,
                response(
                    for: request,
                    status: modelsStatus,
                    headers: ["Content-Type": "application/json"]
                )
            )
        }
        if path.contains("usage/export") {
            let data = try exportData ?? Fixtures.usageExport()
            return (
                data,
                response(
                    for: request,
                    status: exportStatus,
                    headers: exportHeaders ?? ["Content-Type": "text/csv"]
                )
            )
        }
        return (
            try Fixtures.meter(),
            response(for: request, headers: ["Content-Type": "application/json"])
        )
    }
}

public actor StubHTTPTransport: HTTPTransport {
    public typealias Handler = @Sendable (URLRequest) async throws -> (Data, HTTPURLResponse)

    public private(set) var requests: [URLRequest] = []
    private var handler: Handler

    public init(handler: @escaping Handler) {
        self.handler = handler
    }

    public init(status: Int, data: Data, headers: [String: String] = [:]) {
        self.handler = { request in
            (data, HTTPStub.response(for: request, status: status, headers: headers))
        }
    }

    /// A transport that answers the meter, model catalog, and usage export with
    /// the shared fixtures. Suites override the status or body only when the
    /// test is about a failure.
    public static func fixtureService(
        modelsStatus: Int = 200,
        exportStatus: Int = 200,
        exportData: Data? = nil,
        exportHeaders: [String: String]? = nil
    ) -> StubHTTPTransport {
        StubHTTPTransport { request in
            try HTTPStub.fixtureResponse(
                for: request,
                modelsStatus: modelsStatus,
                exportStatus: exportStatus,
                exportData: exportData,
                exportHeaders: exportHeaders
            )
        }
    }

    public func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        requests.append(request)
        return try await handler(request)
    }

    public func setHandler(_ handler: @escaping Handler) {
        self.handler = handler
    }
}

@MainActor
public enum StoreFactory {
    public static func make(
        transport: StubHTTPTransport,
        credentials: FakeCredentialStore = FakeCredentialStore(),
        preferences: FakePreferenceStore = FakePreferenceStore(),
        history: InMemoryMeterReadingStore = InMemoryMeterReadingStore(),
        usageHistory: InMemoryUsageRecordStore = InMemoryUsageRecordStore(),
        clock: ManualClock = ManualClock(),
        loginItem: FakeLoginItemService? = nil,
        bundlePath: String = "/Applications/GoScope.app",
        homeDirectory: String = "/Users/example",
        lastExportAt: Date? = nil,
        exportDue: Bool = false,
        log: any LogSink = NoopLogSink()
    ) -> GoScopeStore {
        if exportDue {
            preferences.lastExportAt = nil
        } else if let lastExportAt {
            preferences.lastExportAt = lastExportAt
        } else if preferences.lastExportAt == nil {
            // Meter-focused tests should not pick up an export request by accident.
            preferences.lastExportAt = clock.now()
        }
        return GoScopeStore(
            api: OpenCodeGoClient(transport: transport),
            credentials: credentials,
            history: history,
            usageHistory: usageHistory,
            preferences: preferences,
            clock: clock,
            loginItem: loginItem ?? FakeLoginItemService(),
            bundlePath: bundlePath,
            homeDirectory: homeDirectory,
            log: log
        )
    }
}

public enum Builders {
    public static let defaultDate = Date(timeIntervalSince1970: 1_800_000_000)

    /// The shared "now" for usage-export tests: 18:00 UTC on the fixture's last day.
    public static let historyNow = utcDay("2026-12-04").addingTimeInterval(18 * 3_600)

    public static func window(
        percent: Int = 0,
        status: WindowStatus = .ok,
        resetsAt: Date = defaultDate.addingTimeInterval(86_400)
    ) -> WindowUsage {
        WindowUsage(status: status, percent: percent, resetsAt: resetsAt)
    }

    public static func payload(
        rolling: WindowUsage = window(percent: 5),
        weekly: WindowUsage = window(percent: 13),
        monthly: WindowUsage = window(percent: 51)
    ) -> MeterPayload {
        MeterPayload(rolling: rolling, weekly: weekly, monthly: monthly)
    }

    public static func reading(
        observedAt: Date = defaultDate,
        rolling: WindowUsage = window(percent: 5),
        weekly: WindowUsage = window(percent: 13),
        monthly: WindowUsage = window(percent: 51)
    ) -> MeterReading {
        MeterReading(observedAt: observedAt, rolling: rolling, weekly: weekly, monthly: monthly)
    }

    public static func utcDay(_ value: String) -> Date {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: value)!
    }

    /// A UTC monthly series for forecast tests. Each percentage is the closing
    /// reading for one local day at 00:00. The first day opens 30 minutes
    /// earlier one point lower, so three observed days contain three increases
    /// and clear warm-up without inventing a multi-day sample.
    public static func monthlySeries(
        _ percents: [Int],
        from day: String,
        resetsAt: Date
    ) -> [MeterReading] {
        guard let first = percents.first else { return [] }

        let start = utcDay(day)
        var readings = [
            reading(
                observedAt: start,
                monthly: window(percent: max(0, first - 1), resetsAt: resetsAt)
            ),
            reading(
                observedAt: start.addingTimeInterval(30 * 60),
                monthly: window(percent: first, resetsAt: resetsAt)
            )
        ]

        for (offset, percent) in percents.enumerated().dropFirst() {
            readings.append(
                reading(
                    observedAt: start.addingTimeInterval(Double(offset) * 86_400),
                    monthly: window(percent: percent, resetsAt: resetsAt)
                )
            )
        }
        return readings
    }

    /// The local day that contains 12:00 UTC on the supplied UTC date.
    public static func localDay(_ value: String, in timeZone: TimeZone) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.startOfDay(for: utcDay(value).addingTimeInterval(12 * 3_600))
    }

    public static func usageRecord(
        day: String = "2026-12-01",
        userID: String = "user-1",
        provider: String = "opencode-go",
        model: String = "deepseek-v4",
        requests: Int = 1,
        inputTokens: Int = 10,
        outputTokens: Int = 20,
        cacheReadTokens: Int = 0,
        cacheWrite5mTokens: Int = 0,
        cacheWrite1hTokens: Int = 0,
        costUSD: Double = 0.01
    ) -> UsageRecord {
        UsageRecord(
            utcDay: utcDay(day),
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
