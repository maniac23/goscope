import Foundation
import Testing
import GoScopeTestSupport
@testable import GoScopeCore

@Suite("Usage history presentation")
struct HistoryPresentationTests {
    private static let utc = TimeZone(secondsFromGMT: 0)!
    private static let locale = Locale(identifier: "en_US")
    private static let now = Builders.historyNow

    private static func derive(
        records: [UsageRecord],
        range: HistoryRange = .sevenDays,
        lastExportAt: Date? = now,
        failure: ExportFailure? = nil,
        timeZone: TimeZone = utc
    ) -> HistoryPresentation {
        HistoryPresentation.derive(
            records: records,
            range: range,
            now: now,
            lastExportAt: lastExportAt,
            failure: failure,
            timeZone: timeZone,
            locale: locale
        )
    }

    @Test("a seven-day range runs oldest first and ends today")
    func rangeIsOldestFirst() {
        let presentation = Self.derive(records: [])

        #expect(presentation.days.count == 7)
        #expect(presentation.days.first?.date == Builders.utcDay("2026-11-28"))
        #expect(presentation.days.last?.date == Builders.utcDay("2026-12-04"))
        #expect(presentation.days.last?.isToday == true)
    }

    @Test("thirty-day ranges include thirty local days")
    func thirtyDayRange() {
        let presentation = Self.derive(records: [], range: .thirtyDays)

        #expect(presentation.days.count == 30)
        #expect(presentation.days.first?.date == Builders.utcDay("2026-11-05"))
    }

    @Test("a UTC day maps to the local day containing UTC noon")
    func localDayUsesUTCMidpoint() {
        let kiritimati = TimeZone(identifier: "Pacific/Kiritimati")!
        let record = Builders.usageRecord(day: "2026-12-01", requests: 4)
        let presentation = Self.derive(records: [record], timeZone: kiritimati)

        let mapped = presentation.days.first { $0.metrics?.requests == 4 }
        #expect(mapped?.date == Builders.localDay("2026-12-01", in: kiritimati))
        #expect(presentation.days.first { $0.date == Builders.utcDay("2026-12-01") }?.metrics == nil)
    }

    @Test("local days before the UTC export window are not false gaps")
    func localCoverageEdge() {
        let kiritimati = TimeZone(identifier: "Pacific/Kiritimati")!
        let now = Builders.utcDay("2026-12-04").addingTimeInterval(2 * 3_600)
        let presentation = HistoryPresentation.derive(
            records: [],
            range: .thirtyDays,
            now: now,
            lastExportAt: now,
            failure: nil,
            timeZone: kiritimati,
            locale: Self.locale
        )

        let oldest = presentation.days.first
        #expect(oldest?.availability == .notCovered)
        #expect(oldest.flatMap { presentation.note(for: $0) }?.contains("predates") == true)
        #expect(presentation.gapsNote?.contains("predates the export’s thirty-day window") == true)
        #expect(presentation.gapsNote?.contains("1 day has no records") == false)
    }

    @Test("totals exclude gap days and free models keep a zero list price")
    func totalsExcludeGapsAndFreeCosts() {
        let records = [
            Builders.usageRecord(
                day: "2026-12-03",
                model: "deepseek-v4",
                requests: 2,
                inputTokens: 100,
                outputTokens: 20,
                cacheReadTokens: 5,
                cacheWrite5mTokens: 4,
                cacheWrite1hTokens: 3,
                costUSD: 0.12
            ),
            Builders.usageRecord(
                day: "2026-12-04",
                provider: "opencode",
                model: "beam",
                requests: 3,
                inputTokens: 10,
                outputTokens: 1,
                costUSD: 5
            ),
        ]

        let presentation = Self.derive(records: records)

        #expect(presentation.totals.recordedDays == 2)
        #expect(presentation.totals.rangeDays == 7)
        #expect(presentation.totals.requests == 5)
        #expect(presentation.totals.totalTokens == 143)
        #expect(presentation.totals.inputTokens == 110)
        #expect(presentation.totals.outputTokens == 21)
        #expect(presentation.totals.cacheTokens == 12)
        #expect(abs(presentation.totals.costUSD - 0.12) < 0.000_001)
        #expect(presentation.coverageLine == "2 days with records, including today so far")
    }

    @Test("missing days are named as gaps and excluded from the charts")
    func gapsAreVisible() {
        let presentation = Self.derive(
            records: [Builders.usageRecord(day: "2026-12-02", requests: 9)]
        )

        let gap = presentation.days.first { $0.date == Builders.utcDay("2026-12-01") }
        #expect(gap?.availability == .noRecords)
        #expect(gap?.metrics == nil)
        #expect(gap?.isGap == true)
        #expect(presentation.requestsChart.points.first { $0.date == Builders.utcDay("2026-12-01") }?.value == nil)
        #expect(presentation.gapsNote == "5 days have no records (hollow mark).")
    }

    @Test("today is partial when it has records and is labelled so far")
    func todayIsPartial() {
        let presentation = Self.derive(
            records: [Builders.usageRecord(day: "2026-12-04", requests: 1)]
        )

        let today = presentation.days.last
        #expect(today?.isToday == true)
        #expect(today?.isPartial == true)
        #expect(presentation.coverageLine.contains("including today so far"))
    }

    @Test("an export that has not reached today leaves today unexported")
    func todayNotExported() {
        let presentation = Self.derive(
            records: [],
            lastExportAt: Builders.utcDay("2026-12-03").addingTimeInterval(12 * 3_600)
        )

        #expect(presentation.days.last?.availability == .notExported)
        #expect(presentation.gapsNote?.contains("Today hasn’t been exported yet") == true)
        #expect(presentation.coverageLine.contains("today not included"))
    }

    @Test("charts name the first maximum as the dated peak")
    func chartsReportDatedPeaks() {
        let records = [
            Builders.usageRecord(day: "2026-12-01", requests: 4, inputTokens: 10),
            Builders.usageRecord(day: "2026-12-02", requests: 9, inputTokens: 100),
            Builders.usageRecord(day: "2026-12-03", requests: 9, inputTokens: 50),
        ]

        let presentation = Self.derive(records: records)

        #expect(presentation.requestsChart.peak?.value == 9)
        #expect(presentation.requestsChart.peak?.date == Builders.utcDay("2026-12-02"))
        #expect(presentation.tokensChart.peak?.value == 120)
        #expect(presentation.tokensChart.peak?.date == Builders.utcDay("2026-12-02"))
    }

    @Test("the selected day is the most recent recorded day")
    func selectedDayIsMostRecentRecorded() {
        let presentation = Self.derive(
            records: [
                Builders.usageRecord(day: "2026-12-01"),
                Builders.usageRecord(day: "2026-12-03"),
            ]
        )

        #expect(presentation.selectedDay?.date == Builders.utcDay("2026-12-03"))
    }

    @Test("models rank by tokens and expose their share")
    func modelsRankByTokens() {
        let records = [
            Builders.usageRecord(day: "2026-12-04", model: "small", inputTokens: 10, outputTokens: 0),
            Builders.usageRecord(day: "2026-12-04", model: "large", inputTokens: 90, outputTokens: 0),
            Builders.usageRecord(day: "2026-12-04", model: "medium", inputTokens: 50, outputTokens: 0),
            Builders.usageRecord(day: "2026-12-04", model: "tiny", inputTokens: 5, outputTokens: 0),
        ]

        let presentation = Self.derive(records: records)
        let day = try! #require(presentation.selectedDay)
        let models = day.models

        #expect(models.map(\.model) == ["large", "medium", "small", "tiny"])
        #expect(abs(presentation.share(of: models[0], in: day) - 90.0 / 155.0) < 0.000_001)
        #expect(presentation.otherModelsTokens(in: day) == 5)
        #expect(abs(presentation.otherModelsShare(in: day) - 5.0 / 155.0) < 0.000_001)
    }

    @Test("a rate limit keeps the last export and names the retry")
    func rateLimitNotice() {
        let retryAt = Self.now.addingTimeInterval(120)
        let presentation = Self.derive(
            records: [Builders.usageRecord(day: "2026-12-03")],
            lastExportAt: Builders.utcDay("2026-12-03").addingTimeInterval(18 * 3_600),
            failure: .rateLimited(retryAt: retryAt)
        )

        #expect(presentation.status == .rateLimited(
            lastSuccess: Builders.utcDay("2026-12-03").addingTimeInterval(18 * 3_600),
            retryAt: retryAt
        ))
        #expect(presentation.notice?.title == "OpenCode is rate-limiting the export")
        #expect(presentation.notice?.retryText == "Retry in 2 minutes.")
        #expect(presentation.notice?.detail.contains("meter keeps working") == true)
        #expect(presentation.days.contains { $0.metrics != nil })
    }

    @Test("a rejected key leaves stored history readable")
    func unauthorizedLeavesHistoryReadable() {
        let presentation = Self.derive(
            records: [Builders.usageRecord(day: "2026-12-03")],
            failure: .unauthorized
        )

        #expect(presentation.status == .unauthorized(lastSuccess: Self.now))
        #expect(presentation.days.contains { $0.metrics != nil })
        #expect(presentation.isEmpty == false)
        #expect(presentation.notice?.title == "OpenCode rejected this key")
    }

    @Test("export freshness turns stale after two hours")
    func exportFreshnessThreshold() {
        #expect(
            HistoryPresentation.status(
                lastExportAt: Self.now.addingTimeInterval(-ExportCadence.staleAfter + 1),
                failure: nil,
                now: Self.now
            ) == .fresh(lastSuccess: Self.now.addingTimeInterval(-ExportCadence.staleAfter + 1))
        )
        #expect(
            HistoryPresentation.status(
                lastExportAt: Self.now.addingTimeInterval(-ExportCadence.staleAfter),
                failure: nil,
                now: Self.now
            ) == .stale(lastSuccess: Self.now.addingTimeInterval(-ExportCadence.staleAfter))
        )
    }

    @Test("an export that reached today with no records says so")
    func exportedTodayWithoutRecords() {
        let presentation = Self.derive(records: [], lastExportAt: Self.now)

        #expect(presentation.isEmpty)
        #expect(presentation.coverageLine == "0 days with records, today has no records")
        #expect(presentation.days.first(where: \.isToday)?.availability == .noRecords)
    }

    @Test("without an export the page waits and stays honest")
    func waitingForFirstExport() {
        let presentation = Self.derive(records: [], lastExportAt: nil)

        #expect(presentation.status == .waitingForFirstExport)
        #expect(presentation.hasSuccessfulExport == false)
        #expect(presentation.isEmpty)
        #expect(presentation.notice == nil)
        #expect(presentation.freshnessText == nil)
    }

    @Test("the refresh control disables during a rate limit and checks again after a key failure")
    func refreshControl() {
        let retryAt = Self.now.addingTimeInterval(120)
        let paused = HistoryRefreshControl.derive(
            status: .rateLimited(lastSuccess: Self.now, retryAt: retryAt),
            isRefreshing: false,
            now: Self.now
        )
        #expect(paused.isEnabled == false)
        #expect(paused.action == nil)
        #expect(paused.showsTitle == false)

        let retryDue = HistoryRefreshControl.derive(
            status: .rateLimited(lastSuccess: Self.now, retryAt: retryAt),
            isRefreshing: false,
            now: retryAt
        )
        #expect(retryDue.action == .refreshExport)

        let rejected = HistoryRefreshControl.derive(
            status: .unauthorized(lastSuccess: Self.now),
            isRefreshing: false,
            now: Self.now
        )
        #expect(rejected.title == "Check Again")
        #expect(rejected.action == .checkAgain)

        let refreshing = HistoryRefreshControl.derive(
            status: .fresh(lastSuccess: Self.now),
            isRefreshing: true,
            now: Self.now
        )
        #expect(refreshing.isEnabled == false)
    }
}
