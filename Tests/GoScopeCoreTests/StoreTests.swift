import Foundation
import Testing
import GoScopeTestSupport
@testable import GoScopeCore

@MainActor
@Suite("Key validation and store")
struct StoreTests {
    @Test("a valid key is stored after one meter request and connects")
    func validKeyValidatesBeforeStoring() async throws {
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let credentials = FakeCredentialStore()
        let preferences = FakePreferenceStore()
        let history = InMemoryMeterReadingStore()
        let clock = ManualClock()
        let store = StoreFactory.make(
            transport: transport,
            credentials: credentials,
            preferences: preferences,
            history: history,
            clock: clock
        )

        let stored = await store.addKey("  sk-test-1234  ")

        #expect(stored)
        #expect(credentials.storedKey == "sk-test-1234")
        #expect(credentials.saveCount == 1)
        #expect(store.keySuffix == "1234")
        #expect(store.connection == .connected)
        #expect(store.currentReading?.rolling.percent == 5)
        #expect(store.lastCheckAt == clock.current)
        #expect(preferences.lastCheckOutcome == .connected)
        let storedReadings = await history.snapshot()
        #expect(storedReadings.count == 1)
        #expect(storedReadings.first == store.currentReading)
        #expect(storedReadings.first?.observedAt == clock.current)

        let requests = await transport.requests
        #expect(requests.count == 1)
        let request = try #require(requests.first)
        #expect(request.url?.absoluteString == "https://opencode.ai/inference/go/v1/usage")
        #expect(request.url?.scheme == "https")
        #expect(request.httpMethod == "GET")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer sk-test-1234")
        #expect(request.value(forHTTPHeaderField: "User-Agent") == OpenCodeGoClient.userAgent)
    }

    @Test("a forbidden key is stored as valid with no usage access")
    func forbiddenKeyIsStoredAsNoUsageAccess() async {
        let transport = StubHTTPTransport(status: 403, data: Data())
        let credentials = FakeCredentialStore()
        let preferences = FakePreferenceStore()
        let store = StoreFactory.make(transport: transport, credentials: credentials, preferences: preferences)

        let stored = await store.addKey("sk-forbidden-9999")

        #expect(stored)
        #expect(credentials.storedKey == "sk-forbidden-9999")
        #expect(store.keySuffix == "9999")
        #expect(store.connection == .noUsageAccess)
        #expect(store.currentReading == nil)
        #expect(store.isKeyEntryOpen == false)
        #expect(preferences.lastCheckOutcome == .noUsageAccess)
        #expect(store.isPaused)
    }

    @Test("a rejected key is not stored and the field stays open")
    func rejectedKeyIsNotStored() async {
        let transport = StubHTTPTransport(status: 401, data: Data())
        let credentials = FakeCredentialStore()
        let store = StoreFactory.make(transport: transport, credentials: credentials)
        store.beginKeyEntry()

        let stored = await store.addKey("sk-rejected-0000")

        #expect(stored == false)
        #expect(credentials.storedKey == nil)
        #expect(credentials.saveCount == 0)
        #expect(store.connection == .notConnected)
        #expect(store.isKeyEntryOpen)
        #expect(store.keyValidationMessage?.contains("didn’t accept") == true)
    }

    @Test("a transport failure stores nothing and keeps the field open")
    func transportFailureStoresNothing() async {
        let transport = StubHTTPTransport { _ in
            throw URLError(.notConnectedToInternet)
        }
        let credentials = FakeCredentialStore()
        let store = StoreFactory.make(transport: transport, credentials: credentials)
        store.beginKeyEntry()

        let stored = await store.addKey("sk-offline-1111")

        #expect(stored == false)
        #expect(credentials.storedKey == nil)
        #expect(store.isKeyEntryOpen)
        #expect(store.keyValidationMessage?.contains("Couldn’t reach") == true)
    }

    @Test("launch without a key makes no network call")
    func launchWithoutKeyMakesNoRequest() async {
        let transport = StubHTTPTransport(status: 200, data: (try? Fixtures.meter()) ?? Data())
        let store = StoreFactory.make(transport: transport, credentials: FakeCredentialStore())

        await store.start()

        #expect(store.connection == .notConnected)
        let requestCount = await transport.requests.count
        #expect(requestCount == 0)
    }

    @Test("opening the popover without a key makes no network call")
    func openWithoutKeyMakesNoRequest() async throws {
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let store = StoreFactory.make(transport: transport, credentials: FakeCredentialStore())

        await store.refreshUnlessPaused()

        #expect(store.connection == .notConnected)
        let requestCount = await transport.requests.count
        #expect(requestCount == 0)
    }

    @Test("opening the popover with a key requests a fresh reading")
    func openWithKeyRefreshes() async throws {
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let store = StoreFactory.make(transport: transport, credentials: FakeCredentialStore())
        _ = await store.addKey("sk-test-1234")
        let before = await transport.requests.count

        await store.refreshUnlessPaused()

        let after = await transport.requests.count
        #expect(after == before + 1)
        #expect(store.connection == .connected)
        #expect(store.currentReading != nil)
    }

    @Test("opening the popover while paused makes no request")
    func openWhilePausedMakesNoRequest() async throws {
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let store = StoreFactory.make(transport: transport, credentials: FakeCredentialStore())
        _ = await store.addKey("sk-test-1234")

        await transport.setHandler { request in
            let response = HTTPStub.response(url: request.url!, status: 401, headers: [:])
            return (Data(), response)
        }
        await store.refresh()
        #expect(store.connection == .rejected)
        let before = await transport.requests.count

        await store.refreshUnlessPaused()

        let after = await transport.requests.count
        #expect(after == before)
    }

    @Test("the glance forecast is a warm-up until there is a reading")
    func glanceForecastWithoutReading() {
        let store = StoreFactory.make(
            transport: StubHTTPTransport(status: 200, data: Data()),
            credentials: FakeCredentialStore()
        )

        #expect(store.glanceForecastState(now: Builders.defaultDate) == .notEnoughHistory)
        #expect(store.glanceMonthlyForecast(now: Builders.defaultDate) == nil)
    }

    @Test("the Forecasts page shares the glance forecast state")
    func forecastPageSharesGlanceState() async {
        let reset = Builders.utcDay("2026-12-12")
        let now = Builders.utcDay("2026-12-08")
        let readings = Builders.monthlySeries(
            [10, 20, 40],
            from: "2026-12-06",
            resetsAt: reset
        )
        let store = StoreFactory.make(
            transport: StubHTTPTransport(status: 200, data: Data()),
            credentials: FakeCredentialStore(storedKey: "sk-test-1234"),
            preferences: FakePreferenceStore(lastCheckOutcome: .offline),
            history: InMemoryMeterReadingStore(readings),
            clock: ManualClock(now)
        )

        await store.start()

        let utc = TimeZone(identifier: "UTC")!
        let page = store.forecastPage(now: now, timeZone: utc)
        let glance = store.glanceMonthlyForecast(now: now, timeZone: utc)

        #expect(page.state == .ready)
        #expect(page.hero?.headline == glance?.headline)
        #expect(page.hero?.confidence == glance?.confidence)
        #expect(page.hero?.headline == "At reset 80% to 100%+")
    }

    @Test("a limit in any window suppresses the glance forecast")
    func glanceForecastSuppressesAtAnyLimit() async {
        let data = Data(
            """
            {"usage":{
              "rolling":{"status":"rate-limited","percent":1,"resetsAt":"2026-12-04T14:12:57.000Z"},
              "weekly":{"status":"ok","percent":13,"resetsAt":"2026-12-07T00:00:00.000Z"},
              "monthly":{"status":"ok","percent":51,"resetsAt":"2026-12-05T16:58:33.000Z"}
            }}
            """.utf8
        )
        let store = StoreFactory.make(
            transport: StubHTTPTransport(status: 200, data: data),
            credentials: FakeCredentialStore()
        )
        let stored = await store.addKey("sk-test-1234")

        #expect(stored)
        #expect(store.currentReading?.windowAtLimit == .rolling)
        #expect(store.glanceForecastState(now: Builders.defaultDate) == .atLimit)
        #expect(store.glanceMonthlyForecast(now: Builders.defaultDate) == nil)
    }

    @Test("launch with a key loads the latest reading and refreshes")
    func launchWithKeyLoadsAndRefreshes() async throws {
        let oldReading = Builders.reading(
            observedAt: Builders.defaultDate.addingTimeInterval(-600),
            monthly: Builders.window(percent: 41)
        )
        let history = InMemoryMeterReadingStore([oldReading])
        let credentials = FakeCredentialStore(storedKey: "sk-stored-4444")
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let clock = ManualClock()
        let store = StoreFactory.make(
            transport: transport,
            credentials: credentials,
            history: history,
            clock: clock
        )

        await store.start()

        #expect(store.connection == .connected)
        #expect(store.keySuffix == "4444")
        #expect(store.currentReading?.observedAt == clock.current)
        #expect(store.currentReading?.monthly.percent == 51)
        let historyCount = await history.snapshot().count
        #expect(historyCount == 2)
        #expect(store.recentReadings.map(\.observedAt) == [oldReading.observedAt, clock.current])
    }

    @Test("launch restores the last reading when the refresh fails")
    func launchRestoresLastReadingWhenRefreshFails() async {
        let clock = ManualClock()
        let stored = Builders.reading(
            observedAt: clock.current.addingTimeInterval(-900),
            monthly: Builders.window(percent: 40)
        )
        let history = InMemoryMeterReadingStore([stored])
        let transport = StubHTTPTransport { _ in
            throw URLError(.notConnectedToInternet)
        }
        let store = StoreFactory.make(
            transport: transport,
            credentials: FakeCredentialStore(storedKey: "sk-stored-4444"),
            history: history,
            clock: clock
        )

        await store.start()

        #expect(store.connection == .offline)
        #expect(store.currentReading == stored)
        let remaining = await history.snapshot()
        #expect(remaining == [stored])
    }

    @Test("launch with an empty store is a clean empty state")
    func launchWithEmptyHistoryIsClean() async {
        let history = InMemoryMeterReadingStore()
        let transport = StubHTTPTransport { _ in
            throw URLError(.notConnectedToInternet)
        }
        let store = StoreFactory.make(
            transport: transport,
            credentials: FakeCredentialStore(storedKey: "sk-stored-4444"),
            history: history
        )

        await store.start()

        #expect(store.connection == .offline)
        #expect(store.currentReading == nil)
        #expect(store.recentReadings.isEmpty)
        let remaining = await history.snapshot()
        #expect(remaining.isEmpty)
    }

    @Test("a rejected outcome is restored on launch without a network call")
    func rejectedOutcomeSkipsLaunchRefresh() async {
        let checkedAt = Builders.defaultDate.addingTimeInterval(-300)
        let preferences = FakePreferenceStore(lastCheckAt: checkedAt, lastCheckOutcome: .rejected)
        let credentials = FakeCredentialStore(storedKey: "sk-stored-4444")
        let transport = StubHTTPTransport(status: 200, data: Data())
        let store = StoreFactory.make(
            transport: transport,
            credentials: credentials,
            preferences: preferences
        )

        await store.start()

        #expect(store.connection == .rejected)
        #expect(store.lastCheckAt == checkedAt)
        let requestCount = await transport.requests.count
        #expect(requestCount == 0)
    }

    @Test("concurrent refreshes make one request")
    func concurrentRefreshesMakeOneRequest() async throws {
        let transport = StubHTTPTransport { request in
            try await Task.sleep(nanoseconds: 40_000_000)
            let response = HTTPStub.response(url: request.url!, status: 200, headers: [:])
            return (try Fixtures.meter(), response)
        }
        let store = StoreFactory.make(transport: transport, credentials: FakeCredentialStore())
        _ = await store.addKey("sk-test-1234")
        let before = await transport.requests.count

        async let first: Void = store.refresh()
        async let second: Void = store.refresh()
        _ = await (first, second)

        let after = await transport.requests.count
        #expect(after == before + 1)
    }

    @Test("a manual refresh joins an in-flight automatic refresh")
    func manualRefreshJoinsAutomaticRefresh() async throws {
        let clock = ManualClock()
        let gate = TransportGate()
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let store = StoreFactory.make(
            transport: transport,
            credentials: FakeCredentialStore(),
            clock: clock
        )
        _ = await store.addKey("sk-1234")
        let before = await transport.requests.count

        await transport.setHandler { request in
            await gate.wait()
            let response = HTTPStub.response(url: request.url!, status: 200, headers: [:])
            return (try Fixtures.meter(), response)
        }

        clock.advance(by: MeterCadence.interval)
        let automatic = Task { await store.handleTick() }
        for _ in 0..<100 {
            if await transport.requests.count > before {
                break
            }
            await Task.yield()
        }
        #expect(store.isRefreshing)

        let manual = Task { await store.refresh() }
        for _ in 0..<5 {
            await Task.yield()
        }
        let during = await transport.requests.count
        #expect(during == before + 1)

        await gate.open()
        await automatic.value
        await manual.value

        let after = await transport.requests.count
        #expect(after == before + 1)
        #expect(store.currentReading?.observedAt == clock.current)
        #expect(store.isRefreshing == false)
    }

    @Test("401 keeps the last reading and pauses automatic refresh")
    func unauthorizedKeepsReadingAndPauses() async throws {
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let store = StoreFactory.make(transport: transport, credentials: FakeCredentialStore())
        _ = await store.addKey("sk-test-1234")
        let lastReading = try #require(store.currentReading)

        await transport.setHandler { request in
            let response = HTTPStub.response(url: request.url!, status: 401, headers: [:])
            return (Data(), response)
        }
        await store.refresh()

        #expect(store.connection == .rejected)
        #expect(store.currentReading == lastReading)
        #expect(store.isPaused)
        #expect(store.shouldAutoRefresh == false)
    }

    @Test("Check Again works while automatic refresh is paused")
    func checkAgainWorksWhilePaused() async throws {
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let store = StoreFactory.make(transport: transport, credentials: FakeCredentialStore())
        _ = await store.addKey("sk-test-1234")

        await transport.setHandler { request in
            let response = HTTPStub.response(url: request.url!, status: 401, headers: [:])
            return (Data(), response)
        }
        await store.refresh()
        #expect(store.connection == .rejected)

        await transport.setHandler { request in
            let response = HTTPStub.response(url: request.url!, status: 200, headers: [:])
            return (try Fixtures.meter(), response)
        }
        await store.checkAgain()

        #expect(store.connection == .connected)
    }

    @Test("sign-out removes the key, readings, and check time but keeps preferences")
    func signOutKeepsPreferences() async throws {
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let credentials = FakeCredentialStore()
        let preferences = FakePreferenceStore(appearance: .dark)
        let history = InMemoryMeterReadingStore()
        let store = StoreFactory.make(
            transport: transport,
            credentials: credentials,
            preferences: preferences,
            history: history
        )
        _ = await store.addKey("sk-test-1234")
        let requestsBefore = await transport.requests.count

        await store.signOutAndDelete()

        #expect(credentials.storedKey == nil)
        #expect(credentials.deleteCount == 1)
        let remaining = await history.snapshot()
        #expect(remaining.isEmpty)
        #expect(preferences.lastCheckAt == nil)
        #expect(preferences.lastCheckOutcome == nil)
        #expect(preferences.lastSuccessAt == nil)
        #expect(preferences.appearance == .dark)
        #expect(store.appearance == .dark)
        #expect(store.connection == .notConnected)
        #expect(store.currentReading == nil)
        #expect(store.lastCheckAt == nil)
        #expect(store.lastSuccessAt == nil)
        #expect(store.keySuffix == nil)
        #expect(store.recentReadings.isEmpty)
        let afterSignOut = await transport.requests.count
        #expect(afterSignOut == requestsBefore)

        await store.refresh()
        let afterRefresh = await transport.requests.count
        #expect(afterRefresh == requestsBefore)
    }

    @Test("a failed replacement keeps the old key and connection")
    func failedReplacementKeepsOldKey() async throws {
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let credentials = FakeCredentialStore()
        let store = StoreFactory.make(transport: transport, credentials: credentials)
        _ = await store.addKey("sk-old-1111")

        store.beginKeyEntry()
        await transport.setHandler { request in
            let response = HTTPStub.response(url: request.url!, status: 401, headers: [:])
            return (Data(), response)
        }
        let replaced = await store.addKey("sk-new-2222")

        #expect(replaced == false)
        #expect(credentials.storedKey == "sk-old-1111")
        #expect(store.keySuffix == "1111")
        #expect(store.connection == .connected)
        #expect(store.keyValidationMessage != nil)
    }

    @Test("replacing a rejected key returns the popover and status item to normal")
    func replacingRejectedKeyRestoresNormalState() async throws {
        let credentials = FakeCredentialStore(storedKey: "sk-old-1111")
        let preferences = FakePreferenceStore(
            lastCheckAt: Builders.defaultDate.addingTimeInterval(-300),
            lastCheckOutcome: .rejected
        )
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let store = StoreFactory.make(
            transport: transport,
            credentials: credentials,
            preferences: preferences
        )

        await store.start()
        #expect(store.connection == .rejected)
        #expect(store.statusItemState == .rejected)
        #expect(store.statusWord == "key rejected")
        #expect(store.statusItemAccessibilityLabel == "GoScope, key rejected. Opens GoScope.")

        store.beginKeyEntry()
        let replaced = await store.addKey("sk-new-2222")

        #expect(replaced)
        #expect(credentials.storedKey == "sk-new-2222")
        #expect(store.keySuffix == "2222")
        #expect(store.connection == .connected)
        #expect(store.currentReading != nil)
        #expect(store.statusItemState == .none)
        #expect(store.statusWord == "up to date")
        #expect(store.statusItemAccessibilityLabel == "GoScope, up to date. Opens GoScope.")
        #expect(store.isPaused == false)
        #expect(store.isKeyEntryOpen == false)
    }

    @Test("last check time is restored from preferences")
    func lastCheckTimeIsRestored() async {
        let checkedAt = Builders.defaultDate.addingTimeInterval(-120)
        let preferences = FakePreferenceStore(lastCheckAt: checkedAt)
        let store = StoreFactory.make(
            transport: StubHTTPTransport(status: 200, data: Data()),
            credentials: FakeCredentialStore(),
            preferences: preferences
        )

        await store.start()

        #expect(store.lastCheckAt == checkedAt)
    }

    @Test("a forbidden key clears a previous reading")
    func forbiddenKeyClearsPreviousReading() async throws {
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let credentials = FakeCredentialStore()
        let store = StoreFactory.make(transport: transport, credentials: credentials)
        _ = await store.addKey("sk-old-1111")
        #expect(store.currentReading != nil)

        store.beginKeyEntry()
        await transport.setHandler { request in
            let response = HTTPStub.response(url: request.url!, status: 403, headers: [:])
            return (Data(), response)
        }
        _ = await store.addKey("sk-new-2222")

        #expect(store.connection == .noUsageAccess)
        #expect(store.currentReading == nil)
        #expect(credentials.storedKey == "sk-new-2222")
    }

    @Test("launch with a recent check skips the refresh")
    func launchWithRecentCheckSkipsRefresh() async throws {
        let clock = ManualClock()
        let expired = Builders.reading(
            observedAt: clock.current.addingTimeInterval(-RetentionPolicy.interval - 1)
        )
        let boundary = Builders.reading(
            observedAt: clock.current.addingTimeInterval(-RetentionPolicy.interval)
        )
        let reading = Builders.reading(observedAt: clock.current.addingTimeInterval(-120))
        let preferences = FakePreferenceStore(
            lastCheckAt: clock.current.addingTimeInterval(-60),
            lastCheckOutcome: .connected
        )
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let store = StoreFactory.make(
            transport: transport,
            credentials: FakeCredentialStore(storedKey: "sk-1234"),
            preferences: preferences,
            history: InMemoryMeterReadingStore([expired, boundary, reading]),
            clock: clock
        )

        await store.start()

        #expect(store.connection == .connected)
        #expect(store.currentReading == reading)
        #expect(store.recentReadings == [boundary, reading])
        let requests = await transport.requests.count
        #expect(requests == 0)
    }

    @Test("launch with a stale check refreshes")
    func launchWithStaleCheckRefreshes() async throws {
        let clock = ManualClock()
        let reading = Builders.reading(observedAt: clock.current.addingTimeInterval(-600))
        let preferences = FakePreferenceStore(
            lastCheckAt: clock.current.addingTimeInterval(-MeterCadence.interval - 1),
            lastCheckOutcome: .connected
        )
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let store = StoreFactory.make(
            transport: transport,
            credentials: FakeCredentialStore(storedKey: "sk-1234"),
            preferences: preferences,
            history: InMemoryMeterReadingStore([reading]),
            clock: clock
        )

        await store.start()

        #expect(store.connection == .connected)
        let requests = await transport.requests.count
        #expect(requests == 1)
    }

    @Test("wake refresh only starts once the exact cadence has passed")
    func wakeRefreshHonorsCadence() async throws {
        let clock = ManualClock()
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let store = StoreFactory.make(
            transport: transport,
            credentials: FakeCredentialStore(),
            clock: clock
        )
        _ = await store.addKey("sk-1234")

        #expect(store.shouldRefreshOnWake == false)
        clock.advance(by: MeterCadence.interval - 1)
        #expect(store.shouldRefreshOnWake == false)
        clock.advance(by: 1)
        #expect(store.shouldRefreshOnWake)
    }

    @Test("launch prunes history even without a key")
    func launchPrunesWithoutKey() async {
        let oldReading = Builders.reading(
            observedAt: Builders.defaultDate.addingTimeInterval(-RetentionPolicy.interval - 60)
        )
        let history = InMemoryMeterReadingStore([oldReading])
        let store = StoreFactory.make(
            transport: StubHTTPTransport(status: 200, data: Data()),
            credentials: FakeCredentialStore(),
            history: history
        )

        await store.start()

        let remaining = await history.snapshot()
        #expect(remaining.isEmpty)
        #expect(store.connection == .notConnected)
    }

    @Test("a successful write prunes only readings older than retention")
    func successfulWritePrunesOutsideRetention() async throws {
        let clock = ManualClock()
        let cutoff = clock.current.addingTimeInterval(-RetentionPolicy.interval)
        let expired = Builders.reading(observedAt: cutoff.addingTimeInterval(-1))
        let boundary = Builders.reading(observedAt: cutoff)
        let history = InMemoryMeterReadingStore([expired, boundary])
        let store = StoreFactory.make(
            transport: StubHTTPTransport(status: 200, data: try Fixtures.meter()),
            credentials: FakeCredentialStore(),
            history: history,
            clock: clock
        )

        _ = await store.addKey("sk-test-1234")

        let current = try #require(store.currentReading)
        let remaining = await history.snapshot()
        #expect(remaining == [boundary, current])
        #expect(store.recentReadings == [boundary, current])
        let pruneCount = await history.pruneCount
        #expect(pruneCount == 1)
    }

    @Test("a failed write neither prunes nor drops old readings")
    func failedWriteDoesNotPrune() async throws {
        let clock = ManualClock()
        let cutoff = clock.current.addingTimeInterval(-RetentionPolicy.interval)
        let expired = Builders.reading(observedAt: cutoff.addingTimeInterval(-1))
        let recent = Builders.reading(observedAt: cutoff.addingTimeInterval(60))
        let history = InMemoryMeterReadingStore([expired, recent])
        await history.failSaves()
        let store = StoreFactory.make(
            transport: StubHTTPTransport(status: 200, data: try Fixtures.meter()),
            credentials: FakeCredentialStore(),
            history: history,
            clock: clock
        )

        _ = await store.addKey("sk-test-1234")

        #expect(store.connection == .connected)
        #expect(store.currentReading != nil)
        let remaining = await history.snapshot()
        #expect(remaining == [expired, recent])
        let pruneCount = await history.pruneCount
        #expect(pruneCount == 0)
    }

    @Test("a refresh reports checking while in flight")
    func refreshReportsCheckingInFlight() async throws {
        let transport = StubHTTPTransport { request in
            try await Task.sleep(nanoseconds: 40_000_000)
            let response = HTTPStub.response(url: request.url!, status: 200, headers: [:])
            return (try Fixtures.meter(), response)
        }
        let store = StoreFactory.make(transport: transport, credentials: FakeCredentialStore())
        _ = await store.addKey("sk-1234")

        let task = Task { await store.refresh() }
        try await Task.sleep(nanoseconds: 10_000_000)

        #expect(store.isRefreshing)
        await task.value
        #expect(store.isRefreshing == false)
    }

    @Test("a manual refresh updates the rows and the observation time together")
    func manualRefreshUpdatesRowsAndFreshness() async throws {
        let clock = ManualClock()
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let store = StoreFactory.make(
            transport: transport,
            credentials: FakeCredentialStore(),
            clock: clock
        )
        _ = await store.addKey("sk-1234")
        #expect(store.currentReading?.rolling.percent == 5)

        let updated = Data("""
        {"usage":{
          "rolling":{"status":"ok","percent":22,"resetsAt":"2026-12-04T14:12:57.000Z"},
          "weekly":{"status":"ok","percent":33,"resetsAt":"2026-12-07T00:00:00.000Z"},
          "monthly":{"status":"ok","percent":66,"resetsAt":"2026-12-05T16:58:33.000Z"}
        }}
        """.utf8)
        await transport.setHandler { request in
            let response = HTTPStub.response(url: request.url!, status: 200, headers: [:])
            return (updated, response)
        }

        clock.advance(by: 90)
        await store.refresh()

        #expect(store.currentReading?.rolling.percent == 22)
        #expect(store.currentReading?.weekly.percent == 33)
        #expect(store.currentReading?.monthly.percent == 66)
        #expect(store.currentReading?.observedAt == clock.current)
        #expect(store.meterFreshness == .fresh(clock.current))
        #expect(store.refreshFailure == nil)
    }

    @Test("an unusable response keeps the last reading and records a failed refresh")
    func unusableResponseKeepsReading() async throws {
        let clock = ManualClock()
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let store = StoreFactory.make(
            transport: transport,
            credentials: FakeCredentialStore(),
            clock: clock
        )
        _ = await store.addKey("sk-1234")
        let lastReading = try #require(store.currentReading)

        await transport.setHandler { request in
            let response = HTTPStub.response(url: request.url!, status: 503, headers: [:])
            return (Data(), response)
        }
        clock.advance(by: 60)
        await store.refresh()

        #expect(store.connection == .connected)
        #expect(store.currentReading == lastReading)
        #expect(store.refreshFailure == .unusableResponse)
        #expect(store.lastCheckAt == clock.current)
        #expect(store.isRefreshing == false)

        await transport.setHandler { request in
            let response = HTTPStub.response(url: request.url!, status: 200, headers: [:])
            return (try Fixtures.meter(), response)
        }
        clock.advance(by: 60)
        await store.refresh()

        #expect(store.refreshFailure == nil)
        #expect(store.connection == .connected)
        #expect(store.currentReading?.observedAt == clock.current)
    }

    @Test("a transport failure keeps the last reading and marks the check unreachable")
    func transportFailureKeepsReading() async throws {
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let store = StoreFactory.make(transport: transport, credentials: FakeCredentialStore())
        _ = await store.addKey("sk-1234")
        let lastReading = try #require(store.currentReading)

        await transport.setHandler { _ in
            throw URLError(.notConnectedToInternet)
        }
        await store.refresh()

        #expect(store.connection == .offline)
        #expect(store.currentReading == lastReading)
        #expect(store.refreshFailure == .unreachable)
    }

    @Test("a monthly reset is captured outside the 30-day history")
    func capturesMonthlyPeriodAnchor() async throws {
        let clock = ManualClock(Builders.utcDay("2026-12-10"))
        let transport = StubHTTPTransport(
            status: 200,
            data: meterJSON(percent: 10, resetsAt: "2026-12-20T00:00:00.000Z")
        )
        let preferences = FakePreferenceStore()
        let store = StoreFactory.make(
            transport: transport,
            credentials: FakeCredentialStore(),
            preferences: preferences,
            clock: clock
        )
        _ = await store.addKey("sk-test-1234")
        #expect(preferences.forecastPeriodAnchor == nil)

        let next = meterJSON(percent: 1, resetsAt: "2027-01-20T00:00:00.000Z")
        clock.current = Builders.utcDay("2026-12-21")
        await transport.setHandler { request in
            let response = HTTPStub.response(url: request.url!, status: 200, headers: [:])
            return (next, response)
        }
        await store.refresh()

        #expect(
            preferences.forecastPeriodAnchor
                == ForecastPeriodAnchor(
                    start: Builders.utcDay("2026-12-20"),
                    resetsAt: Builders.utcDay("2027-01-20")
                )
        )
    }

    @Test("Refresh Now refreshes the meter and the usage history")
    func refreshAllRefreshesMeterAndHistory() async throws {
        let clock = ManualClock(Builders.historyNow)
        let transport = StubHTTPTransport { request in
            let response = HTTPStub.response(for: request, status: 200, headers: [:])
            if request.url?.path.contains("export") == true {
                return (try Fixtures.usageExport(), response)
            }
            return (try Fixtures.meter(), response)
        }
        let store = StoreFactory.make(
            transport: transport,
            credentials: FakeCredentialStore(storedKey: "sk-test"),
            clock: clock,
            exportDue: true
        )
        await store.start()

        let before = await transport.requests.count
        await store.refreshAll()

        let paths = await transport.requests.dropFirst(before).map { $0.url?.path ?? "" }
        #expect(paths.contains { $0.contains("inference/go/v1/usage") })
        #expect(paths.contains { $0.contains("console/api/v2/usage/export") })
    }

    private func meterJSON(percent: Int, resetsAt: String) -> Data {
        Data(
            """
            {"usage":{
              "rolling":{"status":"ok","percent":5,"resetsAt":"2026-12-08T06:00:00.000Z"},
              "weekly":{"status":"ok","percent":13,"resetsAt":"2026-12-10T00:00:00.000Z"},
              "monthly":{"status":"ok","percent":\(percent),"resetsAt":"\(resetsAt)"}
            }}
            """.utf8
        )
    }
}

private actor TransportGate {
    private var isOpen = false
    private var waiters: [CheckedContinuation<Void, Never>] = []

    func wait() async {
        if isOpen {
            return
        }
        await withCheckedContinuation { waiters.append($0) }
    }

    func open() {
        isOpen = true
        for waiter in waiters {
            waiter.resume()
        }
        waiters.removeAll()
    }
}
