import Foundation
import Testing
import GoScopeTestSupport
@testable import GoScopeCore

@Suite("Forecast page presentation")
struct ForecastPresentationTests {
    private var utc: ResetTimeFormat { PresentationFixtures.utc }
    private var freshness: FreshnessFormat { PresentationFixtures.freshnessUTC }
    private var timeZone: TimeZone { TimeZone(identifier: "UTC")! }

    private func date(_ value: String) -> Date {
        PresentationFixtures.date(value)
    }

    private func page(
        connection: ConnectionState = .connected,
        readings: [MeterReading],
        reading: MeterReading? = nil,
        now: Date,
        state: MonthlyForecastState? = nil
    ) -> ForecastPagePresentation {
        ForecastPagePresentation.derive(
            connection: connection,
            reading: reading ?? readings.last,
            readings: readings,
            forecastState: state ?? MonthlyForecastEngine.evaluate(
                readings: readings,
                now: now,
                timeZone: timeZone
            ),
            now: now,
            resetFormat: utc,
            freshnessFormat: freshness
        )
    }

    private var reset: Date { date("2026-12-12T00:00:00Z") }

    private var readyReadings: [MeterReading] {
        Builders.monthlySeries([10, 20, 40], from: "2026-12-06", resetsAt: reset)
    }

    private var readyNow: Date { date("2026-12-08T00:00:00Z") }

    // MARK: Ready

    @Test("the page carries a hero, four meta facts, the chart, and the method")
    func readyPage() {
        let presentation = page(readings: readyReadings, now: readyNow)

        #expect(presentation.state == .ready)
        #expect(presentation.title == "Forecasts")
        #expect(presentation.hero?.eyebrow == "Monthly forecast")
        #expect(presentation.hero?.headline == "At reset 80% to 100%+")
        #expect(presentation.hero?.confidence == .medium)
        #expect(presentation.hero?.confidenceWord == "Medium confidence")
        #expect(presentation.hero?.verdict == "At this pace, usage would run out before the monthly reset.")
        #expect(presentation.hero?.resetText == "Resets Sat, Dec 12, 00:00 local")
        #expect(presentation.hero?.daysRemainingText == "4 days left")
        #expect(presentation.hero?.staleAsOf == nil)

        #expect(presentation.meta.map(\.label) == ["Readings", "Observed span", "Last read", "Pace"])
        #expect(presentation.meta.map(\.value) == [
            "4 in this segment",
            "2 days",
            "Updated just now",
            "15.5% / day since first reading · 20% / day last 24 h",
        ])

        #expect(presentation.notice == nil)
        #expect(presentation.explanations.map(\.title) == [
            "What it uses",
            "Why it has a range",
            "What it is not",
        ])
        #expect(presentation.explanations[2].body.contains("never predicts which date"))
        #expect(presentation.accessibilitySummary.contains("At reset 80% to 100%+"))
    }

    @Test("the chart draws observed readings, a dashed projection, a range band, and markers")
    func readyChart() {
        guard let chart = page(readings: readyReadings, now: readyNow).chart else {
            Issue.record("Expected a chart.")
            return
        }

        #expect(chart.observed.count == 4)
        #expect(chart.observed.first?.percent == 9)
        #expect(chart.observed.first?.x == 0)
        #expect(chart.observed.last?.percent == 40)
        #expect(abs((chart.observed.last?.x ?? 0) - 2.0 / 6.0) < 0.0001)

        #expect(chart.projection.count == 2)
        #expect(chart.projection.first?.percent == 40)
        #expect(chart.projection.last?.percent == 102)
        #expect(chart.projection.last?.x == 1)
        #expect(chart.projectionLabel == "100%+")
        #expect(chart.bandSlow.last?.percent == 80)
        #expect(chart.bandFast.last?.percent == 120)
        #expect(chart.yMax == 125)
        #expect(chart.today?.label == "Today")
        #expect(abs((chart.today?.x ?? 0) - 2.0 / 6.0) < 0.0001)
        #expect(chart.reset.x == 1)
        #expect(chart.reset.label == "Reset")
        #expect(chart.accessibilityLabel.contains("4 readings from Dec 6 to Dec 8"))
        #expect(chart.accessibilityLabel.contains("9% to 40%"))
        #expect(chart.accessibilityLabel.contains("Projected 80% to 100%+ at the reset on Dec 12"))
        #expect(chart.accessibilityLabel.contains("Today is Dec 8"))
    }

    @Test("a same-day forecast explains why its range is not ready")
    func rangeNotReady() {
        let now = date("2026-12-06T18:00:00Z")
        let readings = [0, 6, 12, 18].enumerated().map { index, hour in
            Builders.reading(
                observedAt: date("2026-12-06T\(String(format: "%02d", hour)):00:00Z"),
                monthly: Builders.window(percent: 9 + index * 2, resetsAt: reset)
            )
        }

        let presentation = page(readings: readings, now: now)

        #expect(presentation.state == .ready)
        #expect(presentation.hero != nil)
        #expect(presentation.notice?.title == "Range not ready")
        #expect(presentation.chart?.bandSlow.isEmpty == true)
        #expect(presentation.chart?.bandFast.isEmpty == true)
    }

    @Test("a projection at 100 percent is described without naming a date")
    func hundredPercentVerdict() {
        let readings = Builders.monthlySeries([20, 40, 60], from: "2026-12-06", resetsAt: reset)
        let presentation = page(readings: readings, now: readyNow)

        #expect(presentation.hero?.verdict == "At this pace, usage would run out before the monthly reset.")
        #expect(presentation.explanations[2].body.contains("never predicts which date"))
    }

    // MARK: Warm-up and waiting

    @Test("warm-up keeps the observed line but draws no projection or band")
    func warmUpPage() {
        let readings = [
            Builders.reading(
                observedAt: date("2026-12-07T22:00:00Z"),
                monthly: Builders.window(percent: 10, resetsAt: reset)
            ),
            Builders.reading(
                observedAt: date("2026-12-07T23:00:00Z"),
                monthly: Builders.window(percent: 12, resetsAt: reset)
            ),
        ]
        let presentation = page(readings: readings, now: date("2026-12-07T23:00:00Z"))

        #expect(presentation.state == .warmUp)
        #expect(presentation.hero == nil)
        #expect(presentation.notice?.title == "Not enough history yet")
        #expect(presentation.notice?.detail.contains("12 hours") == true)
        #expect(presentation.notice?.detail.contains("three increases") == true)
        #expect(presentation.meta.map(\.label) == ["Readings", "Observed span", "Last read", "Pace"])
        #expect(presentation.meta[0].value == "2 in this segment")
        #expect(presentation.meta[1].value == "1 hr")
        #expect(presentation.meta[3].value == "Not enough readings yet")
        #expect(presentation.chart?.observed.count == 2)
        #expect(presentation.chart?.projection.isEmpty == true)
        #expect(presentation.chart?.projectionLabel == nil)
        #expect(presentation.chart?.bandSlow.isEmpty == true)
        #expect(presentation.chart?.accessibilityLabel.contains("Projected") == false)
    }

    @Test("a passed reset waits without charting the old segment")
    func waitingPage() {
        let oldReset = date("2026-12-07T00:00:00Z")
        let readings = Builders.monthlySeries([10, 20, 30], from: "2026-12-05", resetsAt: oldReset)
        let presentation = page(readings: readings, now: date("2026-12-08T00:00:00Z"))

        #expect(presentation.state == .waiting)
        #expect(presentation.hero == nil)
        #expect(presentation.chart == nil)
        #expect(presentation.meta.isEmpty)
        #expect(presentation.notice?.title == "Waiting for the new month")
        #expect(presentation.notice?.detail.contains("next readings") == true)
    }

    // MARK: Stale, at limit, blocked

    @Test("a stale forecast is labelled last and never reads as current")
    func stalePage() {
        let presentation = page(
            readings: readyReadings,
            now: date("2026-12-08T00:20:00Z")
        )

        #expect(presentation.state == .stale)
        #expect(presentation.hero?.eyebrow == "Last forecast")
        #expect(presentation.hero?.staleAsOf == "As of 00:00")
        #expect(presentation.hero?.confidence == .low)
        #expect(presentation.notice?.title == "This forecast is not current")
        #expect(presentation.notice?.detail.contains("As of 00:00") == true)
        #expect(presentation.chart?.accessibilityLabel.hasPrefix("Last monthly usage chart") == true)
    }

    @Test("the monthly limit replaces the forecast with the at-limit notice")
    func atLimitPage() {
        let readings = [
            Builders.reading(
                observedAt: date("2026-12-08T00:00:00Z"),
                monthly: Builders.window(percent: 100, resetsAt: reset)
            )
        ]
        let presentation = page(readings: readings, now: date("2026-12-08T00:00:00Z"))

        #expect(presentation.state == .atLimit)
        #expect(presentation.hero == nil)
        #expect(presentation.projection == nil)
        #expect(presentation.notice?.title == "At limit")
        #expect(presentation.notice?.tone == .red)
        #expect(presentation.notice?.detail.contains("monthly window") == true)
        #expect(presentation.chart?.projection.isEmpty == true)
        #expect(presentation.chart?.bandSlow.isEmpty == true)
    }

    @Test("a blocked meter pauses the page instead of reusing an old range")
    func blockedPage() {
        let presentation = page(
            connection: .rejected,
            readings: [],
            reading: nil,
            now: readyNow
        )

        #expect(presentation.state == .paused)
        #expect(presentation.hero == nil)
        #expect(presentation.chart == nil)
        #expect(presentation.meta.isEmpty)
        #expect(presentation.notice?.title == "Forecast paused")
        #expect(presentation.notice?.detail.contains("Live allowance is paused") == true)

        let noKey = page(connection: .notConnected, readings: [], reading: nil, now: readyNow)
        #expect(noKey.state == .paused)
        #expect(noKey.notice?.title == "No key")
        #expect(noKey.notice?.detail.contains("read-only key") == true)

        for connection in [ConnectionState.rejected, .noUsageAccess] {
            let withHistory = page(
                connection: connection,
                readings: readyReadings,
                reading: readyReadings.last,
                now: readyNow
            )
            #expect(withHistory.state == .paused)
            #expect(withHistory.hero == nil)
            #expect(withHistory.chart == nil)
            #expect(withHistory.notice?.title == "Forecast paused")
        }
    }

    // MARK: Same forecast path

    @Test("the page renders the same range and confidence as the glance display")
    func sameGlanceCopy() {
        let state = MonthlyForecastEngine.evaluate(
            readings: readyReadings,
            now: readyNow,
            timeZone: timeZone
        )
        let display = MonthlyForecastDisplay.derive(state, now: readyNow, freshnessFormat: freshness)
        let presentation = page(readings: readyReadings, now: readyNow, state: state)

        #expect(presentation.hero?.headline == display.headline)
        #expect(presentation.hero?.confidence == display.confidence)
    }
}

private extension ForecastPagePresentation {
    var projection: ForecastChart? {
        state == .ready || state == .stale ? chart : nil
    }
}
