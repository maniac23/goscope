import Foundation
import Testing
import GoScopeTestSupport
@testable import GoScopeCore

@Suite("Dashboard presentation")
struct DashboardPresentationTests {
    private var utc: ResetTimeFormat { PresentationFixtures.utc }
    private var freshness: FreshnessFormat { PresentationFixtures.freshnessUTC }

    private func date(_ value: String) -> Date {
        PresentationFixtures.date(value)
    }

    private var now: Date {
        date("2026-12-07T14:40:00Z")
    }

    private func reading(observedAt: Date? = nil) -> MeterReading {
        Builders.reading(
            observedAt: observedAt ?? date("2026-12-07T14:38:00Z"),
            rolling: Builders.window(percent: 34, resetsAt: date("2026-12-07T14:40:00Z")),
            weekly: Builders.window(percent: 40, resetsAt: date("2026-12-07T00:00:00Z")),
            monthly: Builders.window(percent: 51, resetsAt: date("2026-12-13T14:00:00Z"))
        )
    }

    // MARK: Overview

    @Test("Overview carries the three windows, the forecast area, and three ways deeper")
    func overviewSummary() {
        let summary = OverviewSummary.derive(
            connection: .connected,
            reading: reading(),
            forecastState: .notEnoughHistory,
            now: now,
            resetFormat: utc,
            freshnessFormat: freshness
        )

        #expect(summary.title == "Overview")
        #expect(summary.subtitle == "Live from the meter. History comes from your daily OpenCode export.")
        #expect(summary.showsWindows)
        #expect(summary.unavailableMessage == nil)
        #expect(summary.forecast?.state == .warmUp)
        #expect(summary.forecast?.title == "Monthly forecast")
        #expect(summary.forecast?.headline == "Not enough history yet")
        #expect(summary.forecast?.detail.contains("12 hours") == true)
        #expect(summary.destinations == [.usageHistory, .models, .forecasts])
        #expect(summary.destinations.compactMap(\.summary).count == 3)

        guard case .rows(let rows) = summary.content else {
            Issue.record("Expected overview windows, got \(summary.content).")
            return
        }
        #expect(rows.map(\.percent) == [34, 40, 51])
        #expect(rows.map(\.window) == UsageWindow.allCases)
    }

    @Test("Overview shows the same five-percent range and confidence as the forecast")
    func overviewForecastRange() {
        let reset = date("2026-12-20T00:00:00Z")
        let readings = [
            Builders.reading(
                observedAt: date("2026-12-06T00:00:00Z"),
                monthly: Builders.window(percent: 18, resetsAt: reset)
            ),
            Builders.reading(
                observedAt: date("2026-12-06T12:00:00Z"),
                monthly: Builders.window(percent: 20, resetsAt: reset)
            ),
            Builders.reading(
                observedAt: date("2026-12-07T00:00:00Z"),
                monthly: Builders.window(percent: 25, resetsAt: reset)
            ),
            Builders.reading(
                observedAt: date("2026-12-08T00:00:00Z"),
                monthly: Builders.window(percent: 33, resetsAt: reset)
            )
        ]
        let forecastNow = date("2026-12-08T00:00:00Z")
        let forecastState = MonthlyForecastEngine.evaluate(
            readings: readings,
            now: forecastNow,
            timeZone: TimeZone(identifier: "UTC")!
        )

        let summary = OverviewSummary.derive(
            connection: .connected,
            reading: readings.last,
            forecastState: forecastState,
            now: forecastNow,
            resetFormat: utc,
            freshnessFormat: freshness
        )

        #expect(summary.forecast?.headline == "At reset 95–100%")
        #expect(summary.forecast?.confidence == .medium)
        #expect(summary.forecast?.outlinedCells == [19])
        #expect(summary.forecast?.detail == "Medium confidence")
    }

    @Test("a blocked meter keeps history and models honest instead of showing live rows")
    func overviewBlocked() {
        let rejected = OverviewSummary.derive(
            connection: .rejected,
            reading: nil,
            forecastState: .notEnoughHistory,
            now: now,
            resetFormat: utc,
            freshnessFormat: freshness
        )

        #expect(!rejected.showsWindows)
        #expect(rejected.unavailableMessage?.contains("Live allowance is paused") == true)
        #expect(rejected.unavailableMessage?.contains("History and models remain available") == true)
        #expect(rejected.forecast?.headline == "Forecast paused")
        #expect(rejected.destinations == [.usageHistory, .models, .forecasts])

        let noAccess = OverviewSummary.derive(
            connection: .noUsageAccess,
            reading: nil,
            forecastState: .notEnoughHistory,
            now: now,
            resetFormat: utc,
            freshnessFormat: freshness
        )
        #expect(!noAccess.showsWindows)
        #expect(noAccess.unavailableMessage?.contains("History and models remain available") == true)
    }

    @Test("Overview explains a missing key and a not-yet-reading meter")
    func overviewSetupStates() {
        let noKey = OverviewSummary.derive(
            connection: .notConnected,
            reading: nil,
            forecastState: .notEnoughHistory,
            now: now,
            resetFormat: utc,
            freshnessFormat: freshness
        )
        #expect(noKey.unavailableMessage?.contains("read-only key") == true)
        #expect(noKey.unavailableMessage?.contains("History and models") == true)

        let noReadings = OverviewSummary.derive(
            connection: .connected,
            reading: nil,
            forecastState: .notEnoughHistory,
            now: now,
            resetFormat: utc,
            freshnessFormat: freshness
        )
        #expect(noReadings.unavailableMessage?.contains("hasn’t received a reading") == true)
    }

    @Test("Overview keeps the at-limit notice and the three windows")
    func overviewAtLimit() {
        let summary = OverviewSummary.derive(
            connection: .connected,
            reading: Builders.reading(
                observedAt: now,
                monthly: Builders.window(percent: 100)
            ),
            forecastState: .atLimit,
            now: now,
            resetFormat: utc,
            freshnessFormat: freshness
        )

        #expect(summary.showsWindows)
        guard case .atLimit(let notice, let rows) = summary.content else {
            Issue.record("Expected the at-limit state, got \(summary.content).")
            return
        }
        #expect(notice.windows == [.monthly])
        #expect(rows.count == 3)
        #expect(summary.forecast == nil)
    }

    // MARK: Band

    @Test("band detail pairs each reset with the meter's freshness")
    func bandDetailFormatting() {
        let presentation = MeterBandPresentation.derive(
            connection: .connected,
            reading: reading(),
            isRefreshing: false,
            now: now,
            resetFormat: utc,
            freshnessFormat: freshness
        )

        #expect(presentation.items.map(\.window) == UsageWindow.allCases)
        #expect(presentation.items.map(\.label) == ["5 hr", "Week", "Month"])
        #expect(presentation.items.map(\.percent) == [34, 40, 51])
        #expect(presentation.items.allSatisfy { $0.cells.count == 20 })
        #expect(presentation.statusText == "Updated 2 min ago")
        #expect(presentation.isFresh)
        #expect(presentation.indicator == .fresh)

        #expect(
            presentation.items[0].detailText
                == "5 hr · Resets 14:40 · Updated 2 min ago"
        )
        #expect(
            presentation.items[1].detailText
                == "Week · Resets Mon 00:00 local · anchor Mon 00:00 UTC · Updated 2 min ago"
        )
        #expect(
            presentation.items[2].detailText
                == "Month · Resets Sun, Dec 13, 14:00 local · Updated 2 min ago"
        )
    }

    @Test("the band's monthly detail adds the same forecast summary")
    func bandMonthlyForecastDetail() {
        let forecast = MonthlyForecastDisplay.derive(
            .ready(
                ForecastEstimate(
                    projected: .value(65),
                    range: ForecastRange(slow: .value(65), fast: .value(80)),
                    confidence: .medium,
                    pacePerDay: 5,
                    observedDays: 3,
                    latestPercent: 51,
                    resetsAt: date("2026-12-13T14:00:00Z"),
                    observedAt: date("2026-12-07T14:38:00Z"),
                    isStale: false
                )
            ),
            now: now,
            freshnessFormat: freshness
        )
        let presentation = MeterBandPresentation.derive(
            connection: .connected,
            reading: reading(),
            isRefreshing: false,
            monthlyForecast: forecast,
            now: now,
            resetFormat: utc,
            freshnessFormat: freshness
        )

        #expect(
            presentation.items[2].detailText
                == "Month · Resets Sun, Dec 13, 14:00 local · Updated 2 min ago · At reset 65–80%, Medium confidence"
        )
        #expect(
            presentation.items[0].detailText
                == "5 hr · Resets 14:40 · Updated 2 min ago"
        )
        #expect(
            presentation.items[1].detailText
                == "Week · Resets Mon 00:00 local · anchor Mon 00:00 UTC · Updated 2 min ago"
        )
        #expect(
            presentation.items[2].accessibilityLabel.contains(
                "At reset 65–80%, Medium confidence"
            )
        )
    }

    @Test("band detail dates a reading from an earlier local day and says it is stale")
    func bandStaleDetail() {
        let presentation = MeterBandPresentation.derive(
            connection: .offline,
            reading: reading(observedAt: date("2026-12-06T23:00:00Z")),
            isRefreshing: false,
            now: now,
            resetFormat: utc,
            freshnessFormat: freshness
        )

        #expect(presentation.statusText == "Stale · Updated Dec 6, 23:00")
        #expect(presentation.tone == .amber)
        #expect(presentation.indicator == .warning(.amber))
        #expect(
            presentation.items[0].detailText
                == "5 hr · Resets 14:40 · Updated Dec 6, 23:00"
        )
    }

    @Test("a missing reading keeps all three tracks and names the gap")
    func bandWithoutReading() {
        let presentation = MeterBandPresentation.derive(
            connection: .connected,
            reading: nil,
            isRefreshing: false,
            now: now,
            resetFormat: utc,
            freshnessFormat: freshness
        )

        #expect(presentation.items.count == 3)
        #expect(presentation.items.map(\.percent) == [nil, nil, nil])
        #expect(presentation.items.map(\.percentText) == ["—", "—", "—"])
        #expect(presentation.items.allSatisfy { $0.cells == Array(repeating: 0, count: 20) })
        #expect(presentation.items[0].detailText == "5 hr · No reading yet")
        #expect(presentation.statusText == "No readings yet")
        #expect(presentation.indicator == .idle)
    }

    @Test("the live indicator is Meter Blue while refreshing and keeps the header tone otherwise")
    func bandIndicator() {
        let refreshing = MeterBandPresentation.derive(
            connection: .connected,
            reading: reading(),
            isRefreshing: true,
            now: now,
            resetFormat: utc,
            freshnessFormat: freshness
        )
        #expect(refreshing.indicator == .refreshing)

        let rejected = MeterBandPresentation.derive(
            connection: .rejected,
            reading: reading(),
            isRefreshing: false,
            now: now,
            resetFormat: utc,
            freshnessFormat: freshness
        )
        #expect(rejected.indicator == .warning(.red))
    }

    @Test("the band shows a rate-limited window as full and marks monthly attention")
    func bandLimitPresentation() {
        let presentation = MeterBandPresentation.derive(
            connection: .connected,
            reading: Builders.reading(
                observedAt: now,
                rolling: Builders.window(percent: 5, status: .rateLimited),
                monthly: Builders.window(percent: 85)
            ),
            isRefreshing: false,
            now: now,
            resetFormat: utc,
            freshnessFormat: freshness
        )

        #expect(presentation.items[0].percent == 100)
        #expect(presentation.items[0].cells == Array(repeating: 1, count: 20))
        #expect(presentation.items[0].attentionTone == nil)
        #expect(presentation.items[2].attentionTone == .amber)
    }

    @Test("band accessibility names the percentage, reset, and freshness")
    func bandAccessibility() {
        let presentation = MeterBandPresentation.derive(
            connection: .connected,
            reading: reading(),
            isRefreshing: false,
            now: now,
            resetFormat: utc,
            freshnessFormat: freshness
        )

        #expect(
            presentation.items[0].accessibilityLabel
                == "5-hour window, 34 percent used. Resets 14:40. Updated 2 min ago."
        )
    }

    // MARK: Destinations

    @Test("only unbuilt destinations carry placeholders")
    func destinationPlaceholders() {
        #expect(DashboardDestination.overview.placeholderTitle == nil)
        #expect(DashboardDestination.overview.placeholderDetail == nil)
        #expect(DashboardDestination.usageHistory.placeholderTitle == nil)
        #expect(DashboardDestination.usageHistory.placeholderDetail == nil)
        #expect(DashboardDestination.usageHistory.summary?.contains("local day") == true)

        for destination in [DashboardDestination.models, .forecasts] {
            #expect(destination.placeholderTitle?.isEmpty == false)
            #expect(destination.placeholderDetail?.isEmpty == false)
        }
        #expect(DashboardDestination.models.placeholderDetail?.contains("never by allowance") == true)
        #expect(DashboardDestination.forecasts.placeholderDetail?.contains("monthly range already appears") == true)
    }
}
