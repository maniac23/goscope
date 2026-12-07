import SwiftUI
import GoScopeCore

/// App-side navigation for the dashboard. The selected destination is mirrored
/// into `NavigationSplitView`'s native sidebar selection.
@MainActor
@Observable
final class DashboardNavigation {
    private static let destinationKey = "goscope.dashboardDestination"

    private let defaults: UserDefaults

    var destination: DashboardDestination {
        didSet {
            defaults.set(destination.rawValue, forKey: Self.destinationKey)
        }
    }

    /// Bumped by the window-level Escape handler so the band can clear a pin
    /// even when focus has moved outside the band.
    private(set) var bandDismissalCount = 0

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let raw = defaults.string(forKey: Self.destinationKey)
        destination = raw.flatMap(DashboardDestination.init(rawValue:)) ?? .overview
    }

    func dismissBandDetail() {
        bandDismissalCount += 1
    }
}

struct DashboardView: View {
    let store: GoScopeStore
    @Bindable var navigation: DashboardNavigation
    let openSettings: (SettingsTab) -> Void

    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            DashboardSidebar(selection: destinationBinding)
                .navigationSplitViewColumnWidth(min: 190, ideal: 210, max: 260)
        } detail: {
            DashboardDetailView(
                store: store,
                navigation: navigation,
                openSettings: openSettings
            )
        }
        .navigationSplitViewStyle(.balanced)
        .frame(minWidth: 840, minHeight: 560)
        .onExitCommand {
            navigation.dismissBandDetail()
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    Task { await store.refresh() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.gsIcon)
                        .foregroundStyle(Palette.inkSecondary)
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .disabled(store.connection == .checking || store.isRefreshing)
                .help("Refresh (⌘R)")
                .accessibilityIdentifier("dashboard-refresh")
                .accessibilityLabel(store.isRefreshing ? "Refreshing" : "Refresh now")
            }
        }
    }

    private var destinationBinding: Binding<DashboardDestination?> {
        Binding(
            get: { navigation.destination },
            set: { destination in
                if let destination {
                    navigation.destination = destination
                }
            }
        )
    }
}

// MARK: - Sidebar

private struct DashboardSidebar: View {
    @Binding var selection: DashboardDestination?

    var body: some View {
        List(selection: $selection) {
            Section("Usage") {
                ForEach(DashboardDestination.allCases) { destination in
                    Label(destination.title, systemImage: destination.systemImage)
                        .tag(destination)
                        .accessibilityIdentifier("dashboard-destination-\(destination.rawValue)")
                }
            }
        }
        .listStyle(.sidebar)
    }
}

extension DashboardDestination {
    var systemImage: String {
        switch self {
        case .overview: "square.grid.2x2"
        case .usageHistory: "chart.bar.xaxis"
        case .models: "cpu"
        case .forecasts: "chart.line.uptrend.xyaxis"
        }
    }
}

// MARK: - Detail

private struct DashboardDetailView: View {
    let store: GoScopeStore
    let navigation: DashboardNavigation
    let openSettings: (SettingsTab) -> Void

    var body: some View {
        VStack(spacing: Spacing.none) {
            MeterBandView(store: store, navigation: navigation)
            Rectangle()
                .fill(Palette.separator)
                .frame(height: SurfaceMetrics.borderWidth)
            ScrollView {
                destinationContent
                    .padding(Spacing.frame)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    @ViewBuilder
    private var destinationContent: some View {
        switch navigation.destination {
        case .overview:
            OverviewView(store: store, openSettings: openSettings) { destination in
                navigation.destination = destination
            }
        case .usageHistory:
            HistoryView(store: store)
        case .models, .forecasts:
            DashboardPlaceholderView(destination: navigation.destination)
        }
    }
}

// MARK: - Band

struct MeterBandView: View {
    let store: GoScopeStore
    let navigation: DashboardNavigation

    @State private var pinnedWindow: UsageWindow?
    @State private var hoveredWindow: UsageWindow?
    @FocusState private var focusedWindow: UsageWindow?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var activeWindow: UsageWindow? {
        pinnedWindow ?? focusedWindow ?? hoveredWindow
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: StatusDerivation.headerRefreshInterval)) { context in
            let resetFormat = ResetTimeFormat()
            let freshnessFormat = FreshnessFormat()
            let presentation = MeterBandPresentation.derive(
                connection: store.connection,
                reading: store.currentReading,
                isRefreshing: store.isRefreshing,
                now: context.date,
                resetFormat: resetFormat,
                freshnessFormat: freshnessFormat
            )

            VStack(alignment: .leading, spacing: Spacing.micro) {
                HStack(spacing: Spacing.inset) {
                    ForEach(presentation.items, id: \.window) { item in
                        bandButton(
                            item,
                            presentation: presentation,
                            trigger: store.currentReading?.observedAt
                        )
                    }
                }

                readout(presentation)
            }
            .padding(.horizontal, Spacing.frame)
            .padding(.vertical, Spacing.base)
            .background(Palette.inset)
            .onChange(of: focusedWindow) { _, focused in
                if let focused, pinnedWindow != focused {
                    pinnedWindow = nil
                }
            }
            .onExitCommand {
                dismissDetail()
            }
        }
        .onChange(of: navigation.bandDismissalCount) { _, _ in
            dismissDetail()
        }
    }

    private func bandButton(
        _ item: MeterBandItem,
        presentation: MeterBandPresentation,
        trigger: Date?
    ) -> some View {
        let isActive = activeWindow == item.window
        let color = item.attentionTone?.color ?? Palette.meterBlue
        let valueColor = item.percent == nil
            ? Palette.inkTertiary
            : (item.attentionTone?.color ?? Palette.ink)

        return Button {
            if pinnedWindow == item.window {
                pinnedWindow = nil
                hoveredWindow = nil
                focusedWindow = nil
            } else {
                pinnedWindow = item.window
            }
        } label: {
            HStack(spacing: Spacing.tight) {
                Text(item.label)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
                    .frame(width: 34, alignment: .leading)

                HStack(alignment: .firstTextBaseline, spacing: Spacing.gap) {
                    Text(item.percentText)
                        .font(.gsTitle)
                        .monospacedDigit()
                        .foregroundStyle(valueColor)
                    if item.percent != nil {
                        Text("%")
                            .font(.gsLabel)
                            .foregroundStyle(Palette.inkSecondary)
                    }
                }
                .frame(width: 44, alignment: .leading)

                BandCellTrack(cells: item.cells, color: color, trigger: trigger)
                    .frame(height: 4)
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, Spacing.micro)
            .padding(.vertical, Spacing.micro)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusable()
        .focused($focusedWindow, equals: item.window)
        .focusEffectDisabled()
        .overlay {
            if focusedWindow == item.window {
                RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                    .strokeBorder(Palette.meterBlue, lineWidth: 2)
            }
        }
        .onHover { hovering in
            if hovering {
                hoveredWindow = item.window
            } else if hoveredWindow == item.window {
                hoveredWindow = nil
            }
        }
        .onKeyPress(.leftArrow) {
            moveFocus(from: item.window, by: -1)
            return .handled
        }
        .onKeyPress(.rightArrow) {
            moveFocus(from: item.window, by: 1)
            return .handled
        }
        .onKeyPress(.upArrow) {
            moveFocus(from: item.window, by: -1)
            return .handled
        }
        .onKeyPress(.downArrow) {
            moveFocus(from: item.window, by: 1)
            return .handled
        }
        .onExitCommand {
            dismissDetail()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier("band-\(item.window.rawValue)")
        .accessibilityLabel(item.accessibilityLabel)
        .accessibilityValue(isActive ? item.detailText : presentation.statusText)
        .accessibilityHint("Press Return to pin the reset detail. Use arrow keys to move between windows.")
    }

    private func readout(_ presentation: MeterBandPresentation) -> some View {
        HStack(spacing: Spacing.micro) {
            Circle()
                .fill(indicatorColor(presentation))
                .frame(width: 6, height: 6)
                .accessibilityHidden(true)

            Group {
                if let activeWindow,
                   let item = presentation.items.first(where: { $0.window == activeWindow }) {
                    Text(item.detailText)
                        .foregroundStyle(Palette.ink)
                } else {
                    Text(presentation.statusText)
                        .foregroundStyle(Palette.inkSecondary)
                }
            }
            .font(.gsLabel)
            .lineLimit(1)
            .truncationMode(.tail)
            .id(activeWindow)
            .transition(.opacity.combined(with: .offset(y: 1)))

            Spacer(minLength: 0)

            if let historyStatusText = store.historyStatusText {
                Text(historyStatusText)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkTertiary)
                    .monospacedDigit()
                    .lineLimit(1)
                    .accessibilityIdentifier("band-history-freshness")
            }
        }
        .frame(minHeight: Spacing.frame, alignment: .leading)
        .animation(
            reduceMotion ? nil : .easeOut(duration: 0.14),
            value: activeWindow
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(activeDetail(presentation) ?? presentation.statusText)
    }

    private func activeDetail(_ presentation: MeterBandPresentation) -> String? {
        guard let activeWindow else { return nil }
        return presentation.items.first { $0.window == activeWindow }?.detailText
    }

    private func indicatorColor(_ presentation: MeterBandPresentation) -> Color {
        if store.isRefreshing || store.connection == .checking {
            return Palette.meterBlue
        }
        if presentation.isFresh {
            return Palette.green
        }
        return presentation.tone?.color ?? Palette.inkTertiary
    }

    private func moveFocus(from window: UsageWindow, by offset: Int) {
        let windows = UsageWindow.allCases
        guard let index = windows.firstIndex(of: window) else { return }
        let next = windows[(index + offset + windows.count) % windows.count]
        if pinnedWindow != next {
            pinnedWindow = nil
        }
        hoveredWindow = nil
        focusedWindow = next
    }

    private func dismissDetail() {
        pinnedWindow = nil
        hoveredWindow = nil
        focusedWindow = nil
    }
}

private struct BandCellTrack: View {
    let cells: [Double]
    let color: Color
    let trigger: Date?

    var body: some View {
        HStack(spacing: Spacing.gap) {
            ForEach(Array(cells.enumerated()), id: \.offset) { index, fraction in
                BandCell(
                    fraction: fraction,
                    color: color,
                    index: index,
                    trigger: trigger
                )
            }
        }
        .overlay {
            BandSweep(trigger: trigger)
        }
    }
}

private struct BandCell: View {
    let fraction: Double
    let color: Color
    let index: Int
    let trigger: Date?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealed = false

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: Radius.cell, style: .continuous)
                    .fill(Palette.cellEmpty)
                RoundedRectangle(cornerRadius: Radius.cell, style: .continuous)
                    .fill(color)
                    .frame(width: geometry.size.width)
                    .scaleEffect(x: isVisible ? fraction : 0, anchor: .leading)
                    .opacity(fraction == 0 ? 0 : 1)
            }
        }
        .frame(maxWidth: .infinity)
        .task(id: trigger) {
            guard !reduceMotion else {
                revealed = true
                return
            }
            guard trigger != nil else {
                revealed = true
                return
            }
            revealed = false
            try? await Task.sleep(for: .milliseconds(24))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.5).delay(Double(index) * 0.008)) {
                revealed = true
            }
        }
        .accessibilityHidden(true)
    }

    private var isVisible: Bool {
        reduceMotion || revealed
    }
}

private struct BandSweep: View {
    let trigger: Date?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress: CGFloat = 0
    @State private var opacity: Double = 0

    var body: some View {
        GeometryReader { geometry in
            Rectangle()
                .fill(Palette.ink)
                .frame(width: 1)
                .offset(x: geometry.size.width * progress)
                .opacity(opacity)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task(id: trigger) {
            guard trigger != nil, !reduceMotion else {
                opacity = 0
                return
            }
            progress = 0
            opacity = 0
            try? await Task.sleep(for: .milliseconds(60))
            guard !Task.isCancelled else { return }
            opacity = 0.22
            withAnimation(.easeInOut(duration: 0.68)) {
                progress = 1
                opacity = 0
            }
        }
    }
}

// MARK: - Overview

private struct OverviewView: View {
    let store: GoScopeStore
    let openSettings: (SettingsTab) -> Void
    let openDestination: (DashboardDestination) -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: StatusDerivation.headerRefreshInterval)) { context in
            let summary = OverviewSummary.derive(
                connection: store.connection,
                reading: store.currentReading,
                now: context.date,
                historyFreshnessText: store.historyStatusText
            )

            VStack(alignment: .leading, spacing: Spacing.inset) {
                heading(summary)

                if summary.showsWindows {
                    if let notice = ConnectionNotice.derive(
                        connection: store.connection,
                        keySuffix: store.keySuffix
                    ) {
                        ConnectionNoticeView(notice: notice, openSettings: openSettings)
                    }
                    windows(summary)
                } else {
                    unavailable(summary)
                }

                if let forecast = summary.forecast {
                    forecastView(forecast)
                }
                deeperEntries(summary.destinations)
            }
            .frame(maxWidth: 780, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func heading(_ summary: OverviewSummary) -> some View {
        VStack(alignment: .leading, spacing: Spacing.micro) {
            Text(summary.title)
                .font(.gsHeadline)
                .foregroundStyle(Palette.ink)
            Text(summary.subtitle)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if let historyFreshnessText = summary.historyFreshnessText {
                Text(historyFreshnessText)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkTertiary)
                    .monospacedDigit()
                    .accessibilityIdentifier("overview-history-freshness")
            }
        }
    }

    private func windows(_ summary: OverviewSummary) -> some View {
        let rows: [MeterRowDisplay]
        switch summary.content {
        case .rows(let value), .atLimit(_, let value):
            rows = value
        case .noKey, .checking, .noReadings, .unavailable:
            rows = []
        }

        return VStack(spacing: Spacing.none) {
            if case .atLimit(let notice, _) = summary.content {
                NoticeView(tone: .red, title: notice.title, text: notice.detail)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(notice.accessibilityLabel)
                    .padding(.bottom, Spacing.inset)
            }

            VStack(spacing: Spacing.none) {
                HStack(alignment: .top, spacing: Spacing.none) {
                    ForEach(rows, id: \.window) { row in
                        windowText(row)
                        if row.window != UsageWindow.allCases.last {
                            columnDivider
                        }
                    }
                }

                HStack(spacing: Spacing.none) {
                    ForEach(rows, id: \.window) { row in
                        windowTrack(row)
                        if row.window != UsageWindow.allCases.last {
                            columnDivider
                        }
                    }
                }
            }
            .padding(.vertical, Spacing.inset)
            .overlay(alignment: .top) {
                hairline
            }
            .overlay(alignment: .bottom) {
                hairline
            }
        }
    }

    private func windowText(_ row: MeterRowDisplay) -> some View {
        let attention = row.attentionTone?.color
        return VStack(alignment: .leading, spacing: Spacing.gap) {
            HStack(spacing: Spacing.micro) {
                Text(row.window.accessibleLabel)
                    .font(.gsMicro)
                    .foregroundStyle(Palette.inkSecondary)
                if let word = row.attentionWord {
                    Text(word)
                        .font(.gsMicro)
                        .foregroundStyle(attention ?? Palette.inkSecondary)
                }
            }

            HStack(alignment: .firstTextBaseline, spacing: Spacing.gap) {
                Text("\(row.percent)")
                    .font(.gsDisplay)
                    .monospacedDigit()
                    .foregroundStyle(attention ?? Palette.ink)
                Text("%")
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
            }
            .padding(.top, Spacing.gap)

            Text(row.resetText)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, Spacing.inset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(row.accessibilityLabel)
    }

    private func windowTrack(_ row: MeterRowDisplay) -> some View {
        let attention = row.attentionTone?.color
        return CellTrack(
            fractions: row.cells,
            color: attention ?? Palette.meterBlue,
            height: 14
        )
        .padding(.horizontal, Spacing.inset)
        .padding(.top, Spacing.micro)
        .accessibilityHidden(true)
    }

    private var columnDivider: some View {
        Divider()
            .overlay(Palette.separator)
            .accessibilityHidden(true)
    }

    private func unavailable(_ summary: OverviewSummary) -> some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            Text(unavailableTitle(summary))
                .font(.gsTitle)
                .foregroundStyle(Palette.ink)

            if let message = summary.unavailableMessage {
                Text(message)
                    .font(.gsBody)
                    .foregroundStyle(Palette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            unavailableActions(summary)
                .padding(.top, Spacing.gap)
        }
        .padding(Spacing.inset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Palette.inset,
            in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
        )
    }

    private func unavailableTitle(_ summary: OverviewSummary) -> String {
        switch summary.content {
        case .noKey(let message), .checking(let message), .noReadings(let message):
            return message.title
        case .unavailable:
            return ConnectionNotice.derive(
                connection: store.connection,
                keySuffix: store.keySuffix
            )?.title ?? "Live meter unavailable"
        case .rows, .atLimit:
            return ""
        }
    }

    @ViewBuilder
    private func unavailableActions(_ summary: OverviewSummary) -> some View {
        if case .unavailable = summary.content {
            unavailableRecoveryActions()
        } else if let message = message(for: summary.content), let action = message.action {
            PrimaryActionButton(title: action.title) {
                action.perform(on: store, openSettings: openSettings)
            }
        }
    }

    private func message(for content: PopoverMeterContent) -> MeterMessage? {
        switch content {
        case .noKey(let message), .checking(let message), .noReadings(let message):
            message
        case .unavailable, .rows, .atLimit:
            nil
        }
    }

    private func unavailableRecoveryActions() -> some View {
        let notice = ConnectionNotice.derive(
            connection: store.connection,
            keySuffix: store.keySuffix
        )
        return HStack(spacing: Spacing.base) {
            if let notice, !notice.links.isEmpty {
                if notice.links.contains(.settings) {
                    PrimaryActionButton(title: "Open Settings") {
                        openSettings(.connection)
                    }
                }
                if notice.links.contains(.console) {
                    Link("Open Console", destination: AppIdentity.consoleURL)
                        .font(.gsBody)
                        .foregroundStyle(Palette.link)
                }
            } else {
                PrimaryActionButton(title: "Try Again") {
                    Task { await store.checkAgain() }
                }
            }
        }
    }

    private func forecastView(_ forecast: MonthlyForecastPlaceholder) -> some View {
        VStack(alignment: .leading, spacing: Spacing.micro) {
            Text(forecast.title)
                .font(.gsMicro)
                .foregroundStyle(Palette.inkSecondary)

            Text(forecast.headline)
                .font(.gsBody)
                .foregroundStyle(Palette.ink)

            Text(forecast.detail)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                openDestination(.forecasts)
            } label: {
                HStack(spacing: Spacing.micro) {
                    Text(forecast.actionTitle)
                    Image(systemName: "chevron.right")
                        .font(.gsLabel)
                }
                .font(.gsMicro)
                .foregroundStyle(Palette.link)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.top, Spacing.gap)
            .accessibilityIdentifier("overview-forecast")
        }
        .padding(Spacing.inset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Palette.inset,
            in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
        )
    }

    private func deeperEntries(_ destinations: [DashboardDestination]) -> some View {
        VStack(alignment: .leading, spacing: Spacing.micro) {
            Text("Go deeper")
                .font(.gsMicro)
                .foregroundStyle(Palette.inkSecondary)

            VStack(spacing: Spacing.none) {
                ForEach(destinations) { destination in
                    Button {
                        openDestination(destination)
                    } label: {
                        HStack(spacing: Spacing.base) {
                            VStack(alignment: .leading, spacing: Spacing.gap) {
                                Text(destination.title)
                                    .font(.gsBody)
                                    .fontWeight(.medium)
                                    .foregroundStyle(Palette.ink)
                                if let summary = destination.summary {
                                    Text(summary)
                                        .font(.gsLabel)
                                        .foregroundStyle(Palette.inkSecondary)
                                }
                            }
                            Spacer(minLength: Spacing.base)
                            Image(systemName: "chevron.right")
                                .font(.gsIcon)
                                .foregroundStyle(Palette.inkTertiary)
                        }
                        .padding(.vertical, Spacing.base)
                        .padding(.horizontal, Spacing.base)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("overview-\(destination.rawValue)")

                    if destination != destinations.last {
                        Rectangle()
                            .fill(Palette.separator)
                            .frame(height: SurfaceMetrics.borderWidth)
                            .accessibilityHidden(true)
                    }
                }
            }
        }
    }

    private var hairline: some View {
        Rectangle()
            .fill(Palette.separator)
            .frame(height: SurfaceMetrics.borderWidth)
            .accessibilityHidden(true)
    }

}

// MARK: - Placeholder

private struct DashboardPlaceholderView: View {
    let destination: DashboardDestination

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.inset) {
            Text(destination.title)
                .font(.gsHeadline)
                .foregroundStyle(Palette.ink)

            if let title = destination.placeholderTitle,
               let detail = destination.placeholderDetail {
                VStack(alignment: .leading, spacing: Spacing.tight) {
                    Text(title)
                        .font(.gsTitle)
                        .foregroundStyle(Palette.ink)
                    Text(detail)
                        .font(.gsBody)
                        .foregroundStyle(Palette.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(Spacing.inset)
                .frame(maxWidth: 560, alignment: .leading)
                .background(
                    Palette.inset,
                    in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }
}
