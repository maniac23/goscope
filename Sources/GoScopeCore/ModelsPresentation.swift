import Foundation

/// The ranges the Models page can rank. They match the export window the app
/// already keeps; no extra request is made when the range changes.
public enum ModelRange: Int, CaseIterable, Identifiable, Sendable {
    case sevenDays = 7
    case thirtyDays = 30

    public var id: Int { rawValue }
    public var days: Int { rawValue }
    public var label: String { "\(rawValue) days" }
}

public enum ModelGrouping: String, CaseIterable, Identifiable, Sendable {
    case none
    case family
    case freePaid

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .none: "No grouping"
        case .family: "Group by family"
        case .freePaid: "Group by free / paid"
        }
    }
}

public struct ModelTrendDay: Equatable, Sendable, Identifiable {
    public let date: Date
    public let tokens: Int
    /// False when the export has no record at all for the day, so the trend can
    /// draw a gap instead of a zero.
    public let isRecorded: Bool
    public let isToday: Bool

    public var id: Date { date }
}

public struct ModelTokenMixPart: Equatable, Sendable, Identifiable {
    public enum Kind: String, Equatable, Sendable {
        case input
        case output
        case cache
    }

    public let kind: Kind
    public let label: String
    public let tokens: Int
    public let share: Double

    public var id: Kind { kind }
}

public struct ModelUsageRow: Equatable, Sendable, Identifiable {
    /// Models are grouped by name, matching the usage-history summary.
    public let id: String
    public let model: String
    public let provider: String
    public let name: String
    public let family: String?
    public let isFree: Bool
    public let requests: Int
    public let tokens: Int
    public let inputTokens: Int
    public let outputTokens: Int
    public let cacheTokens: Int
    public let listPriceUSD: Double
    public fileprivate(set) var share: Double
    public let activeDays: Int
    public let trend: [ModelTrendDay]
    public let catalog: ModelCatalogEntry?
    public fileprivate(set) var rank: Int

    public var hasCatalogMetadata: Bool {
        catalog?.hasMetadata == true
    }

    public var familyText: String {
        family ?? "Not in catalog"
    }

    public var tokenMix: [ModelTokenMixPart] {
        func part(_ kind: ModelTokenMixPart.Kind, _ label: String, _ value: Int) -> ModelTokenMixPart {
            ModelTokenMixPart(
                kind: kind,
                label: label,
                tokens: value,
                share: tokens > 0 ? Double(value) / Double(tokens) : 0
            )
        }

        var parts = [
            part(.input, "Input", inputTokens),
            part(.output, "Output", outputTokens),
        ]
        if cacheTokens > 0 {
            parts.append(part(.cache, "Cache", cacheTokens))
        }
        return parts
    }
}

public struct ModelGroup: Equatable, Sendable, Identifiable {
    public let title: String?
    public let rows: [ModelUsageRow]

    public var id: String { title ?? "" }
}

public struct ModelsPresentation: Equatable, Sendable {
    public let range: ModelRange
    public let query: String
    public let family: String?
    public let freeOnly: Bool
    public let grouping: ModelGrouping

    /// Every model with records in the range, ranked by tokens.
    public let rows: [ModelUsageRow]
    /// Rows left after search, family, and free-only filters, still ranked by
    /// tokens. Grouping only changes presentation, not rank.
    public let visibleRows: [ModelUsageRow]
    public let groups: [ModelGroup]
    public let families: [String]
    public let selectedRow: ModelUsageRow?

    public let totalTokens: Int
    public let visibleTokens: Int
    public let visibleListPriceUSD: Double
    public let topThreeShare: Double
    public let recordedDays: Int
    public let missingDays: Int
    public let catalogIsAvailable: Bool

    public var hasRecords: Bool { !rows.isEmpty }
    public var isEmptyFilter: Bool { !rows.isEmpty && visibleRows.isEmpty }
    public var isFiltered: Bool { !query.isEmpty || family != nil || freeOnly }

    /// Share is always of all recorded tokens in the range, never of the
    /// filtered totals and never of an allowance.
    public static let shareFootnote = """
        Share is of recorded tokens in the selected range, never allowance. \
        List price is the published token price, not the amount charged.
        """
    public static let missingCatalogNote = """
        Catalog metadata is unavailable, so context and unit prices are left \
        out rather than estimated.
        """
    public static let freeNote = "This model is free. Its list price is $0.00."
    public static let noRecordsTitle = "No model usage yet"
    public static let noRecordsDetail = """
        Models appear here after OpenCode writes usage records to the export. \
        The meter keeps working without them.
        """
    public static let noMatchTitle = "No models match"
    public static let noMatchDetail = """
        Clear the search or filters to see every model with records in this range.
        """
    public static let noSelectionTitle = "Select a model"
    public static let noSelectionDetail = """
        Choose a row to see its token trend, token mix, active days, and catalog prices.
        """

    public static func derive(
        records: [UsageRecord],
        catalog: ModelCatalog?,
        range: ModelRange,
        now: Date,
        query: String = "",
        family: String? = nil,
        freeOnly: Bool = false,
        grouping: ModelGrouping = .none,
        selectedID: String? = nil,
        timeZone: TimeZone = .current
    ) -> ModelsPresentation {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone

        let today = calendar.startOfDay(for: now)
        let rangeDays = daySequence(endingAt: today, count: range.days, calendar: calendar)
        let trendDays = daySequence(endingAt: today, count: 14, calendar: calendar)
        let rangeSet = Set(rangeDays)
        let trendSet = Set(trendDays)

        var aggregates: [String: Aggregate] = [:]
        var recordedDays: Set<Date> = []
        var recordedTrendDays: Set<Date> = []

        for record in records {
            let day = localDay(forUTCStart: record.utcDay, calendar: calendar)
            let tokens = record.totalTokens

            if rangeSet.contains(day) {
                recordedDays.insert(day)
                var aggregate = aggregates[record.model] ?? Aggregate()
                aggregate.provider = min(aggregate.provider ?? record.provider, record.provider)
                aggregate.requests += record.requests
                aggregate.tokens += tokens
                aggregate.inputTokens += record.inputTokens
                aggregate.outputTokens += record.outputTokens
                aggregate.cacheTokens += record.cacheTokens
                aggregate.listPriceUSD += record.listCostUSD
                aggregate.allFree = aggregate.allFree && record.isFree
                if tokens > 0 {
                    aggregate.activeDays.insert(day)
                }
                aggregate.hasRangeRecords = true
                aggregates[record.model] = aggregate
            }

            if trendSet.contains(day) {
                recordedTrendDays.insert(day)
                var aggregate = aggregates[record.model] ?? Aggregate()
                aggregate.trendTokens[day, default: 0] += tokens
                aggregates[record.model] = aggregate
            }
        }

        var totalTokens = 0
        var built: [ModelUsageRow] = []

        for (model, aggregate) in aggregates {
            // A model that only appears outside the range contributes no row.
            // Models with records in the range but zero tokens still appear.
            guard aggregate.hasRangeRecords else { continue }

            totalTokens += aggregate.tokens

            let entry = catalog?.entry(for: model)
            let name = displayName(model: model, catalog: entry)
            let trend = trendDays.map { day in
                ModelTrendDay(
                    date: day,
                    tokens: aggregate.trendTokens[day] ?? 0,
                    isRecorded: recordedTrendDays.contains(day),
                    isToday: calendar.isDate(day, inSameDayAs: today)
                )
            }

            built.append(
                ModelUsageRow(
                    id: model,
                    model: model,
                    provider: aggregate.provider ?? "",
                    name: name,
                    family: entry?.family,
                    isFree: aggregate.allFree,
                    requests: aggregate.requests,
                    tokens: aggregate.tokens,
                    inputTokens: aggregate.inputTokens,
                    outputTokens: aggregate.outputTokens,
                    cacheTokens: aggregate.cacheTokens,
                    listPriceUSD: aggregate.listPriceUSD,
                    share: 0,
                    activeDays: aggregate.activeDays.count,
                    trend: trend,
                    catalog: entry,
                    rank: 0
                )
            )
        }

        built.sort {
            if $0.tokens != $1.tokens { return $0.tokens > $1.tokens }
            if $0.requests != $1.requests { return $0.requests > $1.requests }
            let nameOrder = $0.name.localizedCaseInsensitiveCompare($1.name)
            if nameOrder != .orderedSame { return nameOrder == .orderedAscending }
            return $0.id < $1.id
        }

        let ranked = built.enumerated().map { index, row in
            var row = row
            row.share = totalTokens > 0 ? Double(row.tokens) / Double(totalTokens) : 0
            row.rank = index + 1
            return row
        }

        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let needle = trimmedQuery.lowercased()
        let visible = ranked.filter { row in
            let matchesQuery: Bool
            if needle.isEmpty {
                matchesQuery = true
            } else {
                matchesQuery = row.name.lowercased().contains(needle)
                    || row.model.lowercased().contains(needle)
                    || (row.family?.lowercased().contains(needle) ?? false)
            }
            let matchesFamily = family.map { row.family == $0 } ?? true
            let matchesFree = !freeOnly || row.isFree
            return matchesQuery && matchesFamily && matchesFree
        }

        let families = Array(Set(ranked.compactMap(\.family))).sorted {
            $0.localizedCaseInsensitiveCompare($1) == .orderedAscending
        }

        let groups = groups(for: visible, grouping: grouping)
        let visibleTokens = visible.reduce(0) { $0 + $1.tokens }
        let visiblePrice = visible.reduce(0) { $0 + $1.listPriceUSD }
        let topThreeTokens = ranked.prefix(3).reduce(0) { $0 + $1.tokens }
        let selected = visible.first { $0.id == selectedID } ?? visible.first
        let missingDays = rangeDays.filter {
            !recordedDays.contains($0) && !calendar.isDate($0, inSameDayAs: today)
        }.count

        return ModelsPresentation(
            range: range,
            query: trimmedQuery,
            family: family,
            freeOnly: freeOnly,
            grouping: grouping,
            rows: ranked,
            visibleRows: visible,
            groups: groups,
            families: families,
            selectedRow: selected,
            totalTokens: totalTokens,
            visibleTokens: visibleTokens,
            visibleListPriceUSD: visiblePrice,
            topThreeShare: totalTokens > 0 ? Double(topThreeTokens) / Double(totalTokens) : 0,
            recordedDays: recordedDays.count,
            missingDays: missingDays,
            catalogIsAvailable: catalog != nil
        )
    }

    public static func displayName(model: String, catalog: ModelCatalogEntry?) -> String {
        if let name = catalog?.name, !name.isEmpty {
            return name
        }

        var base = model
        if base.lowercased().hasSuffix("-free") {
            base = String(base.dropLast("-free".count))
        }
        let pretty = base
            .split(whereSeparator: { $0 == "-" || $0 == "_" || $0 == " " })
            .map { part -> String in
                guard let first = part.first else { return "" }
                return first.uppercased() + part.dropFirst()
            }
            .joined(separator: " ")
        return pretty.isEmpty ? model : pretty
    }

    private static func daySequence(endingAt today: Date, count: Int, calendar: Calendar) -> [Date] {
        guard count > 0 else { return [] }
        return (0..<count).reversed().compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: today)
        }
    }

    private static func localDay(forUTCStart day: Date, calendar: Calendar) -> Date {
        // The export reports UTC days. Attribute each to the local day
        // containing UTC noon, the same convention usage history uses.
        calendar.startOfDay(for: day.addingTimeInterval(12 * 60 * 60))
    }

    private static func groups(for rows: [ModelUsageRow], grouping: ModelGrouping) -> [ModelGroup] {
        switch grouping {
        case .none:
            return [ModelGroup(title: nil, rows: rows)]
        case .family:
            var byTitle: [String: [ModelUsageRow]] = [:]
            for row in rows {
                byTitle[row.family ?? "Other models", default: []].append(row)
            }
            return byTitle.keys.sorted { lhs, rhs in
                if lhs == "Other models" { return false }
                if rhs == "Other models" { return true }
                return lhs.localizedCaseInsensitiveCompare(rhs) == .orderedAscending
            }.map { ModelGroup(title: $0, rows: byTitle[$0] ?? []) }
        case .freePaid:
            let free = rows.filter(\.isFree)
            let paid = rows.filter { !$0.isFree }
            return [
                ModelGroup(title: "Free models", rows: free),
                ModelGroup(title: "Paid models", rows: paid),
            ].filter { !$0.rows.isEmpty }
        }
    }

    private struct Aggregate {
        var provider: String?
        var requests = 0
        var tokens = 0
        var inputTokens = 0
        var outputTokens = 0
        var cacheTokens = 0
        var listPriceUSD: Double = 0
        var allFree = true
        var activeDays: Set<Date> = []
        var trendTokens: [Date: Int] = [:]
        var hasRangeRecords = false
    }
}
