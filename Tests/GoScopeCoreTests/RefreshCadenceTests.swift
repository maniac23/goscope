import Foundation
import Testing
import GoScopeTestSupport
@testable import GoScopeCore

@MainActor
@Suite("Automatic meter cadence and catch-up")
struct RefreshCadenceTests {
    private func makeStore(
        transport: StubHTTPTransport,
        credentials: FakeCredentialStore = FakeCredentialStore(),
        preferences: FakePreferenceStore = FakePreferenceStore(),
        history: InMemoryMeterReadingStore = InMemoryMeterReadingStore(),
        clock: ManualClock = ManualClock()
    ) -> GoScopeStore {
        GoScopeStore(
            api: OpenCodeGoClient(transport: transport),
            credentials: credentials,
            history: history,
            preferences: preferences,
            clock: clock
        )
    }

    @Test("a cadence tick refreshes once the target interval has passed")
    func cadenceTickRefreshesWhenDue() async throws {
        let clock = ManualClock()
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let store = makeStore(transport: transport, clock: clock)
        _ = await store.addKey("sk-1234")
        let baseline = await transport.requests.count

        clock.advance(by: MeterCadence.interval - 1)
        await store.handleTick()

        let beforeDue = await transport.requests.count
        #expect(beforeDue == baseline)
        #expect(store.shouldAutoRefresh == false)

        clock.advance(by: 1)
        await store.handleTick()

        let afterDue = await transport.requests.count
        #expect(afterDue == baseline + 1)
        #expect(store.currentReading?.observedAt == clock.current)
        #expect(store.lastSuccessAt == clock.current)
    }

    @Test("a cadence tick without a key makes no request")
    func cadenceTickWithoutKeyMakesNoRequest() async {
        let clock = ManualClock()
        let transport = StubHTTPTransport(status: 200, data: Data())
        let store = makeStore(transport: transport, clock: clock)
        clock.advance(by: MeterCadence.interval)

        await store.handleTick()

        let requests = await transport.requests.count
        #expect(requests == 0)
        #expect(store.connection == .notConnected)
    }

    @Test("sleep pauses cadence ticks")
    func sleepPausesCadenceTicks() async throws {
        let clock = ManualClock()
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let store = makeStore(transport: transport, clock: clock)
        _ = await store.addKey("sk-1234")
        let baseline = await transport.requests.count

        clock.advance(by: MeterCadence.interval)
        store.sleep()
        await store.handleTick()

        let requests = await transport.requests.count
        #expect(requests == baseline)
        #expect(store.isAsleep)
        #expect(store.shouldAutoRefresh == false)
    }

    @Test("wake refreshes once when the last success is stale")
    func wakeRefreshesOnceWhenStale() async throws {
        let clock = ManualClock()
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let store = makeStore(transport: transport, clock: clock)
        _ = await store.addKey("sk-1234")
        let baseline = await transport.requests.count

        clock.advance(by: MeterCadence.interval + 1)
        store.sleep()
        await store.wake()

        let afterWake = await transport.requests.count
        #expect(store.isAsleep == false)
        #expect(afterWake == baseline + 1)
        #expect(store.lastSuccessAt == clock.current)

        await store.wake()

        let afterSecondWake = await transport.requests.count
        #expect(afterSecondWake == baseline + 1)
    }

    @Test("wake skips catch-up when the last success is recent")
    func wakeSkipsWhenRecent() async throws {
        let clock = ManualClock()
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let store = makeStore(transport: transport, clock: clock)
        _ = await store.addKey("sk-1234")
        let baseline = await transport.requests.count

        clock.advance(by: MeterCadence.interval - 1)
        store.sleep()
        await store.wake()

        let requests = await transport.requests.count
        #expect(requests == baseline)
        #expect(store.isAsleep == false)
    }

    @Test("paused automatic refresh ignores cadence ticks")
    func pausedRefreshIgnoresCadenceTicks() async throws {
        let clock = ManualClock()
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let store = makeStore(transport: transport, clock: clock)
        _ = await store.addKey("sk-1234")

        await transport.setHandler { request in
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 401,
                httpVersion: "HTTP/1.1",
                headerFields: [:]
            )!
            return (Data(), response)
        }
        await store.refresh()
        let baseline = await transport.requests.count

        clock.advance(by: MeterCadence.interval)
        await store.handleTick()

        let requests = await transport.requests.count
        #expect(requests == baseline)
        #expect(store.isPaused)
    }

    @Test("launch compares the last success, not the last failed attempt")
    func launchCatchUpUsesLastSuccess() async throws {
        let clock = ManualClock()
        let lastSuccess = clock.current.addingTimeInterval(-MeterCadence.interval - 60)
        let reading = Builders.reading(observedAt: lastSuccess)
        let preferences = FakePreferenceStore(
            lastCheckAt: clock.current.addingTimeInterval(-30),
            lastCheckOutcome: .connected,
            lastSuccessAt: lastSuccess
        )
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let store = makeStore(
            transport: transport,
            credentials: FakeCredentialStore(storedKey: "sk-1234"),
            preferences: preferences,
            history: InMemoryMeterReadingStore([reading]),
            clock: clock
        )

        await store.start()

        let requests = await transport.requests.count
        #expect(requests == 1)
        #expect(store.currentReading?.observedAt == clock.current)
        #expect(store.lastSuccessAt == clock.current)
    }

    @Test("launch skips catch-up when the last success is recent")
    func launchCatchUpSkipsRecentSuccess() async throws {
        let clock = ManualClock()
        let lastSuccess = clock.current.addingTimeInterval(-60)
        let reading = Builders.reading(observedAt: lastSuccess)
        let preferences = FakePreferenceStore(
            lastCheckAt: clock.current.addingTimeInterval(-MeterCadence.interval - 60),
            lastCheckOutcome: .connected,
            lastSuccessAt: lastSuccess
        )
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let store = makeStore(
            transport: transport,
            credentials: FakeCredentialStore(storedKey: "sk-1234"),
            preferences: preferences,
            history: InMemoryMeterReadingStore([reading]),
            clock: clock
        )

        await store.start()

        let requests = await transport.requests.count
        #expect(requests == 0)
        #expect(store.connection == .connected)
        #expect(store.currentReading == reading)
    }

    @Test("a successful refresh persists the last success timestamp")
    func successPersistsLastSuccess() async throws {
        let clock = ManualClock()
        let preferences = FakePreferenceStore()
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let store = makeStore(transport: transport, preferences: preferences, clock: clock)

        _ = await store.addKey("sk-1234")

        #expect(store.lastSuccessAt == clock.current)
        #expect(preferences.lastSuccessAt == clock.current)
        #expect(preferences.lastCheckOutcome == .connected)

        clock.advance(by: 90)
        await store.refresh()

        #expect(store.lastSuccessAt == clock.current)
        #expect(preferences.lastSuccessAt == clock.current)
    }

    @Test("a failed check leaves the last success timestamp alone")
    func failedCheckKeepsLastSuccess() async throws {
        let clock = ManualClock()
        let preferences = FakePreferenceStore()
        let transport = StubHTTPTransport(status: 200, data: try Fixtures.meter())
        let store = makeStore(transport: transport, preferences: preferences, clock: clock)
        _ = await store.addKey("sk-1234")
        let lastSuccess = clock.current

        await transport.setHandler { _ in
            throw URLError(.notConnectedToInternet)
        }
        clock.advance(by: 60)
        await store.refresh()

        #expect(store.lastSuccessAt == lastSuccess)
        #expect(preferences.lastSuccessAt == lastSuccess)
        #expect(store.lastCheckAt == clock.current)
        #expect(store.connection == .offline)
    }
}
