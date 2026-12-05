import Foundation
import GoScopeCore
import GoScopeData
import OSLog
import SwiftData

@MainActor
enum AppEnvironment {
    private static let logger = Logger(subsystem: AppIdentity.bundleID, category: "launch")

    static func makeStore() -> GoScopeStore {
        let history: any MeterReadingStore
        do {
            let container = try GoScopeModelContainer.make()
            history = SwiftDataMeterReadingStore(container: container)
        } catch {
            logger.error("SwiftData container unavailable; meter history will not persist this session")
            history = FallbackMeterReadingStore()
        }

        return GoScopeStore(
            api: OpenCodeGoClient(transport: URLSessionHTTPTransport()),
            credentials: KeychainCredentialStore(),
            history: history,
            preferences: UserDefaultsPreferenceStore(),
            clock: SystemClock()
        )
    }
}

private actor FallbackMeterReadingStore: MeterReadingStore {
    private var readings: [MeterReading] = []

    func save(_ reading: MeterReading) async throws {
        if let index = readings.firstIndex(where: { $0.observedAt == reading.observedAt }) {
            readings[index] = reading
        } else {
            readings.append(reading)
        }
    }

    func latest() async throws -> MeterReading? {
        readings.max { $0.observedAt < $1.observedAt }
    }

    func readings(since date: Date) async throws -> [MeterReading] {
        readings.filter { $0.observedAt >= date }
    }

    func prune(before date: Date) async throws {
        readings.removeAll { $0.observedAt < date }
    }

    func deleteAll() async throws {
        readings.removeAll()
    }
}

enum SelfTest {
    static func run() -> Int32 {
        var failures = 0

        func pass(_ label: String) {
            print("PASS \(label)")
        }

        func fail(_ label: String) {
            print("FAIL \(label)")
            failures += 1
        }

        print("GoScope self-test")
        print("bundle id: \(Bundle.main.bundleIdentifier ?? "nil")")
        print("bundle path: \(Bundle.main.bundlePath)")
        print("home: \(NSHomeDirectory())")
        print("sandbox container: \(ProcessInfo.processInfo.environment["APP_SANDBOX_CONTAINER_ID"] ?? "nil")")
        if let support = try? FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: false
        ) {
            print("application support: \(support.path)")
        }

        if Bundle.main.object(forInfoDictionaryKey: "LSUIElement") as? Bool == true {
            pass("LSUIElement is true (no Dock icon)")
        } else {
            fail("LSUIElement is not true")
        }

        let credentials = KeychainCredentialStore(
            service: AppIdentity.keychainService,
            account: AppIdentity.keychainAccount + "-selftest"
        )
        let fakeKey = "goscope-selftest-\(UUID().uuidString)"
        do {
            try credentials.saveKey(fakeKey)
            if try credentials.readKey() == fakeKey {
                pass("file-based Keychain write and read")
            } else {
                fail("file-based Keychain read did not match")
            }
            try credentials.deleteKey()
            if try credentials.readKey() == nil {
                pass("file-based Keychain delete")
            } else {
                fail("file-based Keychain delete left the item")
            }
        } catch {
            fail("file-based Keychain: \(error)")
            try? credentials.deleteKey()
        }

        do {
            let container = try GoScopeModelContainer.make(inMemory: true)
            let context = ModelContext(container)
            let count = try context.fetchCount(
                FetchDescriptor<GoScopeSchemaV1.MeterReadingEntity>()
            )
            if count == 0 {
                pass("SwiftData schema v1 loads")
            } else {
                fail("SwiftData schema v1 opened with unexpected rows")
            }
        } catch {
            fail("SwiftData schema v1: \(error)")
        }

        print(failures == 0 ? "self-test passed" : "self-test failed (\(failures))")
        return failures == 0 ? 0 : 1
    }
}
