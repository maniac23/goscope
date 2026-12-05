import Foundation
import OSLog
import GoScopeCore

struct OSLogSink: LogSink {
    private let logger = Logger(subsystem: AppIdentity.bundleID, category: "meter")

    func log(_ level: LogLevel, source: String, message: String) {
        switch level {
        case .info:
            logger.info("\(source, privacy: .public): \(message, privacy: .public)")
        case .error:
            logger.error("\(source, privacy: .public): \(message, privacy: .public)")
        }
    }
}
