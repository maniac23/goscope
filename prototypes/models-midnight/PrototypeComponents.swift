// PROTOTYPE — shared Models-screen components. Tokens mirror the app theme.

import SwiftUI

// MARK: - Page chrome

struct PageHeader: View {
    @Binding var range: PrototypeRange

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.section) {
            VStack(alignment: .leading, spacing: Spacing.tight) {
                Text("Models")
                    .font(.gsDisplay)
                    .foregroundStyle(Palette.ink)
                Text("Where the tokens went, by model. Ranked from your OpenCode export; list price is not allowance.")
                    .font(.gsBody)
                    .foregroundStyle(Palette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: Spacing.base)

            Picker("Range", selection: $range) {
                ForEach(PrototypeRange.allCases) { value in
                    Text(value.label).tag(value)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 160)
            .help("Change the ranking window")
        }
    }
}

struct SearchField: View {
    @Binding var text: String

    var body: some View {
        HStack(spacing: Spacing.tight) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Palette.inkTertiary)

            TextField("Search models", text: $text)
                .textFieldStyle(.plain)
                .font(.gsBody)
                .foregroundStyle(Palette.ink)

            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.inkTertiary)
                }
                .buttonStyle(.plain)
                .help("Clear search")
            }
        }
        .padding(.horizontal, Spacing.base)
        .frame(height: 26)
        .background(Palette.inset, in: RoundedRectangle(cornerRadius: Radius.control))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.control)
                .strokeBorder(Palette.separator, lineWidth: SurfaceMetrics.borderWidth)
        }
    }
}

struct FamilyPicker: View {
    @Binding var family: String?
    let families: [String]

    var body: some View {
        Picker("Family", selection: $family) {
            Text("All families").tag(String?.none)
            Divider()
            ForEach(families, id: \.self) { value in
                Text(value).tag(Optional(value))
            }
        }
        .pickerStyle(.menu)
        .labelsHidden()
        .frame(width: 142)
        .help("Filter by model family")
    }
}

struct GroupingPicker: View {
    @Binding var grouping: ModelGrouping

    var body: some View {
        Picker("Grouping", selection: $grouping) {
            ForEach(ModelGrouping.allCases) { value in
                Text(value.label).tag(value)
            }
        }
        .pickerStyle(.menu)
        .labelsHidden()
        .frame(width: 162)
        .help("Group the ledger")
    }
}

struct FreeOnlyToggle: View {
    @Binding var freeOnly: Bool

    var body: some View {
        Toggle("Free only", isOn: $freeOnly)
            .toggleStyle(.checkbox)
            .controlSize(.small)
            .font(.gsLabel)
            .foregroundStyle(Palette.inkSecondary)
    }
}

struct ModelsMeta: View {
    let usage: ModelUsage
    let range: PrototypeRange
    let rows: [ModelRow]
    var stacked = false

    var body: some View {
        let visibleCount = rows.count
        let totalCount = usage.models.count
        let visibleTokens = rows.reduce(0) { $0 + $1.tokens }
        let visiblePrice = rows.compactMap(\.listPrice).reduce(0, +)
        let top3 = usage.topThreeShare(in: range)
        let missing = usage.missingDays(in: range)
        let isFiltered = visibleCount != totalCount
        let countText = visibleCount == totalCount
            ? "\(totalCount) models"
            : "\(visibleCount) of \(totalCount) models"
        let lead = visibleCount == 0
            ? "\(countText) · no model records match"
            : "\(countText) · \(Num.compact(visibleTokens)) tokens · \(Num.price(visiblePrice)) list price"
        let context = visibleCount == 0
            ? ""
            : (isFiltered
                ? "Share is of all recorded tokens"
                    + (missing > 0 ? " · \(missing) days without records" : "")
                : "Top 3 are \(Num.percent(top3))"
                    + (missing > 0 ? " · \(missing) days without records" : ""))

        Group {
            if stacked {
                VStack(alignment: .leading, spacing: 1) {
                    Text(lead)
                    Text(context)
                }
            } else {
                Text(lead + " · " + context)
                    .lineLimit(1)
            }
        }
        .font(.system(size: 11).monospacedDigit())
        .foregroundStyle(Palette.inkTertiary)
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct ModelsFootnote: View {
    var body: some View {
        Text("Share is of recorded tokens in the selected range, never allowance. List price is the published token price, not the amount charged.")
            .font(.gsLabel)
            .foregroundStyle(Palette.inkTertiary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct FreeTag: View {
    var body: some View {
        Text("Free")
            .font(.gsLabel)
            .foregroundStyle(Palette.greenInk)
            .padding(.horizontal, 5)
            .padding(.vertical, 1)
            .overlay {
                Capsule()
                    .strokeBorder(Palette.greenInk.opacity(0.35), lineWidth: SurfaceMetrics.borderWidth)
            }
    }
}

struct ShareTrack: View {
    let share: Double
    var height: CGFloat = 4
    var width: CGFloat? = nil
    var tint: Color = Palette.meterBlue

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Palette.cellEmpty)
                Capsule()
                    .fill(tint)
                    .frame(width: max(share > 0 ? 2 : 0, proxy.size.width * share))
            }
        }
        .frame(width: width, height: height)
        .accessibilityHidden(true)
    }
}

// MARK: - Compact meter band

struct MockBandWindow: Identifiable {
    let id: String
    let label: String
    let accessibleName: String
    let percent: Int
    let reset: String

    var detailText: String {
        "\(label) · \(reset) · Updated 2 min ago"
    }

    var accessibilityLabel: String {
        "\(accessibleName), \(percent) percent used. \(reset). Updated 2 min ago."
    }
}

struct PrototypeMeterBand: View {
    private let windows: [MockBandWindow] = [
        MockBandWindow(id: "5h", label: "5 hr", accessibleName: "5-hour window", percent: 42, reset: "Resets 18:40"),
        MockBandWindow(id: "week", label: "Week", accessibleName: "Weekly window", percent: 63, reset: "Resets Fri 09:00 local"),
        MockBandWindow(id: "month", label: "Month", accessibleName: "Monthly window", percent: 68, reset: "Resets Wed, Jan 7, 09:00"),
    ]

    @State private var pinnedWindow: String?
    @State private var hoveredWindow: String?
    @FocusState private var focusedWindow: String?

    private var activeWindow: String? {
        pinnedWindow ?? focusedWindow ?? hoveredWindow
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.micro) {
            HStack(spacing: Spacing.inset) {
                ForEach(windows) { window in
                    bandButton(window)
                }
            }

            readout
        }
        .padding(.horizontal, Spacing.frame)
        .padding(.vertical, Spacing.base)
        .background(Palette.inset)
        .onChange(of: focusedWindow) { _, focused in
            if let focused, pinnedWindow != focused {
                pinnedWindow = nil
            }
        }
        .onExitCommand(perform: dismissDetail)
    }

    private func bandButton(_ window: MockBandWindow) -> some View {
        let isActive = activeWindow == window.id

        return Button {
            if pinnedWindow == window.id {
                dismissDetail()
            } else {
                pinnedWindow = window.id
            }
        } label: {
            HStack(spacing: Spacing.tight) {
                Text(window.label)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
                    .lineLimit(1)
                    .frame(width: 34, alignment: .leading)

                HStack(alignment: .firstTextBaseline, spacing: Spacing.gap) {
                    Text("\(window.percent)")
                        .font(.gsTitle)
                        .monospacedDigit()
                        .foregroundStyle(Palette.ink)
                    Text("%")
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkSecondary)
                }
                .frame(width: 44, alignment: .leading)

                MeterTrack(percent: window.percent, height: 4)
                    .frame(height: 4)
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, Spacing.micro)
            .padding(.vertical, Spacing.micro)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusable()
        .focused($focusedWindow, equals: window.id)
        .focusEffectDisabled()
        .overlay {
            if focusedWindow == window.id {
                RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                    .strokeBorder(Palette.meterBlue, lineWidth: 2)
            }
        }
        .onHover { hovering in
            if hovering {
                hoveredWindow = window.id
            } else if hoveredWindow == window.id {
                hoveredWindow = nil
            }
        }
        .onKeyPress(.leftArrow) {
            moveFocus(from: window.id, by: -1)
            return .handled
        }
        .onKeyPress(.rightArrow) {
            moveFocus(from: window.id, by: 1)
            return .handled
        }
        .onKeyPress(.upArrow) {
            moveFocus(from: window.id, by: -1)
            return .handled
        }
        .onKeyPress(.downArrow) {
            moveFocus(from: window.id, by: 1)
            return .handled
        }
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier("band-\(window.id)")
        .accessibilityLabel(window.accessibilityLabel)
        .accessibilityValue(isActive ? window.detailText : "Up to date")
        .accessibilityHint("Press Return to pin the reset detail. Use arrow keys to move between windows.")
    }

    private var readout: some View {
        HStack(spacing: Spacing.micro) {
            Circle()
                .fill(Palette.green)
                .frame(width: 6, height: 6)
                .accessibilityHidden(true)

            Text(activeWindow.flatMap { id in
                windows.first { $0.id == id }?.detailText
            } ?? "Up to date")
                .font(.gsLabel)
                .foregroundStyle(activeWindow == nil ? Palette.inkSecondary : Palette.ink)
                .lineLimit(1)
                .truncationMode(.tail)

            Spacer(minLength: 0)

            Text("History updated 2 min ago")
                .font(.gsLabel)
                .monospacedDigit()
                .foregroundStyle(Palette.inkTertiary)
                .lineLimit(1)
        }
        .frame(minHeight: Spacing.frame, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(activeWindow.flatMap { id in
            windows.first { $0.id == id }?.detailText
        } ?? "Up to date")
    }

    private func moveFocus(from id: String, by offset: Int) {
        guard let index = windows.firstIndex(where: { $0.id == id }) else { return }
        let next = windows[(index + offset + windows.count) % windows.count]
        if pinnedWindow != next.id {
            pinnedWindow = nil
        }
        hoveredWindow = nil
        focusedWindow = next.id
    }

    private func dismissDetail() {
        pinnedWindow = nil
        hoveredWindow = nil
        focusedWindow = nil
    }
}

private struct MeterTrack: View {
    let percent: Int
    let height: CGFloat

    var body: some View {
        GeometryReader { proxy in
            let gaps = CGFloat(19) * Spacing.gap
            let cellWidth = max(1, (proxy.size.width - gaps) / 20)
            HStack(spacing: Spacing.gap) {
                ForEach(0..<20, id: \.self) { index in
                    let filled = min(max(CGFloat(percent) / 5 - CGFloat(index), 0), 1)
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: Radius.cell, style: .continuous)
                            .fill(Palette.cellEmpty)
                        RoundedRectangle(cornerRadius: Radius.cell, style: .continuous)
                            .fill(Palette.meterBlue)
                            .frame(width: cellWidth * filled)
                    }
                    .frame(width: cellWidth, height: height)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.cell, style: .continuous))
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

// MARK: - Detail pieces

struct ModelDetailHeader: View {
    let row: ModelRow
    var prominent: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.micro) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.tight) {
                Text(row.name)
                    .font(.system(size: prominent ? 24 : 15, weight: .semibold))
                    .foregroundStyle(Palette.ink)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                if row.isFree {
                    FreeTag()
                }
            }

            Text("\(row.family) · OpenCode usage export")
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)

            if !row.catalogAvailable {
                Text("Catalog metadata unavailable. Prices and context are omitted, not estimated.")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkTertiary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Spacing.micro)
            }
        }
    }
}

struct DetailStatGrid: View {
    let row: ModelRow
    var columns: Int = 2
    var valueSize: CGFloat = 17

    var body: some View {
        LazyVGrid(
            columns: Array(
                repeating: GridItem(.flexible(), spacing: Spacing.base, alignment: .leading),
                count: columns
            ),
            alignment: .leading,
            spacing: Spacing.base
        ) {
            DetailStat(label: "Requests", value: row.requestsText, size: valueSize)
            DetailStat(label: "Tokens", value: row.tokensText, size: valueSize)
            DetailStat(label: "Share of tokens", value: row.shareText, size: valueSize)
            DetailStat(label: "List price", value: row.listPriceText, size: valueSize)
        }
    }
}

struct DetailStat: View {
    let label: String
    let value: String
    var size: CGFloat = 17

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
            Text(value)
                .font(.gsNumber(size, weight: .semibold))
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
    }
}

struct TokenTrend: View {
    let row: ModelRow
    var height: CGFloat = 64

    private var maximum: Int {
        max(1, row.trend.map(\.tokens).max() ?? 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.micro) {
            HStack(alignment: .firstTextBaseline) {
                Text("Daily tokens")
                    .font(.gsMicro)
                    .foregroundStyle(Palette.inkSecondary)
                Spacer()
                Text("last 14 days")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkTertiary)
            }

            GeometryReader { proxy in
                let count = max(row.trend.count, 1)
                let slot = proxy.size.width / CGFloat(count)
                let barWidth = min(22, max(3, slot * 0.6))

                HStack(alignment: .bottom, spacing: 0) {
                    ForEach(row.trend) { day in
                        Group {
                            if day.isRecorded {
                                Capsule()
                                    .fill(ChartPalette.tokens)
                                    .frame(width: barWidth, height: max(3, height * CGFloat(day.tokens) / CGFloat(maximum)))
                                    .overlay(alignment: .top) {
                                        if day.isToday {
                                            Rectangle()
                                                .fill(Palette.inkSecondary.opacity(0.7))
                                                .frame(height: 0.5)
                                        }
                                    }
                            } else {
                                Capsule()
                                    .strokeBorder(Palette.inkTertiary.opacity(0.35), lineWidth: 0.75)
                                    .frame(width: barWidth, height: 3)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .center)
                    }
                }
                .frame(width: proxy.size.width, height: height, alignment: .bottom)
            }
            .frame(height: height)
            .overlay(alignment: .bottom) {
                Hairline()
            }

            HStack {
                if let first = row.trend.first {
                    Text(Num.dayShort(first.date))
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkTertiary)
                }
                Spacer()
                Text("Today so far")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkTertiary)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Daily tokens for \(row.name), last fourteen days, including gaps")
    }
}

struct TokenMix: View {
    let row: ModelRow

    private var inputShare: Double {
        guard row.tokens > 0 else { return 0 }
        return Double(row.inputTokens) / Double(row.tokens)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.micro) {
            HStack {
                Text("Token mix")
                    .font(.gsMicro)
                    .foregroundStyle(Palette.inkSecondary)
                Spacer()
                Text("input / output")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkTertiary)
            }

            GeometryReader { proxy in
                HStack(spacing: 1) {
                    Rectangle()
                        .fill(Palette.meterBlue)
                        .frame(width: max(0, proxy.size.width * inputShare))
                    Rectangle()
                        .fill(Palette.grey.opacity(0.55))
                }
            }
            .frame(height: 6)
            .clipShape(RoundedRectangle(cornerRadius: 1, style: .continuous))

            HStack {
                HStack(spacing: Spacing.micro) {
                    Circle().fill(Palette.meterBlue).frame(width: 5, height: 5)
                    Text("Input \(Num.percent(inputShare))")
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkSecondary)
                }
                Spacer()
                HStack(spacing: Spacing.micro) {
                    Circle().fill(Palette.grey.opacity(0.55)).frame(width: 5, height: 5)
                    Text("Output \(Num.percent(1 - inputShare))")
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkSecondary)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Token mix, \(Num.percent(inputShare)) input, \(Num.percent(1 - inputShare)) output")
    }
}

struct CatalogFacts: View {
    let row: ModelRow
    let range: PrototypeRange

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            HStack {
                Text("Catalog")
                    .font(.gsMicro)
                    .foregroundStyle(Palette.inkSecondary)
                Spacer()
                if row.isFree {
                    Text("Free model")
                        .font(.gsLabel)
                        .foregroundStyle(Palette.greenInk)
                }
            }

            DetailFact(label: "Active", value: "\(row.activeDays) of \(range.dayCount) days")
            DetailFact(label: "Context", value: Num.context(row.catalog.context))
            DetailFact(label: "Input", value: Num.perMillion(row.catalog.inputPrice))
            DetailFact(label: "Output", value: Num.perMillion(row.catalog.outputPrice))
        }
    }
}

struct DetailFact: View {
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.base) {
            Text(label)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
                .frame(width: 54, alignment: .leading)
            Text(value)
                .font(.gsBody)
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.78)
        }
    }
}

struct DetailFootnote: View {
    let row: ModelRow
    let range: PrototypeRange

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.micro) {
            Text("Share is of recorded tokens in the \(range.label) range, never allowance. List price is the published token price, not the amount charged.")
                .font(.gsLabel)
                .foregroundStyle(Palette.inkTertiary)
                .fixedSize(horizontal: false, vertical: true)

            if row.isFree {
                Text("This model is free. Its list price is $0.00.")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.greenInk)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if !row.catalogAvailable {
                Text("Prices and context are unavailable from the catalog; nothing is estimated or substituted.")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

struct NoSelectionView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            Text("Select a model")
                .font(.gsHeadline)
                .foregroundStyle(Palette.ink)
            Text("Choose a row to inspect its token trend, mix, active days, and catalog prices.")
                .font(.gsBody)
                .foregroundStyle(Palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct NoModelsMatch: View {
    let clear: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.base) {
            Text("No models match")
                .font(.gsHeadline)
                .foregroundStyle(Palette.ink)
            Text("Try another name or family, turn off Free only, or clear the filters.")
                .font(.gsBody)
                .foregroundStyle(Palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Button("Clear filters", action: clear)
                .controlSize(.small)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, Spacing.section)
    }
}
