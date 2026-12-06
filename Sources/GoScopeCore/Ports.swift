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

/// Non-sensitive preferences and the last check timestamps. The key never goes here.
public protocol PreferenceStore: AnyObject {
    var lastCheckAt: Date? { get set }
    var lastCheckOutcome: ConnectionOutcome? { get set }
    /// When the meter last produced a reading. Drives launch and wake catch-up.
    var lastSuccessAt: Date? { get set }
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
