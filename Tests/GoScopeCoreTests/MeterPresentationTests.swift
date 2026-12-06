import Foundation
import Testing
import GoScopeTestSupport
@testable import GoScopeCore

@Suite("Popover meter presentation")
struct MeterPresentationTests {
    private let tokyo = ResetTimeFormat(
        timeZone: TimeZone(identifier: "Asia/Tokyo")!,
        locale: Locale(identifier: "en_US")
    )
    private let newYork = ResetTimeFormat(
        timeZone: TimeZone(identifier: "America/New_York")!,
        locale: Locale(identifier: "en_US")
    )
    private let utc = ResetTimeFormat(
        timeZone: TimeZone(identifier: "UTC")!,
        locale: Locale(identifier: "en_US")
    )

    private func date(_ value: String) -> Date {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: value)!
    }

    // MARK: Rows

    @Test("rows carry displayed percentages and evenly scaled cells")
    func rowsCarryPercentagesAndCells() {
        let reading = Builders.reading(
            rolling: Builders.window(percent: 34, resetsAt: date("2026-12-07T14:40:00Z")),
            weekly: Builders.window(percent: 40, resetsAt: date("2026-12-07T00:00:00Z")),
            monthly: Builders.window(percent: 51, resetsAt: date("2026-12-13T14:00:00Z"))
        )

        let rows = MeterRowDisplay.rows(for: reading, resetFormat: newYork)

        #expect(rows.map(\.window) == [.rolling, .weekly, .monthly])
        #expect(rows.map(\.percent) == [34, 40, 51])
        #expect(rows.allSatisfy { $0.cells.count == 20 })
        #expect(Array(rows[0].cells.prefix(7)) == [1, 1, 1, 1, 1, 1, 0.8])
        #expect(rows[0].cells.dropFirst(7).allSatisfy { $0 == 0 })
    }

    @Test("a rate-limited window is shown as one hundred percent and a full track")
    func rateLimitedWindowIsFull() {
        let usage = Builders.window(percent: 3, status: .rateLimited)
        let row = MeterRowDisplay(window: .rolling, usage: usage, resetFormat: utc)

        #expect(row.percent == 100)
        #expect(row.isAtLimit)
        #expect(row.cells == Array(repeating: 1, count: 20))
    }

    @Test("the monthly row turns amber at 85 and red at 100", arguments: [
        (84, WarningTone?.none),
        (85, .amber),
        (99, .amber),
        (100, .red)
    ])
    func monthlyAttentionBoundaries(percent: Int, tone: WarningTone?) {
        let row = MeterRowDisplay(
            window: .monthly,
            usage: Builders.window(percent: percent),
            resetFormat: utc
        )
        #expect(row.attentionTone == tone)
    }

    @Test("the monthly attention word pairs with its tone", arguments: [
        (84, String?.none),
        (85, "Near limit"),
        (99, "Near limit"),
        (100, "At limit")
    ])
    func monthlyAttentionWord(percent: Int, word: String?) {
        let row = MeterRowDisplay(
            window: .monthly,
            usage: Builders.window(percent: percent),
            resetFormat: utc
        )
        #expect(row.attentionWord == word)
        if let word {
            #expect(row.accessibilityLabel.contains(word.lowercased()) == true)
        }
    }

    @Test("a rate-limited non-monthly row stays blue and is named by the notice")
    func rateLimitedNonMonthlyRowHasNoAttentionTone() {
        let row = MeterRowDisplay(
            window: .rolling,
            usage: Builders.window(percent: 5, status: .rateLimited),
            resetFormat: utc
        )
        #expect(row.isAtLimit)
        #expect(row.attentionTone == nil)
    }

    @Test("cell fractions clamp at both ends and stay partial in the last cell")
    func cellFractionsClamp() {
        #expect(MeterCells.fractions(percent: 0) == Array(repeating: 0, count: 20))
        #expect(Array(MeterCells.fractions(percent: 7).prefix(3)) == [1, 0.4, 0])
        #expect(MeterCells.fractions(percent: 100) == Array(repeating: 1, count: 20))
        #expect(MeterCells.fractions(percent: 140) == Array(repeating: 1, count: 20))
        #expect(MeterCells.fractions(percent: -10) == Array(repeating: 0, count: 20))
    }

    // MARK: Reset text

    @Test("rolling and monthly resets render in the viewer's local time")
    func resetsUseLocalTime() {
        let instant = date("2026-12-07T14:40:00Z")

        #expect(newYork.text(for: .rolling, resetsAt: instant) == "Resets 09:40")
        #expect(tokyo.text(for: .rolling, resetsAt: instant) == "Resets 23:40")
        #expect(
            newYork.text(for: .monthly, resetsAt: date("2026-12-13T14:00:00Z"))
                == "Resets Sun, Dec 13, 09:00 local"
        )
    }

    @Test("the weekly reset calls out its Monday 00:00 UTC anchor")
    func weeklyResetCallsOutUTCAnchor() {
        let mondayMidnightUTC = date("2026-12-07T00:00:00Z")

        #expect(
            tokyo.text(for: .weekly, resetsAt: mondayMidnightUTC)
                == "Resets Mon 09:00 local · anchor Mon 00:00 UTC"
        )
        #expect(
            utc.text(for: .weekly, resetsAt: mondayMidnightUTC)
                == "Resets Mon 00:00 local · anchor Mon 00:00 UTC"
        )
    }

    @Test("accessibility labels announce each window's percentage and reset")
    func accessibilityLabelAnnouncesPercentageAndReset() {
        let row = MeterRowDisplay(
            window: .weekly,
            usage: Builders.window(percent: 40, resetsAt: date("2026-12-07T00:00:00Z")),
            resetFormat: tokyo
        )

        #expect(
            row.accessibilityLabel
                == "Weekly window, 40 percent used. Resets Mon 09:00 local · anchor Mon 00:00 UTC."
        )
    }

    // MARK: Empty and checking states

    @Test("no key shows plain-language copy with an Add Key action")
    func noKeyState() {
        let content = PopoverMeterContent.derive(
            connection: .notConnected,
            reading: nil,
            now: Builders.defaultDate
        )

        guard case .noKey(let message) = content else {
            Issue.record("Expected the no-key state, got \(content).")
            return
        }
        #expect(message.title == "No key")
        #expect(message.detail.contains("read-only key"))
        #expect(message.action == .addKey)
        #expect(message.action?.title == "Add Key")
    }

    @Test("checking shows progress copy with an Open Settings action")
    func checkingState() {
        let content = PopoverMeterContent.derive(
            connection: .checking,
            reading: nil,
            now: Builders.defaultDate
        )

        guard case .checking(let message) = content else {
            Issue.record("Expected the checking state, got \(content).")
            return
        }
        #expect(message.title == "Checking…")
        #expect(message.detail == "Trying OpenCode Go.")
        #expect(message.action == .openSettings)
        #expect(message.action?.title == "Open Settings")
    }

    @Test("connected without a reading offers a Refresh action")
    func noReadingsState() {
        let content = PopoverMeterContent.derive(
            connection: .connected,
            reading: nil,
            now: Builders.defaultDate
        )

        guard case .noReadings(let message) = content else {
            Issue.record("Expected the no-readings state, got \(content).")
            return
        }
        #expect(message.title == "No readings yet")
        #expect(message.action == .refresh)
        #expect(message.action?.title == "Refresh")
    }

    @Test("a reading wins over checking so rows replace the placeholder")
    func readingReplacesChecking() {
        let content = PopoverMeterContent.derive(
            connection: .checking,
            reading: Builders.reading(),
            now: Builders.defaultDate,
            resetFormat: utc
        )

        guard case .rows(let rows) = content else {
            Issue.record("Expected rows, got \(content).")
            return
        }
        #expect(rows.count == 3)
        #expect(rows.map(\.percent) == [5, 13, 51])
    }

    @Test("a failed connection keeps its last reading on the meter")
    func failedConnectionKeepsRows() {
        let reading = Builders.reading()
        for connection in [ConnectionState.rejected, .noUsageAccess, .offline] {
            let content = PopoverMeterContent.derive(
                connection: connection,
                reading: reading,
                now: Builders.defaultDate,
                resetFormat: utc
            )

            guard case .rows(let rows) = content else {
                Issue.record("Expected rows for \(connection), got \(content).")
                continue
            }
            #expect(rows.count == 3)
        }
    }

    @Test("connection failures without a reading leave the notice to the view")
    func unavailableWithoutReading() {
        for connection in [ConnectionState.rejected, .noUsageAccess, .offline] {
            #expect(PopoverMeterContent.derive(
                connection: connection,
                reading: nil,
                now: Builders.defaultDate
            ) == .unavailable)
        }
    }

    // MARK: Connection notices

    @Test("rejected keys get red copy, the key suffix, Settings, and the Console")
    func rejectedNotice() {
        let notice = ConnectionNotice.derive(connection: .rejected, keySuffix: "1234")

        #expect(notice?.tone == .red)
        #expect(notice?.title == "Key rejected")
        #expect(notice?.keyEnding == "Key ending 1234")
        #expect(notice?.detail.contains("still here") == true)
        #expect(notice?.links == [.settings, .console])
        #expect(notice?.accessibilityLabel.contains("Key ending 1234") == true)
    }

    @Test("no usage access gets amber copy, the key suffix, Settings, and the Console")
    func noUsageAccessNotice() {
        let notice = ConnectionNotice.derive(connection: .noUsageAccess, keySuffix: "9876")

        #expect(notice?.tone == .amber)
        #expect(notice?.title == "No usage access")
        #expect(notice?.keyEnding == "Key ending 9876")
        #expect(notice?.detail.contains("can’t read Go usage") == true)
        #expect(notice?.links == [.settings, .console])
    }

    @Test("healthy and offline connections have no key notice")
    func healthyConnectionsHaveNoNotice() {
        for connection in [ConnectionState.notConnected, .checking, .connected, .offline] {
            #expect(ConnectionNotice.derive(connection: connection, keySuffix: "1234") == nil)
        }
        #expect(ConnectionNotice.derive(connection: .rejected, keySuffix: nil)?.keyEnding == nil)
    }

    // MARK: At-limit state

    @Test("no limit notice below one hundred percent or without a reading")
    func noLimitNoticeBelowLimit() {
        #expect(LimitNotice.derive(reading: nil, now: Builders.defaultDate) == nil)
        #expect(LimitNotice.derive(
            reading: Builders.reading(monthly: Builders.window(percent: 99)),
            now: Builders.defaultDate
        ) == nil)
    }

    @Test("the monthly limit names the monthly window")
    func monthlyLimitNotice() {
        let notice = LimitNotice.derive(
            reading: Builders.reading(monthly: Builders.window(percent: 100)),
            now: Builders.defaultDate
        )

        #expect(notice?.title == "At limit")
        #expect(notice?.windows == [.monthly])
        #expect(notice?.detail.contains("monthly window") == true)
        #expect(notice?.detail.contains("refused") == true)
    }

    @Test("rate-limited windows are named even below one hundred percent")
    func rateLimitedWindowsAreNamed() {
        let notice = LimitNotice.derive(
            reading: Builders.reading(
                rolling: Builders.window(percent: 5, status: .rateLimited),
                monthly: Builders.window(percent: 40, status: .rateLimited)
            ),
            now: Builders.defaultDate
        )

        #expect(notice?.windows == [.rolling, .monthly])
        #expect(notice?.detail.contains("5-hour and monthly") == true)
    }

    @Test("all three windows at their limits use the collective copy")
    func allWindowsAtLimit() {
        let notice = LimitNotice.derive(
            reading: Builders.reading(
                rolling: Builders.window(percent: 100),
                weekly: Builders.window(percent: 100),
                monthly: Builders.window(percent: 100)
            ),
            now: Builders.defaultDate
        )

        #expect(notice?.windows == UsageWindow.allCases)
        #expect(notice?.detail.hasPrefix("All three windows") == true)
    }

    @Test("a reading at a limit suppresses the forecast placeholder")
    func limitSuppressesForecast() {
        let limited = PopoverMeterContent.derive(
            connection: .connected,
            reading: Builders.reading(monthly: Builders.window(percent: 100)),
            now: Builders.defaultDate,
            resetFormat: utc
        )

        guard case .atLimit(let notice, let rows) = limited else {
            Issue.record("Expected the at-limit state, got \(limited).")
            return
        }
        #expect(notice.windows == [.monthly])
        #expect(rows.count == 3)

        let below = PopoverMeterContent.derive(
            connection: .connected,
            reading: Builders.reading(monthly: Builders.window(percent: 99)),
            now: Builders.defaultDate,
            resetFormat: utc
        )
        guard case .rows = below else {
            Issue.record("Expected rows below the limit, got \(below).")
            return
        }
    }

    @Test("a rejected key outranks a limit in the popover")
    func rejectedKeySuppressesLimit() {
        let content = PopoverMeterContent.derive(
            connection: .rejected,
            reading: Builders.reading(monthly: Builders.window(percent: 100)),
            now: Builders.defaultDate,
            resetFormat: utc
        )

        guard case .rows = content else {
            Issue.record("Expected rows, got \(content).")
            return
        }
    }

    @Test("a limit outranks no access and offline in the popover")
    func limitOutranksNoAccessAndOffline() {
        for connection in [ConnectionState.noUsageAccess, .offline] {
            let content = PopoverMeterContent.derive(
                connection: connection,
                reading: Builders.reading(monthly: Builders.window(percent: 100)),
                now: Builders.defaultDate,
                resetFormat: utc
            )

            guard case .atLimit = content else {
                Issue.record("Expected the at-limit state for \(connection), got \(content).")
                continue
            }
        }
    }

    @Test("a stale reading qualifies the at-limit claim with its age")
    func staleLimitNoticeIsQualified() {
        let observedAt = Builders.defaultDate.addingTimeInterval(-20 * 60)
        let notice = LimitNotice.derive(
            reading: Builders.reading(
                observedAt: observedAt,
                monthly: Builders.window(percent: 100)
            ),
            now: Builders.defaultDate,
            format: FreshnessFormat(
                timeZone: TimeZone(identifier: "UTC")!,
                locale: Locale(identifier: "en_US")
            )
        )

        #expect(notice?.freshness?.hasPrefix("As of ") == true)
        #expect(notice?.detail.hasPrefix("As of ") == true)
    }
}
