import Foundation
import Testing
import GoScopeTestSupport
@testable import GoScopeCore

@Suite("Meter freshness and header")
struct FreshnessTests {
    private let utc = FreshnessFormat(
        timeZone: TimeZone(identifier: "UTC")!,
        locale: Locale(identifier: "en_US")
    )
    private let now = ISO8601DateFormatter().date(from: "2026-12-06T12:00:00Z")!

    private func date(_ value: String) -> Date {
        ISO8601DateFormatter().date(from: value)!
    }

    private func reading(age: TimeInterval, monthly: Int = 51) -> MeterReading {
        Builders.reading(
            observedAt: now.addingTimeInterval(-age),
            monthly: Builders.window(percent: monthly)
        )
    }

    private func header(
        connection: ConnectionState = .connected,
        reading: MeterReading?,
        isRefreshing: Bool = false
    ) -> MeterHeaderDisplay {
        StatusDerivation.header(
            connection: connection,
            reading: reading,
            isRefreshing: isRefreshing,
            now: now,
            format: utc
        )
    }

    // MARK: Formatting

    @Test("same-day freshness stays relative from minutes to hours")
    func sameDayFreshness() {
        #expect(utc.text(observedAt: now.addingTimeInterval(-30), now: now) == "Updated just now")
        #expect(utc.text(observedAt: now.addingTimeInterval(-120), now: now) == "Updated 2 min ago")
        #expect(utc.text(observedAt: now.addingTimeInterval(-59 * 60), now: now) == "Updated 59 min ago")
        #expect(utc.text(observedAt: now.addingTimeInterval(-60 * 60), now: now) == "Updated 1 hr ago")
        #expect(utc.text(observedAt: now.addingTimeInterval(-3 * 60 * 60), now: now) == "Updated 3 hr ago")
    }

    @Test("a reading from an earlier day shows its date even when recent")
    func olderDayShowsDate() {
        #expect(
            utc.text(observedAt: date("2026-12-05T23:59:00Z"), now: now)
                == "Updated Dec 5, 23:59"
        )
        #expect(
            utc.text(observedAt: date("2026-12-06T00:00:00Z"), now: now)
                == "Updated 12 hr ago"
        )
    }

    @Test("a clock behind the reading never shows a negative age")
    func futureFreshnessClamps() {
        #expect(utc.text(observedAt: now.addingTimeInterval(30), now: now) == "Updated just now")
    }

    // MARK: Header

    @Test("a fresh connected reading is green with relative freshness")
    func freshHeader() {
        let display = header(reading: reading(age: 120))

        #expect(display.word == nil)
        #expect(display.freshness == "Updated 2 min ago")
        #expect(display.tone == nil)
        #expect(display.isFresh)
        #expect(display.text == "Updated 2 min ago")
        #expect(display.accessibilityLabel == "Updated 2 min ago")
    }

    @Test("stale begins at fifteen minutes and takes amber")
    func staleBoundaryHeader() {
        let justUnder = header(reading: reading(age: 15 * 60 - 1))
        #expect(justUnder.word == nil)
        #expect(justUnder.isFresh)
        #expect(justUnder.tone == nil)

        let boundary = header(reading: reading(age: 15 * 60))
        #expect(boundary.isFresh == false)
        #expect(boundary.word == "Stale")
        #expect(boundary.freshness == "Updated 15 min ago")
        #expect(boundary.tone == .amber)
        #expect(boundary.text == "Stale · Updated 15 min ago")
    }

    @Test("offline shows while the reading is fresh and stale takes over after fifteen minutes")
    func staleTakesOverOffline() {
        let fresh = header(connection: .offline, reading: reading(age: 5 * 60))
        #expect(fresh.word == "Offline")
        #expect(fresh.tone == .grey)
        #expect(fresh.freshness == "Updated 5 min ago")

        let stale = header(connection: .offline, reading: reading(age: 20 * 60))
        #expect(stale.word == "Stale")
        #expect(stale.tone == .amber)
        #expect(stale.text == "Stale · Updated 20 min ago")
    }

    @Test("an in-flight check names the refresh and keeps the reading's age")
    func refreshingHeader() {
        let refreshing = header(reading: reading(age: 120), isRefreshing: true)
        #expect(refreshing.word == "Refreshing…")
        #expect(refreshing.freshness == "Updated 2 min ago")
        #expect(refreshing.tone == nil)
        #expect(refreshing.text == "Refreshing… · Updated 2 min ago")

        let firstCheck = header(connection: .checking, reading: nil, isRefreshing: true)
        #expect(firstCheck.word == "Checking…")
        #expect(firstCheck.freshness == nil)
        #expect(firstCheck.tone == nil)
    }

    @Test("key and empty states use words and their warning tones")
    func nonMeterStates() {
        #expect(header(connection: .notConnected, reading: nil).word == "Not connected")
        #expect(header(connection: .rejected, reading: nil).tone == .red)
        #expect(header(connection: .rejected, reading: nil).word == "Key rejected")
        #expect(header(connection: .noUsageAccess, reading: nil).tone == .amber)
        #expect(header(connection: .noUsageAccess, reading: nil).word == "No usage access")
        #expect(header(connection: .connected, reading: nil).word == "No readings yet")
        #expect(header(connection: .offline, reading: nil).word == "Offline")
        #expect(header(connection: .offline, reading: nil).tone == .grey)
    }

    @Test("a limit outranks stale, offline, and no access in the header")
    func limitHeaderPrecedence() {
        let staleLimit = header(reading: reading(age: 20 * 60, monthly: 100))
        #expect(staleLimit.word == "At limit")
        #expect(staleLimit.tone == .red)

        #expect(
            header(connection: .offline, reading: reading(age: 5 * 60, monthly: 100)).word
                == "At limit"
        )
        #expect(
            header(connection: .noUsageAccess, reading: reading(age: 5 * 60, monthly: 100)).word
                == "At limit"
        )
        #expect(
            header(connection: .rejected, reading: reading(age: 5 * 60, monthly: 100)).word
                == "Key rejected"
        )
    }

    @Test("near limit gets an amber word in the header")
    func nearLimitHeader() {
        let display = header(reading: reading(age: 120, monthly: 90))
        #expect(display.word == "Near limit")
        #expect(display.tone == .amber)
        #expect(display.text == "Near limit · Updated 2 min ago")
    }

    @Test("key states keep the last reading's age beside the state word")
    func keyStatesKeepFreshness() {
        let rejected = header(connection: .rejected, reading: reading(age: 120))
        #expect(rejected.text == "Key rejected · Updated 2 min ago")
        #expect(rejected.tone == .red)

        let noAccess = header(connection: .noUsageAccess, reading: reading(age: 20 * 60))
        #expect(noAccess.text == "No usage access · Updated 20 min ago")
        #expect(noAccess.tone == .amber)
    }
}
