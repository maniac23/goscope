import Foundation

public enum LogLevel: String, Sendable {
    case info
    case error
}

/// The core records categories, source names, and status codes only.
/// Keys, bodies, user identifiers, and usage values never reach a sink.
public protocol LogSink: Sendable {
    func log(_ level: LogLevel, source: String, message: String)
}

public struct NoopLogSink: LogSink {
    public init() {}
    public func log(_ level: LogLevel, source: String, message: String) {}
}
