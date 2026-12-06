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

    @Test("every precedence combination resolves to the highest-priority state")
    func precedenceMatrix() {
        let fresh = reading(monthly: 51)
        let near = reading(monthly: 90)
        let limit = reading(monthly: 100)
        let rateLimited = reading(rolling: 5, rollingStatus: .rateLimited)
        let stale = reading(age: 20 * 60, monthly: 51)
        let staleNear = reading(age: 20 * 60, monthly: 90)

        let cases: [(ConnectionState, MeterReading?, StatusItemState)] = [
            (.rejected, limit, .rejected),
            (.rejected, stale, .rejected),
            (.rejected, nil, .rejected),
            (.noUsageAccess, limit, .limit),
            (.noUsageAccess, stale, .noUsageAccess),
            (.noUsageAccess, near, .noUsageAccess),
            (.connected, limit, .limit),
            (.connected, rateLimited, .limit),
            (.connected, stale, .stale),
            (.connected, staleNear, .stale),
            (.connected, near, .nearLimit),
            (.connected, fresh, .none),
            (.offline, limit, .limit),
            (.offline, stale, .stale),
            (.offline, near, .offline),
            (.offline, fresh, .offline),
            (.checking, limit, .none),
            (.notConnected, limit, .none)
        ]

        for (connection, reading, expected) in cases {
            let state = StatusDerivation.statusItem(
                connection: connection,
                reading: reading,
                now: now
            )
            #expect(
                state == expected,
                "\(connection) with \(String(describing: reading)) resolved to \(state), not \(expected)"
            )
        }
    }

    @Test("each status state has the specified word and warning tone")
    func statusWordAndTone() {
        let cases: [(ConnectionState, MeterReading?, StatusItemState, WarningTone?, String)] = [
            (.connected, reading(monthly: 51), .none, nil, "up to date"),
            (.rejected, reading(monthly: 51), .rejected, .red, "key rejected"),
            (.connected, reading(monthly: 100), .limit, .red, "at limit"),
            (.noUsageAccess, reading(monthly: 51), .noUsageAccess, .amber, "no usage access"),
            (.connected, reading(age: 20 * 60), .stale, .amber, "stale"),
            (.offline, reading(monthly: 51), .offline, .grey, "offline"),
            (.connected, reading(monthly: 90), .nearLimit, .amber, "near limit")
        ]

        for (connection, reading, expected, tone, word) in cases {
            let state = StatusDerivation.statusItem(
                connection: connection,
                reading: reading,
                now: now
            )
            #expect(state == expected)
            #expect(state.warningTone == tone)
            #expect(StatusDerivation.statusWord(connection: connection, reading: reading, now: now) == word)
        }
    }

    @Test("the status item's label combines GoScope with the state word")
    func statusItemAccessibilityLabel() {
        let cases: [(ConnectionState, MeterReading?, String)] = [
            (.connected, reading(monthly: 51), "GoScope, up to date. Opens GoScope."),
            (.rejected, reading(monthly: 100), "GoScope, key rejected. Opens GoScope."),
            (.connected, reading(monthly: 100), "GoScope, at limit. Opens GoScope."),
            (.noUsageAccess, reading(monthly: 51), "GoScope, no usage access. Opens GoScope."),
            (.connected, reading(age: 20 * 60), "GoScope, stale. Opens GoScope."),
            (.offline, reading(monthly: 51), "GoScope, offline. Opens GoScope."),
            (.connected, reading(monthly: 90), "GoScope, near limit. Opens GoScope."),
            (.checking, nil, "GoScope, checking. Opens GoScope."),
            (.notConnected, nil, "GoScope, not connected. Opens GoScope."),
            (.connected, nil, "GoScope, no readings yet. Opens GoScope.")
        ]

        for (connection, reading, expected) in cases {
            #expect(
                StatusDerivation.statusItemAccessibilityLabel(
                    connection: connection,
                    reading: reading,
                    now: now
                ) == expected
            )
        }
    }

    @Test("a rate-limited window at any percentile is at the limit")
    func rateLimitedAtAnyPercentile() {
        for percent in [0, 50, 99] {
            #expect(StatusDerivation.statusItem(
                connection: .connected,
                reading: reading(monthly: percent, monthlyStatus: .rateLimited),
                now: now
            ) == .limit)
        }
    }

    @Test("near limit applies only to the monthly window")
    func nearLimitIsMonthlyOnly() {
        #expect(StatusDerivation.statusItem(
            connection: .connected,
            reading: reading(rolling: 90),
            now: now
        ) == .none)
        #expect(StatusDerivation.statusItem(
            connection: .connected,
            reading: reading(weekly: 90),
            now: now
        ) == .none)
        #expect(StatusDerivation.statusItem(
            connection: .connected,
            reading: reading(monthly: 90),
            now: now
        ) == .nearLimit)
    }

    @Test("the status item, header, notices, and rows share one vocabulary")
    func stateCopyIsConsistent() {
        let cases: [(ConnectionState, MeterReading, String, String)] = [
            (.rejected, reading(monthly: 51), "key rejected", "Key rejected"),
            (.connected, reading(monthly: 100), "at limit", "At limit"),
            (.noUsageAccess, reading(monthly: 51), "no usage access", "No usage access"),
            (.connected, reading(age: 20 * 60), "stale", "Stale"),
            (.offline, reading(monthly: 51), "offline", "Offline"),
            (.connected, reading(monthly: 90), "near limit", "Near limit")
        ]

        for (connection, reading, word, title) in cases {
            let presentation = StatusDerivation.statusItemPresentation(
                connection: connection,
                reading: reading,
                now: now
            )
            #expect(presentation.word == word)
            #expect(
                presentation.accessibilityLabel
                    == "GoScope, \(word). Opens GoScope."
            )
            #expect(
                StatusDerivation.header(
                    connection: connection,
                    reading: reading,
                    isRefreshing: false,
                    now: now
                ).word == title
            )
        }

        let rejected = ConnectionNotice.derive(connection: .rejected, keySuffix: "1234")
        #expect(rejected?.title == "Key rejected")
        #expect(
            rejected?.title
                == StatusDerivation.header(
                    connection: .rejected,
                    reading: reading(monthly: 51),
                    isRefreshing: false,
                    now: now
                ).word
        )

        let noAccess = ConnectionNotice.derive(connection: .noUsageAccess, keySuffix: "1234")
        #expect(noAccess?.title == "No usage access")
        #expect(
            noAccess?.title
                == StatusDerivation.header(
                    connection: .noUsageAccess,
                    reading: reading(monthly: 51),
                    isRefreshing: false,
                    now: now
                ).word
        )

        let limit = LimitNotice.derive(reading: reading(monthly: 100), now: now)
        #expect(limit?.title == "At limit")
        #expect(
            limit?.title
                == StatusDerivation.header(
                    connection: .connected,
                    reading: reading(monthly: 100),
                    isRefreshing: false,
                    now: now
                ).word
        )

        let nearRow = MeterRowDisplay(
            window: .monthly,
            usage: Builders.window(percent: 90)
        )
        #expect(nearRow.attentionWord == "Near limit")
        #expect(
            nearRow.attentionWord
                == StatusDerivation.header(
                    connection: .connected,
                    reading: reading(monthly: 90),
                    isRefreshing: false,
                    now: now
                ).word
        )
    }
}
