import Foundation
import Testing
import GoScopeTestSupport
@testable import GoScopeCore

@Suite("Monthly forecast")
struct MonthlyForecastTests {
    private let utc = TimeZone(identifier: "UTC")!
    private let freshness = PresentationFixtures.freshnessUTC

    private func date(_ value: String) -> Date {
        PresentationFixtures.date(value)
    }

    private var resetsAt: Date {
        date("2026-12-20T00:00:00Z")
    }

    private func reading(
        _ instant: String,
        _ percent: Int,
        resetsAt: Date? = nil
    ) -> MeterReading {
        Builders.reading(
            observedAt: date(instant),
            rolling: Builders.window(percent: 99, resetsAt: date("2026-12-08T06:00:00Z")),
            weekly: Builders.window(percent: 88, resetsAt: date("2026-12-10T00:00:00Z")),
            monthly: Builders.window(percent: percent, resetsAt: resetsAt ?? self.resetsAt)
        )
    }

    private func state(_ readings: [MeterReading], now: Date) -> MonthlyForecastState {
        MonthlyForecastEngine.evaluate(readings: readings, now: now, timeZone: utc)
    }

    private func display(_ readings: [MeterReading], now: Date) -> MonthlyForecastDisplay {
        MonthlyForecastDisplay.derive(state(readings, now: now), now: now, freshnessFormat: freshness)
    }

    // MARK: Warm-up

    @Test("warm-up needs twelve hours in the current segment")
    func warmUpNeedsTwelveHours() {
        let readings = [
            reading("2026-12-07T12:00:00Z", 10),
            reading("2026-12-07T15:00:00Z", 12),
            reading("2026-12-07T18:00:00Z", 15)
        ]
        let display = display(readings, now: date("2026-12-07T18:00:00Z"))

        #expect(state(readings, now: date("2026-12-07T18:00:00Z")) == .notEnoughHistory)
        #expect(display.state == .warmUp)
        #expect(display.headline == "Not enough history yet")
        #expect(display.annotation == "Needs 12 hours and 3 increases")
        #expect(display.confidence == nil)
        #expect(display.outlinedCells.isEmpty)
    }

    @Test("warm-up needs at least three increases, not just elapsed time")
    func warmUpNeedsThreeIncreases() {
        let readings = [
            reading("2026-12-07T00:00:00Z", 10),
            reading("2026-12-07T06:00:00Z", 15),
            reading("2026-12-07T09:00:00Z", 15),
            reading("2026-12-07T13:00:00Z", 20)
        ]

        #expect(state(readings, now: date("2026-12-07T13:00:00Z")) == .notEnoughHistory)
    }

    @Test("a reset starts a new segment, so an old warm segment cannot project")
    func resetStartsNewSegment() {
        let oldReset = date("2026-12-10T00:00:00Z")
        let readings = [
            reading("2026-12-06T00:00:00Z", 10, resetsAt: oldReset),
            reading("2026-12-07T00:00:00Z", 20, resetsAt: oldReset),
            reading("2026-12-08T00:00:00Z", 30, resetsAt: oldReset),
            reading("2026-12-11T00:00:00Z", 1)
        ]

        #expect(
            state(readings, now: date("2026-12-11T00:00:00Z")) == .notEnoughHistory
        )
    }

    @Test("a passed reset waits instead of carrying the old projection forward")
    func passedResetWaits() {
        let readings = [
            reading("2026-12-06T00:00:00Z", 20),
            reading("2026-12-07T00:00:00Z", 25),
            reading("2026-12-08T00:00:00Z", 30)
        ]

        let display = display(readings, now: resetsAt)
        #expect(state(readings, now: resetsAt) == .waiting)
        #expect(display.state == .waiting)
        #expect(display.headline == "Waiting for the new month")
        #expect(display.confidence == nil)
    }

    @Test("at limit suppresses the projection")
    func atLimitSuppressesProjection() {
        let readings = [
            reading("2026-12-06T00:00:00Z", 90),
            reading("2026-12-07T00:00:00Z", 95),
            reading("2026-12-08T00:00:00Z", 100)
        ]

        let display = display(readings, now: date("2026-12-08T00:00:00Z"))
        #expect(state(readings, now: date("2026-12-08T00:00:00Z")) == .atLimit)
        #expect(display.state == .atLimit)
        #expect(display.headline == "Monthly allowance used up")
        #expect(display.outlinedCells.isEmpty)
    }

    // MARK: Pacing and projection

    @Test("point pace uses the whole young segment and the projection is capped at 100%")
    func pointPaceAndCap() {
        let readings = [
            reading("2026-12-08T00:00:00Z", 10),
            reading("2026-12-08T04:00:00Z", 15),
            reading("2026-12-08T08:00:00Z", 20),
            reading("2026-12-08T12:00:00Z", 25)
        ]

        guard case .ready(let estimate) = state(readings, now: date("2026-12-08T12:00:00Z")) else {
            Issue.record("Expected a ready forecast.")
            return
        }
        #expect(estimate.pacePerDay == 30)
        #expect(estimate.projected == .value(100))
        #expect(estimate.range == nil)
        #expect(estimate.confidence == .low)
    }

    @Test("the range spreads slow and fast daily samples over the remaining window")
    func rangeUsesDailySamples() {
        let readings = [
            reading("2026-12-06T00:00:00Z", 18),
            reading("2026-12-06T12:00:00Z", 20),
            reading("2026-12-07T00:00:00Z", 25),
            reading("2026-12-08T00:00:00Z", 33)
        ]

        guard case .ready(let estimate) = state(readings, now: date("2026-12-08T00:00:00Z")) else {
            Issue.record("Expected a ready forecast.")
            return
        }
        // Slow 5%/day → 93% → 95%; fast 8%/day → 129% → 100%.
        #expect(estimate.range == ForecastRange(slow: .value(95), fast: .value(100)))
        #expect(estimate.confidence == .medium)

        let display = display(readings, now: date("2026-12-08T00:00:00Z"))
        #expect(display.headline == "At reset 95–100%")
        #expect(display.outlinedCells == [19])
        #expect(display.annotation == "Medium confidence")
    }

    @Test("a gap between observed days does not manufacture a daily sample")
    func gapDaysDoNotManufactureSamples() {
        let readings = [
            reading("2026-12-05T00:00:00Z", 5),
            reading("2026-12-06T00:00:00Z", 10),
            reading("2026-12-08T00:00:00Z", 30),
            reading("2026-12-09T00:00:00Z", 35)
        ]

        guard case .ready(let estimate) = state(readings, now: date("2026-12-09T00:00:00Z")) else {
            Issue.record("Expected a ready forecast.")
            return
        }
        // Only Dec 6 follows an observed day; the Dec 8 jump spans a gap and
        // cannot be attributed to one day. Pace 5%/day → 90%.
        #expect(estimate.pacePerDay == 5)
        #expect(estimate.range == nil)
        #expect(estimate.projected == .value(90))
    }

    @Test("idle days are excluded from the daily samples")
    func idleDaysAreExcluded() {
        let readings = [
            reading("2026-12-06T00:00:00Z", 10),
            reading("2026-12-06T12:00:00Z", 15),
            reading("2026-12-07T00:00:00Z", 25),
            reading("2026-12-08T00:00:00Z", 25),
            reading("2026-12-09T00:00:00Z", 35)
        ]

        guard case .ready(let estimate) = state(readings, now: date("2026-12-09T00:00:00Z")) else {
            Issue.record("Expected a ready forecast.")
            return
        }
        // Dec 8 used nothing, so it is not a 0%/day sample. The only daily
        // sample equals the 10%/day pace, so the range collapses.
        #expect(estimate.pacePerDay == 10)
        #expect(estimate.range == nil)
        #expect(estimate.confidence == .medium)
    }

    @Test("a range that rounds to one cell is omitted and the point projection stands")
    func collapsedRangeIsOmitted() {
        let readings = [
            reading("2026-12-06T00:00:00Z", 18),
            reading("2026-12-06T12:00:00Z", 20),
            reading("2026-12-07T00:00:00Z", 25),
            reading("2026-12-08T00:00:00Z", 30)
        ]

        let display = display(readings, now: date("2026-12-08T00:00:00Z"))
        #expect(display.headline == "At reset 90%")
        #expect(display.outlinedCells == [17])
    }

    // MARK: Rounding and copy

    @Test("five-percent rounding keeps 100 exact and states below-five in words")
    func fivePercentRounding() {
        #expect(ForecastPercent.rounded(0) == .underFive)
        #expect(ForecastPercent.rounded(4.9) == .underFive)
        #expect(ForecastPercent.rounded(5) == .value(5))
        #expect(ForecastPercent.rounded(42.4) == .value(40))
        #expect(ForecastPercent.rounded(42.5) == .value(45))
        #expect(ForecastPercent.rounded(99) == .value(100))
        #expect(ForecastPercent.rounded(100) == .value(100))
        #expect(ForecastPercent.rounded(140) == .value(100))
    }

    @Test("a projection below five percent reads under 5%")
    func underFiveCopy() {
        let earlyReset = date("2026-12-04T06:00:00Z")
        let readings = [
            reading("2026-12-01T00:00:00Z", 1, resetsAt: earlyReset),
            reading("2026-12-02T00:00:00Z", 2, resetsAt: earlyReset),
            reading("2026-12-03T00:00:00Z", 3, resetsAt: earlyReset),
            reading("2026-12-04T00:00:00Z", 4, resetsAt: earlyReset)
        ]

        let display = display(readings, now: date("2026-12-04T00:00:00Z"))
        #expect(display.headline == "At reset under 5%")
        #expect(display.outlinedCells == [0])
    }

    // MARK: Confidence

    @Test("fewer than three observed days is low confidence")
    func lowConfidenceFewDays() {
        let readings = [
            reading("2026-12-06T00:00:00Z", 10),
            reading("2026-12-06T08:00:00Z", 12),
            reading("2026-12-06T16:00:00Z", 15),
            reading("2026-12-07T00:00:00Z", 17)
        ]

        guard case .ready(let estimate) = state(readings, now: date("2026-12-07T00:00:00Z")) else {
            Issue.record("Expected a ready forecast.")
            return
        }
        #expect(estimate.observedDays == 2)
        #expect(estimate.confidence == .low)
    }

    @Test("three days with a narrow spread is medium confidence")
    func mediumConfidence() {
        let readings = [
            reading("2026-12-06T00:00:00Z", 18),
            reading("2026-12-06T12:00:00Z", 20),
            reading("2026-12-07T00:00:00Z", 25),
            reading("2026-12-08T00:00:00Z", 33)
        ]

        guard case .ready(let estimate) = state(readings, now: date("2026-12-08T00:00:00Z")) else {
            Issue.record("Expected a ready forecast.")
            return
        }
        #expect(estimate.confidence == .medium)
    }

    @Test("a spread of three times or more is low confidence")
    func lowConfidenceWideSpread() {
        let readings = [
            reading("2026-12-06T00:00:00Z", 10),
            reading("2026-12-06T02:00:00Z", 15),
            reading("2026-12-07T00:00:00Z", 30),
            reading("2026-12-08T00:00:00Z", 35)
        ]

        guard case .ready(let estimate) = state(readings, now: date("2026-12-08T00:00:00Z")) else {
            Issue.record("Expected a ready forecast.")
            return
        }
        #expect(estimate.confidence == .low)
    }

    @Test("a zero slow sample forces low confidence")
    func zeroSlowSampleForcesLow() {
        let readings = [
            reading("2026-12-06T00:00:00Z", 10),
            reading("2026-12-06T12:00:00Z", 12),
            reading("2026-12-06T18:00:00Z", 16),
            reading("2026-12-07T00:00:00Z", 20),
            reading("2026-12-08T00:00:00Z", 20)
        ]

        guard case .ready(let estimate) = state(readings, now: date("2026-12-08T00:00:00Z")) else {
            Issue.record("Expected a ready forecast.")
            return
        }
        // The trailing day is flat, so its pace is 0, which forces Low.
        #expect(estimate.pacePerDay == 0)
        #expect(estimate.confidence == .low)
    }

    @Test("exactly ten observed days with a narrow spread is high confidence")
    func tenObservedDaysIsHigh() {
        let readings = (0...9).map { offset in
            reading(
                String(format: "2026-12-%02dT00:00:00Z", 6 + offset),
                20 + offset * 2
            )
        }

        guard case .ready(let estimate) = state(readings, now: date("2026-12-15T00:00:00Z")) else {
            Issue.record("Expected a ready forecast.")
            return
        }
        #expect(estimate.observedDays == 10)
        #expect(estimate.confidence == .high)
    }

    @Test("ten observed days with a narrow spread is high confidence")
    func highConfidence() {
        let readings = (0...10).map { offset in
            reading(
                String(format: "2026-12-%02dT00:00:00Z", 6 + offset),
                20 + offset * 2
            )
        }

        guard case .ready(let estimate) = state(readings, now: date("2026-12-16T00:00:00Z")) else {
            Issue.record("Expected a ready forecast.")
            return
        }
        #expect(estimate.observedDays == 11)
        #expect(estimate.confidence == .high)
    }

    @Test("a stale reading keeps the last range but forces low confidence and an as-of time")
    func staleForcesLow() {
        let readings = (0...10).map { offset in
            reading(
                String(format: "2026-12-%02dT00:00:00Z", 6 + offset),
                20 + offset * 2
            )
        }
        let now = date("2026-12-16T01:00:00Z")

        guard case .ready(let estimate) = state(readings, now: now) else {
            Issue.record("Expected a ready forecast.")
            return
        }
        #expect(estimate.isStale)
        #expect(estimate.confidence == .low)

        let display = MonthlyForecastDisplay.derive(
            state(readings, now: now),
            now: now,
            freshnessFormat: freshness
        )
        #expect(display.state == .stale)
        #expect(display.headline.hasPrefix("At reset "))
        #expect(display.annotation == "As of 00:00 · Low confidence")
        #expect(display.summary.contains("As of 00:00"))
        #expect(display.summary.contains("Low confidence"))
    }

    // MARK: Scope

    @Test("weekly and five-hour values never enter the forecast")
    func otherWindowsDoNotEnter() {
        let calm = [
            Builders.reading(
                observedAt: date("2026-12-06T00:00:00Z"),
                rolling: Builders.window(percent: 1),
                weekly: Builders.window(percent: 1),
                monthly: Builders.window(percent: 20, resetsAt: resetsAt)
            ),
            Builders.reading(
                observedAt: date("2026-12-07T00:00:00Z"),
                rolling: Builders.window(percent: 1),
                weekly: Builders.window(percent: 1),
                monthly: Builders.window(percent: 25, resetsAt: resetsAt)
            ),
            Builders.reading(
                observedAt: date("2026-12-08T00:00:00Z"),
                rolling: Builders.window(percent: 1),
                weekly: Builders.window(percent: 1),
                monthly: Builders.window(percent: 30, resetsAt: resetsAt)
            )
        ]
        let loud = calm.map { reading in
            Builders.reading(
                observedAt: reading.observedAt,
                rolling: Builders.window(percent: 100, status: .rateLimited),
                weekly: Builders.window(percent: 100, status: .rateLimited),
                monthly: reading.monthly
            )
        }

        let now = date("2026-12-08T00:00:00Z")
        #expect(state(calm, now: now) == state(loud, now: now))
        let display = display(loud, now: now)
        #expect(!display.headline.contains("week"))
        #expect(!display.headline.contains("5 hr"))
    }

    @Test("no forecast copy names a date or a time-to-limit")
    func neverNamesADate() {
        let readings = [
            reading("2026-12-06T00:00:00Z", 18),
            reading("2026-12-06T12:00:00Z", 20),
            reading("2026-12-07T00:00:00Z", 25),
            reading("2026-12-08T00:00:00Z", 33)
        ]
        let display = display(readings, now: date("2026-12-08T00:00:00Z"))

        #expect(!display.headline.contains("2026"))
        #expect(!display.headline.contains("Dec"))
        #expect(!display.headline.lowercased().contains("days"))
        #expect(!display.detail.lowercased().contains("days"))
    }
}
