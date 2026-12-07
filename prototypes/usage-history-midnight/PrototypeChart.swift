// PROTOTYPE — daily activity card with a screenshot-led chart treatment.

import SwiftUI

enum ChartMetric: String, CaseIterable, Identifiable {
    case requests
    case tokens

    var id: String { rawValue }

    var label: String {
        switch self {
        case .requests: "Requests"
        case .tokens: "Tokens"
        }
    }

    var title: String {
        switch self {
        case .requests: "Daily requests"
        case .tokens: "Daily tokens"
        }
    }

    var tint: Color {
        switch self {
        case .requests: ChartPalette.requests
        case .tokens: ChartPalette.tokens
        }
    }

    var hoverTint: Color {
        switch self {
        case .requests: Palette.meterFill
        case .tokens: Palette.teal.opacity(0.78)
        }
    }

    func value(in day: MockDay) -> Int? {
        guard day.isRecorded else { return nil }
        switch self {
        case .requests: return day.requests
        case .tokens: return day.totalTokens
        }
    }

    func axisLabel(_ value: Int) -> String {
        switch self {
        case .requests: return Num.integer(value)
        case .tokens: return Num.axisCompact(value)
        }
    }

    func valueLabel(_ value: Int) -> String {
        switch self {
        case .requests: return Num.integer(value)
        case .tokens: return Num.compact(value)
        }
    }

    var scaleStep: Int {
        switch self {
        case .requests: return 500
        case .tokens: return 5_000_000
        }
    }
}

struct ActivitySection: View {
    let days: [MockDay]
    let usage: MockUsage
    @Binding var range: PrototypeRange
    @Binding var selectedDate: Date?
    @Binding var metric: ChartMetric
    var chartHeight: CGFloat = 190
    var heroSize: CGFloat = 34

    private var peak: (day: MockDay, value: Int)? {
        days.compactMap { day -> (MockDay, Int)? in
            guard let value = metric.value(in: day) else { return nil }
            return (day, value)
        }
        .max { $0.1 < $1.1 }
    }

    private var peakCaption: String {
        guard let peak else { return "No recorded days in this range" }
        return "Peak \(metric.label.lowercased()) · \(Num.dayShort(peak.day.date))"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.inset) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.base) {
                HStack(spacing: Spacing.tight) {
                    Text("Usage activity")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Palette.ink)
                    Text("local days")
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkTertiary)
                }

                Spacer(minLength: Spacing.base)

                Picker("Metric", selection: $metric) {
                    ForEach(ChartMetric.allCases) { value in
                        Text(value.label).tag(value)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 152)
            }

            HStack(alignment: .bottom, spacing: Spacing.frame) {
                VStack(alignment: .leading, spacing: Spacing.micro) {
                    Text(peak.map { metric.valueLabel($0.value) } ?? "—")
                        .font(.gsNumber(heroSize))
                        .foregroundStyle(Palette.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    HStack(spacing: Spacing.micro + 1) {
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

                RangeMenuPill(range: $range)
            }

            ActivityChart(
                days: days,
                metric: metric,
                selectedDate: $selectedDate,
                height: chartHeight
            )
            .frame(height: chartHeight)

            GapLegend(note: usage.gapsNote(in: range), days: days)
        }
        .padding(Spacing.inset)
        .background(
            Palette.inset,
            in: RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
                .strokeBorder(Palette.separator, lineWidth: SurfaceMetrics.borderWidth)
                .allowsHitTesting(false)
        }
    }
}

struct ActivityChart: View {
    let days: [MockDay]
    let metric: ChartMetric
    @Binding var selectedDate: Date?
    var height: CGFloat = 180

    @State private var hoveredDate: Date?

    private let topInset: CGFloat = 10
    private let bottomInset: CGFloat = 24

    private var scaleMax: Int {
        let peak = days.compactMap { metric.value(in: $0) }.max() ?? 1
        let step = metric.scaleStep
        return max(step, Int(ceil(Double(peak) / Double(step))) * step)
    }

    private var xTickIndices: [Int] {
        guard days.count > 1 else { return [0] }
        if days.count <= 7 {
            return Array(0..<days.count)
        }
        return [0, days.count / 2, days.count - 1]
    }

    private var hoveredDay: MockDay? {
        guard let hoveredDate else { return nil }
        return days.first(where: { $0.date == hoveredDate })
    }

    var body: some View {
        GeometryReader { geometry in
            let plotWidth = max(1, geometry.size.width)
            let plotHeight = max(1, geometry.size.height - topInset - bottomInset)
            let slotWidth = plotWidth / CGFloat(max(1, days.count))
            let baseline = topInset + plotHeight

            ZStack(alignment: .topLeading) {
                Rectangle()
                    .fill(Palette.separator.opacity(0.8))
                    .frame(width: plotWidth, height: SurfaceMetrics.borderWidth)
                    .position(x: plotWidth / 2, y: baseline)
                    .accessibilityHidden(true)

                gapMarkers(
                    baseline: baseline,
                    slotWidth: slotWidth
                )

                ForEach(Array(days.enumerated()), id: \.element.id) { index, day in
                    let centerX = slotWidth * (CGFloat(index) + 0.5)
                    slot(
                        day: day,
                        centerX: centerX,
                        baseline: baseline,
                        plotHeight: plotHeight,
                        slotWidth: slotWidth
                    )
                }

                xLabels(slotWidth: slotWidth, baseline: baseline)

                if let hoveredDay {
                    tooltip(
                        for: hoveredDay,
                        slotWidth: slotWidth,
                        plotHeight: plotHeight,
                        chartWidth: geometry.size.width
                    )
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .contentShape(Rectangle())
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(metric.title) chart")
        .accessibilityValue(accessibilitySummary)
    }

    // MARK: Drawing

    private func gapMarkers(baseline: CGFloat, slotWidth: CGFloat) -> some View {
        ForEach(Array(days.enumerated()), id: \.element.id) { index, day in
            if day.availability != .recorded {
                let x = slotWidth * (CGFloat(index) + 0.5)
                if day.availability == .notCovered {
                    Capsule()
                        .fill(Palette.inkTertiary.opacity(0.24))
                        .frame(width: max(4, min(8, slotWidth * 0.26)), height: 2)
                        .position(x: x, y: baseline - 1)
                        .accessibilityHidden(true)
                } else {
                    Circle()
                        .strokeBorder(Palette.inkTertiary.opacity(0.6), lineWidth: 1)
                        .frame(width: 4, height: 4)
                        .position(x: x, y: baseline - 2)
                        .accessibilityHidden(true)
                }
            }
        }
    }

    @ViewBuilder
    private func slot(
        day: MockDay,
        centerX: CGFloat,
        baseline: CGFloat,
        plotHeight: CGFloat,
        slotWidth: CGFloat
    ) -> some View {
        let widthCap: CGFloat = days.count <= 7 ? 56 : 18
        let barWidth = min(widthCap, max(4, slotWidth * 0.38))
        let isSelected = selectedDate.map { Calendar.current.isDate($0, inSameDayAs: day.date) } == true
        let isHovered = hoveredDate.map { Calendar.current.isDate($0, inSameDayAs: day.date) } == true
        let value = metric.value(in: day)
        let barHeight: CGFloat = {
            guard let value else { return 0 }
            return max(2, plotHeight * CGFloat(value) / CGFloat(scaleMax))
        }()
        let isPeakDay = isPeak(day: day) && value != nil

        Button {
            selectedDate = day.date
        } label: {
            ZStack(alignment: .bottom) {
                if value != nil {
                    RoundedRectangle(cornerRadius: barWidth / 2, style: .continuous)
                        .fill(
                            fillColor(
                                isSelected: isSelected,
                                isPeak: isPeakDay,
                                isHovered: isHovered
                            )
                        )
                        .frame(width: barWidth, height: barHeight)
                        .overlay(alignment: .bottom) {
                            if isSelected {
                                RoundedRectangle(cornerRadius: barWidth / 2 + 3, style: .continuous)
                                    .strokeBorder(Palette.ink, lineWidth: 1)
                                    .frame(width: barWidth + 6, height: barHeight + 6)
                                    .offset(y: -3)
                                    .allowsHitTesting(false)
                            }
                        }
                } else {
                    Color.clear
                }
            }
            .frame(width: max(18, slotWidth), height: plotHeight, alignment: .bottom)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            if hovering {
                hoveredDate = day.date
            } else if hoveredDate == day.date {
                hoveredDate = nil
            }
        }
        .position(
            x: centerX,
            y: topInset + plotHeight / 2
        )
        .accessibilityLabel(accessibilityLabel(for: day))
        .accessibilityHint("Shows this day’s details")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    private func fillColor(isSelected: Bool, isPeak: Bool, isHovered: Bool) -> Color {
        if isSelected {
            return ChartPalette.selection
        }
        if isPeak {
            return isHovered ? Palette.green.opacity(0.82) : ChartPalette.peak
        }
        return isHovered ? metric.hoverTint : metric.tint
    }

    private func xLabels(slotWidth: CGFloat, baseline: CGFloat) -> some View {
        ForEach(xTickIndices, id: \.self) { index in
            let day = days[min(index, days.count - 1)]
            let x = slotWidth * (CGFloat(index) + 0.5)
            Text(index == days.count - 1 ? "Today" : Num.dayShort(day.date))
                .font(.gsLabel)
                .foregroundStyle(index == days.count - 1 ? Palette.inkSecondary : Palette.inkTertiary)
                .fixedSize()
                .position(x: x, y: baseline + 13)
                .accessibilityHidden(true)
        }
    }

    private func tooltip(
        for day: MockDay,
        slotWidth: CGFloat,
        plotHeight: CGFloat,
        chartWidth: CGFloat
    ) -> some View {
        let index = days.firstIndex(where: { $0.id == day.id }) ?? 0
        let centerX = slotWidth * (CGFloat(index) + 0.5)
        let value = metric.value(in: day)
        let barHeight: CGFloat = {
            guard let value else { return 0 }
            return max(2, plotHeight * CGFloat(value) / CGFloat(scaleMax))
        }()
        let tooltipY = max(16, topInset + plotHeight - barHeight - 18)

        return VStack(alignment: .leading, spacing: 1) {
            Text(Num.dayLong(day.date))
                .font(.gsMicro)
                .foregroundStyle(Palette.inkSecondary)
            Text(value.map(metric.valueLabel) ?? gapWord(day))
                .font(.gsNumber(12, weight: .semibold))
                .foregroundStyle(value == nil ? Palette.inkSecondary : Palette.ink)
        }
        .padding(.horizontal, Spacing.tight)
        .padding(.vertical, Spacing.micro)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(Palette.separator, lineWidth: SurfaceMetrics.borderWidth)
        }
        .fixedSize()
        .position(
            x: min(max(centerX, 74), max(74, chartWidth - 74)),
            y: tooltipY
        )
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: Helpers

    private func isPeak(day: MockDay) -> Bool {
        guard let value = metric.value(in: day) else { return false }
        let peak = days.compactMap { metric.value(in: $0) }.max() ?? 0
        return value == peak && value > 0
    }

    private func gapWord(_ day: MockDay) -> String {
        switch day.availability {
        case .notCovered: return "Before export window"
        case .noRecords: return "No records"
        case .recorded: return ""
        }
    }

    private func accessibilityLabel(for day: MockDay) -> String {
        let date = Num.dayLong(day.date)
        guard let value = metric.value(in: day) else {
            return "\(date): \(gapWord(day))"
        }
        return "\(date): \(metric.valueLabel(value)) \(metric.label.lowercased())"
    }

    private var accessibilitySummary: String {
        let recorded = days.filter(\.isRecorded).count
        let peak = days.compactMap { metric.value(in: $0) }.max() ?? 0
        return "\(recorded) days with records. Peak \(metric.valueLabel(peak))."
    }
}
