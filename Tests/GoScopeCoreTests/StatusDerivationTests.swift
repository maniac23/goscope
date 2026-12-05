import Foundation
import Testing
import GoScopeTestSupport
@testable import GoScopeCore

@Suite("Status derivation")
struct StatusDerivationTests {
    let now = Builders.defaultDate

    private func reading(
        age: TimeInterval = 0,
        rolling: Int = 5,
        weekly: Int = 13,
        monthly: Int = 51,
        monthlyStatus: WindowStatus = .ok,
        rollingStatus: WindowStatus = .ok,
        weeklyStatus: WindowStatus = .ok
    ) -> MeterReading {
        MeterReading(
            observedAt: now.addingTimeInterval(-age),
            rolling: Builders.window(percent: rolling, status: rollingStatus),
            weekly: Builders.window(percent: weekly, status: weeklyStatus),
            monthly: Builders.window(percent: monthly, status: monthlyStatus)
        )
    }

    @Test("rejected key outranks a limit")
    func rejectedOutranksLimit() {
        let state = StatusDerivation.statusItem(
            connection: .rejected,
            reading: reading(monthly: 100),
            now: now
        )
        #expect(state == .rejected)
    }

    @Test("limit outranks no usage access")
    func limitOutranksNoAccess() {
        let state = StatusDerivation.statusItem(
            connection: .noUsageAccess,
            reading: reading(monthly: 100),
            now: now
        )
        #expect(state == .limit)
    }

    @Test("no usage access outranks stale")
    func noAccessOutranksStale() {
        let state = StatusDerivation.statusItem(
            connection: .noUsageAccess,
            reading: reading(age: 20 * 60),
            now: now
        )
        #expect(state == .noUsageAccess)
    }

    @Test("stale outranks offline")
    func staleOutranksOffline() {
        let state = StatusDerivation.statusItem(
            connection: .offline,
            reading: reading(age: 20 * 60, monthly: 90),
            now: now
        )
        #expect(state == .stale)
    }

    @Test("offline outranks near limit")
    func offlineOutranksNearLimit() {
        let state = StatusDerivation.statusItem(
            connection: .offline,
            reading: reading(monthly: 90),
            now: now
        )
        #expect(state == .offline)
    }

    @Test("near-limit boundaries", arguments: [
        (84, StatusItemState.none),
        (85, StatusItemState.nearLimit),
        (99, StatusItemState.nearLimit),
        (100, StatusItemState.limit)
    ])
    func nearLimitBoundaries(percent: Int, expected: StatusItemState) {
        let state = StatusDerivation.statusItem(
            connection: .connected,
            reading: reading(monthly: percent),
            now: now
        )
        #expect(state == expected)
    }

    @Test("stale boundary is fifteen minutes", arguments: [
        (14 * 60 + 59, false, StatusItemState.none),
        (15 * 60, true, StatusItemState.stale)
    ])
    func staleBoundary(age: TimeInterval, isStale: Bool, expected: StatusItemState) {
        let reading = reading(age: age)
        #expect(StatusDerivation.freshness(reading: reading, now: now).isStale == isStale)
        #expect(StatusDerivation.statusItem(connection: .connected, reading: reading, now: now) == expected)
    }

    @Test("rate-limited in each window is a limit")
    func rateLimitedInEachWindow() {
        #expect(StatusDerivation.statusItem(
            connection: .connected,
            reading: reading(rolling: 5, rollingStatus: .rateLimited),
            now: now
        ) == .limit)
        #expect(StatusDerivation.statusItem(
            connection: .connected,
            reading: reading(weekly: 5, weeklyStatus: .rateLimited),
            now: now
        ) == .limit)
        #expect(StatusDerivation.statusItem(
            connection: .connected,
            reading: reading(monthly: 5, monthlyStatus: .rateLimited),
            now: now
        ) == .limit)
    }

    @Test("setup and transient states show no dot")
    func setupStatesShowNoDot() {
        #expect(StatusDerivation.statusItem(connection: .notConnected, reading: nil, now: now) == .none)
        #expect(StatusDerivation.statusItem(connection: .checking, reading: nil, now: now) == .none)
        #expect(StatusDerivation.statusItem(connection: .checking, reading: reading(monthly: 100), now: now) == .none)
    }

    @Test("no reading and connected show no dot")
    func noReadingShowsNoDot() {
        #expect(StatusDerivation.statusItem(connection: .connected, reading: nil, now: now) == .none)
        #expect(StatusDerivation.statusWord(connection: .connected, reading: nil, now: now) == "no readings yet")
    }
}
