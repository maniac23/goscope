// PROTOTYPE — three layout directions for the Usage History screen.

import SwiftUI

// MARK: - A · Ledger

/// A flat editorial ledger: one column, four typographic metrics, one activity
/// card, one inline drill-down. The most readable and the closest to the current page.
struct VariationA: View {
    let usage: MockUsage
    @Binding var range: PrototypeRange
    @Binding var selectedDate: Date?
    @Binding var metric: ChartMetric

    var body: some View {
        let days = usage.days(in: range)
        let totals = usage.totals(in: range)
        let selected = usage.selectedDay(selectedDate, in: range)

        VStack(alignment: .leading, spacing: Spacing.section) {
            PageHeader(usage: usage)

            MetricCards(totals: totals)

            ActivitySection(
                days: days,
                usage: usage,
                range: $range,
                selectedDate: $selectedDate,
                metric: $metric,
                chartHeight: 196,
                heroSize: 36
            )

            DayDetailA(day: selected, usage: usage)

            SupportingInfo(usage: usage, range: range)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct DayDetailA: View {
    let day: MockDay?
    let usage: MockUsage

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.base) {
            if let day {
                if day.isRecorded {
                    recorded(day)
                } else {
                    gap(day)
                }
            }
        }
        .padding(Spacing.inset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Palette.inset,
            in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
        )
    }

    private func recorded(_ day: MockDay) -> some View {
        VStack(alignment: .leading, spacing: Spacing.base) {
            DayHeading(day: day, size: 15)

            HStack(alignment: .top, spacing: Spacing.frame) {
                DayMetricColumn(label: "Requests", value: Num.integer(day.requests ?? 0))
                DayMetricColumn(label: "Input", value: Num.compact(day.inputTokens))
                DayMetricColumn(label: "Output", value: Num.compact(day.outputTokens))
                DayMetricColumn(label: "Cache", value: Num.compact(day.cacheTokens))
                DayMetricColumn(label: "List price", value: Num.money(day.costUSD), emphasized: true)
            }

            Hairline()

            VStack(alignment: .leading, spacing: Spacing.tight) {
                HStack(spacing: Spacing.micro) {
                    Text("Top models")
                        .font(.gsMicro)
                        .foregroundStyle(Palette.inkSecondary)
                    Text("by tokens")
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkTertiary)
                    Spacer()
                    Text(Num.compact(day.totalTokens) + " tokens")
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkTertiary)
                        .monospacedDigit()
                }
                ModelShareRows(day: day, usage: usage, barWidth: 260)
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func gap(_ day: MockDay) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.base) {
            DayHeading(day: day, size: 15)
            Spacer(minLength: Spacing.base)
            Text(usage.note(for: day) ?? "")
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - B · Console

/// A two-column workspace: totals and activity on the left, a persistent day
/// inspector on the right. Drill-down stays visible while the chart is explored.
struct VariationB: View {
    let usage: MockUsage
    @Binding var range: PrototypeRange
    @Binding var selectedDate: Date?
    @Binding var metric: ChartMetric

    var body: some View {
        let days = usage.days(in: range)
        let totals = usage.totals(in: range)
        let selected = usage.selectedDay(selectedDate, in: range)

        VStack(alignment: .leading, spacing: Spacing.section) {
            PageHeader(usage: usage)

            HStack(alignment: .top, spacing: Spacing.section) {
                VStack(alignment: .leading, spacing: Spacing.section) {
                    MetricGrid(totals: totals)

                    ActivitySection(
                        days: days,
                        usage: usage,
                        range: $range,
                        selectedDate: $selectedDate,
                        metric: $metric,
                        chartHeight: 248,
                        heroSize: 32
                    )
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Rectangle()
                    .fill(Palette.separator)
                    .frame(width: SurfaceMetrics.borderWidth)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: Spacing.section) {
                    DayInspector(day: selected, usage: usage)
                    SupportingInfo(usage: usage, range: range)
                }
                .frame(width: 258, alignment: .topLeading)
            }
        }
        .frame(maxWidth: 1000, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct DayInspector: View {
    let day: MockDay?
    let usage: MockUsage

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.inset) {
            Text("Selected day")
                .font(.gsMicro)
                .foregroundStyle(Palette.inkSecondary)

            if let day {
                if day.isRecorded {
                    recorded(day)
                } else {
                    VStack(alignment: .leading, spacing: Spacing.base) {
                        DayHeading(day: day, size: 20)
                        Text(usage.note(for: day) ?? "")
                            .font(.gsBody)
                            .foregroundStyle(Palette.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func recorded(_ day: MockDay) -> some View {
        VStack(alignment: .leading, spacing: Spacing.inset) {
            VStack(alignment: .leading, spacing: Spacing.micro) {
                DayHeading(day: day, size: 20)
            }

            HStack(alignment: .firstTextBaseline, spacing: Spacing.micro) {
                Text(Num.integer(day.requests ?? 0))
                    .font(.gsNumber(26))
                    .foregroundStyle(Palette.ink)
                Text("requests")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
                Spacer(minLength: Spacing.micro)
                Text(Num.compact(day.totalTokens))
                    .font(.gsNumber(13, weight: .semibold))
                    .foregroundStyle(Palette.inkSecondary)
                Text("tokens")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkTertiary)
            }

            VStack(spacing: Spacing.none) {
                DayMetricLine(label: "Input tokens", value: Num.compact(day.inputTokens))
                    .padding(.vertical, Spacing.tight)
                Hairline()
                DayMetricLine(label: "Output tokens", value: Num.compact(day.outputTokens))
                    .padding(.vertical, Spacing.tight)
                Hairline()
                DayMetricLine(label: "Cache tokens", value: Num.compact(day.cacheTokens))
                    .padding(.vertical, Spacing.tight)
                Hairline()
                DayMetricLine(label: "List price", value: Num.money(day.costUSD))
                    .padding(.vertical, Spacing.tight)
            }

            VStack(alignment: .leading, spacing: Spacing.tight) {
                HStack(spacing: Spacing.micro) {
                    Text("Top models")
                        .font(.gsMicro)
                        .foregroundStyle(Palette.inkSecondary)
                    Spacer()
                    Text("Share · tokens")
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkTertiary)
                }
                ModelShareRows(day: day, usage: usage, showsTrack: false)

                Text("Select any bar to inspect that day.")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkTertiary)
            }
        }
        .accessibilityElement(children: .contain)
    }
}

// MARK: - C · Signal

/// A chart-first console: an editorial total, a large activity card, and a
/// horizontal scope strip for the selected day.
struct VariationC: View {
    let usage: MockUsage
    @Binding var range: PrototypeRange
    @Binding var selectedDate: Date?
    @Binding var metric: ChartMetric

    var body: some View {
        let days = usage.days(in: range)
        let totals = usage.totals(in: range)
        let selected = usage.selectedDay(selectedDate, in: range)

        VStack(alignment: .leading, spacing: Spacing.section) {
            PageHeader(usage: usage)

            StatsHero(totals: totals)

            ActivitySection(
                days: days,
                usage: usage,
                range: $range,
                selectedDate: $selectedDate,
                metric: $metric,
                chartHeight: 250,
                heroSize: 38
            )

            DayScopeStrip(day: selected, usage: usage)

            SupportingInfo(usage: usage, range: range)
        }
        .frame(maxWidth: 980, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct DayScopeStrip: View {
    let day: MockDay?
    let usage: MockUsage

    var body: some View {
        Group {
            if let day {
                if day.isRecorded {
                    recorded(day)
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: Spacing.base) {
                        DayHeading(day: day, size: 20)
                        Spacer(minLength: Spacing.base)
                        Text(usage.note(for: day) ?? "")
                            .font(.gsBody)
                            .foregroundStyle(Palette.inkSecondary)
                    }
                }
            }
        }
        .padding(.vertical, Spacing.inset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .top) { Hairline() }
        .overlay(alignment: .bottom) { Hairline() }
    }

    private func recorded(_ day: MockDay) -> some View {
        HStack(alignment: .top, spacing: Spacing.section) {
            VStack(alignment: .leading, spacing: Spacing.micro) {
                Text(Num.dayLong(day.date))
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: true, vertical: false)
                if day.isPartial {
                    Text("Today so far")
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkSecondary)
                }
            }
            .frame(width: 154, alignment: .leading)

            HStack(alignment: .top, spacing: Spacing.frame) {
                DayMetricColumn(label: "Requests", value: Num.integer(day.requests ?? 0), emphasized: true)
                DayMetricColumn(label: "Input", value: Num.compact(day.inputTokens))
                DayMetricColumn(label: "Output", value: Num.compact(day.outputTokens))
                DayMetricColumn(label: "Cache", value: Num.compact(day.cacheTokens))
                DayMetricColumn(label: "List price", value: Num.money(day.costUSD))
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Rectangle()
                .fill(Palette.separator)
                .frame(width: SurfaceMetrics.borderWidth, height: 74)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.tight) {
                HStack(spacing: Spacing.micro) {
                    Text("Top models")
                        .font(.gsMicro)
                        .foregroundStyle(Palette.inkSecondary)
                    Spacer()
                    Text("Share · tokens")
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkTertiary)
                }
                ModelShareStack(day: day, usage: usage)
            }
            .frame(width: 266, alignment: .leading)
        }
        .accessibilityElement(children: .contain)
    }
}
