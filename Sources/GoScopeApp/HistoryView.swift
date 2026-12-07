import SwiftUI
import GoScopeCore

/// The History page: thirty days of the OpenCode usage export, grouped into
/// local days. Everything here is derived from stored CSV rows; the meter is
/// intentionally absent so an allowance number can never be read as history.
///
/// The page is one flat, full-width column: header, four metric cards, the
/// activity card, the selected day, then the local-day note and disclosures.
struct HistoryView: View {
    let store: GoScopeStore

    @State private var range: HistoryRange = .thirtyDays
    @State private var selectedDate: Date?
    @State private var chartMetric: HistoryChartMetric = .requests

    var body: some View {
        TimelineView(.periodic(from: .now, by: StatusDerivation.headerRefreshInterval)) { _ in
            let presentation = store.historyPresentation(for: range)
            let selectedDay = selectedDay(in: presentation)

            VStack(alignment: .leading, spacing: Spacing.section) {
                header(presentation)

                if presentation.hasSuccessfulExport {
                    if let notice = presentation.notice {
                        noticeView(notice)
                    }

                    HistoryMetricCards(presentation: presentation)

                    if presentation.isEmpty {
                        Text("The last export has no usage in these \(range.days) days.")
                            .font(.gsBody)
                            .foregroundStyle(Palette.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    HistoryActivityCard(
                        presentation: presentation,
                        metric: $chartMetric,
                        range: $range,
                        selectedDate: selectedDay?.date,
                        onSelect: select
                    )

                    if let selectedDay {
                        HistoryDayCard(day: selectedDay, presentation: presentation)
                    }
                } else {
                    emptyState(presentation)
                }

                supportingInfo(presentation)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityIdentifier("history-page")
    }

    // MARK: Header

    private func header(_ presentation: HistoryPresentation) -> some View {
        VStack(alignment: .leading, spacing: Spacing.base) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.base) {
                Text("Usage history")
                    .font(.gsHeadline)
                    .foregroundStyle(Palette.ink)

                Spacer(minLength: Spacing.base)

                if let freshness = presentation.freshnessText {
                    freshnessIndicator(freshness, status: presentation.status)
                }

                refreshButton
            }

            Text("Requests and tokens from the OpenCode usage export. The live meter lives on Overview.")
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func freshnessIndicator(_ text: String, status: HistoryStatus) -> some View {
        HStack(spacing: Spacing.micro) {
            Circle()
                .fill(freshnessTint(for: status))
                .frame(width: 6, height: 6)
                .accessibilityHidden(true)
            Text(text)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
                .monospacedDigit()
                .lineLimit(1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(text)
        .accessibilityIdentifier("history-freshness")
    }

    private func freshnessTint(for status: HistoryStatus) -> Color {
        switch status {
        case .fresh:
            Palette.green
        case .stale, .rateLimited:
            Palette.amber
        case .unauthorized, .forbidden:
            Palette.red
        case .unavailable, .waitingForFirstExport:
            Palette.grey
        }
    }

    private var refreshButton: some View {
        let control = store.historyRefreshControl
        return Button {
            switch control.action {
            case .checkAgain:
                Task { await store.checkHistoryAgain() }
            case .refreshExport:
                Task { await store.refreshExport() }
            case nil:
                break
            }
        } label: {
            HStack(spacing: Spacing.micro) {
                Image(systemName: "arrow.clockwise")
                    .font(.gsIcon)
                if control.showsTitle {
                    Text(control.title)
                        .font(.gsBody)
                }
            }
            .foregroundStyle(control.isEnabled ? Palette.inkSecondary : Palette.inkTertiary)
            .frame(minWidth: 24, minHeight: 24)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!control.isEnabled)
        .help(control.help)
        .accessibilityLabel(control.title)
        .accessibilityIdentifier("history-refresh")
    }

    // MARK: States

    private func emptyState(_ presentation: HistoryPresentation) -> some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.base) {
                Text("No usage history yet")
                    .font(.gsTitle)
                    .foregroundStyle(Palette.ink)
                Spacer(minLength: Spacing.base)
                HistoryRangePill(range: $range)
            }
            VStack(alignment: .leading, spacing: Spacing.tight) {
                Text("No usage export has succeeded for this account. The first export usually appears within a minute. Your meter and forecast are unaffected.")
                    .font(.gsBody)
                    .foregroundStyle(Palette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(presentation.freshnessText ?? "Last attempt: none yet.")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkTertiary)
            }
            .accessibilityElement(children: .combine)
        }
        .padding(Spacing.inset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Palette.inset,
            in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("history-empty")
    }

    private func noticeView(_ notice: HistoryNotice) -> some View {
        VStack(alignment: .leading, spacing: Spacing.micro) {
            NoticeView(tone: notice.tone, title: notice.title, text: notice.detail)
            if let retryText = notice.retryText {
                Text(retryText)
                    .font(.gsLabel)
                    .foregroundStyle(notice.tone.color)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            [notice.title, notice.detail, notice.retryText]
                .compactMap { $0 }
                .joined(separator: " ")
        )
        .accessibilityIdentifier("history-notice")
    }

    // MARK: Supporting information

    private func supportingInfo(_ presentation: HistoryPresentation) -> some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            HistoryHairline()

            Text(presentation.localDayNote)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Spacing.base)

            if presentation.hasSuccessfulExport {
                table(presentation)
            }

            disclosure
        }
        .padding(.top, Spacing.micro)
    }

    // MARK: Table

    private func table(_ presentation: HistoryPresentation) -> some View {
        DisclosureGroup("Show as table") {
            VStack(spacing: Spacing.none) {
                tableRow(
                    date: "Date",
                    requests: "Requests",
                    tokens: "Tokens",
                    price: "List price",
                    isHeader: true
                )
                HistoryHairline()

                ForEach(presentation.days.reversed()) { day in
                    tableRow(
                        date: HistoryFormat.tableDate(day.date),
                        requests: day.metrics.map { HistoryFormat.number($0.requests) }
                            ?? HistoryFormat.gapWord(day.availability),
                        tokens: day.metrics.map { HistoryFormat.compact($0.totalTokens) } ?? "—",
                        price: day.metrics.map { HistoryFormat.money($0.costUSD) } ?? "—",
                        isHeader: false
                    )
                    if day.id != presentation.days.first?.id {
                        HistoryHairline()
                    }
                }
            }
            .padding(.top, Spacing.micro)
        }
        .font(.gsLabel)
        .foregroundStyle(Palette.inkSecondary)
        .accessibilityIdentifier("history-table")
    }

    private func tableRow(
        date: String,
        requests: String,
        tokens: String,
        price: String,
        isHeader: Bool
    ) -> some View {
        HStack(spacing: Spacing.base) {
            Text(date)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(requests)
                .frame(width: 128, alignment: .trailing)
            Text(tokens)
                .frame(width: 90, alignment: .trailing)
            Text(price)
                .frame(width: 90, alignment: .trailing)
        }
        .font(isHeader ? .gsMicro : .gsLabel)
        .foregroundStyle(isHeader ? Palette.inkSecondary : Palette.ink)
        .monospacedDigit()
        .padding(.vertical, Spacing.micro)
        .accessibilityElement(children: .combine)
    }

    // MARK: Disclosure

    private var disclosure: some View {
        DisclosureGroup("What am I looking at?") {
            VStack(alignment: .leading, spacing: Spacing.micro) {
                Text("History comes from OpenCode’s usage export, fetched about every 30 minutes. It is not your live allowance, and list price is not an allowance or a bill.")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
                Text("OpenCode reports usage by UTC day. GoScope places each UTC day in the local day containing noon UTC, so a local day can include a little of its neighbour.")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, Spacing.micro)
        }
        .font(.gsLabel)
        .foregroundStyle(Palette.inkSecondary)
        .accessibilityIdentifier("history-disclosure")
    }

    // MARK: Selection

    private func select(_ date: Date) {
        selectedDate = date
    }

    private func selectedDay(in presentation: HistoryPresentation) -> HistoryDay? {
        if let selectedDate,
           let day = presentation.days.first(where: { $0.date == selectedDate }) {
            return day
        }
        return presentation.selectedDay
    }
}

// MARK: - Chart metric

private enum HistoryChartMetric: String, CaseIterable, Identifiable {
    case requests
    case tokens

    private struct Style {
        let label: String
        let tint: Color
        let scaleStep: Double
        let chart: KeyPath<HistoryPresentation, HistoryChart>
        let isCompact: Bool
    }

    var id: String { rawValue }

    private var style: Style {
        switch self {
        case .requests:
            Style(
                label: "Requests",
                tint: ChartPalette.requests,
                scaleStep: 500,
                chart: \.requestsChart,
                isCompact: false
            )
        case .tokens:
            Style(
                label: "Tokens",
                tint: ChartPalette.tokens,
                scaleStep: 5_000_000,
                chart: \.tokensChart,
                isCompact: true
            )
        }
    }

    var label: String { style.label }
    var tint: Color { style.tint }

    /// The chart rounds its top to a round step so the bars stay comparable
    /// between refreshes instead of rescaling to one noisy peak.
    var scaleStep: Double { style.scaleStep }

    func chart(in presentation: HistoryPresentation) -> HistoryChart {
        presentation[keyPath: style.chart]
    }

    func valueLabel(_ value: Int) -> String {
        style.isCompact ? HistoryFormat.compact(value) : HistoryFormat.number(value)
    }
}

// MARK: - Metric cards

private struct HistoryMetricCards: View {
    let presentation: HistoryPresentation

    var body: some View {
        let totals = presentation.totals
        HStack(alignment: .top, spacing: Spacing.base) {
            card(
                label: "Requests",
                value: HistoryFormat.number(totals.requests),
                caption: "in this range",
                icon: "arrow.up.arrow.down",
                tint: ChartPalette.requests,
                identifier: "history-metric-requests"
            )
            card(
                label: "Tokens",
                value: HistoryFormat.compact(totals.totalTokens),
                caption: "all token types",
                icon: "circle.hexagongrid",
                tint: ChartPalette.tokens,
                identifier: "history-metric-tokens"
            )
            card(
                label: "List price",
                value: HistoryFormat.money(totals.costUSD),
                caption: "estimated at list",
                icon: "dollarsign",
                tint: Palette.inkSecondary,
                identifier: "history-metric-list-price"
            )
            card(
                label: "Days with records",
                value: HistoryFormat.number(totals.recordedDays),
                caption: "of \(totals.rangeDays) days",
                icon: "calendar",
                tint: Palette.inkSecondary,
                identifier: "history-metric-days"
            )
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("history-totals")
    }

    private func card(
        label: String,
        value: String,
        caption: String,
        icon: String,
        tint: Color,
        identifier: String
    ) -> some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            HStack(spacing: Spacing.tight) {
                ZStack {
                    RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                        .fill(tint.opacity(ChartPalette.iconTileWash))
                    Image(systemName: icon)
                        .font(.gsTileIcon)
                        .foregroundStyle(tint)
                }
                .frame(width: 22, height: 22)
                .accessibilityHidden(true)

                Text(label)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            Text(value)
                .font(.gsNumber(24))
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            Text(caption)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkTertiary)
                .lineLimit(1)
        }
        .padding(Spacing.inset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Palette.inset,
            in: RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
                .strokeBorder(Palette.separator, lineWidth: SurfaceMetrics.borderWidth)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(value), \(caption)")
        .accessibilityIdentifier(identifier)
    }
}

// MARK: - Activity card

private struct HistoryActivityCard: View {
    let presentation: HistoryPresentation
    @Binding var metric: HistoryChartMetric
    @Binding var range: HistoryRange
    let selectedDate: Date?
    let onSelect: (Date) -> Void

    private var chart: HistoryChart { metric.chart(in: presentation) }

    private var peakCaption: String {
        guard let peak = chart.peak else { return "No recorded days in this range" }
        return "Peak \(metric.label.lowercased()) · \(HistoryFormat.peakDate(peak.date))"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.inset) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.base) {
                HStack(spacing: Spacing.tight) {
                    Text("Usage activity")
                        .font(.gsHeadline)
                        .foregroundStyle(Palette.ink)
                    Text("local days")
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkTertiary)
                }

                Spacer(minLength: Spacing.base)

                Picker("Metric", selection: $metric) {
                    ForEach(HistoryChartMetric.allCases) { value in
                        Text(value.label).tag(value)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 152)
                .accessibilityIdentifier("history-metric")
            }

            HStack(alignment: .bottom, spacing: Spacing.frame) {
                VStack(alignment: .leading, spacing: Spacing.micro) {
                    Text(chart.peak.map { metric.valueLabel($0.value) } ?? "—")
                        .font(.gsNumber(36))
                        .foregroundStyle(Palette.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    HStack(spacing: Spacing.micro) {
                        Circle()
                            .fill(ChartPalette.peak)
                            .frame(width: 6, height: 6)
                            .accessibilityHidden(true)
                        Text(peakCaption)
                            .font(.gsBody)
                            .foregroundStyle(Palette.inkSecondary)
                            .monospacedDigit()
                    }
                }

                Spacer(minLength: Spacing.base)

                HistoryRangePill(range: $range)
            }

            HistoryActivityChart(
                chart: chart,
                metric: metric,
                selectedDate: selectedDate,
                onSelect: onSelect
            )
            .frame(height: 196)

            HistoryGapLegend(note: presentation.gapsNote, points: chart.points)
        }
        .padding(Spacing.inset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Palette.inset,
            in: RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
                .strokeBorder(Palette.separator, lineWidth: SurfaceMetrics.borderWidth)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("history-activity-card")
    }
}

private struct HistoryRangePill: View {
    @Binding var range: HistoryRange

    var body: some View {
        ZStack {
            HStack(spacing: Spacing.micro) {
                Text(range.label)
                    .font(.gsMicro)
                Image(systemName: "chevron.down")
                    .font(.gsMicro)
            }
            .foregroundStyle(Palette.greenInk)
            .padding(.horizontal, Spacing.base)
            .frame(height: 24)
            .background(ChartPalette.rangePillFill, in: Capsule())
            .accessibilityHidden(true)

            Menu {
                ForEach(HistoryRange.allCases) { value in
                    Button {
                        range = value
                    } label: {
                        if value == range {
                            Label(value.label, systemImage: "checkmark")
                        } else {
                            Text(value.label)
                        }
                    }
                }
            } label: {
                Color.clear
                    .contentShape(Rectangle())
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .frame(width: 82, height: 24)
            .accessibilityLabel("Range, \(range.label)")
            .accessibilityIdentifier("history-range")
            .help("Change the history range")
        }
    }
}

private struct HistoryGapLegend: View {
    let note: String?
    let points: [HistoryChartPoint]

    private var hasNoRecords: Bool {
        points.contains { $0.availability == .noRecords }
    }

    private var hasUncovered: Bool {
        points.contains { $0.availability == .notCovered }
    }

    var body: some View {
        if note != nil || hasNoRecords || hasUncovered {
            HStack(alignment: .center, spacing: Spacing.inset) {
                if let note {
                    Text(note)
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: Spacing.base)

                if hasNoRecords {
                    legendItem {
                        Circle()
                            .strokeBorder(Palette.inkTertiary, lineWidth: 1)
                            .frame(width: 5, height: 5)
                    } label: {
                        Text("No records")
                    }
                }

                if hasUncovered {
                    legendItem {
                        Capsule()
                            .strokeBorder(
                                Palette.inkTertiary,
                                style: StrokeStyle(lineWidth: 1, dash: [1, 1])
                            )
                            .frame(width: 9, height: 4)
                    } label: {
                        Text("Before export window")
                    }
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("history-gap-legend")
        }
    }

    private func legendItem<Marker: View, Label: View>(
        @ViewBuilder marker: () -> Marker,
        @ViewBuilder label: () -> Label
    ) -> some View {
        HStack(spacing: Spacing.micro) {
            marker()
                .accessibilityHidden(true)
            label()
                .font(.gsLabel)
                .foregroundStyle(Palette.inkTertiary)
        }
    }
}

// MARK: - Activity chart

private struct HistoryActivityChart: View {
    let chart: HistoryChart
    let metric: HistoryChartMetric
    let selectedDate: Date?
    let onSelect: (Date) -> Void

    @State private var hoveredDate: Date?

    private let topInset: CGFloat = 10
    private let bottomInset: CGFloat = 24
    private let tickMargin: CGFloat = 26

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let plotHeight = max(1, size.height - topInset - bottomInset)
            let slotWidth = size.width / CGFloat(max(chart.points.count, 1))
            let baselineY = topInset + plotHeight
            let barWidth = barWidth(for: slotWidth)
            let scale = scaleMax()

            ZStack(alignment: .topLeading) {
                Rectangle()
                    .fill(Palette.separator)
                    .frame(width: size.width, height: SurfaceMetrics.borderWidth)
                    .position(x: size.width / 2, y: baselineY)

                ForEach(Array(chart.points.enumerated()), id: \.element.id) { index, point in
                    slot(
                        for: point,
                        slotWidth: slotWidth,
                        plotHeight: plotHeight,
                        barWidth: barWidth,
                        scale: scale
                    )
                    .frame(width: max(18, slotWidth), height: plotHeight)
                    .position(
                        x: slotWidth * (CGFloat(index) + 0.5),
                        y: topInset + plotHeight / 2
                    )
                }

                ForEach(Array(chart.points.enumerated()), id: \.element.id) { index, point in
                    if point.value == nil {
                        gapMark(for: point.availability)
                            .position(
                                x: slotWidth * (CGFloat(index) + 0.5),
                                y: baselineY - 2
                            )
                    }
                }

                ForEach(tickIndices, id: \.self) { index in
                    tickLabel(for: index)
                        .position(
                            x: clampedX(
                                slotWidth * (CGFloat(index) + 0.5),
                                width: size.width
                            ),
                            y: baselineY + 13
                        )
                }

                if let hoveredPoint {
                    tooltip(for: hoveredPoint, size: size, plotHeight: plotHeight, scale: scale)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(chart.title) chart")
        .accessibilityValue(accessibilityValue)
        .accessibilityIdentifier("history-chart-\(metric.rawValue)")
    }

    // MARK: Scales and geometry

    private var peakPoint: HistoryChartPoint? {
        guard let peak = chart.peak else { return nil }
        return chart.points.first { $0.date == peak.date }
    }

    private var hoveredPoint: HistoryChartPoint? {
        guard let hoveredDate else { return nil }
        return chart.points.first { $0.date == hoveredDate }
    }

    private var tickIndices: [Int] {
        guard chart.points.count > 1 else { return chart.points.isEmpty ? [] : [0] }
        if chart.points.count <= 7 {
            return Array(0..<chart.points.count)
        }
        return [0, chart.points.count / 2, chart.points.count - 1]
    }

    private func scaleMax() -> Double {
        let peak = chart.points.compactMap(\.value).max() ?? 0
        return max(metric.scaleStep, ceil(Double(peak) / metric.scaleStep) * metric.scaleStep)
    }

    private func barWidth(for slotWidth: CGFloat) -> CGFloat {
        let cap: CGFloat = chart.points.count <= 7 ? 56 : 18
        return max(4, min(cap, slotWidth * 0.38))
    }

    private func barHeight(_ value: Int, plotHeight: CGFloat, scale: Double) -> CGFloat {
        max(2, plotHeight * CGFloat(Double(value) / scale))
    }

    private func clampedX(_ x: CGFloat, width: CGFloat) -> CGFloat {
        min(max(x, tickMargin), max(tickMargin, width - tickMargin))
    }

    // MARK: Bars

    private func slot(
        for point: HistoryChartPoint,
        slotWidth: CGFloat,
        plotHeight: CGFloat,
        barWidth: CGFloat,
        scale: Double
    ) -> some View {
        let isSelected = selectedDate == point.date

        return Button {
            onSelect(point.date)
        } label: {
            ZStack(alignment: .bottom) {
                if let value = point.value {
                    let height = barHeight(value, plotHeight: plotHeight, scale: scale)
                    Capsule()
                        .fill(fill(for: point, isSelected: isSelected))
                        .frame(width: barWidth, height: height)
                        .overlay {
                            // Centred, so the halo sits 3 pt off the bar on every
                            // side rather than only at the bottom.
                            if isSelected {
                                RoundedRectangle(
                                    cornerRadius: barWidth / 2 + 3,
                                    style: .continuous
                                )
                                .strokeBorder(Palette.ink, lineWidth: 1)
                                .frame(width: barWidth + 6, height: height + 6)
                                .allowsHitTesting(false)
                            }
                        }
                }
            }
            .frame(width: max(18, slotWidth), height: plotHeight, alignment: .bottom)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            if hovering {
                hoveredDate = point.date
            } else if hoveredDate == point.date {
                hoveredDate = nil
            }
        }
        .accessibilityLabel(barLabel(for: point))
        .accessibilityHint("Shows this day’s details")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func fill(for point: HistoryChartPoint, isSelected: Bool) -> Color {
        if isSelected { return ChartPalette.selection }
        if peakPoint?.date == point.date { return ChartPalette.peak }
        return metric.tint
    }

    private func barLabel(for point: HistoryChartPoint) -> String {
        let date = HistoryFormat.peakDate(point.date)
        guard let value = point.value else {
            return "\(date): \(HistoryFormat.gapWord(point.availability).lowercased())"
        }
        return "\(date): \(HistoryFormat.number(value)) \(metric.label.lowercased())"
    }

    // MARK: Gap marks and ticks

    @ViewBuilder
    private func gapMark(for availability: HistoryDayAvailability) -> some View {
        switch availability {
        case .notCovered:
            Capsule()
                .strokeBorder(
                    Palette.inkTertiary,
                    style: StrokeStyle(lineWidth: 1, dash: [1, 1])
                )
                .frame(width: 9, height: 4)
        case .recorded:
            EmptyView()
        case .noRecords, .notExported:
            Circle()
                .strokeBorder(Palette.inkTertiary, lineWidth: 1)
                .frame(width: 5, height: 5)
        }
    }

    private func tickLabel(for index: Int) -> some View {
        let isLast = index == chart.points.count - 1
        return Text(isLast ? "Today" : HistoryFormat.peakDate(chart.points[index].date))
            .font(.gsLabel)
            .foregroundStyle(isLast ? Palette.inkSecondary : Palette.inkTertiary)
            .fixedSize()
    }

    // MARK: Tooltip

    private func tooltip(
        for point: HistoryChartPoint,
        size: CGSize,
        plotHeight: CGFloat,
        scale: Double
    ) -> some View {
        let baselineY = topInset + plotHeight
        let height = point.value.map { barHeight($0, plotHeight: plotHeight, scale: scale) } ?? 0
        let y = max(24, baselineY - height - 22)

        return VStack(spacing: Spacing.gap) {
            Text(HistoryFormat.dayTitle(point.date))
                .font(.gsMicro)
                .foregroundStyle(Palette.inkSecondary)
            Text(point.value.map { metric.valueLabel($0) }
                ?? HistoryFormat.gapWord(point.availability))
                .font(.gsNumber(12))
                .foregroundStyle(Palette.ink)
        }
        .padding(.horizontal, Spacing.tight)
        .padding(.vertical, Spacing.micro)
        .background(
            .regularMaterial,
            in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                .strokeBorder(Palette.separator, lineWidth: SurfaceMetrics.borderWidth)
        }
        .fixedSize()
        .position(
            x: min(max(slotCenter(for: point, width: size.width), 74), max(74, size.width - 74)),
            y: y
        )
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func slotCenter(for point: HistoryChartPoint, width: CGFloat) -> CGFloat {
        guard let index = chart.points.firstIndex(where: { $0.date == point.date }) else {
            return width / 2
        }
        let slotWidth = width / CGFloat(max(chart.points.count, 1))
        return slotWidth * (CGFloat(index) + 0.5)
    }

    private var accessibilityValue: String {
        let recorded = chart.points.filter { $0.value != nil }.count
        guard let peak = chart.peak else {
            return "\(recorded) days with records. No peak."
        }
        return "\(recorded) days with records. Peak \(metric.valueLabel(peak.value))."
    }
}

// MARK: - Day card

private struct HistoryDayCard: View {
    let day: HistoryDay
    let presentation: HistoryPresentation

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.base) {
            if let metrics = day.metrics {
                recorded(metrics: metrics)
            } else {
                gap
            }
        }
        .padding(Spacing.inset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Palette.inset,
            in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("history-day-detail")
    }

    private func recorded(metrics: HistoryMetrics) -> some View {
        VStack(alignment: .leading, spacing: Spacing.base) {
            heading

            HStack(alignment: .top, spacing: Spacing.frame) {
                DayMetricColumn(label: "Requests", value: HistoryFormat.number(metrics.requests))
                DayMetricColumn(label: "Input", value: HistoryFormat.compact(metrics.inputTokens))
                DayMetricColumn(label: "Output", value: HistoryFormat.compact(metrics.outputTokens))
                DayMetricColumn(label: "Cache", value: HistoryFormat.compact(metrics.cacheTokens))
                DayMetricColumn(
                    label: "List price",
                    value: HistoryFormat.money(metrics.costUSD),
                    emphasized: true
                )
            }

            HistoryHairline()

            VStack(alignment: .leading, spacing: Spacing.tight) {
                HStack(spacing: Spacing.micro) {
                    Text("Top models")
                        .font(.gsMicro)
                        .foregroundStyle(Palette.inkSecondary)
                    Text("by tokens")
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkTertiary)
                    Spacer(minLength: Spacing.base)
                    Text("\(HistoryFormat.compact(metrics.totalTokens)) tokens")
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkTertiary)
                        .monospacedDigit()
                }

                if !day.models.isEmpty {
                    HistoryModelRows(day: day, presentation: presentation)
                }
            }
        }
    }

    private var gap: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.base) {
            heading
            Spacer(minLength: Spacing.base)
            if let note = presentation.note(for: day) {
                Text(note)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
                    .multilineTextAlignment(.trailing)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var heading: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.base) {
            Text(HistoryFormat.dayTitle(day.date))
                .font(.gsHeadline)
                .foregroundStyle(Palette.ink)

            if day.isPartial {
                Text("Today so far")
                    .font(.gsMicro)
                    .foregroundStyle(Palette.inkSecondary)
            }
        }
    }
}

private struct DayMetricColumn: View {
    let label: String
    let value: String
    var emphasized = false

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.gap) {
            Text(label)
                .font(.gsMicro)
                .foregroundStyle(Palette.inkSecondary)
            Text(value)
                .font(.gsNumber(emphasized ? 16 : 13, weight: emphasized ? .semibold : .medium))
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(value)")
    }
}

private struct HistoryModelRows: View {
    let day: HistoryDay
    let presentation: HistoryPresentation

    private var shownModels: [HistoryModelSummary] {
        Array(day.models.prefix(3))
    }

    private var otherShare: Double {
        presentation.otherModelsShare(in: day)
    }

    private var otherTokens: Int {
        presentation.otherModelsTokens(in: day)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            ForEach(Array(shownModels.enumerated()), id: \.element.id) { index, model in
                modelRow(
                    model,
                    tint: ChartPalette.model(index),
                    share: presentation.share(of: model, in: day)
                )
            }

            if otherShare > 0.0001 {
                HStack(spacing: Spacing.base) {
                    HStack(spacing: Spacing.micro + Spacing.gap) {
                        RoundedRectangle(cornerRadius: Radius.cell, style: .continuous)
                            .fill(Palette.grey)
                            .frame(width: 6, height: 6)
                            .accessibilityHidden(true)
                        Text("Other")
                            .font(.gsBody)
                            .foregroundStyle(Palette.inkSecondary)
                    }
                    Spacer(minLength: Spacing.base)
                    Text(HistoryFormat.percent(otherShare))
                        .font(.gsNumber(11, weight: .medium))
                        .foregroundStyle(Palette.inkTertiary)
                        .frame(width: 34, alignment: .trailing)
                    Text(HistoryFormat.compact(otherTokens))
                        .font(.gsNumber(11, weight: .regular))
                        .foregroundStyle(Palette.inkTertiary)
                        .frame(width: 44, alignment: .trailing)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(
                    "Other, \(HistoryFormat.percent(otherShare)) of tokens, \(HistoryFormat.number(otherTokens)) tokens"
                )
            }
        }
    }

    private func modelRow(
        _ model: HistoryModelSummary,
        tint: Color,
        share: Double
    ) -> some View {
        HStack(spacing: Spacing.base) {
            HStack(spacing: Spacing.micro + Spacing.gap) {
                RoundedRectangle(cornerRadius: Radius.cell, style: .continuous)
                    .fill(tint)
                    .frame(width: 6, height: 6)
                    .accessibilityHidden(true)
                Text(model.name)
                    .font(.gsBody)
                    .foregroundStyle(Palette.ink)
                    .lineLimit(1)
                    .truncationMode(.tail)
                if model.isFree {
                    Text("Free")
                        .font(.gsMicro)
                        .foregroundStyle(Palette.inkSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(Palette.cellEmpty)
                    Rectangle()
                        .fill(tint.opacity(ChartPalette.modelShareBar))
                        .frame(width: geometry.size.width * share)
                }
            }
            .frame(minWidth: 90, maxWidth: 260, minHeight: 3, maxHeight: 3)
            .clipShape(RoundedRectangle(cornerRadius: Radius.cell, style: .continuous))
            .accessibilityHidden(true)

            Text(HistoryFormat.percent(share))
                .font(.gsNumber(11, weight: .medium))
                .foregroundStyle(Palette.inkSecondary)
                .frame(width: 34, alignment: .trailing)
            Text(HistoryFormat.compact(model.tokens))
                .font(.gsNumber(11, weight: .regular))
                .foregroundStyle(Palette.inkTertiary)
                .frame(width: 44, alignment: .trailing)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "\(model.name)\(model.isFree ? ", free" : ""), "
                + "\(HistoryFormat.percent(share)) of tokens, "
                + "\(HistoryFormat.number(model.tokens)) tokens"
        )
    }
}

// MARK: - Hairline

private struct HistoryHairline: View {
    var body: some View {
        Rectangle()
            .fill(Palette.separator)
            .frame(height: SurfaceMetrics.borderWidth)
    }
}

// MARK: - Formatting

enum HistoryFormat {
    static func number(_ value: Int) -> String {
        value.formatted(.number.grouping(.automatic))
    }

    /// Compact K/M figures for token counts in cards, captions, and rows.
    /// Below 100 the value keeps one decimal; above it rounds to a whole unit.
    static func compact(_ value: Int) -> String {
        let magnitude = abs(value)
        if magnitude >= 999_500 {
            return scaled(value, divisor: 1_000_000, suffix: "M")
        }
        if magnitude >= 999 {
            return scaled(value, divisor: 1_000, suffix: "K")
        }
        return number(value)
    }

    private static func scaled(_ value: Int, divisor: Double, suffix: String) -> String {
        let scaled = Double(value) / divisor
        let digits = abs(scaled) >= 100 ? 0 : 1
        return scaled.formatted(.number.precision(.fractionLength(digits))) + suffix
    }

    static func money(_ value: Double) -> String {
        value.formatted(
            .currency(code: "USD").locale(Locale(identifier: "en_US"))
        )
    }

    static func percent(_ value: Double) -> String {
        value.formatted(.percent.precision(.fractionLength(0)))
    }

    static func dayTitle(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
    }

    static func peakDate(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day())
    }

    static func tableDate(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
    }

    /// The word the chart, legend, and table use for a day without metrics.
    static func gapWord(_ availability: HistoryDayAvailability) -> String {
        switch availability {
        case .recorded: ""
        case .noRecords: "No records"
        case .notCovered: "Before export window"
        case .notExported: "Not exported"
        }
    }
}
