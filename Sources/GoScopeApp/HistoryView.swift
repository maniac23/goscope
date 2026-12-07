import SwiftUI
import GoScopeCore

/// The History page: thirty days of the OpenCode usage export, grouped into
/// local days. Everything here is derived from stored CSV rows; the meter is
/// intentionally absent so an allowance number can never be read as history.
struct HistoryView: View {
    let store: GoScopeStore

    @State private var range: HistoryRange = .thirtyDays
    @State private var selectedDate: Date?

    var body: some View {
        TimelineView(.periodic(from: .now, by: StatusDerivation.headerRefreshInterval)) { _ in
            let presentation = store.historyPresentation(for: range)
            let selectedDay = selectedDay(in: presentation)

            VStack(alignment: .leading, spacing: Spacing.inset) {
                header(presentation)

                if !presentation.hasSuccessfulExport {
                    emptyState(presentation)
                } else {
                    if let notice = presentation.notice {
                        noticeView(notice)
                    }

                    totals(presentation)

                    if presentation.isEmpty {
                        Text("The last export has no usage in these \(range.days) days.")
                            .font(.gsBody)
                            .foregroundStyle(Palette.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    HStack(alignment: .top, spacing: Spacing.inset) {
                        HistoryChartPanel(
                            chart: presentation.requestsChart,
                            selectedDate: selectedDay?.date,
                            onSelect: select
                        )
                        HistoryChartPanel(
                            chart: presentation.tokensChart,
                            selectedDate: selectedDay?.date,
                            onSelect: select
                        )
                    }
                    .frame(maxWidth: 780, alignment: .leading)

                    if let selectedDay, selectedDay.metrics != nil {
                        dayDetail(
                            day: selectedDay,
                            presentation: presentation
                        )
                    }

                    if let gapsNote = presentation.gapsNote {
                        Text(gapsNote)
                            .font(.gsLabel)
                            .foregroundStyle(Palette.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    table(presentation)
                }

                Text(presentation.localDayNote)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                disclosure
            }
            .frame(maxWidth: 780, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityIdentifier("history-page")
    }

    // MARK: Header

    private func header(_ presentation: HistoryPresentation) -> some View {
        VStack(alignment: .leading, spacing: Spacing.base) {
            VStack(alignment: .leading, spacing: Spacing.micro) {
                Text("Usage history")
                    .font(.gsHeadline)
                    .foregroundStyle(Palette.ink)
                Text("Requests and tokens from the OpenCode usage export. The live meter is separate.")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(alignment: .center, spacing: Spacing.base) {
                Picker("Range", selection: $range) {
                    ForEach(HistoryRange.allCases) { range in
                        Text("\(range.days) days").tag(range)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 160)
                .accessibilityIdentifier("history-range")

                if let freshness = presentation.freshnessText {
                    Text(freshness)
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkSecondary)
                        .monospacedDigit()
                        .accessibilityIdentifier("history-freshness")
                }

                Spacer(minLength: Spacing.base)

                refreshButton
            }
        }
    }

    private var refreshButton: some View {
        Button {
            switch store.exportStatus {
            case .unauthorized, .forbidden:
                Task { await store.checkHistoryAgain() }
            case .waitingForFirstExport, .fresh, .stale, .rateLimited, .unavailable:
                Task { await store.refreshExport() }
            }
        } label: {
            Text(refreshButtonTitle)
                .font(.gsBody)
        }
        .buttonStyle(.plain)
        .foregroundStyle(canRefresh ? Palette.link : Palette.inkTertiary)
        .disabled(!canRefresh)
        .help(refreshButtonHelp)
        .accessibilityIdentifier("history-refresh")
    }

    private var refreshButtonTitle: String {
        if store.isRefreshingExport { return "Refreshing…" }
        switch store.exportStatus {
        case .unauthorized, .forbidden:
            return "Check Again"
        case .waitingForFirstExport, .fresh, .stale, .rateLimited, .unavailable:
            return "Refresh history"
        }
    }

    private var refreshButtonHelp: String {
        switch store.exportStatus {
        case .unauthorized, .forbidden:
            return "Check again after updating the key or its permissions"
        case .rateLimited(_, let retryAt):
            if let retryAt, retryAt > Date() {
                return "OpenCode is rate-limiting the export; retry after the listed time"
            }
            return "Fetch the latest OpenCode usage export"
        case .waitingForFirstExport, .fresh, .stale, .unavailable:
            return "Fetch the latest OpenCode usage export"
        }
    }

    private var canRefresh: Bool {
        guard !store.isRefreshingExport else { return false }
        switch store.exportStatus {
        case .rateLimited(_, let retryAt):
            return retryAt.map { $0 <= Date() } ?? false
        case .waitingForFirstExport, .fresh, .stale, .unauthorized, .forbidden, .unavailable:
            return true
        }
    }

    // MARK: States

    private func emptyState(_ presentation: HistoryPresentation) -> some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            Text("No usage history yet")
                .font(.gsTitle)
                .foregroundStyle(Palette.ink)
            Text("No usage export has succeeded for this account. The first export usually appears within a minute. Your meter and forecast are unaffected.")
                .font(.gsBody)
                .foregroundStyle(Palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(presentation.freshnessText ?? "Last attempt: none yet.")
                .font(.gsLabel)
                .foregroundStyle(Palette.inkTertiary)
        }
        .padding(Spacing.inset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Palette.inset,
            in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
        )
        .accessibilityElement(children: .combine)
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

    // MARK: Totals

    private func totals(_ presentation: HistoryPresentation) -> some View {
        let totals = presentation.totals
        return VStack(alignment: .leading, spacing: Spacing.gap) {
            Text(
                "\(HistoryFormat.number(totals.requests)) requests · "
                    + "\(HistoryFormat.number(totals.totalTokens)) tokens"
            )
            .font(.gsTitle)
            .monospacedDigit()
            .foregroundStyle(Palette.ink)

            Text("List price \(HistoryFormat.money(totals.costUSD))")
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)

            Text(presentation.coverageLine)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("history-totals")
    }

    // MARK: Day detail

    private func dayDetail(
        day: HistoryDay,
        presentation: HistoryPresentation
    ) -> some View {
        let metrics = day.metrics
        return VStack(alignment: .leading, spacing: Spacing.base) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.base) {
                Text(HistoryFormat.dayTitle(day.date))
                    .font(.gsTitle)
                    .foregroundStyle(Palette.ink)
                if day.isPartial {
                    Text("Today so far")
                        .font(.gsMicro)
                        .foregroundStyle(Palette.inkSecondary)
                }
                Spacer(minLength: Spacing.base)
                if let note = presentation.note(for: day) {
                    Text(note)
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkSecondary)
                }
            }

            if let metrics {
                HStack(alignment: .top, spacing: Spacing.frame) {
                    metric("Requests", HistoryFormat.number(metrics.requests))
                    metric("Input tokens", HistoryFormat.number(metrics.inputTokens))
                    metric("Output tokens", HistoryFormat.number(metrics.outputTokens))
                    metric("Cache tokens", HistoryFormat.number(metrics.cacheTokens))
                    metric("List price", HistoryFormat.money(metrics.costUSD))
                }

                if !day.models.isEmpty {
                    topModels(day: day, presentation: presentation)
                }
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

    private func metric(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.gap) {
            Text(label)
                .font(.gsMicro)
                .foregroundStyle(Palette.inkSecondary)
            Text(value)
                .font(.gsBody)
                .monospacedDigit()
                .foregroundStyle(Palette.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(value)")
    }

    private func topModels(day: HistoryDay, presentation: HistoryPresentation) -> some View {
        let models = Array(day.models.prefix(3))
        let other = presentation.otherModelsShare(in: day)

        return VStack(alignment: .leading, spacing: Spacing.micro) {
            Text("Top models")
                .font(.gsMicro)
                .foregroundStyle(Palette.inkSecondary)

            ForEach(models) { model in
                HStack(spacing: Spacing.base) {
                    Text(model.name)
                        .font(.gsBody)
                        .foregroundStyle(Palette.ink)
                        .lineLimit(1)
                    if model.isFree {
                        Text("Free")
                            .font(.gsMicro)
                            .foregroundStyle(Palette.inkSecondary)
                    }
                    Spacer(minLength: Spacing.base)
                    Text(HistoryFormat.percent(presentation.share(of: model, in: day)))
                        .font(.gsLabel)
                        .monospacedDigit()
                        .foregroundStyle(Palette.inkSecondary)
                    Text("· \(HistoryFormat.number(model.tokens)) tokens")
                        .font(.gsLabel)
                        .monospacedDigit()
                        .foregroundStyle(Palette.inkTertiary)
                }
            }

            if other > 0.0001 {
                HStack {
                    Text("Other")
                        .font(.gsBody)
                        .foregroundStyle(Palette.inkSecondary)
                    Spacer()
                    Text(HistoryFormat.percent(other))
                        .font(.gsLabel)
                        .monospacedDigit()
                        .foregroundStyle(Palette.inkTertiary)
                }
            }
        }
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
                Rectangle()
                    .fill(Palette.separator)
                    .frame(height: SurfaceMetrics.borderWidth)

                ForEach(presentation.days.reversed()) { day in
                    tableRow(
                        date: HistoryFormat.tableDate(day.date),
                        requests: day.metrics.map { HistoryFormat.number($0.requests) } ?? "No records",
                        tokens: day.metrics.map { HistoryFormat.number($0.totalTokens) } ?? "—",
                        price: day.metrics.map { HistoryFormat.money($0.costUSD) } ?? "—",
                        isHeader: false
                    )
                    if day.id != presentation.days.first?.id {
                        Rectangle()
                            .fill(Palette.separator)
                            .frame(height: SurfaceMetrics.borderWidth)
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
                .frame(width: 90, alignment: .trailing)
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
           let day = presentation.days.first(where: { $0.date == selectedDate && $0.metrics != nil }) {
            return day
        }
        return presentation.selectedDay
    }
}

// MARK: - Chart

private struct HistoryChartPanel: View {
    let chart: HistoryChart
    let selectedDate: Date?
    let onSelect: (Date) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.base) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.base) {
                Text(chart.title)
                    .font(.gsMicro)
                    .foregroundStyle(Palette.inkSecondary)
                Spacer(minLength: Spacing.base)
                if let peak = chart.peak {
                    Text("Peak · \(HistoryFormat.number(peak.value)) \(chart.title.lowercased()) (\(HistoryFormat.peakDate(peak.date)))")
                        .font(.gsLabel)
                        .monospacedDigit()
                        .foregroundStyle(Palette.inkSecondary)
                }
            }

            HistoryBarChart(
                chart: chart,
                selectedDate: selectedDate,
                onSelect: onSelect
            )
            .frame(height: 104)
        }
        .padding(Spacing.inset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Palette.inset,
            in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityIdentifier("history-chart-\(chart.title.lowercased())")
    }

    private var accessibilityLabel: String {
        var parts = [chart.title]
        if let peak = chart.peak {
            parts.append("Peak \(HistoryFormat.number(peak.value)) on \(HistoryFormat.peakDate(peak.date))")
        }
        let gaps = chart.points.filter(\.isGap).count
        if gaps > 0 {
            parts.append("\(gaps) days without records")
        }
        return parts.joined(separator: ". ")
    }
}

private struct HistoryBarChart: View {
    let chart: HistoryChart
    let selectedDate: Date?
    let onSelect: (Date) -> Void

    private var maximum: Int {
        max(1, chart.points.compactMap(\.value).max() ?? 1)
    }

    var body: some View {
        GeometryReader { geometry in
            HStack(alignment: .bottom, spacing: Spacing.gap) {
                ForEach(chart.points) { point in
                    bar(for: point, height: geometry.size.height)
                }
            }
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(Palette.separator)
                    .frame(height: SurfaceMetrics.borderWidth)
            }
        }
    }

    private func bar(for point: HistoryChartPoint, height: CGFloat) -> some View {
        let fill = point.value.map {
            max(2, height * CGFloat($0) / CGFloat(maximum))
        } ?? height
        let isSelected = point.value != nil
            && selectedDate.map { Calendar.current.isDate($0, inSameDayAs: point.date) } == true

        return Button {
            onSelect(point.date)
        } label: {
            ZStack(alignment: .bottom) {
                if point.value == nil {
                    RoundedRectangle(cornerRadius: Radius.cell, style: .continuous)
                        .strokeBorder(Palette.inkTertiary.opacity(0.55), lineWidth: 1)
                        .frame(height: height)
                } else {
                    RoundedRectangle(cornerRadius: Radius.cell, style: .continuous)
                        .fill(Palette.meterBlue)
                        .frame(height: fill)
                }

                if isSelected {
                    RoundedRectangle(cornerRadius: Radius.cell, style: .continuous)
                        .stroke(Palette.ink, lineWidth: 1)
                        .frame(height: fill)
                }

                if point.isToday, point.value != nil {
                    Rectangle()
                        .stroke(
                            Palette.ink,
                            style: StrokeStyle(lineWidth: 1, dash: [2, 2])
                        )
                        .frame(height: 1)
                        .offset(y: -fill)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(point.value == nil)
        .accessibilityLabel(barLabel(for: point))
        .accessibilityHint(point.value == nil ? "" : "Shows this day’s details")
    }

    private func barLabel(for point: HistoryChartPoint) -> String {
        let date = HistoryFormat.peakDate(point.date)
        guard let value = point.value else {
            return "\(date): no records"
        }
        return "\(date): \(HistoryFormat.number(value)) \(chart.title.lowercased())"
    }
}

// MARK: - Formatting

enum HistoryFormat {
    static func number(_ value: Int) -> String {
        value.formatted(.number.grouping(.automatic))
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
}
