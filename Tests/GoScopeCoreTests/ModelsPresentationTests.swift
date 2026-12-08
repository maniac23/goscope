import Foundation
import Testing
import GoScopeTestSupport
@testable import GoScopeCore

@Suite("Models presentation")
struct ModelsPresentationTests {
    private static let utc = TimeZone(secondsFromGMT: 0)!

    private static func derive(
        records: [UsageRecord],
        catalog: ModelCatalog? = nil,
        range: ModelRange = .sevenDays,
        query: String = "",
        family: String? = nil,
        freeOnly: Bool = false,
        grouping: ModelGrouping = .none,
        selectedID: String? = nil
    ) -> ModelsPresentation {
        ModelsPresentation.derive(
            records: records,
            catalog: catalog,
            range: range,
            now: Builders.historyNow,
            query: query,
            family: family,
            freeOnly: freeOnly,
            grouping: grouping,
            selectedID: selectedID,
            timeZone: utc
        )
    }

    private static func catalog() -> ModelCatalog {
        ModelCatalog(entries: [
            ModelCatalogEntry(
                id: "alpha",
                name: "Alpha",
                family: "group-a",
                contextLimit: 200_000,
                inputPricePerMillion: 1,
                outputPricePerMillion: 2
            ),
            ModelCatalogEntry(
                id: "beta",
                name: "Beta",
                family: "group-b",
                contextLimit: 100_000,
                inputPricePerMillion: 3,
                outputPricePerMillion: 4
            ),
            ModelCatalogEntry(
                id: "gamma",
                name: "Gamma",
                family: "group-a",
                contextLimit: 50_000,
                inputPricePerMillion: 5,
                outputPricePerMillion: 6
            ),
        ])
    }

    @Test("models are ranked by total tokens in the range")
    func ranksByTokens() {
        let presentation = Self.derive(
            records: [
                Builders.usageRecord(model: "alpha", requests: 4, inputTokens: 50, outputTokens: 50),
                Builders.usageRecord(model: "beta", requests: 1, inputTokens: 200, outputTokens: 100),
                Builders.usageRecord(model: "gamma", requests: 2, inputTokens: 100, outputTokens: 100),
            ],
            catalog: Self.catalog()
        )

        #expect(presentation.rows.map(\.model) == ["beta", "gamma", "alpha"])
        #expect(presentation.rows.map(\.rank) == [1, 2, 3])
        #expect(presentation.rows.first?.name == "Beta")
    }

    @Test("requests break token ties before name order")
    func tiesBreakOnRequests() {
        let presentation = Self.derive(records: [
            Builders.usageRecord(model: "alpha", requests: 1, inputTokens: 10, outputTokens: 0),
            Builders.usageRecord(model: "beta", requests: 7, inputTokens: 10, outputTokens: 0),
        ])

        #expect(presentation.rows.map(\.model) == ["beta", "alpha"])
    }

    @Test("share is of all recorded tokens in the range")
    func shareUsesRangeTotal() {
        let presentation = Self.derive(records: [
            Builders.usageRecord(model: "alpha", inputTokens: 100, outputTokens: 0),
            Builders.usageRecord(model: "beta", inputTokens: 200, outputTokens: 0),
            Builders.usageRecord(model: "gamma", inputTokens: 300, outputTokens: 0),
        ])

        let alpha = presentation.rows.first { $0.model == "alpha" }
        #expect(abs((alpha?.share ?? 0) - 1.0 / 6.0) < 0.000_1)
        #expect(presentation.totalTokens == 600)
        #expect(abs(presentation.topThreeShare - 1) < 0.000_1)
    }

    @Test("the seven- and thirty-day ranges drop older records")
    func rangesWindowRecords() {
        let records = [
            Builders.usageRecord(day: "2026-11-20", model: "alpha", inputTokens: 100, outputTokens: 0),
            Builders.usageRecord(day: "2026-12-01", model: "beta", inputTokens: 50, outputTokens: 0),
        ]

        let seven = Self.derive(records: records, range: .sevenDays)
        let thirty = Self.derive(records: records, range: .thirtyDays)

        #expect(seven.rows.map(\.model) == ["beta"])
        #expect(thirty.rows.map(\.model) == ["alpha", "beta"])
        #expect(thirty.totalTokens == 150)
        #expect(thirty.range == .thirtyDays)
    }

    @Test("free models are detected from the provider or the suffix and price at zero")
    func detectsFreeModels() {
        let presentation = Self.derive(records: [
            Builders.usageRecord(
                provider: "opencode",
                model: "paid-name",
                inputTokens: 10,
                outputTokens: 0,
                costUSD: 2.50
            ),
            Builders.usageRecord(
                provider: "opencode-go",
                model: "stealth-free",
                inputTokens: 20,
                outputTokens: 0,
                costUSD: 3
            ),
            Builders.usageRecord(
                provider: "opencode-go",
                model: "paid",
                inputTokens: 30,
                outputTokens: 0,
                costUSD: 1.25
            ),
        ])

        let freeByProvider = presentation.rows.first { $0.model == "paid-name" }
        let freeBySuffix = presentation.rows.first { $0.model == "stealth-free" }
        let paid = presentation.rows.first { $0.model == "paid" }

        #expect(freeByProvider?.isFree == true)
        #expect(freeByProvider?.listPriceUSD == 0)
        #expect(freeBySuffix?.isFree == true)
        #expect(freeBySuffix?.listPriceUSD == 0)
        #expect(paid?.isFree == false)
        #expect(paid?.listPriceUSD == 1.25)
        #expect(presentation.visibleListPriceUSD == 1.25)
    }

    @Test("search, family, and free-only filters combine")
    func filtersCombine() {
        let records = [
            Builders.usageRecord(model: "alpha", inputTokens: 100, outputTokens: 0),
            Builders.usageRecord(provider: "opencode", model: "beta", inputTokens: 200, outputTokens: 0),
            Builders.usageRecord(model: "gamma", inputTokens: 300, outputTokens: 0),
        ]

        let bySearch = Self.derive(
            records: records,
            catalog: Self.catalog(),
            query: "  gam  "
        )
        #expect(bySearch.visibleRows.map(\.model) == ["gamma"])
        #expect(bySearch.query == "gam")

        let byFamily = Self.derive(
            records: records,
            catalog: Self.catalog(),
            family: "group-a"
        )
        #expect(byFamily.visibleRows.map(\.model) == ["gamma", "alpha"])

        let freeAndFamily = Self.derive(
            records: records,
            catalog: Self.catalog(),
            family: "group-b",
            freeOnly: true
        )
        #expect(freeAndFamily.visibleRows.map(\.model) == ["beta"])
        #expect(freeAndFamily.visibleTokens == 200)
        #expect(freeAndFamily.isFiltered)

        let noMatch = Self.derive(
            records: records,
            catalog: Self.catalog(),
            query: "alpha",
            family: "group-b"
        )
        #expect(noMatch.visibleRows.isEmpty)
        #expect(noMatch.isEmptyFilter)
        #expect(noMatch.hasRecords)
        #expect(noMatch.selectedRow == nil)
    }

    @Test("search also matches the model id and the family name")
    func searchMatchesIDAndFamily() {
        let records = [Builders.usageRecord(model: "alpha", inputTokens: 10, outputTokens: 0)]

        #expect(Self.derive(records: records, catalog: Self.catalog(), query: "ALP").visibleRows.count == 1)
        #expect(Self.derive(records: records, catalog: Self.catalog(), query: "group-a").visibleRows.count == 1)
    }

    @Test("all three groupings keep rank order inside their groups")
    func groupings() {
        let records = [
            Builders.usageRecord(model: "alpha", inputTokens: 100, outputTokens: 0),
            Builders.usageRecord(provider: "opencode", model: "beta", inputTokens: 300, outputTokens: 0),
            Builders.usageRecord(model: "gamma", inputTokens: 200, outputTokens: 0),
            Builders.usageRecord(provider: "opencode-go", model: "delta", inputTokens: 50, outputTokens: 0),
        ]

        let none = Self.derive(records: records, catalog: Self.catalog(), grouping: .none)
        #expect(none.groups.count == 1)
        #expect(none.groups.first?.title == nil)
        #expect(none.groups.first?.rows.map(\.model) == ["beta", "gamma", "alpha", "delta"])

        let byFamily = Self.derive(records: records, catalog: Self.catalog(), grouping: .family)
        #expect(byFamily.groups.map(\.title) == ["group-a", "group-b", "Other models"])
        #expect(byFamily.groups[0].rows.map(\.model) == ["gamma", "alpha"])
        #expect(byFamily.groups[1].rows.map(\.model) == ["beta"])
        #expect(byFamily.groups[2].rows.map(\.model) == ["delta"])

        let byFree = Self.derive(records: records, catalog: Self.catalog(), grouping: .freePaid)
        #expect(byFree.groups.map(\.title) == ["Free models", "Paid models"])
        #expect(byFree.groups[0].rows.map(\.model) == ["beta"])
        #expect(byFree.groups[1].rows.map(\.model) == ["gamma", "alpha", "delta"])
    }

    @Test("selection falls back to the first visible row")
    func selectionFallbacks() {
        let records = [
            Builders.usageRecord(model: "alpha", inputTokens: 300, outputTokens: 0),
            Builders.usageRecord(model: "beta", inputTokens: 200, outputTokens: 0),
            Builders.usageRecord(model: "gamma", inputTokens: 100, outputTokens: 0),
        ]

        #expect(Self.derive(records: records, selectedID: "gamma").selectedRow?.model == "gamma")
        #expect(Self.derive(records: records, selectedID: "missing").selectedRow?.model == "alpha")
        #expect(Self.derive(records: records, query: "bet", selectedID: "gamma").selectedRow?.model == "beta")
    }

    @Test("the trend is fourteen days ending today, with gaps for days without records")
    func trendAndGaps() {
        let presentation = Self.derive(records: [
            Builders.usageRecord(day: "2026-11-30", model: "alpha", inputTokens: 100, outputTokens: 0),
            Builders.usageRecord(day: "2026-12-04", model: "alpha", inputTokens: 40, outputTokens: 0),
            Builders.usageRecord(day: "2026-12-02", model: "beta", inputTokens: 10, outputTokens: 0),
        ])

        let alpha = presentation.rows.first { $0.model == "alpha" }
        let trend = alpha?.trend ?? []

        #expect(trend.count == 14)
        #expect(trend.first?.date == Builders.utcDay("2026-11-21"))
        #expect(trend.last?.date == Builders.utcDay("2026-12-04"))
        #expect(trend.last?.isToday == true)
        #expect(trend.last?.tokens == 40)

        let nov30 = trend.first { $0.date == Builders.utcDay("2026-11-30") }
        #expect(nov30?.tokens == 100)
        #expect(nov30?.isRecorded == true)

        // Another model's record still makes the day recorded; this model just
        // has a zero bar.
        let dec02 = trend.first { $0.date == Builders.utcDay("2026-12-02") }
        #expect(dec02?.tokens == 0)
        #expect(dec02?.isRecorded == true)

        let dec03 = trend.first { $0.date == Builders.utcDay("2026-12-03") }
        #expect(dec03?.isRecorded == false)
        #expect(presentation.missingDays > 0)
        #expect(presentation.recordedDays == 3)
    }

    @Test("models without catalog metadata still appear with honest fallbacks")
    func missingCatalogMetadata() {
        let presentation = Self.derive(
            records: [Builders.usageRecord(model: "deepseek-v4.1-flash-free", inputTokens: 10, outputTokens: 5)],
            catalog: ModelCatalog(entries: [])
        )

        let row = presentation.rows.first
        #expect(row?.model == "deepseek-v4.1-flash-free")
        #expect(row?.name == "Deepseek V4.1 Flash")
        #expect(row?.family == nil)
        #expect(row?.familyText == "Not in catalog")
        #expect(row?.hasCatalogMetadata == false)
        #expect(row?.catalog == nil)
        #expect(presentation.catalogIsAvailable)
        #expect(presentation.rows.count == 1)

        let unavailable = Self.derive(
            records: [Builders.usageRecord(model: "deepseek-v4.1-flash-free")],
            catalog: nil
        )
        #expect(unavailable.catalogIsAvailable == false)
    }

    @Test("catalog names win and active days ignore zero-token days")
    func namesAndActiveDays() {
        let presentation = Self.derive(
            records: [
                Builders.usageRecord(day: "2026-12-01", model: "alpha", inputTokens: 10, outputTokens: 0),
                Builders.usageRecord(day: "2026-12-02", model: "alpha", inputTokens: 20, outputTokens: 0),
                Builders.usageRecord(day: "2026-12-03", model: "alpha", requests: 1, inputTokens: 0, outputTokens: 0),
            ],
            catalog: Self.catalog()
        )

        let row = presentation.rows.first
        #expect(row?.name == "Alpha")
        #expect(row?.activeDays == 2)
        #expect(row?.inputTokens == 30)
        #expect(row?.tokens == 30)
        #expect(row?.catalog?.contextLimit == 200_000)
    }

    @Test("a successful but empty catalog is still available")
    func emptyCatalogIsAvailable() {
        let presentation = Self.derive(
            records: [Builders.usageRecord(model: "alpha", inputTokens: 10)],
            catalog: ModelCatalog(entries: [])
        )

        #expect(presentation.catalogIsAvailable)
        #expect(presentation.rows.first?.catalog == nil)
    }

    @Test("token mix includes cache tokens in the denominator")
    func tokenMixIncludesCache() {
        let presentation = Self.derive(records: [
            Builders.usageRecord(
                model: "alpha",
                inputTokens: 10,
                outputTokens: 20,
                cacheReadTokens: 70
            ),
        ])

        let row = presentation.rows.first
        #expect(row?.tokens == 100)
        #expect(row?.inputTokens == 10)
        #expect(row?.outputTokens == 20)
        #expect(row?.cacheTokens == 70)
        let shares = Dictionary(
            uniqueKeysWithValues: (row?.tokenMix ?? []).map { ($0.kind, $0.share) }
        )
        #expect(abs((shares[.input] ?? 0) - 0.1) < 0.000_1)
        #expect(abs((shares[.output] ?? 0) - 0.2) < 0.000_1)
        #expect(abs((shares[.cache] ?? 0) - 0.7) < 0.000_1)
    }
}
