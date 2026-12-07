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
        storedKey = nil
        deleteCount += 1
    }
}

public final class FakePreferenceStore: PreferenceStore {
    public var lastCheckAt: Date?
    public var lastCheckOutcome: ConnectionOutcome?
    public var lastSuccessAt: Date?
    public var appearance: AppearancePreference

    public init(
        lastCheckAt: Date? = nil,
        lastCheckOutcome: ConnectionOutcome? = nil,
        lastSuccessAt: Date? = nil,
        appearance: AppearancePreference = .system
    ) {
        self.lastCheckAt = lastCheckAt
        self.lastCheckOutcome = lastCheckOutcome
        self.lastSuccessAt = lastSuccessAt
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
}

public actor InMemoryMeterReadingStore: MeterReadingStore {
    private var readings: [MeterReading] = []
    private var saveFailure: (any Error)?
    public private(set) var pruneCount = 0

    public init(_ readings: [MeterReading] = []) {
        self.readings = readings
    }

    public func failSaves() {
        saveFailure = HistoryFailure.save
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
        readings.removeAll()
    }

    public func snapshot() -> [MeterReading] {
        readings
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
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: status,
                httpVersion: "HTTP/1.1",
                headerFields: headers
            )!
            return (data, response)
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
        clock: ManualClock = ManualClock(),
        log: any LogSink = NoopLogSink()
    ) -> GoScopeStore {
        GoScopeStore(
            api: OpenCodeGoClient(transport: transport),
            credentials: credentials,
            history: history,
            preferences: preferences,
            clock: clock,
            log: log
        )
    }
}

public enum Builders {
    public static let defaultDate = Date(timeIntervalSince1970: 1_800_000_000)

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
}
