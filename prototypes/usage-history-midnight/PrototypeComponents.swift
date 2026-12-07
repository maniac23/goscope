// PROTOTYPE — shared pieces for the three Usage History variations.

import SwiftUI

// MARK: - Page header

struct PageHeader: View {
    let usage: MockUsage

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.base) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.base) {
                Text("Usage history")
                    .font(.gsHeadline)
                    .foregroundStyle(Palette.ink)

                Spacer(minLength: Spacing.base)

                syncStatus

                Button {
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.gsIcon)
                        .foregroundStyle(Palette.inkSecondary)
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Refresh history")
                .accessibilityLabel("Refresh history")
            }

            Text("Requests and tokens from the OpenCode usage export. The live meter lives on Overview.")
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var syncStatus: some View {
        HStack(spacing: Spacing.micro) {
            Circle()
                .fill(Palette.green)
                .frame(width: 6, height: 6)
                .accessibilityHidden(true)
            Text(usage.lastExportText)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
                .monospacedDigit()
                .lineLimit(1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(usage.lastExportText)
    }
}

/// The range moved into the activity card, where it directly explains the
/// span and cadence of the chart.
struct RangeMenuPill: View {
    @Binding var range: PrototypeRange

    var body: some View {
        ZStack {
            HStack(spacing: Spacing.micro) {
                Text(range.label)
                    .font(.gsMicro)
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .bold))
                    .accessibilityHidden(true)
            }
            .foregroundStyle(Palette.greenInk)
            .padding(.horizontal, Spacing.base)
            .padding(.vertical, Spacing.micro + 1)
            .background(Palette.green.opacity(0.14), in: Capsule())

            Menu {
                Picker("Range", selection: $range) {
                    ForEach(PrototypeRange.allCases) { value in
                        Text(value.label).tag(value)
                    }
                }
                .pickerStyle(.inline)
            } label: {
                Color.clear
                    .frame(width: 82, height: 24)
                    .contentShape(Rectangle())
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .accessibilityLabel("Range, \(range.label)")
        }
        .fixedSize()
        .help("Change the history range")
    }
}

// MARK: - Statistics

struct MetricCards: View {
    let totals: MockTotals

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.base) {
            card(
                "Requests",
                Num.integer(totals.requests),
                caption: "in this range",
                icon: "arrow.up.arrow.down",
                tint: ChartPalette.requests
            )
            card(
                "Tokens",
                Num.compact(totals.totalTokens),
                caption: "all token types",
                icon: "circle.hexagongrid",
                tint: ChartPalette.tokens
            )
            card(
                "List price",
                Num.money(totals.costUSD),
                caption: "estimated at list",
                icon: "dollarsign",
                tint: Palette.inkSecondary
            )
            card(
                "Days with records",
                "\(totals.recordedDays)",
                caption: "of \(totals.rangeDays) days",
                icon: "calendar",
                tint: Palette.inkSecondary
            )
        }
        .accessibilityElement(children: .contain)
    }

    private func card(
        _ label: String,
        _ value: String,
        caption: String,
        icon: String,
        tint: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            HStack(spacing: Spacing.tight) {
                ZStack {
                    RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                        .fill(tint.opacity(0.13))
                    Image(systemName: icon)
                        .font(.system(size: 10, weight: .semibold))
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
    }
}

struct MetricGrid: View {
    let totals: MockTotals

    var body: some View {
        VStack(spacing: Spacing.none) {
            HStack(spacing: Spacing.none) {
                cell("Requests", Num.integer(totals.requests), tint: ChartPalette.requests)
                verticalRule
                cell("Tokens", Num.compact(totals.totalTokens), tint: ChartPalette.tokens)
            }
            Hairline()
            HStack(spacing: Spacing.none) {
                cell("List price", Num.money(totals.costUSD))
                verticalRule
                cell("Days with records", "\(totals.recordedDays)")
            }
        }
        .overlay(alignment: .top) { Hairline() }
        .overlay(alignment: .bottom) { Hairline() }
    }

    private func cell(_ label: String, _ value: String, tint: Color? = nil) -> some View {
        VStack(alignment: .leading, spacing: Spacing.micro) {
            HStack(spacing: Spacing.micro) {
                if let tint {
                    Circle()
                        .fill(tint)
                        .frame(width: 5, height: 5)
                        .accessibilityHidden(true)
                }
                Text(label)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
            }
            Text(value)
                .font(.gsNumber(22))
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(.vertical, Spacing.base)
        .padding(.trailing, Spacing.base)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(value)")
    }

    private var verticalRule: some View {
        Rectangle()
            .fill(Palette.separator)
            .frame(width: SurfaceMetrics.borderWidth)
            .accessibilityHidden(true)
    }
}

struct StatsHero: View {
    let totals: MockTotals

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.base) {
            VStack(alignment: .leading, spacing: Spacing.gap) {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.tight) {
                    Text(Num.compact(totals.totalTokens))
                        .font(.gsNumber(34))
                        .foregroundStyle(Palette.ink)
                    Text("tokens")
                        .font(.gsTitle)
                        .foregroundStyle(Palette.teal)
                }
                Text("Across \(Num.integer(totals.requests)) requests")
                    .font(.gsBody)
                    .foregroundStyle(Palette.inkSecondary)
                    .monospacedDigit()
            }

            Spacer(minLength: Spacing.frame)

            VStack(alignment: .trailing, spacing: Spacing.tight) {
                Text(Num.money(totals.costUSD))
                    .font(.gsNumber(15, weight: .semibold))
                    .foregroundStyle(Palette.ink)
                Text("Estimated list price · \(totals.recordedDays) days with records")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
                    .monospacedDigit()
                    .lineLimit(1)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(Num.compact(totals.totalTokens)) tokens across \(Num.integer(totals.requests)) requests. "
                + "Estimated list price \(Num.money(totals.costUSD)). \(totals.recordedDays) days with records."
        )
    }
}

// MARK: - Day detail

struct DayHeading: View {
    let day: MockDay
    var size: CGFloat = 15

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.base) {
            Text(Num.dayLong(day.date))
                .font(.system(size: size, weight: .semibold))
                .foregroundStyle(Palette.ink)

            if day.isPartial {
                Text("Today so far")
                    .font(.gsMicro)
                    .foregroundStyle(Palette.inkSecondary)
            }
        }
    }
}

struct DayMetricLine: View {
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: Spacing.base) {
            Text(label)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
            Spacer(minLength: Spacing.micro)
            Text(value)
                .font(.gsNumber(12, weight: .medium))
                .foregroundStyle(Palette.ink)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(value)")
    }
}

struct DayMetricColumn: View {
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

struct ModelShareRows: View {
    let day: MockDay
    let usage: MockUsage
    var showsTrack = true
    var barWidth: CGFloat = 140

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            ForEach(Array(day.models.prefix(3).enumerated()), id: \.element.id) { index, model in
                let tint = ChartPalette.model(index)
                HStack(spacing: Spacing.base) {
                    HStack(spacing: Spacing.micro + 2) {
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
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    if showsTrack {
                        GeometryReader { geometry in
                            ZStack(alignment: .leading) {
                                Rectangle()
                                    .fill(Palette.cellEmpty)
                                Rectangle()
                                    .fill(tint.opacity(0.92))
                                    .frame(width: geometry.size.width * usage.share(of: model, in: day))
                            }
                        }
                        .frame(width: barWidth, height: 3)
                        .clipShape(RoundedRectangle(cornerRadius: Radius.cell, style: .continuous))
                    }

                    Text(Num.percent(usage.share(of: model, in: day)))
                        .font(.gsNumber(11, weight: .medium))
                        .foregroundStyle(Palette.inkSecondary)
                        .frame(width: 34, alignment: .trailing)
                    Text(Num.compact(model.tokens))
                        .font(.gsNumber(11, weight: .regular))
                        .foregroundStyle(Palette.inkTertiary)
                        .frame(width: 44, alignment: .trailing)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(
                    "\(model.name), \(Num.percent(usage.share(of: model, in: day))) of tokens, \(Num.integer(model.tokens)) tokens"
                )
            }

            if usage.otherShare(in: day) > 0.0001 {
                HStack(spacing: Spacing.base) {
                    HStack(spacing: Spacing.micro + 2) {
                        RoundedRectangle(cornerRadius: Radius.cell, style: .continuous)
                            .fill(Palette.grey)
                            .frame(width: 6, height: 6)
                            .accessibilityHidden(true)
                        Text("Other")
                            .font(.gsBody)
                            .foregroundStyle(Palette.inkSecondary)
                    }
                    Spacer()
                    Text(Num.percent(usage.otherShare(in: day)))
                        .font(.gsNumber(11, weight: .medium))
                        .foregroundStyle(Palette.inkTertiary)
                        .frame(width: 34, alignment: .trailing)
                    Text(Num.compact(usage.otherTokens(in: day)))
                        .font(.gsNumber(11, weight: .regular))
                        .foregroundStyle(Palette.inkTertiary)
                        .frame(width: 44, alignment: .trailing)
                }
            }
        }
    }
}

struct ModelShareStack: View {
    let day: MockDay
    let usage: MockUsage

    private var segments: [(name: String, share: Double, tokens: Int, tint: Color)] {
        var values: [(String, Double, Int, Color)] = day.models.prefix(3).enumerated().map { index, model in
            (model.name, usage.share(of: model, in: day), model.tokens, ChartPalette.model(index))
        }
        let other = usage.otherShare(in: day)
        if other > 0.0001 {
            values.append(("Other", other, usage.otherTokens(in: day), Palette.grey))
        }
        return values
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.base) {
            GeometryReader { geometry in
                let gaps = CGFloat(max(0, segments.count - 1)) * Spacing.gap
                let available = max(0, geometry.size.width - gaps)
                HStack(spacing: Spacing.gap) {
                    ForEach(Array(segments.enumerated()), id: \.offset) { _, segment in
                        Rectangle()
                            .fill(segment.tint)
                            .frame(width: max(1, available * segment.share))
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: Radius.cell, style: .continuous))
            }
            .frame(height: 10)

            VStack(alignment: .leading, spacing: Spacing.micro) {
                ForEach(Array(segments.enumerated()), id: \.offset) { index, segment in
                    HStack(spacing: Spacing.tight) {
                        RoundedRectangle(cornerRadius: Radius.cell, style: .continuous)
                            .fill(segment.tint)
                            .frame(width: 8, height: 8)
                        Text(segment.name)
                            .font(.gsLabel)
                            .foregroundStyle(Palette.ink)
                            .lineLimit(1)
                        Spacer(minLength: Spacing.base)
                        Text(Num.percent(segment.share))
                            .font(.gsNumber(11, weight: .medium))
                            .foregroundStyle(Palette.inkSecondary)
                            .frame(width: 34, alignment: .trailing)
                        Text(Num.compact(segment.tokens))
                            .font(.gsNumber(11, weight: .regular))
                            .foregroundStyle(Palette.inkTertiary)
                            .frame(width: 44, alignment: .trailing)
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            segments.map { "\($0.name) \(Num.percent($0.share)), \(Num.integer($0.tokens)) tokens" }.joined(separator: ", ")
        )
    }
}

// MARK: - Gap legend

struct GapLegend: View {
    let note: String?
    let days: [MockDay]

    private var hasMissing: Bool {
        days.contains { $0.availability == .noRecords }
    }

    private var hasUncovered: Bool {
        days.contains { $0.availability == .notCovered }
    }

    var body: some View {
        HStack(spacing: Spacing.inset) {
            if let note, !note.isEmpty {
                Text(note)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: Spacing.base)
            if hasMissing {
                HStack(spacing: Spacing.micro) {
                    Circle()
                        .strokeBorder(Palette.inkTertiary, lineWidth: 1)
                        .frame(width: 6, height: 6)
                    Text("No records")
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkSecondary)
                }
            }
            if hasUncovered {
                HStack(spacing: Spacing.micro) {
                    Capsule()
                        .fill(Palette.inkTertiary.opacity(0.35))
                        .frame(width: 8, height: 2)
                    Text("Before export window")
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkSecondary)
                }
            }
        }
    }
}

// MARK: - Supporting information

struct SupportingInfo: View {
    let usage: MockUsage
    let range: PrototypeRange
    @State private var showsTable = false
    @State private var showsMethod = false

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            Hairline()

            Text(usage.localDayNote)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkTertiary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Spacing.base)

            DisclosureGroup("Show as table", isExpanded: $showsTable) {
                table
                    .padding(.top, Spacing.micro)
            }
            .font(.gsLabel)
            .foregroundStyle(Palette.inkSecondary)

            DisclosureGroup("What am I looking at?", isExpanded: $showsMethod) {
                VStack(alignment: .leading, spacing: Spacing.micro) {
                    Text("History comes from OpenCode’s usage export, fetched about every 30 minutes. The export covers the last thirty UTC days. It is not your live allowance, and list price is not a bill.")
                    Text("OpenCode reports usage by UTC day. GoScope places each UTC day in the local day containing noon UTC, so a local day can include a little of its neighbor.")
                }
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Spacing.micro)
            }
            .font(.gsLabel)
            .foregroundStyle(Palette.inkSecondary)
        }
        .padding(.top, Spacing.micro)
    }

    private var table: some View {
        VStack(spacing: Spacing.none) {
            HStack(spacing: Spacing.base) {
                Text("Date").frame(maxWidth: .infinity, alignment: .leading)
                Text("Requests").frame(width: 78, alignment: .trailing)
                Text("Tokens").frame(width: 78, alignment: .trailing)
                Text("List price").frame(width: 78, alignment: .trailing)
            }
            .font(.gsMicro)
            .foregroundStyle(Palette.inkSecondary)
            .padding(.vertical, Spacing.micro)

            Hairline()

            ForEach(usage.days(in: range).reversed()) { day in
                HStack(spacing: Spacing.base) {
                    Text(Num.tableDate(day.date))
                        .foregroundStyle(Palette.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(day.requests.map(Num.integer) ?? gapWord(day))
                        .foregroundStyle(day.isRecorded ? Palette.ink : Palette.inkTertiary)
                        .frame(width: 78, alignment: .trailing)
                    Text(day.isRecorded ? Num.compact(day.totalTokens) : "—")
                        .foregroundStyle(day.isRecorded ? Palette.ink : Palette.inkTertiary)
                        .frame(width: 78, alignment: .trailing)
                    Text(day.isRecorded ? Num.money(day.costUSD) : "—")
                        .foregroundStyle(day.isRecorded ? Palette.ink : Palette.inkTertiary)
                        .frame(width: 78, alignment: .trailing)
                }
                .font(.gsLabel)
                .monospacedDigit()
                .padding(.vertical, 3)
                .accessibilityElement(children: .combine)

                if day.id != usage.days(in: range).first?.id {
                    Hairline()
                }
            }
        }
    }

    private func gapWord(_ day: MockDay) -> String {
        day.availability == .notCovered ? "Before window" : "No records"
    }
}
