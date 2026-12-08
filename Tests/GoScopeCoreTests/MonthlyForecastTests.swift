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

    private var nextReset: Date {
        date("2027-01-05T00:00:00Z")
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

    private func series(_ percents: [Int], from day: String) -> [MeterReading] {
        Builders.monthlySeries(percents, from: day, resetsAt: resetsAt)
    }

    private func state(
        _ readings: [MeterReading],
        now: Date,
        anchor: ForecastPeriodAnchor? = nil
    ) -> MonthlyForecastState {
        MonthlyForecastEngine.evaluate(
            readings: readings,
            now: now,
            timeZone: utc,
            periodAnchor: anchor
        )
    }

    private func display(
        _ readings: [MeterReading],
        now: Date,
        anchor: ForecastPeriodAnchor? = nil
    ) -> MonthlyForecastDisplay {
        MonthlyForecastDisplay.derive(
            state(readings, now: now, anchor: anchor),
            now: now,
            freshnessFormat: freshness
        )
    }

    private func isClose(_ value: Double, _ expected: Double) -> Bool {
        abs(value - expected) < 0.001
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

    // MARK: Average and projection

    @Test("the previous segment pins the period start, so the Average runs from the reset")
    func previousSegmentPinsPeriodStart() {
        let readings = [
            reading("2026-12-04T00:00:00Z", 90, resetsAt: date("2026-12-05T00:00:00Z")),
            reading("2026-12-05T00:00:00Z", 1, resetsAt: nextReset),
            reading("2026-12-06T00:00:00Z", 2, resetsAt: nextReset),
            reading("2026-12-07T00:00:00Z", 3, resetsAt: nextReset),
            reading("2026-12-08T00:00:00Z", 4, resetsAt: nextReset)
        ]

        guard case .ready(let estimate) = state(
            readings,
            now: date("2026-12-08T00:00:00Z")
        ) else {
            Issue.record("Expected a ready forecast.")
            return
        }

        // 4% in three days from the Dec 5 reset, then 28 days to Jan 5.
        #expect(estimate.averageBasis == .periodStart(date("2026-12-05T00:00:00Z")))
        #expect(isClose(estimate.averagePerDay, 4.0 / 3.0))
        #expect(isClose(estimate.last24hPerDay, 1))
        #expect(isClose(estimate.projectedPercent, 4 + (4.0 / 3.0) * 28))
        #expect(estimate.range?.glanceText == "30–40%")

        let display = display(readings, now: date("2026-12-08T00:00:00Z"))
        #expect(display.headline == "At reset 30–40%")
        #expect(display.outlinedCells == [6, 7])
        #expect(display.annotation == "Medium confidence")
    }

    @Test("without a pinned start the Average begins at the first reading")
    func averageBeginsAtFirstReading() {
        let readings = series([20, 25, 33], from: "2026-12-06")

        guard case .ready(let estimate) = state(
            readings,
            now: date("2026-12-08T00:00:00Z")
        ) else {
            Issue.record("Expected a ready forecast.")
            return
        }

        // The builder opens at 19%, then 20%; 33% two days later.
        #expect(estimate.averageBasis == .firstReading(date("2026-12-06T00:00:00Z")))
        #expect(isClose(estimate.averagePerDay, 7))
        #expect(isClose(estimate.last24hPerDay, 8))
        #expect(isClose(estimate.projectedPercent, 117))
        #expect(isClose(estimate.range?.slow ?? 0, 93))
        #expect(isClose(estimate.range?.fast ?? 0, 129))

        let display = display(readings, now: date("2026-12-08T00:00:00Z"))
        #expect(display.headline == "At reset 95% to 100%+")
        #expect(display.outlinedCells == [19])
        #expect(display.annotation == "Medium confidence")
    }

    @Test("a captured anchor supplies the period start after the old reading is pruned")
    func capturedAnchorSuppliesPeriodStart() {
        let readings = [
            reading("2026-12-06T00:00:00Z", 8, resetsAt: nextReset),
            reading("2026-12-07T00:00:00Z", 10, resetsAt: nextReset),
            reading("2026-12-08T00:00:00Z", 12, resetsAt: nextReset),
            reading("2026-12-09T00:00:00Z", 14, resetsAt: nextReset)
        ]
        let anchor = ForecastPeriodAnchor(
            start: date("2026-12-05T00:00:00Z"),
            resetsAt: nextReset
        )

        guard case .ready(let estimate) = state(
            readings,
            now: date("2026-12-09T00:00:00Z"),
            anchor: anchor
        ) else {
            Issue.record("Expected a ready forecast.")
            return
        }

        // 14% in four days from the Dec 5 reset, then 27 days to Jan 5.
        #expect(estimate.averageBasis == .periodStart(date("2026-12-05T00:00:00Z")))
        #expect(isClose(estimate.averagePerDay, 3.5))
        #expect(isClose(estimate.projectedPercent, 14 + 3.5 * 27))

        let display = display(
            readings,
            now: date("2026-12-09T00:00:00Z"),
            anchor: anchor
        )
        #expect(display.headline == "At reset 70% to 100%+")
    }

    @Test("an anchor from an older reset is ignored")
    func staleAnchorIsIgnored() {
        let readings = [
            reading("2026-12-06T00:00:00Z", 8, resetsAt: nextReset),
            reading("2026-12-07T00:00:00Z", 10, resetsAt: nextReset),
            reading("2026-12-08T00:00:00Z", 12, resetsAt: nextReset),
            reading("2026-12-09T00:00:00Z", 14, resetsAt: nextReset)
        ]
        let stale = ForecastPeriodAnchor(
            start: date("2026-12-05T00:00:00Z"),
            resetsAt: resetsAt
        )

        guard case .ready(let estimate) = state(
            readings,
            now: date("2026-12-09T00:00:00Z"),
            anchor: stale
        ) else {
            Issue.record("Expected a ready forecast.")
            return
        }

        #expect(estimate.averageBasis == .firstReading(date("2026-12-06T00:00:00Z")))
        #expect(isClose(estimate.averagePerDay, 2))
        #expect(isClose(estimate.projectedPercent, 68))
    }

    @Test("a start from before a missed period does not pin the Average")
    func missedPeriodFallsBackToFirstReading() {
        let readings = [
            reading("2026-11-04T23:00:00Z", 90, resetsAt: date("2026-11-05T00:00:00Z")),
            reading("2026-12-06T00:00:00Z", 5, resetsAt: nextReset),
            reading("2026-12-06T12:00:00Z", 7, resetsAt: nextReset),
            reading("2026-12-07T00:00:00Z", 9, resetsAt: nextReset),
            reading("2026-12-07T12:00:00Z", 11, resetsAt: nextReset)
        ]

        guard case .ready(let estimate) = state(
            readings,
            now: date("2026-12-07T12:00:00Z")
        ) else {
            Issue.record("Expected a ready forecast.")
            return
        }

        // The Nov 5 reset is 61 days before Jan 5, so it belongs to a segment
        // the app missed; the Average runs from the first observed reading.
        #expect(estimate.averageBasis == .firstReading(date("2026-12-06T00:00:00Z")))
        #expect(isClose(estimate.averagePerDay, 4))
        #expect(isClose(estimate.projectedPercent, 125))
    }

    @Test("the projection is not capped and the glance copy clamps at 100%+")
    func uncappedProjection() {
        let readings = [
            reading("2026-12-08T00:00:00Z", 10),
            reading("2026-12-08T04:00:00Z", 15),
            reading("2026-12-08T08:00:00Z", 20),
            reading("2026-12-08T12:00:00Z", 25)
        ]

        guard case .ready(let estimate) = state(
            readings,
            now: date("2026-12-08T12:00:00Z")
        ) else {
            Issue.record("Expected a ready forecast.")
            return
        }
        // 15% in half a day, then 11.5 days to Dec 20.
        #expect(isClose(estimate.averagePerDay, 30))
        #expect(isClose(estimate.last24hPerDay, 30))
        #expect(isClose(estimate.projectedPercent, 370))
        #expect(estimate.range == nil)
        #expect(estimate.confidence == .low)

        let display = display(readings, now: date("2026-12-08T12:00:00Z"))
        #expect(display.headline == "At reset 100%+")
        #expect(display.outlinedCells == [19])
    }

    @Test("the range crosses 100% with the plus copy")
    func rangeCrossesLimit() {
        let readings = series([20, 25, 33], from: "2026-12-06")

        guard case .ready(let estimate) = state(
            readings,
            now: date("2026-12-08T00:00:00Z")
        ) else {
            Issue.record("Expected a ready forecast.")
            return
        }
        #expect(estimate.range?.glanceText == "95% to 100%+")
        #expect(estimate.range?.outlinedCells == [19])
        #expect(estimate.confidence == .medium)
    }

    @Test("a gap between observed days does not manufacture a daily sample")
    func gapDaysDoNotManufactureSamples() {
        let readings = [
            reading("2026-12-05T00:00:00Z", 5),
            reading("2026-12-06T00:00:00Z", 10),
            reading("2026-12-08T00:00:00Z", 30),
            reading("2026-12-09T00:00:00Z", 35)
        ]

        guard case .ready(let estimate) = state(
            readings,
            now: date("2026-12-09T00:00:00Z")
        ) else {
            Issue.record("Expected a ready forecast.")
            return
        }
        // The Dec 8 jump spans a gap and cannot be attributed to one day; the
        // range's fast end is the Average, not 20%/day.
        #expect(isClose(estimate.averagePerDay, 7.5))
        #expect(isClose(estimate.last24hPerDay, 5))
        #expect(isClose(estimate.range?.slow ?? 0, 90))
        #expect(isClose(estimate.range?.fast ?? 0, 117.5))
        #expect(estimate.range?.glanceText == "90% to 100%+")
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

        guard case .ready(let estimate) = state(
            readings,
            now: date("2026-12-09T00:00:00Z")
        ) else {
            Issue.record("Expected a ready forecast.")
            return
        }
        // Dec 8 used nothing, so it is not a 0%/day sample. The slow end is
        // the Average, which is above 100% at reset.
        #expect(isClose(estimate.averagePerDay, 25.0 / 3.0))
        #expect(isClose(estimate.last24hPerDay, 10))
        #expect(isClose(estimate.range?.slow ?? 0, 35 + (25.0 / 3.0) * 11))
        #expect(isClose(estimate.range?.fast ?? 0, 145))
        #expect(estimate.range?.glanceText == nil)
        #expect(estimate.confidence == .medium)
    }

    @Test("a range that rounds to one cell is omitted and the point projection stands")
    func collapsedRangeIsOmitted() {
        let estimate = ForecastEstimate(
            projectedPercent: 90,
            range: ForecastRange(slow: 90, fast: 90),
            confidence: .medium,
            averagePerDay: 5,
            last24hPerDay: 5,
            averageBasis: .firstReading(date("2026-12-06T00:00:00Z")),
            observedDays: 3,
            latestPercent: 30,
            resetsAt: resetsAt,
            observedAt: date("2026-12-08T00:00:00Z"),
            isStale: false
        )

        let display = MonthlyForecastDisplay.derive(
            .ready(estimate),
            now: date("2026-12-08T00:00:00Z"),
            freshnessFormat: freshness
        )
        #expect(display.headline == "At reset 90%")
        #expect(display.outlinedCells == [17])
    }

    // MARK: Rounding and copy

    @Test("the glance range clamps at the meter and omits collapsed cells")
    func rangeGlanceCopy() {
        #expect(ForecastRange(slow: 95, fast: 100).glanceText == "95–100%")
        #expect(ForecastRange(slow: 95, fast: 129).glanceText == "95% to 100%+")
        #expect(ForecastRange(slow: 99, fast: 129).glanceText == nil)
        #expect(ForecastRange(slow: 20, fast: 22).glanceText == nil)
        #expect(ForecastRange(slow: 0.4, fast: 6).glanceText == "under 5% to 5%")
        #expect(ForecastRange(slow: 0.4, fast: 4).glanceText == nil)

        #expect(ForecastRange(slow: 95, fast: 129).outlinedCells == [19])
        #expect(ForecastRange(slow: 65, fast: 80).outlinedCells == [13, 14, 15])
        #expect(ForecastRange(slow: 0.4, fast: 6).outlinedCells == [0])
    }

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
        let readings = series([20, 25, 33], from: "2026-12-06")

        guard case .ready(let estimate) = state(readings, now: date("2026-12-08T00:00:00Z")) else {
            Issue.record("Expected a ready forecast.")
            return
        }
        #expect(estimate.confidence == .medium)
    }

    @Test("a spread of three times or more is low confidence")
    func lowConfidenceWideSpread() {
        let readings = series([15, 30, 35], from: "2026-12-06")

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
        // The trailing day is flat, so Last 24 h is 0, which forces Low.
        #expect(isClose(estimate.last24hPerDay, 0))
        #expect(estimate.confidence == .low)
    }

    @Test("exactly ten observed days with a narrow spread is high confidence")
    func tenObservedDaysIsHigh() {
        let readings = series(Array(stride(from: 20, through: 38, by: 2)), from: "2026-12-06")

        guard case .ready(let estimate) = state(readings, now: date("2026-12-15T00:00:00Z")) else {
            Issue.record("Expected a ready forecast.")
            return
        }
        #expect(estimate.observedDays == 10)
        #expect(estimate.confidence == .high)
    }

    @Test("a stale reading keeps the last range but forces low confidence and an as-of time")
    func staleForcesLow() {
        let readings = series(Array(stride(from: 20, through: 40, by: 2)), from: "2026-12-06")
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
        let readings = series([20, 25, 33], from: "2026-12-06")
        let display = display(readings, now: date("2026-12-08T00:00:00Z"))

        #expect(!display.headline.contains("2026"))
        #expect(!display.headline.contains("Dec"))
        #expect(!display.headline.lowercased().contains("days"))
        #expect(!display.detail.lowercased().contains("days"))
    }
}
