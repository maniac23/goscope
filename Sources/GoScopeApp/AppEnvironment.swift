import Darwin
import Foundation
import GoScopeCore
import GoScopeData
import OSLog

@MainActor
enum AppEnvironment {
    private static let logger = Logger(subsystem: AppIdentity.bundleID, category: "launch")

    static func makeStore() -> GoScopeStore {
        let history: any MeterReadingStore
        let usageHistory: any UsageRecordStore
        do {
            let container = try GoScopeModelContainer.make()
            history = SwiftDataMeterReadingStore(container: container)
            usageHistory = SwiftDataUsageRecordStore(container: container)
        } catch {
            logger.error("SwiftData container unavailable; history will not persist this session")
            history = TransientMeterReadingStore()
            usageHistory = TransientUsageRecordStore()
        }

        let log = OSLogSink()
        let parser = MeterParser(log: log)

        return GoScopeStore(
            api: OpenCodeGoClient(transport: URLSessionHTTPTransport(), parser: parser),
            credentials: KeychainCredentialStore(),
            history: history,
            usageHistory: usageHistory,
            preferences: UserDefaultsPreferenceStore(),
            clock: SystemClock(),
            log: log
        )
    }

    static func makeLoginItemController() -> LoginItemController {
        LoginItemController(
            service: SMAppServiceLoginItem(),
            bundlePath: Bundle.main.bundleURL.path,
            homeDirectory: homeDirectory,
            log: OSLogSink()
        )
    }

    /// The sandbox rewrites `NSHomeDirectory()` to the container, so the
    /// per-user Applications check needs the account's real home.
    private static var homeDirectory: String {
        if let entry = getpwuid(getuid()), let directory = entry.pointee.pw_dir {
            return String(cString: directory)
        }
        return FileManager.default.homeDirectoryForCurrentUser.path
    }
}

