import Foundation

/// Supplies the current instant. Tests inject a manual clock.
public protocol Clock {
    func now() -> Date
}

/// The API key is the only secret GoScope stores. Adapters live in the app.
public protocol CredentialStore {
    func readKey() throws -> String?
    func saveKey(_ key: String) throws
    func deleteKey() throws
}

/// Non-sensitive preferences, the forecast anchor, and the last check
/// timestamps. The key never goes here.
public protocol PreferenceStore: AnyObject {
    var lastCheckAt: Date? { get set }
    var lastCheckOutcome: ConnectionOutcome? { get set }
    /// When the meter last produced a reading. Drives launch and wake catch-up.
    var lastSuccessAt: Date? { get set }
    /// When the usage export last succeeded. Drives history freshness and catch-up.
    var lastExportAt: Date? { get set }
    /// Set after a 429 so a relaunch does not retry before the retry time.
    var exportPausedUntil: Date? { get set }
    /// The reset instant that starts the current monthly forecast period. It is
    /// kept outside the 30-day history so pruning cannot change the Average.
    var forecastPeriodAnchor: ForecastPeriodAnchor? { get set }
    var appearance: AppearancePreference { get set }
}

/// Local meter history. Core never imports SwiftData.
public protocol MeterReadingStore: Sendable {
    func save(_ reading: MeterReading) async throws
    func latest() async throws -> MeterReading?
    func readings(since date: Date) async throws -> [MeterReading]
    func prune(before date: Date) async throws
    func deleteAll() async throws
}

/// Local usage history parsed from the OpenCode export. A successful export
/// replaces its fetched UTC-day range; a failed export never mutates records.
public protocol UsageRecordStore: Sendable {
    func records(from start: Date, through end: Date) async throws -> [UsageRecord]
    func replace(
        with records: [UsageRecord],
        from start: Date,
        through end: Date
    ) async throws
    func prune(before date: Date) async throws
    func deleteAll() async throws
}
