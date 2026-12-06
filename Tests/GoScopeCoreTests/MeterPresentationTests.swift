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
                == "Resets Mon 09:00 local · weekly anchor Mon 00:00 UTC"
        )
        #expect(
            utc.text(for: .weekly, resetsAt: mondayMidnightUTC)
                == "Resets Mon 00:00 local · weekly anchor Mon 00:00 UTC"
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
                == "Weekly window, 40 percent used. Resets Mon 09:00 local · weekly anchor Mon 00:00 UTC."
        )
    }

    // MARK: Empty and checking states

    @Test("no key shows plain-language copy with an Add Key action")
    func noKeyState() {
        let content = PopoverMeterContent.derive(connection: .notConnected, reading: nil)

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
        let content = PopoverMeterContent.derive(connection: .checking, reading: nil)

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
        let content = PopoverMeterContent.derive(connection: .connected, reading: nil)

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
        #expect(PopoverMeterContent.derive(connection: .rejected, reading: nil) == .unavailable)
        #expect(PopoverMeterContent.derive(connection: .noUsageAccess, reading: nil) == .unavailable)
        #expect(PopoverMeterContent.derive(connection: .offline, reading: nil) == .unavailable)
    }
}
