import Foundation
import Testing
import GoScopeTestSupport
@testable import GoScopeCore

@MainActor
@Suite("Usage export refresh")
struct ExportRefreshTests {
    private static let now = Builders.historyNow

    private static func transport(
        exportStatus: Int = 200,
        exportData: Data? = nil,
        headers: [String: String] = [:]
    ) -> StubHTTPTransport {
        StubHTTPTransport { request in
            let isExport = request.url?.path.contains("usage/export") == true
            if isExport {
                let response = HTTPStub.response(
                    for: request,
                    status: exportStatus,
                    headers: headers
                )
                let body = try exportData ?? Fixtures.usageExport()
                return (body, response)
            }
            let response = HTTPStub.response(
                for: request,
                headers: ["Content-Type": "application/json"]
            )
            return (try Fixtures.meter(), response)
        }
    }

    private static func store(
        transport: StubHTTPTransport,
        usageHistory: InMemoryUsageRecordStore = InMemoryUsageRecordStore(),
        credentials: FakeCredentialStore = FakeCredentialStore(storedKey: "sk-test"),
        preferences: FakePreferenceStore = FakePreferenceStore(),
        clock: ManualClock? = nil,
        exportDue: Bool = true
    ) -> GoScopeStore {
        StoreFactory.make(
            transport: transport,
            credentials: credentials,
            preferences: preferences,
            usageHistory: usageHistory,
            clock: clock ?? ManualClock(Self.now),
            exportDue: exportDue
        )
    }

    @Test("a successful launch export replaces the fetched range")
    func launchExportStoresRecords() async throws {
        let clock = ManualClock(Self.now)
        let usageHistory = InMemoryUsageRecordStore([
            Builders.usageRecord(day: "2026-12-03", model: "removed-model"),
            Builders.usageRecord(day: "2026-10-01", model: "expired-model"),
        ])
        let preferences = FakePreferenceStore()
        let store = Self.store(
            transport: Self.transport(),
            usageHistory: usageHistory,
            preferences: preferences,
            clock: clock
        )

        await store.start()

        let records = await usageHistory.snapshot()
        #expect(records.count == 62)
        #expect(records.contains { $0.model == "deepseek-v4.1-flash" })
        #expect(records.contains { $0.model == "removed-model" } == false)
        #expect(records.contains { $0.model == "expired-model" } == false)
        #expect(store.lastExportAt == clock.now())
        #expect(preferences.lastExportAt == clock.now())
        #expect(await usageHistory.replaceCount == 1)
        #expect(await usageHistory.pruneCount >= 1)
        #expect(store.exportStatus == .fresh(lastSuccess: clock.current))
    }

    @Test("the export request uses the thirty-day CSV endpoint")
    func exportRequestShape() async throws {
        let transport = Self.transport()
        let store = Self.store(transport: transport)

        await store.start()

        let requests = await transport.requests
        let export = try #require(requests.first { $0.url?.path.contains("usage/export") == true })
        #expect(export.url?.absoluteString == "https://opencode.ai/console/api/v2/usage/export?range=30d")
        #expect(export.value(forHTTPHeaderField: "Authorization") == "Bearer sk-test")
        #expect(export.value(forHTTPHeaderField: "Accept") == "text/csv")
    }

    @Test("a failed export never mutates stored history")
    func failedExportDoesNotMutate() async {
        let original = Builders.usageRecord(day: "2026-12-03", model: "kept-model")
        let usageHistory = InMemoryUsageRecordStore([original])
        let store = Self.store(
            transport: Self.transport(exportStatus: 503),
            usageHistory: usageHistory
        )

        await store.start()

        #expect(await usageHistory.snapshot() == [original])
        #expect(store.lastExportAt == nil)
        #expect(await usageHistory.replaceCount == 0)
        #expect(store.exportStatus == .unavailable(lastSuccess: nil))
        #expect(!store.isHistoryPaused)
        #expect(store.isHistoryFailure)
        #expect(store.historyStatusText == "History couldn’t update · export unavailable")
        #expect(store.historyRetryControl?.title == "Refresh history")
    }

    @Test("a 429 pauses export retries while the meter still refreshes")
    func rateLimitPausesOnlyTheExport() async {
        let clock = ManualClock(Self.now)
        let transport = Self.transport(
            exportStatus: 429,
            exportData: Data(),
            headers: ["Retry-After": "600"]
        )
        let store = Self.store(transport: transport, clock: clock)

        await store.start()

        #expect(store.connection == .connected)
        #expect(store.currentReading != nil)
        #expect(store.exportStatus == .rateLimited(
            lastSuccess: nil,
            retryAt: clock.now().addingTimeInterval(600)
        ))
        #expect(store.shouldAutoRefreshExport == false)
        #expect(store.isHistoryPaused)
        #expect(store.isHistoryFailure)
        #expect(store.historyRetryControl == nil)
        #expect(store.historyStatusText == "History paused · retry in 10 minutes")

        clock.advance(by: 301)
        await store.handleTick()

        let requests = await transport.requests
        #expect(requests.last?.url?.path == "/inference/go/v1/usage")
        #expect(store.shouldAutoRefreshExport == false)

        clock.advance(by: 300)
        await store.refreshExport()
        #expect(await transport.requests.count == requests.count + 1)
    }

    @Test("a meter rejection does not pause a working export")
    func meterRejectionDoesNotPauseExport() async throws {
        let csv = try Fixtures.usageExport()
        let transport = StubHTTPTransport { request in
            let url = request.url!
            let status = url.path.contains("usage/export") ? 200 : 401
            let body = status == 200 ? csv : Data()
            let response = HTTPStub.response(
                url: url,
                status: status,
                headers: ["Content-Type": status == 200 ? "text/csv" : "application/json"]
            )
            return (body, response)
        }
        let store = Self.store(transport: transport)

        await store.start()

        #expect(store.connection == .rejected)
        #expect(store.exportStatus == .fresh(lastSuccess: Self.now))
        #expect(store.shouldAutoRefreshExport == false) // not due yet, not paused
    }

    @Test("a paused export keeps the last success visible in the band summary")
    func pausedStatusKeepsFreshness() async {
        let lastSuccess = Self.now.addingTimeInterval(-2 * 3_600)
        let preferences = FakePreferenceStore(lastExportAt: lastSuccess)
        let store = Self.store(
            transport: Self.transport(
                exportStatus: 429,
                exportData: Data(),
                headers: ["Retry-After": "600"]
            ),
            preferences: preferences,
            exportDue: false
        )

        await store.start()

        #expect(store.historyStatusText == "History paused · retry in 10 minutes · 2 hr ago")
    }

    @Test("a rejected key stops automatic export refresh but keeps history")
    func unauthorizedStopsExportRefresh() async {
        let original = Builders.usageRecord(day: "2026-12-03", model: "kept-model")
        let usageHistory = InMemoryUsageRecordStore([original])
        let transport = Self.transport(exportStatus: 401, exportData: Data())
        let store = Self.store(transport: transport, usageHistory: usageHistory)

        await store.start()

        #expect(await usageHistory.snapshot() == [original])
        #expect(store.exportStatus == .unauthorized(lastSuccess: nil))
        #expect(store.shouldAutoRefreshExport == false)
        #expect(store.historyStatusText == "History paused · key rejected")

        let before = await transport.requests.count
        await store.refreshExport()
        #expect(await transport.requests.count == before)

        await store.checkHistoryAgain()
        #expect(await transport.requests.count == before + 2)
        #expect(store.exportStatus == .unauthorized(lastSuccess: nil))
    }

    @Test("stored history stays readable after a forbidden export")
    func forbiddenKeepsStoredHistory() async throws {
        let original = Builders.usageRecord(day: "2026-12-03", model: "kept-model")
        let usageHistory = InMemoryUsageRecordStore([original])
        let store = Self.store(
            transport: Self.transport(exportStatus: 403, exportData: Data()),
            usageHistory: usageHistory
        )

        await store.start()

        let presentation = store.historyPresentation(for: .sevenDays)
        #expect(presentation.days.contains { $0.metrics?.requests == original.requests })
        #expect(store.exportStatus == .forbidden(lastSuccess: nil))
        #expect(store.shouldAutoRefreshExport == false)
        #expect(store.historyStatusText == "History paused · usage access needed")
    }

    @Test("a freshly validated key catches up history when it is due")
    func validatedKeyCatchesUpExport() async throws {
        let credentials = FakeCredentialStore()
        let usageHistory = InMemoryUsageRecordStore()
        let transport = Self.transport()
        let store = Self.store(
            transport: transport,
            usageHistory: usageHistory,
            credentials: credentials
        )

        let stored = await store.addKey("sk-new-key")

        #expect(stored)
        #expect(await usageHistory.snapshot().contains { $0.model == "deepseek-v4.1-flash" })
        #expect(store.lastExportAt != nil)
    }

    @Test("a transient outage is a failure but not a pause")
    func transientOutageIsNotPaused() {
        #expect(!HistoryStatus.unavailable(lastSuccess: nil).isPaused)
        #expect(HistoryStatus.unavailable(lastSuccess: nil).isFailure)
        #expect(HistoryStatus.rateLimited(lastSuccess: nil, retryAt: nil).isPaused)
        #expect(HistoryStatus.unauthorized(lastSuccess: nil).isPaused)
        #expect(HistoryStatus.forbidden(lastSuccess: nil).isPaused)
        #expect(!HistoryStatus.fresh(lastSuccess: Self.now).isPaused)
        #expect(!HistoryStatus.fresh(lastSuccess: Self.now).isFailure)
        #expect(!HistoryStatus.stale(lastSuccess: Self.now).isFailure)
    }

    @Test("signing out deletes usage history")
    func signOutDeletesUsageHistory() async {
        let usageHistory = InMemoryUsageRecordStore()
        let store = Self.store(transport: Self.transport(), usageHistory: usageHistory)
        await store.start()
        #expect(await usageHistory.snapshot().isEmpty == false)

        await store.signOutAndDelete()

        #expect(await usageHistory.snapshot().isEmpty)
        #expect(store.lastExportAt == nil)
        #expect(store.exportStatus == .waitingForFirstExport)
    }
}
