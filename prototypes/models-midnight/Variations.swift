// PROTOTYPE — three structurally different Models screens. Shared shell only;
// each variation owns its layout, list, and detail treatment.

import SwiftUI

// MARK: - Shared state helpers

// MARK: - A · Ledger

struct VariationA: View {
    let usage: ModelUsage
    @Binding var range: PrototypeRange
    @Binding var query: String
    @Binding var family: String?
    @Binding var freeOnly: Bool
    @Binding var grouping: ModelGrouping
    @Binding var selectedID: String?

    private var groups: [ModelGroup] {
        usage.groups(
            in: range,
            query: query,
            family: family,
            freeOnly: freeOnly,
            grouping: grouping
        )
    }

    private var allRows: [ModelRow] { groups.flatMap(\.rows) }
    private var visibleIDs: [String] { allRows.map(\.id) }
    private var rankedRows: [ModelRow] { allRows.sorted { $0.tokens > $1.tokens } }
    private var selectedRow: ModelRow? {
        guard let selectedID else { return nil }
        return allRows.first { $0.id == selectedID }
    }

    var body: some View {
        GeometryReader { proxy in
            VStack(alignment: .leading, spacing: Spacing.section) {
            PageHeader(range: $range)

            VStack(alignment: .leading, spacing: Spacing.base) {
                HStack(spacing: Spacing.base) {
                    SearchField(text: $query)
                        .frame(width: 250)
                    FamilyPicker(family: $family, families: usage.families)
                    FreeOnlyToggle(freeOnly: $freeOnly)
                    Spacer(minLength: Spacing.base)
                    GroupingPicker(grouping: $grouping)
                }

                ModelsMeta(
                    usage: usage,
                    range: range,
                    rows: allRows
                )
            }

            HStack(alignment: .top, spacing: 0) {
                tablePane
                    .frame(minWidth: 440, maxWidth: .infinity)
                    .layoutPriority(1)
                Rectangle()
                    .fill(Palette.separator)
                    .frame(width: SurfaceMetrics.borderWidth)
                detailPane
                    .frame(width: 288)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .clipped()
        }
            .padding(.horizontal, Spacing.frame)
            .padding(.vertical, Spacing.frame)
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
        }
        .onAppear(perform: fixSelection)
        .onChange(of: visibleIDs) { _, ids in
            if let selectedID, ids.contains(selectedID) { return }
            selectedID = ids.first
        }
    }

    private var tablePane: some View {
        VStack(alignment: .leading, spacing: 0) {
            tableHeader
            Hairline()
            if allRows.isEmpty {
                NoModelsMatch(clear: {
                    query = ""
                    family = nil
                    freeOnly = false
                })
                .padding(.horizontal, Spacing.base)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(groups) { group in
                            if let title = group.title {
                                groupHeader(title: title, count: group.rows.count)
                            }
                            ForEach(group.rows) { row in
                                tableRow(row)
                            }
                        }
                    }
                }
            }

            Hairline()
            ModelsFootnote()
                .padding(.horizontal, Spacing.base)
                .padding(.vertical, Spacing.tight)
        }
    }

    private var tableHeader: some View {
        HStack(spacing: Spacing.base) {
            Text("#")
                .frame(width: 26, alignment: .trailing)
            Text("Model")
                .frame(maxWidth: .infinity, alignment: .leading)
            Text("Requests")
                .frame(width: 72, alignment: .trailing)
            Text("Tokens")
                .frame(width: 70, alignment: .trailing)
            Text("Share")
                .frame(width: 110, alignment: .leading)
            Text("List price")
                .frame(width: 88, alignment: .trailing)
        }
        .font(.gsLabel)
        .foregroundStyle(Palette.inkSecondary)
        .padding(.horizontal, Spacing.base)
        .padding(.vertical, Spacing.tight)
    }

    private func groupHeader(title: String, count: Int) -> some View {
        HStack(spacing: Spacing.tight) {
            Text(title)
                .font(.gsMicro)
                .foregroundStyle(Palette.inkSecondary)
            Text("\(count) model\(count == 1 ? "" : "s")")
                .font(.gsLabel)
                .foregroundStyle(Palette.inkTertiary)
            Spacer()
        }
        .padding(.horizontal, Spacing.base)
        .padding(.vertical, Spacing.tight)
        .background(Palette.inset.opacity(0.55))
        .overlay(alignment: .top) { Hairline() }
    }

    private func tableRow(_ row: ModelRow) -> some View {
        let isSelected = row.id == selectedID
        return Button {
            selectedID = row.id
        } label: {
            HStack(spacing: Spacing.base) {
                Text("\(rank(of: row))")
                    .font(.gsNumber(11, weight: .medium))
                    .foregroundStyle(Palette.inkTertiary)
                    .frame(width: 26, alignment: .trailing)

                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: Spacing.micro) {
                        Text(row.name)
                            .font(.gsBody)
                            .foregroundStyle(Palette.ink)
                            .lineLimit(1)
                        if row.isFree { FreeTag() }
                    }
                    Text(row.family)
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkTertiary)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text(row.requestsText)
                    .font(.gsNumber(11, weight: .regular))
                    .foregroundStyle(Palette.inkSecondary)
                    .frame(width: 72, alignment: .trailing)

                Text(row.tokensText)
                    .font(.gsNumber(12, weight: .semibold))
                    .foregroundStyle(Palette.ink)
                    .frame(width: 70, alignment: .trailing)

                HStack(spacing: Spacing.tight) {
                    ShareTrack(share: row.share, width: 48)
                    Text(row.shareText)
                        .font(.gsNumber(11, weight: .regular))
                        .foregroundStyle(Palette.inkSecondary)
                        .frame(width: 38, alignment: .trailing)
                }
                .frame(width: 110, alignment: .leading)

                Text(row.listPriceText)
                    .font(.gsNumber(11, weight: .regular))
                    .foregroundStyle(row.catalogAvailable ? Palette.inkSecondary : Palette.inkTertiary)
                    .frame(width: 88, alignment: .trailing)
            }
            .padding(.horizontal, Spacing.base)
            .padding(.vertical, Spacing.tight)
            .background(isSelected ? Palette.meterBlue.opacity(0.09) : Color.clear)
            .overlay(alignment: .leading) {
                if isSelected {
                    Rectangle()
                        .fill(Palette.meterBlue)
                        .frame(width: 2)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(row.name), \(row.tokensText) tokens, \(row.shareText) share, \(row.listPriceText) list price")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    private var detailPane: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.section) {
                if let row = selectedRow {
                    ModelDetailHeader(row: row)
                    DetailStatGrid(row: row, columns: 2, valueSize: 18)
                    TokenTrend(row: row, height: 76)
                    TokenMix(row: row)
                    CatalogFacts(row: row, range: range)
                    DetailFootnote(row: row, range: range)
                } else {
                    NoSelectionView()
                }
            }
            .padding(.leading, Spacing.section)
            .padding(.vertical, Spacing.base)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var stackedPane: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                tableHeader
                Hairline()
                ForEach(groups) { group in
                    if let title = group.title {
                        groupHeader(title: title, count: group.rows.count)
                    }
                    ForEach(group.rows) { row in
                        tableRow(row)
                    }
                }
                Hairline()
                VStack(alignment: .leading, spacing: Spacing.section) {
                    if let row = selectedRow {
                        ModelDetailHeader(row: row)
                        DetailStatGrid(row: row, columns: 2, valueSize: 18)
                        TokenTrend(row: row, height: 76)
                        TokenMix(row: row)
                        CatalogFacts(row: row, range: range)
                        DetailFootnote(row: row, range: range)
                    } else {
                        NoSelectionView()
                    }
                }
                .padding(.vertical, Spacing.inset)
                Hairline()
                ModelsFootnote().padding(.vertical, Spacing.tight)
            }
        }
    }

    private func rank(of row: ModelRow) -> Int {
        (rankedRows.firstIndex { $0.id == row.id } ?? 0) + 1
    }

    private func fixSelection() {
        if let selectedID, visibleIDs.contains(selectedID) { return }
        selectedID = visibleIDs.first
    }
}

// MARK: - B · Console

struct VariationB: View {
    let usage: ModelUsage
    @Binding var range: PrototypeRange
    @Binding var query: String
    @Binding var family: String?
    @Binding var freeOnly: Bool
    @Binding var grouping: ModelGrouping
    @Binding var selectedID: String?

    private var groups: [ModelGroup] {
        usage.groups(
            in: range,
            query: query,
            family: family,
            freeOnly: freeOnly,
            grouping: grouping
        )
    }

    private var allRows: [ModelRow] { groups.flatMap(\.rows) }
    private var visibleIDs: [String] { allRows.map(\.id) }
    private var selectedRow: ModelRow? {
        guard let selectedID else { return nil }
        return allRows.first { $0.id == selectedID }
    }

    var body: some View {
        GeometryReader { proxy in
            VStack(alignment: .leading, spacing: Spacing.section) {
            PageHeader(range: $range)

            HStack(alignment: .top, spacing: 0) {
                listPane
                    .frame(width: 340)
                Rectangle()
                    .fill(Palette.separator)
                    .frame(width: SurfaceMetrics.borderWidth)
                detailPane
                    .frame(minWidth: 380, maxWidth: .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .clipped()
        }
            .padding(.horizontal, Spacing.frame)
            .padding(.vertical, Spacing.frame)
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
        }
        .onAppear(perform: fixSelection)
        .onChange(of: visibleIDs) { _, ids in
            if let selectedID, ids.contains(selectedID) { return }
            selectedID = ids.first
        }
    }

    private var listPane: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.base) {
                SearchField(text: $query)

                HStack(spacing: Spacing.base) {
                    FamilyPicker(family: $family, families: usage.families)
                    FreeOnlyToggle(freeOnly: $freeOnly)
                    Spacer(minLength: 0)
                }

                HStack(spacing: Spacing.base) {
                    GroupingPicker(grouping: $grouping)
                    Spacer(minLength: 0)
                }

                ModelsMeta(
                    usage: usage,
                    range: range,
                    rows: allRows,
                    stacked: true
                )
            }
            .padding(.horizontal, Spacing.base)
            .padding(.vertical, Spacing.base)

            Hairline()

            if allRows.isEmpty {
                NoModelsMatch(clear: {
                    query = ""
                    family = nil
                    freeOnly = false
                })
                .padding(.horizontal, Spacing.base)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(groups) { group in
                            if let title = group.title {
                                groupHeader(title: title, count: group.rows.count)
                            }
                            ForEach(group.rows) { row in
                                listRow(row)
                            }
                        }
                    }
                }
            }
        }
    }

    private var detailPane: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let row = selectedRow {
                VStack(alignment: .leading, spacing: Spacing.tight) {
                    Text("Selected model")
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkTertiary)
                    ModelDetailHeader(row: row, prominent: true)
                    HStack(alignment: .firstTextBaseline, spacing: Spacing.tight) {
                        Text(row.tokensText)
                            .font(.gsNumber(32, weight: .semibold))
                            .foregroundStyle(Palette.ink)
                        Text("tokens")
                            .font(.gsLabel)
                            .foregroundStyle(Palette.inkSecondary)
                    }
                }
                .frame(maxWidth: 520, alignment: .leading)
                .padding(.horizontal, Spacing.frame)
                .padding(.top, Spacing.base)

                Hairline()
                    .frame(maxWidth: 520)

                ScrollView {
                    VStack(alignment: .leading, spacing: Spacing.inset) {
                        DetailStatGrid(row: row, columns: 2, valueSize: 20)
                        TokenTrend(row: row, height: 92)
                        TokenMix(row: row)
                        Hairline()
                        CatalogFacts(row: row, range: range)
                        DetailFootnote(row: row, range: range)
                    }
                    .frame(maxWidth: 520, alignment: .leading)
                    .padding(Spacing.frame)
                }
            } else {
                NoSelectionView()
            }
        }
    }

    private func groupHeader(title: String, count: Int) -> some View {
        HStack(spacing: Spacing.tight) {
            Text(title)
                .font(.gsMicro)
                .foregroundStyle(Palette.inkSecondary)
            Text("\(count)")
                .font(.gsLabel)
                .foregroundStyle(Palette.inkTertiary)
            Spacer()
        }
        .padding(.horizontal, Spacing.base)
        .padding(.vertical, Spacing.tight)
        .background(Palette.inset.opacity(0.55))
        .overlay(alignment: .top) { Hairline() }
    }

    private func listRow(_ row: ModelRow) -> some View {
        let isSelected = row.id == selectedID
        return Button {
            selectedID = row.id
        } label: {
            VStack(alignment: .leading, spacing: Spacing.micro) {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.tight) {
                    Text(row.name)
                        .font(.gsBody)
                        .foregroundStyle(Palette.ink)
                        .lineLimit(1)
                    if row.isFree { FreeTag() }
                    Spacer(minLength: Spacing.micro)
                    Text(row.tokensText)
                        .font(.gsNumber(12, weight: .semibold))
                        .foregroundStyle(Palette.ink)
                }

                HStack(spacing: Spacing.tight) {
                    Text(row.family)
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkTertiary)
                        .lineLimit(1)
                    Spacer(minLength: Spacing.micro)
                    Text("\(row.shareText) · \(row.requestsText) req")
                        .font(.gsNumber(10, weight: .regular))
                        .foregroundStyle(Palette.inkTertiary)
                }

                ShareTrack(share: row.share)
                    .padding(.top, 1)
            }
            .padding(.horizontal, Spacing.base)
            .padding(.vertical, Spacing.tight)
            .background(isSelected ? Palette.meterBlue.opacity(0.09) : Color.clear)
            .overlay(alignment: .leading) {
                if isSelected {
                    Rectangle().fill(Palette.meterBlue).frame(width: 2)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(row.name), \(row.tokensText) tokens, \(row.shareText) share")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    private func fixSelection() {
        if let selectedID, visibleIDs.contains(selectedID) { return }
        selectedID = visibleIDs.first
    }
}

// MARK: - C · Atlas

struct VariationC: View {
    let usage: ModelUsage
    @Binding var range: PrototypeRange
    @Binding var query: String
    @Binding var family: String?
    @Binding var freeOnly: Bool
    @Binding var grouping: ModelGrouping
    @Binding var selectedID: String?

    private var groups: [ModelGroup] {
        usage.groups(
            in: range,
            query: query,
            family: family,
            freeOnly: freeOnly,
            grouping: grouping
        )
    }

    private var allRows: [ModelRow] { groups.flatMap(\.rows) }
    private var visibleIDs: [String] { allRows.map(\.id) }
    private var rankedRows: [ModelRow] { allRows.sorted { $0.tokens > $1.tokens } }
    private var selectedRow: ModelRow? {
        guard let selectedID else { return nil }
        return allRows.first { $0.id == selectedID }
    }

    var body: some View {
        GeometryReader { proxy in
            VStack(alignment: .leading, spacing: Spacing.base) {
            PageHeader(range: $range)

            HStack(spacing: Spacing.base) {
                SearchField(text: $query)
                    .frame(width: 250)
                FamilyPicker(family: $family, families: usage.families)
                FreeOnlyToggle(freeOnly: $freeOnly)
                Spacer(minLength: Spacing.base)
                GroupingPicker(grouping: $grouping)
            }

            ModelsMeta(
                usage: usage,
                range: range,
                rows: allRows
            )

            if allRows.isEmpty {
                NoModelsMatch(clear: {
                    query = ""
                    family = nil
                    freeOnly = false
                })
                .padding(.vertical, Spacing.section)
            } else {
                TokenShareRibbon(
                    rows: rankedRows,
                    selectedID: selectedID
                )

                HStack(spacing: Spacing.base) {
                    Text("")
                        .frame(width: 22)
                    Text("Model")
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text("Requests")
                        .frame(width: 68, alignment: .trailing)
                    Text("Tokens")
                        .frame(width: 68, alignment: .trailing)
                    Text("List price")
                        .frame(width: 82, alignment: .trailing)
                }
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
                .padding(.horizontal, Spacing.base)
                .padding(.bottom, Spacing.tight)
                .overlay(alignment: .bottom) { Hairline() }

                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(groups) { group in
                            if let title = group.title {
                                groupHeader(title: title, count: group.rows.count)
                            }
                            ForEach(group.rows) { row in
                                lane(row)
                                if row.id == selectedID {
                                    InlineModelDetail(row: row, range: range)
                                }
                            }
                        }

                        Hairline()
                        ModelsFootnote()
                            .padding(.vertical, Spacing.tight)
                    }
                }
            }
        }
            .padding(.horizontal, Spacing.frame)
            .padding(.vertical, Spacing.frame)
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
        }
        .onAppear(perform: fixSelection)
        .onChange(of: visibleIDs) { _, ids in
            if let selectedID, ids.contains(selectedID) { return }
            selectedID = ids.first
        }
    }

    private func groupHeader(title: String, count: Int) -> some View {
        HStack(spacing: Spacing.tight) {
            Text(title)
                .font(.gsMicro)
                .foregroundStyle(Palette.inkSecondary)
            Text("\(count)")
                .font(.gsLabel)
                .foregroundStyle(Palette.inkTertiary)
            Spacer()
        }
        .padding(.horizontal, Spacing.base)
        .padding(.vertical, Spacing.tight)
        .overlay(alignment: .top) { Hairline() }
    }

    private func lane(_ row: ModelRow) -> some View {
        let isSelected = row.id == selectedID
        return Button {
            selectedID = row.id
        } label: {
            HStack(spacing: Spacing.base) {
                Text("\(rank(of: row))")
                    .font(.gsNumber(10, weight: .medium))
                    .foregroundStyle(Palette.inkTertiary)
                    .frame(width: 22, alignment: .trailing)

                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: Spacing.micro) {
                        Text(row.name)
                            .font(.gsBody)
                            .foregroundStyle(Palette.ink)
                            .lineLimit(1)
                        if row.isFree { FreeTag() }
                    }
                    HStack(spacing: Spacing.tight) {
                        Text(row.family)
                            .font(.gsLabel)
                            .foregroundStyle(Palette.inkTertiary)
                        ShareTrack(share: row.share, height: 3, width: 120)
                        Text(row.shareText)
                            .font(.gsNumber(10, weight: .regular))
                            .foregroundStyle(Palette.inkTertiary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text(row.requestsText)
                    .font(.gsNumber(11, weight: .regular))
                    .foregroundStyle(Palette.inkSecondary)
                    .frame(width: 68, alignment: .trailing)

                Text(row.tokensText)
                    .font(.gsNumber(12, weight: .semibold))
                    .foregroundStyle(Palette.ink)
                    .frame(width: 68, alignment: .trailing)

                Text(row.listPriceText)
                    .font(.gsNumber(11, weight: .regular))
                    .foregroundStyle(row.catalogAvailable ? Palette.inkSecondary : Palette.inkTertiary)
                    .frame(width: 82, alignment: .trailing)
            }
            .padding(.horizontal, Spacing.base)
            .padding(.vertical, Spacing.tight)
            .background(isSelected ? Palette.meterBlue.opacity(0.09) : Color.clear)
            .overlay(alignment: .leading) {
                if isSelected {
                    Rectangle().fill(Palette.meterBlue).frame(width: 2)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(row.name), \(row.tokensText) tokens, \(row.shareText) share, \(row.listPriceText) list price")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    private func rank(of row: ModelRow) -> Int {
        (rankedRows.firstIndex { $0.id == row.id } ?? 0) + 1
    }

    private func fixSelection() {
        if let selectedID, visibleIDs.contains(selectedID) { return }
        selectedID = visibleIDs.first
    }
}

// MARK: - C shared chart

private struct TokenShareRibbon: View {
    let rows: [ModelRow]
    let selectedID: String?

    private var topRows: [ModelRow] { Array(rows.prefix(3)) }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.micro) {
            HStack(alignment: .firstTextBaseline) {
                Text("Token share")
                    .font(.gsMicro)
                    .foregroundStyle(Palette.inkSecondary)
                Spacer()
                Text("\(rows.count) models · by recorded tokens")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkTertiary)
            }

            GeometryReader { proxy in
                let gaps = CGFloat(max(0, rows.count - 1)) * 1.5
                HStack(spacing: 1.5) {
                    ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                        let width = max(2, (proxy.size.width - gaps) * row.share)
                        let opacity = 0.94 - 0.55 * (Double(index) / Double(max(1, rows.count - 1)))
                        RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                            .fill(Palette.meterBlue.opacity(opacity))
                            .frame(width: width)
                            .overlay {
                                if row.id == selectedID {
                                    RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                                        .strokeBorder(Palette.ink.opacity(0.55), lineWidth: 0.75)
                                }
                            }
                    }
                    if rows.reduce(0, { $0 + $1.share }) < 0.999 {
                        Spacer(minLength: 0)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(height: 16)
            .background(Palette.cellEmpty.opacity(0.55), in: RoundedRectangle(cornerRadius: 2, style: .continuous))

            HStack(spacing: Spacing.inset) {
                ForEach(topRows) { row in
                    HStack(spacing: Spacing.micro) {
                        Circle()
                            .fill(Palette.meterBlue.opacity(0.92))
                            .frame(width: 5, height: 5)
                        Text(row.name)
                            .font(.gsLabel)
                            .foregroundStyle(Palette.inkSecondary)
                            .lineLimit(1)
                        Text(row.shareText)
                            .font(.gsNumber(10, weight: .medium))
                            .foregroundStyle(Palette.inkTertiary)
                    }
                }
                Spacer()
                Text("Selected segment outlined")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkTertiary)
            }
        }
        .padding(.vertical, Spacing.micro)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Token share ribbon. \(topRows.map { "\($0.name) \($0.shareText)" }.joined(separator: ", "))")
    }
}

private struct InlineModelDetail: View {
    let row: ModelRow
    let range: PrototypeRange

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.base) {
            DetailStatGrid(row: row, columns: 4, valueSize: 18)

            HStack(alignment: .top, spacing: Spacing.section) {
                TokenTrend(row: row, height: 62)
                    .frame(maxWidth: .infinity)

                TokenMix(row: row)
                    .frame(width: 172)

                CatalogFacts(row: row, range: range)
                    .frame(width: 190)
            }

            DetailFootnote(row: row, range: range)
        }
        .padding(.horizontal, Spacing.base)
        .padding(.vertical, Spacing.inset)
        .background(Palette.inset)
        .overlay(alignment: .top) { Hairline() }
        .overlay(alignment: .bottom) { Hairline() }
        .overlay(alignment: .leading) {
            Rectangle().fill(Palette.meterBlue).frame(width: 2)
        }
    }
}
