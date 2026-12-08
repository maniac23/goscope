import Foundation
import Testing
import GoScopeTestSupport
@testable import GoScopeCore

@Suite("API client and endpoint boundary")
struct APIClientTests {
    private func client(status: Int, data: Data = Data(), headers: [String: String] = [:]) -> OpenCodeGoClient {
        OpenCodeGoClient(transport: StubHTTPTransport(status: status, data: data, headers: headers))
    }

    private func expectError(
        _ expected: APIError,
        from client: OpenCodeGoClient,
        key: String = "sk-test"
    ) async {
        do {
            _ = try await client.usage(key: key)
            Issue.record("Expected \(expected)")
        } catch let error as APIError {
            #expect(error == expected)
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    @Test("only the three documented HTTPS endpoints are reachable")
    func endpointBoundary() {
        #expect(OpenCodeEndpoint.allCases.count == 3)
        #expect(OpenCodeEndpoint.meter.rawValue == "/inference/go/v1/usage")
        #expect(OpenCodeEndpoint.models.rawValue == "/inference/go/v1/models")
        #expect(OpenCodeEndpoint.usageExport.rawValue == "/console/api/v2/usage/export?range=30d")

        for endpoint in OpenCodeEndpoint.allCases {
            #expect(endpoint.url.scheme == "https")
            #expect(endpoint.url.host == "opencode.ai")
        }
    }

    @Test("maps 401 to unauthorized")
    func mapsUnauthorized() async {
        await expectError(.unauthorized, from: client(status: 401))
    }

    @Test("maps 403 to forbidden")
    func mapsForbidden() async {
        await expectError(.forbidden, from: client(status: 403))
    }

    @Test("maps 429 and carries Retry-After")
    func mapsRateLimited() async {
        await expectError(
            .rateLimited(retryAfter: 30),
            from: client(status: 429, headers: ["Retry-After": "30"])
        )
    }

    @Test("maps a missing path to a service error")
    func mapsNotFoundToServiceUnavailable() async {
        await expectError(.serviceUnavailable, from: client(status: 404))
    }

    @Test("maps 503 to service unavailable")
    func mapsServiceUnavailable() async {
        await expectError(.serviceUnavailable, from: client(status: 503))
    }

    @Test("maps a transport throw to transport")
    func mapsTransportFailure() async {
        let transport = StubHTTPTransport { _ in
            throw URLError(.notConnectedToInternet)
        }
        await expectError(.transport, from: OpenCodeGoClient(transport: transport))
    }

    @Test("maps a malformed success body to decoding")
    func mapsMalformedBodyToDecoding() async {
        await expectError(
            .decoding,
            from: client(status: 200, data: Data("{not json".utf8))
        )
    }

    @Test("returns the parsed payload on 200")
    func parsesSuccess() async throws {
        let payload = try await client(status: 200, data: try Fixtures.meter()).usage(key: "sk-test")
        #expect(payload.monthly.percent == 51)
    }

    @Test("fetches the public catalog without an authorization header")
    func catalogNeedsNoKey() async throws {
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.models())
        let catalog = try await OpenCodeGoClient(transport: transport).modelCatalog()

        #expect(catalog.entries.count == 37)
        #expect(catalog.entry(for: "deepseek-v4.1-flash")?.name == "DeepSeek V4.1 Flash 1017")
        let requests = await transport.requests
        #expect(requests.count == 1)
        #expect(requests.first?.url?.path == "/inference/go/v1/models")
        #expect(requests.first?.value(forHTTPHeaderField: "Authorization") == nil)
    }

    @Test("maps catalog failures to API errors")
    func catalogErrors() async {
        do {
            _ = try await client(status: 500).modelCatalog()
            Issue.record("Expected serviceUnavailable")
        } catch let error as APIError {
            #expect(error == .serviceUnavailable)
        } catch {
            Issue.record("Unexpected error: \(error)")
        }

        do {
            _ = try await client(status: 200, data: Data("nope".utf8)).modelCatalog()
            Issue.record("Expected decoding")
        } catch let error as APIError {
            #expect(error == .decoding)
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }
}
