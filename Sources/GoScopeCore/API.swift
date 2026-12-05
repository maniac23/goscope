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

    public var requiresAuthorization: Bool {
        self != .models
    }
}

public protocol GoAPIClient: Sendable {
    func fetchMeter(key: String) async throws -> MeterPayload
}

/// The real OpenCode Go client. It sends only GET requests, over HTTPS, to
/// `OpenCodeEndpoint`, and never accepts a caller-supplied base URL.
public struct OpenCodeGoClient: GoAPIClient {
    public static let userAgent = "GoScope/0.1.0"

    private let transport: any HTTPTransport
    private let parser: MeterParser

    public init(transport: any HTTPTransport, parser: MeterParser = MeterParser()) {
        self.transport = transport
        self.parser = parser
    }

    public func fetchMeter(key: String) async throws -> MeterPayload {
        guard !key.isEmpty else { throw APIError.unauthorized }

        var request = URLRequest(url: OpenCodeEndpoint.meter.url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")

        let data: Data
        let response: HTTPURLResponse
        do {
            (data, response) = try await transport.send(request)
        } catch {
            throw APIError.transport
        }

        switch response.statusCode {
        case 200:
            do {
                return try parser.parse(data)
            } catch {
                throw APIError.decoding
            }
        case 401:
            throw APIError.unauthorized
        case 403:
            throw APIError.forbidden
        case 429:
            throw APIError.rateLimited(retryAfter: Self.retryAfter(from: response))
        case 400, 404:
            throw APIError.badRequest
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
