import Foundation

/// The injected HTTP boundary. Tests provide canned bytes and status codes.
public protocol HTTPTransport: Sendable {
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse)
}

public enum APIError: Error, Equatable, Sendable {
    case unauthorized
    case forbidden
    case rateLimited(retryAfter: TimeInterval?)
    case badRequest
    case serviceUnavailable
    case transport
    case decoding
}

/// The three and only three OpenCode Go endpoints GoScope may contact.
public enum OpenCodeEndpoint: String, CaseIterable, Sendable {
    case meter = "/inference/go/v1/usage"
    case models = "/inference/go/v1/models"
    case usageExport = "/console/api/v2/usage/export?range=30d"

    public static let baseURL = URL(string: "https://opencode.ai")!

    public var url: URL {
        URL(string: rawValue, relativeTo: Self.baseURL)!.absoluteURL
    }

}

public protocol GoAPIClient: Sendable {
    func usage(key: String) async throws -> MeterPayload
    func usageExport(key: String) async throws -> UsageExport
    /// The public model catalog needs no authentication.
    func modelCatalog() async throws -> ModelCatalog
}

/// The real OpenCode Go client. It sends only GET requests, over HTTPS, to
/// `OpenCodeEndpoint`, and never accepts a caller-supplied base URL.
public struct OpenCodeGoClient: GoAPIClient {
    public static let userAgent = "GoScope/1.0.0"

    private let transport: any HTTPTransport
    private let parser: MeterParser
    private let exportParser: UsageExportParser.Type

    public init(
        transport: any HTTPTransport,
        parser: MeterParser = MeterParser(),
        exportParser: UsageExportParser.Type = UsageExportParser.self
    ) {
        self.transport = transport
        self.parser = parser
        self.exportParser = exportParser
    }

    public func usage(key: String) async throws -> MeterPayload {
        let data = try await get(OpenCodeEndpoint.meter.url, key: key, accept: "application/json")

        do {
            return try parser.parse(data)
        } catch {
            throw APIError.decoding
        }
    }

    /// Fetches the thirty-day CSV export. The response is parsed by header and
    /// never paginated; a header-only file is a valid empty range.
    public func usageExport(key: String) async throws -> UsageExport {
        let data = try await get(
            OpenCodeEndpoint.usageExport.url,
            key: key,
            accept: "text/csv"
        )

        do {
            return try exportParser.parse(data)
        } catch {
            throw APIError.decoding
        }
    }

    /// Fetches the public catalog without an Authorization header.
    public func modelCatalog() async throws -> ModelCatalog {
        let data = try await get(OpenCodeEndpoint.models.url, accept: "application/json")

        do {
            return try ModelCatalog.parse(data)
        } catch {
            throw APIError.decoding
        }
    }

    private func get(_ url: URL, key: String, accept: String) async throws -> Data {
        guard !key.isEmpty else { throw APIError.unauthorized }
        return try await get(url, accept: accept, authorization: "Bearer \(key)")
    }

    private func get(
        _ url: URL,
        accept: String,
        authorization: String? = nil
    ) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        if let authorization {
            request.setValue(authorization, forHTTPHeaderField: "Authorization")
        }
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue(accept, forHTTPHeaderField: "Accept")

        let data: Data
        let response: HTTPURLResponse
        do {
            (data, response) = try await transport.send(request)
        } catch {
            throw APIError.transport
        }

        switch response.statusCode {
        case 200:
            return data
        case 401:
            throw APIError.unauthorized
        case 403:
            throw APIError.forbidden
        case 429:
            throw APIError.rateLimited(retryAfter: Self.retryAfter(from: response))
        case 400:
            throw APIError.badRequest
        case 404:
            throw APIError.serviceUnavailable
        case 500...599:
            throw APIError.serviceUnavailable
        default:
            throw APIError.badRequest
        }
    }

    static func retryAfter(from response: HTTPURLResponse) -> TimeInterval? {
        guard let value = response.value(forHTTPHeaderField: "Retry-After") else {
            return nil
        }
        if let seconds = TimeInterval(value.trimmingCharacters(in: .whitespaces)) {
            return seconds
        }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss zzz"
        guard let date = formatter.date(from: value) else { return nil }
        return max(0, date.timeIntervalSinceNow)
    }
}
