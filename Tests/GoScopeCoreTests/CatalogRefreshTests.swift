import Foundation
import Testing
import GoScopeTestSupport
@testable import GoScopeCore

@MainActor
@Suite("Catalog refresh")
struct CatalogRefreshTests {
    private static let key = "sk-test"

    private static func transport(modelsStatus: Int = 200) -> StubHTTPTransport {
        StubHTTPTransport { request in
            let path = request.url?.path ?? ""
            if path.contains("models") {
                let response = HTTPStub.response(
                    for: request,
                    status: modelsStatus,
                    headers: ["Content-Type": "application/json"]
                )
                let data = modelsStatus == 200 ? try Fixtures.models() : Data()
                return (data, response)
            }

            let response = HTTPStub.response(
                for: request,
                headers: ["Content-Type": "application/json"]
            )
            return (try Fixtures.meter(), response)
        }
    }

    private static func makeStore(transport: StubHTTPTransport, clock: ManualClock) -> GoScopeStore {
        StoreFactory.make(
            transport: transport,
            credentials: FakeCredentialStore(storedKey: key),
            clock: clock
        )
    }

    @Test("start does not fetch the catalog; the launch hook does with a stored key")
    func launchFetchesCatalog() async throws {
        let transport = Self.transport()
        let store = Self.makeStore(transport: transport, clock: ManualClock())

        await store.start()
        #expect(store.modelCatalog == nil)
        let initialRequests = await modelsRequests(transport)
        #expect(initialRequests.isEmpty)

        await store.refreshModelCatalogIfNeeded()

        #expect(store.modelCatalog?.entries.count == 37)
        let requests = await modelsRequests(transport)
        #expect(requests.count == 1)
        #expect(requests.first?.value(forHTTPHeaderField: "Authorization") == nil)
    }

    @Test("a launch without a stored key makes no catalog request")
    func launchWithoutKeyFetchesNothing() async {
        let transport = Self.transport()
        let store = StoreFactory.make(
            transport: transport,
            credentials: FakeCredentialStore(),
            clock: ManualClock()
        )

        await store.start()
        await store.refreshModelCatalogIfNeeded()
        await store.refreshModelCatalog()

        #expect(store.modelCatalog == nil)
        #expect(await modelsRequests(transport).isEmpty)
    }

    @Test("the catalog refreshes about once a day, not on every check")
    func refreshCadence() async throws {
        let transport = Self.transport()
        let clock = ManualClock()
        let store = Self.makeStore(transport: transport, clock: clock)

        await store.start()
        await store.refreshModelCatalogIfNeeded()
        #expect(store.modelCatalog != nil)

        await store.refreshModelCatalogIfNeeded()
        #expect(await modelsRequests(transport).count == 1)

        clock.advance(by: ModelCatalogCadence.interval - ModelCatalogCadence.tolerance - 1)
        await store.refreshModelCatalogIfNeeded()
        #expect(await modelsRequests(transport).count == 1)

        clock.advance(by: 2)
        await store.refreshModelCatalogIfNeeded()
        #expect(await modelsRequests(transport).count == 2)
    }

    @Test("a failed refresh keeps the previous catalog")
    func failureKeepsPreviousCatalog() async throws {
        let transport = Self.transport()
        let clock = ManualClock()
        let store = Self.makeStore(transport: transport, clock: clock)

        await store.start()
        await store.refreshModelCatalogIfNeeded()
        let first = try #require(store.modelCatalog)

        await transport.setHandler { request in
            let response = HTTPStub.response(url: request.url!, status: 500, headers: [:])
            return (Data(), response)
        }
        clock.advance(by: ModelCatalogCadence.interval)
        await store.refreshModelCatalogIfNeeded()

        #expect(store.modelCatalog == first)
        #expect(await modelsRequests(transport).count == 2)
    }

    @Test("a failed first refresh leaves the catalog absent and waits before trying again")
    func failureWithoutPreviousCatalog() async throws {
        let transport = Self.transport(modelsStatus: 500)
        let clock = ManualClock()
        let store = Self.makeStore(transport: transport, clock: clock)

        await store.start()
        await store.refreshModelCatalogIfNeeded()
        #expect(store.modelCatalog == nil)

        await store.refreshModelCatalogIfNeeded()
        #expect(await modelsRequests(transport).count == 1)

        clock.advance(by: ModelCatalogCadence.interval)
        await store.refreshModelCatalogIfNeeded()
        #expect(await modelsRequests(transport).count == 2)
    }

    @Test("the Models presentation reads the cached catalog")
    func presentationUsesCatalog() async throws {
        let transport = Self.transport()
        let usageHistory = InMemoryUsageRecordStore()
        try await usageHistory.replace(
            with: [
                Builders.usageRecord(
                    day: "2026-12-04",
                    model: "deepseek-v4.1-flash",
                    inputTokens: 100,
                    outputTokens: 0
                ),
            ],
            from: Builders.utcDay("2026-12-04"),
            through: Builders.utcDay("2026-12-04")
        )
        let store = StoreFactory.make(
            transport: transport,
            credentials: FakeCredentialStore(storedKey: Self.key),
            usageHistory: usageHistory,
            clock: ManualClock(Builders.historyNow)
        )

        await store.start()
        await store.refreshModelCatalogIfNeeded()

        let presentation = store.modelsPresentation(range: .sevenDays)
        #expect(presentation.rows.first?.name == "DeepSeek V4.1 Flash 1017")
        #expect(presentation.rows.first?.family == "deepseek-flash")
    }

    private func modelsRequests(_ transport: StubHTTPTransport) async -> [URLRequest] {
        await transport.requests.filter { $0.url?.path.contains("models") == true }
    }
}
