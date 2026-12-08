import GoScopeCore
import SwiftUI

/// The Forecasts page. It renders the same monthly forecast state as the
/// popover, the band, and Overview; the chart and its scale are derived in Core.
struct ForecastsView: View {
    let store: GoScopeStore

    var body: some View {
        TimelineView(.periodic(from: .now, by: StatusDerivation.headerRefreshInterval)) { context in
            let page = store.forecastPage(now: context.date)

            VStack(alignment: .leading, spacing: Spacing.section) {
                header(page)
                if let notice = page.notice {
                    NoticeView(tone: notice.tone, title: notice.title, text: notice.detail)
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel(notice.accessibilityLabel)
                }
                if let hero = page.hero {
                    ForecastHeroView(hero: hero)
                }
                if let chart = page.chart {
                    ForecastChartCard(chart: chart)
                }
                if !page.meta.isEmpty {
                    ForecastMetaView(items: page.meta)
                }
                ForecastExplanationsView(items: page.explanations)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityIdentifier("forecasts-page")
    }

    private func header(_ page: ForecastPagePresentation) -> some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            Text(page.title)
                .font(.gsHeadline)
                .foregroundStyle(Palette.ink)

            Text(page.subtitle)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Hero

private struct ForecastHeroView: View {
    let hero: ForecastHero

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.base) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.base) {
                Text(hero.eyebrow)
                    .font(.gsMicro)
                    .foregroundStyle(Palette.inkSecondary)

                Spacer(minLength: Spacing.base)

                confidenceChip
            }

            Text(hero.headline)
                .font(.gsDisplay)
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)

            Text(hero.verdict)
                .font(.gsBody)
                .foregroundStyle(Palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: Spacing.micro) {
                Text(hero.resetText)
                Text("·")
                    .accessibilityHidden(true)
                Text(hero.daysRemainingText)
            }
            .font(.gsLabel)
            .foregroundStyle(Palette.inkTertiary)
            .fixedSize(horizontal: false, vertical: true)

            if let staleAsOf = hero.staleAsOf {
                Text(staleAsOf)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkTertiary)
            }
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
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(hero.accessibilityLabel)
    }

    private var confidenceChip: some View {
        Text(hero.confidenceWord)
            .font(.gsMicro)
            .foregroundStyle(Palette.ink)
            .lineLimit(1)
            .padding(.horizontal, ForecastMetrics.confidenceChipHorizontal)
            .padding(.vertical, ForecastMetrics.confidenceChipVertical)
            .background(Palette.groupHeader, in: Capsule())
            .overlay {
                Capsule()
                    .strokeBorder(Palette.separator, lineWidth: SurfaceMetrics.borderWidth)
            }
    }
}

// MARK: - Meta

private struct ForecastMetaView: View {
    let items: [ForecastMetaItem]

    private var columns: [GridItem] {
        let count = max(1, min(items.count, 4))
        return Array(
            repeating: GridItem(.flexible(), alignment: .leading),
            count: count
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.base) {
            Text("This month")
                .font(.gsMicro)
                .foregroundStyle(Palette.inkSecondary)

            LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.base) {
                ForEach(items) { item in
                    VStack(alignment: .leading, spacing: Spacing.gap) {
                        Text(item.label)
                            .font(.gsMicro)
                            .foregroundStyle(Palette.inkSecondary)
                            .lineLimit(1)

                        Text(item.value)
                            .font(.gsBody)
                            .foregroundStyle(Palette.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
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
            }
        }
    }
}

// MARK: - Chart card

private struct ForecastChartCard: View {
    let chart: ForecastChart

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.base) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.base) {
                Text("Monthly usage")
                    .font(.gsMicro)
                    .foregroundStyle(Palette.inkSecondary)

                Spacer(minLength: Spacing.base)

                legend
            }

            ForecastChartView(chart: chart)
                .frame(height: ForecastMetrics.chartHeight)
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
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(chart.accessibilityLabel)
        .accessibilityIdentifier("forecast-chart")
    }

    private var legend: some View {
        HStack(spacing: Spacing.base) {
            legendItem("Observed") {
                Capsule()
                    .fill(Palette.meterBlue)
                    .frame(
                        width: ForecastMetrics.legendSwatchWidth,
                        height: ForecastMetrics.legendSwatchHeight
                    )
            }

            if !chart.projection.isEmpty {
                legendItem("Projection") {
                    DashSwatch()
                        .stroke(
                            Palette.amber,
                            style: StrokeStyle(
                                lineWidth: ForecastMetrics.projectionLineWidth,
                                dash: ForecastMetrics.projectionDash
                            )
                        )
                        .frame(
                            width: ForecastMetrics.legendSwatchWidth,
                            height: ForecastMetrics.legendSwatchHeight
                        )
                }
            }

            if !chart.bandSlow.isEmpty {
                legendItem("Range") {
                    RoundedRectangle(cornerRadius: Radius.cell, style: .continuous)
                        .fill(Palette.forecastCellFill)
                        .frame(
                            width: ForecastMetrics.legendSwatchWidth,
                            height: ForecastMetrics.legendBandHeight
                        )
                }
            }
        }
    }

    private func legendItem<Swatch: View>(
        _ label: String,
        @ViewBuilder swatch: () -> Swatch
    ) -> some View {
        HStack(spacing: Spacing.micro) {
            swatch()
                .accessibilityHidden(true)
            Text(label)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
                .lineLimit(1)
        }
    }
}

// MARK: - Chart

private struct ForecastChartView: View {
    let chart: ForecastChart

    var body: some View {
        GeometryReader { geometry in
            let plot = plotRect(in: geometry.size)

            ZStack(alignment: .topLeading) {
                ForEach(chart.yAxis) { label in
                    let y = plot.minY + (1 - label.fraction) * plot.height

                    Path { path in
                        path.move(to: CGPoint(x: plot.minX, y: y))
                        path.addLine(to: CGPoint(x: plot.maxX, y: y))
                    }
                    .stroke(Palette.separator, lineWidth: ForecastMetrics.gridLineWidth)

                    Text(label.text)
                        .font(.gsMicro)
                        .foregroundStyle(Palette.inkTertiary)
                        .monospacedDigit()
                        .frame(width: ForecastMetrics.axisLabelWidth, alignment: .trailing)
                        .position(
                            x: plot.minX - ForecastMetrics.axisLabelWidth / 2 - Spacing.micro,
                            y: y
                        )
                }

                bandPath(in: plot)
                    .fill(Palette.forecastCellFill)

                linePath(chart.observed, in: plot)
                    .stroke(
                        Palette.meterBlue,
                        style: StrokeStyle(
                            lineWidth: ForecastMetrics.observedLineWidth,
                            lineCap: .round,
                            lineJoin: .round
                        )
                    )

                ForEach(Array(chart.observed.enumerated()), id: \.offset) { _, point in
                    Circle()
                        .fill(Palette.meterBlue)
                        .frame(
                            width: ForecastMetrics.pointDiameter,
                            height: ForecastMetrics.pointDiameter
                        )
                        .position(position(of: point, in: plot))
                }

                linePath(chart.projection, in: plot)
                    .stroke(
                        Palette.amber,
                        style: StrokeStyle(
                            lineWidth: ForecastMetrics.projectionLineWidth,
                            lineCap: .round,
                            dash: ForecastMetrics.projectionDash
                        )
                    )

                if let label = chart.projectionLabel, let endpoint = chart.projection.last {
                    let point = position(of: endpoint, in: plot)
                    let above = point.y - ForecastMetrics.projectionLabelOffset
                    let labelY = above >= plot.minY + ForecastMetrics.projectionLabelOffset
                        ? above
                        : point.y + ForecastMetrics.projectionLabelOffset

                    Text(label)
                        .font(.gsMicro)
                        .foregroundStyle(Palette.inkSecondary)
                        .monospacedDigit()
                        .lineLimit(1)
                        .frame(
                            width: ForecastMetrics.axisLabelWidth,
                            alignment: .trailing
                        )
                        .position(
                            x: plot.maxX - ForecastMetrics.axisLabelWidth / 2,
                            y: labelY
                        )
                }

                markerLine(at: chart.reset.x, in: plot, dashed: false)
                markerLine(at: chart.today?.x, in: plot, dashed: true)

                Text(chart.startsAtLabel)
                    .font(.gsMicro)
                    .foregroundStyle(Palette.inkTertiary)
                    .position(
                        x: plot.minX + ForecastMetrics.axisLabelWidth / 2,
                        y: plot.maxY + ForecastMetrics.markerLabelY
                    )

                Text(chart.reset.label)
                    .font(.gsMicro)
                    .foregroundStyle(Palette.inkTertiary)
                    .position(
                        x: plot.maxX - ForecastMetrics.axisLabelWidth / 2,
                        y: plot.maxY + ForecastMetrics.markerLabelY
                    )

                if let today = chart.today {
                    Text(today.label)
                        .font(.gsMicro)
                        .foregroundStyle(Palette.inkTertiary)
                        .position(
                            x: plot.minX + today.x * plot.width,
                            y: plot.minY + Spacing.base
                        )
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
        }
    }

    private func plotRect(in size: CGSize) -> CGRect {
        CGRect(
            x: ForecastMetrics.plotLeading,
            y: ForecastMetrics.plotTop,
            width: max(1, size.width - ForecastMetrics.plotLeading - ForecastMetrics.plotTrailing),
            height: max(1, size.height - ForecastMetrics.plotTop - ForecastMetrics.plotBottom)
        )
    }

    private func position(of point: ForecastChartPoint, in plot: CGRect) -> CGPoint {
        CGPoint(
            x: plot.minX + point.x * plot.width,
            y: plot.minY + (1 - point.y) * plot.height
        )
    }

    private func linePath(_ points: [ForecastChartPoint], in plot: CGRect) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: position(of: first, in: plot))
        for point in points.dropFirst() {
            path.addLine(to: position(of: point, in: plot))
        }
        return path
    }

    private func bandPath(in plot: CGRect) -> Path {
        var path = Path()
        guard
            let slowStart = chart.bandSlow.first,
            chart.bandSlow.count > 1,
            chart.bandFast.count > 1
        else { return path }

        path.move(to: position(of: slowStart, in: plot))
        for point in chart.bandSlow.dropFirst() {
            path.addLine(to: position(of: point, in: plot))
        }
        for point in chart.bandFast.reversed() {
            path.addLine(to: position(of: point, in: plot))
        }
        path.closeSubpath()
        return path
    }

    @ViewBuilder
    private func markerLine(at fraction: Double?, in plot: CGRect, dashed: Bool) -> some View {
        if let fraction {
            let x = plot.minX + fraction * plot.width
            Path { path in
                path.move(to: CGPoint(x: x, y: plot.minY))
                path.addLine(to: CGPoint(x: x, y: plot.maxY))
            }
            .stroke(
                dashed ? Palette.inkTertiary : Palette.ink,
                style: StrokeStyle(
                    lineWidth: ForecastMetrics.markerLineWidth,
                    dash: dashed ? ForecastMetrics.markerDash : []
                )
            )
            .accessibilityHidden(true)
        }
    }
}

private struct DashSwatch: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return path
    }
}

// MARK: - Explanations

private struct ForecastExplanationsView: View {
    let items: [ForecastExplanation]

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.base) {
            Text("How to read it")
                .font(.gsMicro)
                .foregroundStyle(Palette.inkSecondary)

            VStack(alignment: .leading, spacing: Spacing.none) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    VStack(alignment: .leading, spacing: Spacing.gap) {
                        Text(item.title)
                            .font(.gsTitle)
                            .foregroundStyle(Palette.ink)

                        Text(item.body)
                            .font(.gsBody)
                            .foregroundStyle(Palette.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, Spacing.base)
                    .frame(maxWidth: .infinity, alignment: .leading)

                    if index < items.count - 1 {
                        Rectangle()
                            .fill(Palette.separator)
                            .frame(height: SurfaceMetrics.borderWidth)
                            .accessibilityHidden(true)
                    }
                }
            }
            .padding(.horizontal, Spacing.inset)
            .padding(.vertical, Spacing.base)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                Palette.inset,
                in: RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
                    .strokeBorder(Palette.separator, lineWidth: SurfaceMetrics.borderWidth)
            }
        }
    }
}
