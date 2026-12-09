import Foundation
import Testing
import GoScopeTestSupport
@testable import GoScopeCore

@MainActor
@Suite("Deletion")
struct DeletionTests {
    private static let key = "sk-test-1234"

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
        let transport = StubHTTPTransport.fixtureService()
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
        #expect(store.hasStoredKey)
        #expect(store.shouldRunMeterTimer)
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
        #expect(!store.hasStoredKey)
        #expect(!store.shouldRunMeterTimer)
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
        let transport = StubHTTPTransport.fixtureService()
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

        await store.signOutAndDelete()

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
        #expect(!store.hasStoredKey)
        #expect(!store.shouldRunMeterTimer)
        #expect(store.currentReading == nil)
        #expect(store.recentReadings.isEmpty)
        #expect(store.usageRecords.isEmpty)
        #expect(store.modelCatalog == nil)
        #expect(store.modelsPresentation(range: .thirtyDays).rows.isEmpty)
        #expect(store.historyPresentation(for: .thirtyDays).isEmpty)
        #expect(!store.shouldAutoRefreshModelCatalog)
    }

    @Test("a failed history delete surfaces a retry and keeps the key")
    func failedHistoryDeleteKeepsKey() async {
        let clock = ManualClock(Builders.historyNow)
        let credentials = FakeCredentialStore(storedKey: Self.key)
        let history = InMemoryMeterReadingStore([
            Builders.reading(observedAt: clock.now().addingTimeInterval(-3_600)),
        ])
        let usageHistory = InMemoryUsageRecordStore([
            Builders.usageRecord(day: "2026-12-03"),
        ])
        let preferences = Self.preferences(now: clock.now())
        let store = StoreFactory.make(
            transport: .fixtureService(),
            credentials: credentials,
            preferences: preferences,
            history: history,
            usageHistory: usageHistory,
            clock: clock
        )

        await store.start()
        await history.failDeletes()
        await store.signOutAndDelete()

        #expect(store.deletionFailure == .meterHistory)
        #expect(store.deletionFailure?.message == "GoScope couldn’t remove your meter readings. Try again.")
        #expect(credentials.storedKey == Self.key)
        #expect(credentials.deleteCount == 0)
        #expect(await history.snapshot().isEmpty == false)
        #expect(await usageHistory.snapshot().isEmpty == false)
        #expect(store.connection == .connected)
        #expect(store.hasStoredKey)
        #expect(store.currentReading != nil)
        #expect(preferences.lastCheckAt != nil)
        #expect(store.lastCheckAt != nil)

        await history.clearDeleteFailure()
        await store.signOutAndDelete()

        #expect(store.deletionFailure == nil)
        #expect(credentials.storedKey == nil)
        #expect(credentials.deleteCount == 1)
        #expect(await history.snapshot().isEmpty)
        #expect(await usageHistory.snapshot().isEmpty)
        #expect(store.connection == .notConnected)
        #expect(preferences.lastCheckAt == nil)
    }

    @Test("a failed usage delete surfaces a retry after meter history is cleared")
    func failedUsageDeleteKeepsKey() async {
        let clock = ManualClock(Builders.historyNow)
        let credentials = FakeCredentialStore(storedKey: Self.key)
        let history = InMemoryMeterReadingStore([
            Builders.reading(observedAt: clock.now().addingTimeInterval(-3_600)),
        ])
        let usageHistory = InMemoryUsageRecordStore([
            Builders.usageRecord(day: "2026-12-03"),
        ])
        let preferences = Self.preferences(now: clock.now())
        let store = StoreFactory.make(
            transport: .fixtureService(),
            credentials: credentials,
            preferences: preferences,
            history: history,
            usageHistory: usageHistory,
            clock: clock
        )

        await store.start()
        await usageHistory.failDeletes()
        await store.signOutAndDelete()

        #expect(store.deletionFailure == .usageHistory)
        #expect(store.deletionFailure?.message == "GoScope removed your meter readings but couldn’t remove your usage records. Try again.")
        #expect(credentials.storedKey == Self.key)
        #expect(credentials.deleteCount == 0)
        #expect(await history.snapshot().isEmpty)
        #expect(await usageHistory.snapshot().isEmpty == false)
        #expect(store.connection == .connected)
        #expect(store.hasStoredKey)
        #expect(store.currentReading != nil)
        #expect(preferences.lastCheckAt != nil)

        await usageHistory.clearDeleteFailure()
        await store.signOutAndDelete()

        #expect(store.deletionFailure == nil)
        #expect(credentials.storedKey == nil)
        #expect(credentials.deleteCount == 1)
        #expect(await history.snapshot().isEmpty)
        #expect(await usageHistory.snapshot().isEmpty)
        #expect(store.connection == .notConnected)
        #expect(preferences.lastCheckAt == nil)
    }

    @Test("a failed key delete surfaces a retry and keeps the signed-in state")
    func failedKeyDeleteKeepsSignedInState() async {
        let clock = ManualClock(Builders.historyNow)
        let credentials = FakeCredentialStore(storedKey: Self.key)
        let history = InMemoryMeterReadingStore([
            Builders.reading(observedAt: clock.now().addingTimeInterval(-3_600)),
        ])
        let usageHistory = InMemoryUsageRecordStore([
            Builders.usageRecord(day: "2026-12-03"),
        ])
        let preferences = Self.preferences(now: clock.now())
        let store = StoreFactory.make(
            transport: .fixtureService(),
            credentials: credentials,
            preferences: preferences,
            history: history,
            usageHistory: usageHistory,
            clock: clock
        )

        await store.start()
        credentials.deleteError = HistoryFailure.delete
        await store.signOutAndDelete()

        #expect(store.deletionFailure == .keychain)
        #expect(store.deletionFailure?.message == "GoScope removed your meter readings and usage records but couldn’t remove the key. Try again.")
        #expect(credentials.storedKey == Self.key)
        #expect(credentials.deleteCount == 0)
        #expect(await history.snapshot().isEmpty)
        #expect(await usageHistory.snapshot().isEmpty)
        #expect(store.connection == .connected)
        #expect(store.hasStoredKey)
        #expect(store.shouldRunMeterTimer)
        #expect(store.currentReading != nil)
        #expect(preferences.lastCheckAt != nil)
        #expect(store.lastCheckAt != nil)

        credentials.deleteError = nil
        await store.signOutAndDelete()

        #expect(store.deletionFailure == nil)
        #expect(credentials.storedKey == nil)
        #expect(credentials.deleteCount == 1)
        #expect(store.connection == .notConnected)
        #expect(!store.hasStoredKey)
        #expect(preferences.lastCheckAt == nil)
    }

    @Test("a Keychain read failure still offers the keyed deletion action")
    func keyReadFailureOffersKeyedDeletion() async {
        let clock = ManualClock(Builders.historyNow)
        let credentials = FakeCredentialStore(storedKey: Self.key)
        credentials.readError = HistoryFailure.save
        let store = StoreFactory.make(
            transport: .fixtureService(),
            credentials: credentials,
            clock: clock
        )

        await store.start()

        #expect(store.connection == .notConnected)
        #expect(store.hasStoredKey)
        #expect(!store.isSignedIn)
        #expect(!store.shouldRunMeterTimer)
        #expect(store.keySuffix == nil)
        #expect(DataDeletionPresentation(hasKey: store.hasStoredKey).actionTitle == "Sign Out and Delete…")

        await store.signOutAndDelete()

        #expect(store.deletionFailure == nil)
        #expect(credentials.storedKey == nil)
        #expect(store.connection == .notConnected)
        #expect(!store.hasStoredKey)
    }

    @Test("the cadence timer runs only with a key and while awake")
    func meterTimerPolicy() async {
        let clock = ManualClock(Builders.historyNow)
        let store = StoreFactory.make(
            transport: .fixtureService(),
            credentials: FakeCredentialStore(storedKey: Self.key),
            clock: clock
        )

        await store.start()
        #expect(store.shouldRunMeterTimer)

        store.systemWillSleep()
        #expect(!store.shouldRunMeterTimer)

        await store.systemDidWake()
        #expect(store.shouldRunMeterTimer)

        await store.signOutAndDelete()
        #expect(!store.shouldRunMeterTimer)
    }

    @Test("relaunching after deletion does not restore local data")
    func relaunchDoesNotRestoreDeletedData() async throws {
        let clock = ManualClock(Builders.historyNow)
        let transport = StubHTTPTransport.fixtureService()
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
        #expect(!reopened.hasStoredKey)
        #expect(!reopened.shouldRunMeterTimer)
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
        let transport = StubHTTPTransport.fixtureService()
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
            return try HTTPStub.fixtureResponse(for: request)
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
        let withKey = DataDeletionPresentation(hasKey: true)
        #expect(withKey.actionTitle == "Sign Out and Delete…")
        #expect(withKey.confirmationActionTitle == "Sign Out and Delete")
        #expect(withKey.confirmationTitle == "Sign out and delete all local data?")
        #expect(withKey.message.contains("API key"))
        #expect(withKey.message.contains("all local history"))
        #expect(withKey.message.contains("account and preferences are unchanged"))
        #expect(withKey.message.contains("can’t be undone"))
        #expect(withKey.footer.contains("key and all history"))

        let withoutKey = DataDeletionPresentation(hasKey: false)
        #expect(withoutKey.actionTitle == "Delete All Local Data…")
        #expect(withoutKey.confirmationActionTitle == "Delete All Local Data")
        #expect(withoutKey.confirmationTitle == "Delete all local data?")
        #expect(withoutKey.message.contains("No API key is stored"))
        #expect(withoutKey.message.lowercased().contains("all local history"))
        #expect(withoutKey.message.contains("account and preferences are unchanged"))
        #expect(withoutKey.message.contains("can’t be undone"))
        #expect(withoutKey.footer.contains("No key is stored"))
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
