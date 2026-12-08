import GoScopeCore
import SwiftUI

/// The model-centric view of the usage export. The ledger ranks every model by
/// tokens; the detail rail shows the selected model without ever treating share
/// or list price as allowance.
struct ModelsView: View {
    let store: GoScopeStore

    @State private var range: ModelRange = .sevenDays
    @State private var query = ""
    @State private var family: String?
    @State private var freeOnly = false
    @State private var grouping: ModelGrouping = .none
    @State private var selectedID: String?

    var body: some View {
        GeometryReader { proxy in
            TimelineView(.periodic(from: .now, by: StatusDerivation.headerRefreshInterval)) { _ in
                let presentation = store.modelsPresentation(
                    range: range,
                    query: query,
                    family: family,
                    freeOnly: freeOnly,
                    grouping: grouping,
                    selectedID: selectedID
                )
                let ledgerWidth = max(
                    0,
                    proxy.size.width - ModelsMetrics.railWidth - SurfaceMetrics.borderWidth
                )
                let layout = ModelsMetrics.ledgerLayout(forLedgerWidth: ledgerWidth)

                VStack(alignment: .leading, spacing: Spacing.inset) {
                    header
                    controls(presentation)
                    metaLine(presentation)

                    HStack(alignment: .top, spacing: Spacing.none) {
                        ModelsLedger(
                            presentation: presentation,
                            layout: layout,
                            selectedID: presentation.selectedRow?.id,
                            onSelect: select,
                            onClearFilters: clearFilters
                        )
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

                        ModelsHairline()
                            .frame(width: SurfaceMetrics.borderWidth)

                        ModelsDetailRail(
                            presentation: presentation,
                            selected: presentation.selectedRow
                        )
                        .frame(width: ModelsMetrics.railWidth)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
                .frame(
                    width: proxy.size.width,
                    height: proxy.size.height,
                    alignment: .topLeading
                )
            }
        }
        .accessibilityIdentifier("models-page")
    }

    // MARK: Header and controls

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.base) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.base) {
                Text("Models")
                    .font(.gsHeadline)
                    .foregroundStyle(Palette.ink)

                Spacer(minLength: Spacing.base)

                Picker("Range", selection: $range) {
                    ForEach(ModelRange.allCases) { value in
                        Text(value.label).tag(value)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: ModelsMetrics.rangeWidth)
                .accessibilityIdentifier("models-range")
            }

            Text("Ranked by tokens from the OpenCode usage export. Share is of recorded tokens, and list price is published price, not an amount charged.")
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func controls(_ presentation: ModelsPresentation) -> some View {
        HStack(spacing: Spacing.base) {
            searchField

            familyMenu(presentation.families)

            Toggle("Free only", isOn: $freeOnly)
                .toggleStyle(.checkbox)
                .font(.gsBody)
                .foregroundStyle(Palette.inkSecondary)
                .accessibilityIdentifier("models-free-only")

            Spacer(minLength: Spacing.base)

            groupingMenu
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var searchField: some View {
        HStack(spacing: Spacing.micro) {
            Image(systemName: "magnifyingglass")
                .font(.gsIcon)
                .foregroundStyle(Palette.inkTertiary)
                .accessibilityHidden(true)

            TextField("Search models", text: $query)
                .textFieldStyle(.plain)
                .font(.gsBody)
                .foregroundStyle(Palette.ink)

            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.gsIcon)
                        .foregroundStyle(Palette.inkTertiary)
                }
                .buttonStyle(.plain)
                .help("Clear search")
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, Spacing.base)
        .frame(width: ModelsMetrics.searchWidth, height: ModelsMetrics.controlHeight)
        .background(
            Palette.inset,
            in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                .strokeBorder(Palette.separator, lineWidth: SurfaceMetrics.borderWidth)
                .allowsHitTesting(false)
        }
        .accessibilityIdentifier("models-search")
    }

    private func familyMenu(_ families: [String]) -> some View {
        Menu {
            Button {
                family = nil
            } label: {
                if family == nil {
                    Label("All families", systemImage: "checkmark")
                } else {
                    Text("All families")
                }
            }

            if !families.isEmpty {
                Divider()
            }

            ForEach(families, id: \.self) { value in
                Button {
                    family = value
                } label: {
                    if family == value {
                        Label(value, systemImage: "checkmark")
                    } else {
                        Text(value)
                    }
                }
            }
        } label: {
            ModelsMenuLabel(title: family ?? "All families", symbol: "line.3.horizontal.decrease")
                .frame(width: ModelsMetrics.familyWidth, alignment: .leading)
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .accessibilityLabel("Family, \(family ?? "All families")")
        .accessibilityIdentifier("models-family")
    }

    private var groupingMenu: some View {
        Menu {
            ForEach(ModelGrouping.allCases) { value in
                Button {
                    grouping = value
                } label: {
                    if value == grouping {
                        Label(value.label, systemImage: "checkmark")
                    } else {
                        Text(value.label)
                    }
                }
            }
        } label: {
            ModelsMenuLabel(title: grouping.label, symbol: "rectangle.3.group")
                .frame(width: ModelsMetrics.groupingWidth, alignment: .leading)
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .accessibilityLabel("Grouping, \(grouping.label)")
        .accessibilityIdentifier("models-grouping")
    }

    private func metaLine(_ presentation: ModelsPresentation) -> some View {
        var parts = [
            "\(presentation.visibleRows.count) models",
            "\(HistoryFormat.compact(presentation.visibleTokens)) tokens",
            "\(HistoryFormat.money(presentation.visibleListPriceUSD)) list price",
        ]
        if presentation.isFiltered {
            parts.append("Share is of all recorded tokens")
        } else if presentation.hasRecords {
            parts.append("Top 3 are \(HistoryFormat.percent(presentation.topThreeShare))")
        }
        if presentation.missingDays > 0 {
            parts.append("\(presentation.missingDays) days without records")
        }

        return Text(parts.joined(separator: " · "))
            .font(.gsLabel)
            .foregroundStyle(Palette.inkTertiary)
            .lineLimit(2)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("models-meta")
    }

    private func select(_ row: ModelUsageRow) {
        selectedID = row.id
    }

    private func clearFilters() {
        query = ""
        family = nil
        freeOnly = false
    }
}

// MARK: - Ledger

private struct ModelsLedger: View {
    let presentation: ModelsPresentation
    let layout: ModelsMetrics.LedgerLayout
    let selectedID: String?
    let onSelect: (ModelUsageRow) -> Void
    let onClearFilters: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.none) {
            columnsHeader

            ModelsHairline()

            if !presentation.hasRecords {
                ModelsEmptyState(
                    symbol: "square.grid.2x2",
                    title: ModelsPresentation.noRecordsTitle,
                    detail: ModelsPresentation.noRecordsDetail,
                    identifier: "models-no-records"
                )
            } else if presentation.isEmptyFilter {
                ModelsEmptyState(
                    symbol: "line.3.horizontal.decrease.circle",
                    title: ModelsPresentation.noMatchTitle,
                    detail: ModelsPresentation.noMatchDetail,
                    identifier: "no-models-match",
                    actionTitle: "Clear filters",
                    action: onClearFilters
                )
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: Spacing.none) {
                        ForEach(presentation.groups) { group in
                            if let title = group.title {
                                groupHeader(title, count: group.rows.count)
                            }
                            ForEach(group.rows) { row in
                                ModelsLedgerRow(
                                    row: row,
                                    layout: layout,
                                    isSelected: row.id == selectedID
                                ) {
                                    onSelect(row)
                                }
                                ModelsHairline()
                            }
                        }
                    }
                }
                .accessibilityIdentifier("models-ledger-scroll")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("models-ledger")
    }

    private var columnsHeader: some View {
        HStack(spacing: layout.columnSpacing) {
            Text("#")
                .frame(width: layout.rankWidth, alignment: .trailing)
            Text("Model")
                .frame(maxWidth: .infinity, alignment: .leading)
            Text("Requests")
                .frame(width: layout.requestsWidth, alignment: .trailing)
            Text("Tokens")
                .frame(width: layout.tokensWidth, alignment: .trailing)
            Text("Share")
                .frame(width: layout.shareWidth, alignment: .trailing)
            Text("List price")
                .frame(width: layout.priceWidth, alignment: .trailing)
        }
        .font(.gsMicro)
        .foregroundStyle(Palette.inkTertiary)
        .padding(.horizontal, Spacing.base)
        .padding(.vertical, Spacing.tight)
        .accessibilityHidden(true)
    }

    private func groupHeader(_ title: String, count: Int) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.base) {
            Text(title)
                .font(.gsMicro)
                .foregroundStyle(Palette.inkSecondary)
            Spacer(minLength: Spacing.base)
            Text("\(count) models")
                .font(.gsLabel)
                .foregroundStyle(Palette.inkTertiary)
        }
        .padding(.horizontal, Spacing.base)
        .padding(.vertical, Spacing.micro)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.groupHeader)
        .overlay(alignment: .top) {
            ModelsHairline()
        }
        .accessibilityElement(children: .combine)
    }
}

private struct ModelsLedgerRow: View {
    let row: ModelUsageRow
    let layout: ModelsMetrics.LedgerLayout
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: layout.columnSpacing) {
                Text("\(row.rank)")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkTertiary)
                    .monospacedDigit()
                    .frame(width: layout.rankWidth, alignment: .trailing)

                VStack(alignment: .leading, spacing: Spacing.gap) {
                    HStack(spacing: Spacing.micro) {
                        Text(row.name)
                            .font(.gsBody)
                            .foregroundStyle(Palette.ink)
                            .lineLimit(1)
                        if row.isFree {
                            ModelsFreeTag()
                        }
                    }
                    Text(row.familyText)
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkTertiary)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text(HistoryFormat.number(row.requests))
                    .frame(width: layout.requestsWidth, alignment: .trailing)
                Text(HistoryFormat.compact(row.tokens))
                    .frame(width: layout.tokensWidth, alignment: .trailing)
                shareCell
                    .frame(width: layout.shareWidth, alignment: .trailing)
                Text(HistoryFormat.money(row.listPriceUSD))
                    .frame(width: layout.priceWidth, alignment: .trailing)
            }
            .font(.gsBody)
            .foregroundStyle(Palette.inkSecondary)
            .monospacedDigit()
            .padding(.horizontal, Spacing.base)
            .padding(.vertical, Spacing.tight)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isSelected ? Palette.selectedRow : Color.clear)
            .overlay(alignment: .leading) {
                if isSelected {
                    Rectangle()
                        .fill(Palette.meterBlue)
                        .frame(width: ModelsMetrics.selectedBarWidth)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityDescription)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("model-row-\(row.id)")
    }

    private var accessibilityDescription: String {
        var parts = [
            row.name,
            "rank \(row.rank)",
            "\(HistoryFormat.number(row.requests)) requests",
            "\(HistoryFormat.number(row.tokens)) tokens",
            "\(HistoryFormat.percent(row.share)) share",
            "\(HistoryFormat.money(row.listPriceUSD)) list price",
        ]
        if row.isFree {
            parts.append("free")
        }
        return parts.joined(separator: ", ")
    }

    private var shareCell: some View {
        HStack(spacing: Spacing.micro) {
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Palette.shareTrack)
                Capsule()
                    .fill(Palette.meterBlue)
                    .frame(width: max(1, layout.shareTrackWidth * row.share))
            }
            .frame(width: layout.shareTrackWidth, height: 4)
            .accessibilityHidden(true)

            Text(HistoryFormat.percent(row.share))
                .lineLimit(1)
        }
    }
}

// MARK: - Detail rail

private struct ModelsDetailRail: View {
    let presentation: ModelsPresentation
    let selected: ModelUsageRow?

    var body: some View {
        ScrollView {
            Group {
                if let selected {
                    VStack(alignment: .leading, spacing: Spacing.section) {
                        summary(selected)
                        ModelsDetailStatGrid(row: selected, rangeDays: presentation.range.days)
                        ModelsTokenTrend(row: selected)
                        ModelsTokenMix(row: selected)
                        ModelsCatalogFacts(
                            row: selected,
                            rangeDays: presentation.range.days,
                            catalogIsAvailable: presentation.catalogIsAvailable
                        )
                        footnotes(selected)
                    }
                } else {
                    ModelsEmptyState(
                        symbol: "cursorarrow.rays",
                        title: ModelsPresentation.noSelectionTitle,
                        detail: presentation.isEmptyFilter
                            ? ModelsPresentation.noMatchDetail
                            : ModelsPresentation.noSelectionDetail,
                        identifier: "models-no-selection"
                    )
                }
            }
            .padding(.leading, Spacing.section)
            .padding(.vertical, Spacing.base)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("models-detail-rail")
    }

    private func summary(_ row: ModelUsageRow) -> some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.micro) {
                Text(row.name)
                    .font(.gsTitle)
                    .foregroundStyle(Palette.ink)
                    .lineLimit(2)
                if row.isFree {
                    ModelsFreeTag()
                }
            }

            Text("\(row.familyText) · OpenCode usage export")
                .font(.gsLabel)
                .foregroundStyle(Palette.inkTertiary)
                .lineLimit(2)
        }
        .accessibilityElement(children: .combine)
    }

    private func footnotes(_ row: ModelUsageRow) -> some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            if row.isFree {
                Text(ModelsPresentation.freeNote)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.greenInk)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text(ModelsPresentation.shareFootnote)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("models-footnotes")
    }
}

private struct ModelsDetailStatGrid: View {
    let row: ModelUsageRow
    let rangeDays: Int

    private let columns = [
        GridItem(.flexible(), spacing: Spacing.tight),
        GridItem(.flexible(), spacing: Spacing.tight),
    ]

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.tight) {
            ModelsDetailStat(
                label: "Requests",
                value: HistoryFormat.number(row.requests),
                caption: "in this range"
            )
            ModelsDetailStat(
                label: "Tokens",
                value: HistoryFormat.compact(row.tokens),
                caption: "all token types"
            )
            ModelsDetailStat(
                label: "Share of tokens",
                value: HistoryFormat.percent(row.share),
                caption: "of recorded tokens"
            )
            ModelsDetailStat(
                label: "List price",
                value: HistoryFormat.money(row.listPriceUSD),
                caption: "estimated at list"
            )
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("models-detail-stats")
    }
}

private struct ModelsDetailStat: View {
    let label: String
    let value: String
    let caption: String

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.gap) {
            Text(label)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
                .lineLimit(1)
            Text(value)
                .font(.gsNumber(16))
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(caption)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkTertiary)
                .lineLimit(1)
        }
        .padding(Spacing.base)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Palette.inset,
            in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                .strokeBorder(Palette.separator, lineWidth: SurfaceMetrics.borderWidth)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(value), \(caption)")
    }
}

private struct ModelsTokenTrend: View {
    let row: ModelUsageRow

    private var maxTokens: Int {
        max(1, row.trend.map(\.tokens).max() ?? 0)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.micro) {
            sectionTitle("Daily tokens", subtitle: "last 14 days")

            HStack(alignment: .bottom, spacing: Spacing.gap) {
                ForEach(row.trend) { day in
                    VStack(spacing: Spacing.none) {
                        Spacer(minLength: Spacing.none)
                        bar(for: day)
                            .frame(maxWidth: ModelsMetrics.trendBarMaxWidth)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: ModelsMetrics.trendHeight, alignment: .bottom)
                    .accessibilityElement()
                    .accessibilityLabel(accessibilityLabel(for: day))
                }
            }
            .frame(height: ModelsMetrics.trendHeight)

            ModelsHairline()

            HStack(alignment: .firstTextBaseline, spacing: Spacing.micro) {
                Text(startLabel)
                Spacer(minLength: Spacing.micro)
                Text("Today so far")
            }
            .font(.gsMicro)
            .foregroundStyle(Palette.inkTertiary)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("models-trend")
    }

    @ViewBuilder
    private func bar(for day: ModelTrendDay) -> some View {
        if day.isRecorded {
            Capsule()
                .fill(ChartPalette.tokens)
                .frame(height: barHeight(for: day))
        } else {
            Capsule()
                .strokeBorder(Palette.separator, lineWidth: SurfaceMetrics.borderWidth)
                .frame(height: ModelsMetrics.trendMissingHeight)
        }
    }

    private func barHeight(for day: ModelTrendDay) -> CGFloat {
        guard day.tokens > 0 else { return 2 }
        return max(
            2,
            ModelsMetrics.trendHeight * CGFloat(day.tokens) / CGFloat(maxTokens)
        )
    }

    private var startLabel: String {
        guard let first = row.trend.first?.date else { return "" }
        return HistoryFormat.peakDate(first)
    }

    private func accessibilityLabel(for day: ModelTrendDay) -> String {
        let date = HistoryFormat.peakDate(day.date)
        guard day.isRecorded else { return "\(date): no records" }
        return "\(date): \(HistoryFormat.number(day.tokens)) tokens"
    }
}

private struct ModelsTokenMix: View {
    let row: ModelUsageRow

    private var parts: [(part: ModelTokenMixPart, color: Color)] {
        row.tokenMix.map { part in
            let color: Color = switch part.kind {
            case .input: ChartPalette.requests
            case .output: ChartPalette.tokens
            case .cache: Palette.grey
            }
            return (part, color)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.base) {
            sectionTitle("Token mix", subtitle: nil)

            GeometryReader { proxy in
                HStack(spacing: Spacing.none) {
                    ForEach(parts.indices, id: \.self) { index in
                        Rectangle()
                            .fill(parts[index].color)
                            .frame(width: proxy.size.width * parts[index].part.share)
                    }
                }
            }
            .frame(height: ModelsMetrics.mixHeight)
            .clipShape(Capsule())

            VStack(alignment: .leading, spacing: Spacing.tight) {
                ForEach(parts.indices, id: \.self) { index in
                    let item = parts[index]
                    HStack(spacing: Spacing.micro) {
                        Circle()
                            .fill(item.color)
                            .frame(width: ModelsMetrics.mixDot, height: ModelsMetrics.mixDot)
                            .accessibilityHidden(true)
                        Text(item.part.label)
                            .foregroundStyle(Palette.inkSecondary)
                        Spacer(minLength: Spacing.micro)
                        Text(HistoryFormat.compact(item.part.tokens))
                            .foregroundStyle(Palette.ink)
                        Text(HistoryFormat.percent(item.part.share))
                            .foregroundStyle(Palette.inkTertiary)
                            .frame(width: ModelsMetrics.mixPercentWidth, alignment: .trailing)
                    }
                    .font(.gsLabel)
                    .monospacedDigit()
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("models-token-mix")
    }
}

private struct ModelsCatalogFacts: View {
    let row: ModelUsageRow
    let rangeDays: Int
    let catalogIsAvailable: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.base) {
            sectionTitle("Catalog", subtitle: catalogIsAvailable ? "published metadata" : "unavailable")

            VStack(alignment: .leading, spacing: Spacing.tight) {
                fact("Active", "\(row.activeDays) of \(rangeDays) days")
                fact("Context", row.catalog?.contextLimit.map { "\(HistoryFormat.compact($0)) tokens" } ?? "—")
                fact("Input", price(row.catalog?.inputPricePerMillion))
                fact("Output", price(row.catalog?.outputPricePerMillion))
            }

            if !catalogIsAvailable {
                Text(ModelsPresentation.missingCatalogNote)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            } else if row.catalog == nil {
                Text("Not in catalog. Requests and tokens still come from the export.")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("models-catalog-facts")
    }

    private func fact(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.base) {
            Text(label)
                .foregroundStyle(Palette.inkSecondary)
            Spacer(minLength: Spacing.base)
            Text(value)
                .foregroundStyle(Palette.ink)
                .monospacedDigit()
        }
        .font(.gsLabel)
        .accessibilityElement(children: .combine)
    }

    private func price(_ value: Double?) -> String {
        guard let value else { return "—" }
        return HistoryFormat.money(value) + " / 1M"
    }
}

// MARK: - Shared pieces

private struct ModelsMenuLabel: View {
    let title: String
    let symbol: String

    var body: some View {
        HStack(spacing: Spacing.micro) {
            Image(systemName: symbol)
                .font(.gsIcon)
                .foregroundStyle(Palette.inkTertiary)
                .accessibilityHidden(true)
            Text(title)
                .font(.gsBody)
                .foregroundStyle(Palette.inkSecondary)
                .lineLimit(1)
            Spacer(minLength: Spacing.gap)
            Image(systemName: "chevron.down")
                .font(.gsMicro)
                .foregroundStyle(Palette.inkTertiary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, Spacing.base)
        .frame(height: 26)
        .background(
            Palette.inset,
            in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                .strokeBorder(Palette.separator, lineWidth: SurfaceMetrics.borderWidth)
                .allowsHitTesting(false)
        }
    }
}

private struct ModelsFreeTag: View {
    var body: some View {
        Text("Free")
            .font(.gsLabel)
            .foregroundStyle(Palette.greenInk)
            .padding(.horizontal, ModelsMetrics.freeTagHorizontal)
            .padding(.vertical, ModelsMetrics.freeTagVertical)
            .background(Palette.freeTagFill, in: Capsule())
            .overlay {
                Capsule()
                    .strokeBorder(Palette.freeTagStroke, lineWidth: SurfaceMetrics.borderWidth)
            }
            .accessibilityLabel("Free model")
    }
}

private struct ModelsEmptyState: View {
    let symbol: String
    let title: String
    let detail: String
    let identifier: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: Spacing.base) {
            Image(systemName: symbol)
                .font(.gsNumber(22))
                .foregroundStyle(Palette.inkTertiary)
                .accessibilityHidden(true)
            Text(title)
                .font(.gsTitle)
                .foregroundStyle(Palette.ink)
            Text(detail)
                .font(.gsBody)
                .foregroundStyle(Palette.inkSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(.gsBody)
                    .buttonStyle(.plain)
                    .foregroundStyle(Palette.link)
                    .padding(.top, Spacing.micro)
            }
        }
        .padding(Spacing.section)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(identifier)
    }
}

private func sectionTitle(_ title: String, subtitle: String?) -> some View {
    HStack(alignment: .firstTextBaseline, spacing: Spacing.micro) {
        Text(title)
            .font(.gsMicro)
            .foregroundStyle(Palette.inkSecondary)
        if let subtitle {
            Text(subtitle)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkTertiary)
        }
    }
}

private struct ModelsHairline: View {
    var body: some View {
        Rectangle()
            .fill(Palette.separator)
            .frame(height: SurfaceMetrics.borderWidth)
    }
}
