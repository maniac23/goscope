import Foundation
import Testing
import GoScopeTestSupport
@testable import GoScopeCore

@MainActor
@Suite("Deletion")
struct DeletionTests {
    private static let key = "sk-test-1234"

    private static func transport() -> StubHTTPTransport {
        StubHTTPTransport { request in
            let path = request.url?.path ?? ""
            if path.contains("models") {
                let response = HTTPStub.response(
                    for: request,
                    headers: ["Content-Type": "application/json"]
                )
                return (try Fixtures.models(), response)
            }
            if path.contains("usage/export") {
                let response = HTTPStub.response(
                    for: request,
                    headers: ["Content-Type": "text/csv"]
                )
                return (try Fixtures.usageExport(), response)
            }
            let response = HTTPStub.response(
                for: request,
                headers: ["Content-Type": "application/json"]
            )
            return (try Fixtures.meter(), response)
        }
    }

    private static func preferences(now: Date) -> FakePreferenceStore {
        FakePreferenceStore(
            lastCheckAt: now,
            lastCheckOutcome: .connected,
            lastSuccessAt: now,
            lastExportAt: now,
            exportPausedUntil: now.addingTimeInterval(600),
            forecastPeriodAnchor: ForecastPeriodAnchor(
                start: Builders.utcDay("2026-12-01"),
                resetsAt: Builders.utcDay("2027-01-01")
            ),
            appearance: .dark
        )
    }

    @Test("sign out clears local data and refresh state but keeps retained preferences")
    func signOutClearsLocalDataAndRefreshState() async throws {
        let clock = ManualClock(Builders.historyNow)
        let transport = Self.transport()
        let credentials = FakeCredentialStore(storedKey: Self.key)
        let history = InMemoryMeterReadingStore([
            Builders.reading(observedAt: clock.now().addingTimeInterval(-3_600)),
        ])
        let usageHistory = InMemoryUsageRecordStore([
            Builders.usageRecord(day: "2026-12-03"),
        ])
        let preferences = Self.preferences(now: clock.now())
        let loginItem = FakeLoginItemService(status: .enabled)
        let store = StoreFactory.make(
            transport: transport,
            credentials: credentials,
            preferences: preferences,
            history: history,
            usageHistory: usageHistory,
            clock: clock,
            loginItem: loginItem
        )

        await store.start()
        await store.refreshModelCatalogIfNeeded()

        #expect(store.connection == .connected)
        #expect(store.currentReading != nil)
        #expect(store.usageRecords.isEmpty == false)
        #expect(store.modelCatalog != nil)
        let requestsBefore = await transport.requests.count

        await store.signOutAndDelete()

        #expect(credentials.storedKey == nil)
        #expect(credentials.deleteCount == 1)
        #expect(await history.snapshot().isEmpty)
        #expect(await usageHistory.snapshot().isEmpty)
        #expect(await usageHistory.deleteCount == 1)

        #expect(preferences.lastCheckAt == nil)
        #expect(preferences.lastCheckOutcome == nil)
        #expect(preferences.lastSuccessAt == nil)
        #expect(preferences.lastExportAt == nil)
        #expect(preferences.exportPausedUntil == nil)
        #expect(preferences.forecastPeriodAnchor == nil)
        #expect(preferences.appearance == .dark)

        #expect(store.connection == .notConnected)
        #expect(store.currentReading == nil)
        #expect(store.recentReadings.isEmpty)
        #expect(store.keySuffix == nil)
        #expect(store.lastCheckAt == nil)
        #expect(store.lastSuccessAt == nil)
        #expect(store.lastExportAt == nil)
        #expect(store.exportFailure == nil)
        #expect(store.exportPausedUntil == nil)
        #expect(store.usageRecords.isEmpty)
        #expect(store.modelCatalog == nil)
        #expect(store.appearance == .dark)
        #expect(store.launchAtLogin.isOn)
        #expect(loginItem.unregisterCount == 0)
        #expect(!store.isRefreshing)
        #expect(!store.isRefreshingExport)
        #expect(!store.isRefreshingModelCatalog)
        #expect(!store.isRefreshingAll)
        #expect(store.modelsPresentation(range: .sevenDays).rows.isEmpty)
        #expect(store.historyPresentation(for: .thirtyDays).isEmpty)
        #expect(!store.shouldAutoRefresh)
        #expect(!store.shouldAutoRefreshExport)
        #expect(!store.shouldAutoRefreshModelCatalog)
        #expect(await transport.requests.count == requestsBefore)

        await store.handleTick()
        await store.refresh()
        await store.refreshExport()
        await store.refreshModelCatalogIfNeeded()
        await store.refreshModelCatalog()
        await store.refreshUnlessPaused()
        await store.checkAgain()
        await store.refreshAll()
        await store.systemDidWake()

        #expect(await transport.requests.count == requestsBefore)
        #expect(store.connection == .notConnected)
        #expect(store.currentReading == nil)
        #expect(store.usageRecords.isEmpty)
        #expect(store.modelCatalog == nil)
    }

    @Test("delete all local data clears history without a stored key and makes no request")
    func deleteWithoutAKey() async {
        let clock = ManualClock(Builders.historyNow)
        let transport = Self.transport()
        let credentials = FakeCredentialStore()
        let history = InMemoryMeterReadingStore([Builders.reading()])
        let usageHistory = InMemoryUsageRecordStore([Builders.usageRecord()])
        let preferences = Self.preferences(now: clock.now())
        let loginItem = FakeLoginItemService(status: .enabled)
        let store = StoreFactory.make(
            transport: transport,
            credentials: credentials,
            preferences: preferences,
            history: history,
            usageHistory: usageHistory,
            clock: clock,
            loginItem: loginItem
        )

        await store.deleteAllLocalData()

        #expect(credentials.storedKey == nil)
        #expect(credentials.deleteCount == 1)
        #expect(await history.snapshot().isEmpty)
        #expect(await usageHistory.snapshot().isEmpty)
        #expect(await transport.requests.isEmpty)
        #expect(preferences.lastCheckAt == nil)
        #expect(preferences.lastCheckOutcome == nil)
        #expect(preferences.lastSuccessAt == nil)
        #expect(preferences.lastExportAt == nil)
        #expect(preferences.exportPausedUntil == nil)
        #expect(preferences.forecastPeriodAnchor == nil)
        #expect(preferences.appearance == .dark)
        #expect(store.appearance == .dark)
        #expect(store.launchAtLogin.isOn)
        #expect(loginItem.unregisterCount == 0)
        #expect(store.connection == .notConnected)
        #expect(store.currentReading == nil)
        #expect(store.recentReadings.isEmpty)
        #expect(store.usageRecords.isEmpty)
        #expect(store.modelCatalog == nil)
        #expect(store.modelsPresentation(range: .thirtyDays).rows.isEmpty)
        #expect(store.historyPresentation(for: .thirtyDays).isEmpty)
        #expect(!store.shouldAutoRefreshModelCatalog)
    }

    @Test("relaunching after deletion does not restore local data")
    func relaunchDoesNotRestoreDeletedData() async throws {
        let clock = ManualClock(Builders.historyNow)
        let transport = Self.transport()
        let credentials = FakeCredentialStore(storedKey: Self.key)
        let history = InMemoryMeterReadingStore([
            Builders.reading(observedAt: clock.now().addingTimeInterval(-3_600)),
        ])
        let usageHistory = InMemoryUsageRecordStore([
            Builders.usageRecord(day: "2026-12-03"),
        ])
        let preferences = Self.preferences(now: clock.now())
        let store = StoreFactory.make(
            transport: transport,
            credentials: credentials,
            preferences: preferences,
            history: history,
            usageHistory: usageHistory,
            clock: clock
        )

        await store.start()
        await store.refreshModelCatalogIfNeeded()
        await store.signOutAndDelete()
        let requestsAfterDeletion = await transport.requests.count

        let reopened = StoreFactory.make(
            transport: transport,
            credentials: credentials,
            preferences: preferences,
            history: history,
            usageHistory: usageHistory,
            clock: clock,
            exportDue: true
        )
        await reopened.start()
        await reopened.refreshModelCatalogIfNeeded()

        #expect(reopened.connection == .notConnected)
        #expect(reopened.currentReading == nil)
        #expect(reopened.recentReadings.isEmpty)
        #expect(reopened.usageRecords.isEmpty)
        #expect(reopened.modelCatalog == nil)
        #expect(reopened.keySuffix == nil)
        #expect(reopened.lastCheckAt == nil)
        #expect(reopened.lastSuccessAt == nil)
        #expect(reopened.lastExportAt == nil)
        #expect(preferences.lastExportAt == nil)
        #expect(reopened.historyPresentation(for: .thirtyDays).isEmpty)
        #expect(reopened.modelsPresentation(range: .thirtyDays).rows.isEmpty)
        #expect(await transport.requests.count == requestsAfterDeletion)
    }

    @Test("deletion drops in-flight meter, export, and catalog results")
    func deletionDropsInFlightResults() async throws {
        let clock = ManualClock(Builders.historyNow)
        let transport = Self.transport()
        let store = StoreFactory.make(
            transport: transport,
            credentials: FakeCredentialStore(storedKey: Self.key),
            preferences: FakePreferenceStore(),
            clock: clock,
            exportDue: true
        )

        await store.start()
        #expect(store.currentReading != nil)
        #expect(store.usageRecords.isEmpty == false)
        let requestsBefore = await transport.requests.count

        let latch = RequestLatch(expected: 3)
        let gate = Gate()
        await transport.setHandler { request in
            await latch.arrive()
            await gate.wait()
            let path = request.url?.path ?? ""
            if path.contains("models") {
                let response = HTTPStub.response(
                    for: request,
                    headers: ["Content-Type": "application/json"]
                )
                return (try Fixtures.models(), response)
            }
            if path.contains("usage/export") {
                let response = HTTPStub.response(
                    for: request,
                    headers: ["Content-Type": "text/csv"]
                )
                return (try Fixtures.usageExport(), response)
            }
            let response = HTTPStub.response(
                for: request,
                headers: ["Content-Type": "application/json"]
            )
            return (try Fixtures.meter(), response)
        }

        let meter = Task { await store.refresh() }
        let export = Task { await store.refreshExport() }
        let catalog = Task { await store.refreshModelCatalog() }
        await latch.wait()

        await store.signOutAndDelete()
        await gate.open()
        await meter.value
        await export.value
        await catalog.value

        #expect(await transport.requests.count == requestsBefore + 3)
        #expect(store.connection == .notConnected)
        #expect(store.currentReading == nil)
        #expect(store.recentReadings.isEmpty)
        #expect(store.usageRecords.isEmpty)
        #expect(store.modelCatalog == nil)
        #expect(store.lastExportAt == nil)
        #expect(!store.isRefreshing)
        #expect(!store.isRefreshingExport)
        #expect(!store.isRefreshingModelCatalog)
    }

    @Test("the destructive action copy names what is removed and kept")
    func destructiveActionCopy() {
        #expect(DataDeletionPresentation.actionTitle(hasKey: true) == "Sign Out and Delete…")
        #expect(DataDeletionPresentation.actionTitle(hasKey: false) == "Delete All Local Data…")
        #expect(DataDeletionPresentation.confirmationActionTitle(hasKey: true) == "Sign Out and Delete")
        #expect(
            DataDeletionPresentation.confirmationActionTitle(hasKey: false)
                == "Delete All Local Data"
        )
        #expect(
            DataDeletionPresentation.confirmationTitle(hasKey: true)
                == "Sign out and delete all local data?"
        )
        #expect(
            DataDeletionPresentation.confirmationTitle(hasKey: false)
                == "Delete all local data?"
        )

        let withKey = DataDeletionPresentation.message(hasKey: true)
        #expect(withKey.contains("API key"))
        #expect(withKey.contains("all local history"))
        #expect(withKey.contains("account and preferences are unchanged"))
        #expect(withKey.contains("can’t be undone"))

        let withoutKey = DataDeletionPresentation.message(hasKey: false)
        #expect(withoutKey.contains("No API key is stored"))
        #expect(withoutKey.lowercased().contains("all local history"))
        #expect(withoutKey.contains("account and preferences are unchanged"))
        #expect(withoutKey.contains("can’t be undone"))
        #expect(DataDeletionPresentation.footer(hasKey: true).contains("key and all history"))
        #expect(DataDeletionPresentation.footer(hasKey: false).contains("No key is stored"))
    }
}

private actor RequestLatch {
    private let expected: Int
    private var count = 0
    private var waiters: [CheckedContinuation<Void, Never>] = []

    init(expected: Int) {
        self.expected = expected
    }

    func arrive() {
        count += 1
        guard count >= expected else { return }
        let pending = waiters
        waiters.removeAll()
        for waiter in pending {
            waiter.resume()
        }
    }

    func wait() async {
        guard count < expected else { return }
        await withCheckedContinuation { continuation in
            waiters.append(continuation)
        }
    }
}

private actor Gate {
    private var isOpen = false
    private var waiters: [CheckedContinuation<Void, Never>] = []

    func wait() async {
        guard !isOpen else { return }
        await withCheckedContinuation { continuation in
            waiters.append(continuation)
        }
    }

    func open() {
        isOpen = true
        let pending = waiters
        waiters.removeAll()
        for waiter in pending {
            waiter.resume()
        }
    }
}
