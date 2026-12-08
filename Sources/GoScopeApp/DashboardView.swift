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
        .frame(minWidth: 980, minHeight: 700)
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
            // Overview carries its readings in the allowance cards and its
            // status in the page header, so the compact band is only shown on
            // the destinations that do not have a meter of their own.
            if navigation.destination != .overview {
                MeterBandView(store: store, navigation: navigation)
                Rectangle()
                    .fill(Palette.separator)
                    .frame(height: SurfaceMetrics.borderWidth)
            }
            if navigation.destination == .models {
                ModelsView(store: store)
                    .padding(Spacing.frame)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            } else {
                ScrollView {
                    destinationContent
                        .padding(Spacing.frame)
                        .frame(maxWidth: .infinity, alignment: .topLeading)
                }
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
        case .models:
            ModelsView(store: store)
        case .forecasts:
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

    /// The band suppresses the forecast at a limit and has none without a reading.
    private func monthlyForecast(now: Date) -> MonthlyForecastDisplay? {
        guard let reading = store.currentReading, reading.windowAtLimit == nil else {
            return nil
        }
        return MonthlyForecastDisplay.derive(
            store.monthlyForecast(now: now),
            now: now
        )
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: StatusDerivation.headerRefreshInterval)) { context in
            let resetFormat = ResetTimeFormat()
            let freshnessFormat = FreshnessFormat()
            let presentation = MeterBandPresentation.derive(
                connection: store.connection,
                reading: store.currentReading,
                isRefreshing: store.isRefreshing,
                monthlyForecast: monthlyForecast(now: context.date),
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
        presentation.indicator.color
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
            let forecastState = store.monthlyForecast(now: context.date)
            let summary = OverviewSummary.derive(
                connection: store.connection,
                reading: store.currentReading,
                forecastState: forecastState,
                now: context.date
            )
            // The Overview header and the compact band share one derivation;
            // hiding the band does not create a second status source.
            let status = MeterBandPresentation.derive(
                connection: store.connection,
                reading: store.currentReading,
                isRefreshing: store.isRefreshing,
                now: context.date
            )

            VStack(alignment: .leading, spacing: Spacing.section) {
                heading(summary, status: status)

                if summary.showsWindows {
                    allowance(summary)
                } else {
                    unavailable(summary)
                }

                lowerSection(summary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func heading(
        _ summary: OverviewSummary,
        status: MeterBandPresentation
    ) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.inset) {
            VStack(alignment: .leading, spacing: Spacing.tight) {
                Text(summary.title)
                    .font(.gsHeadline)
                    .foregroundStyle(Palette.ink)
                Text(summary.subtitle)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: Spacing.inset)

            liveStatus(status)
        }
    }

    private func liveStatus(_ presentation: MeterBandPresentation) -> some View {
        HStack(spacing: Spacing.micro) {
            Circle()
                .fill(presentation.indicator.color)
                .frame(width: OverviewMetrics.statusDot, height: OverviewMetrics.statusDot)
                .accessibilityHidden(true)

            Text(presentation.statusText)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
                .monospacedDigit()
                .lineLimit(1)
                .truncationMode(.tail)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(presentation.statusText)
    }

    private func allowance(_ summary: OverviewSummary) -> some View {
        VStack(alignment: .leading, spacing: Spacing.base) {
            if let notice = ConnectionNotice.derive(
                connection: store.connection,
                keySuffix: store.keySuffix
            ) {
                ConnectionNoticeView(notice: notice, openSettings: openSettings)
            }

            if case .atLimit(let notice, _) = summary.content {
                NoticeView(tone: .red, title: notice.title, text: notice.detail)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(notice.accessibilityLabel)
            }

            Text("Live allowance")
                .font(.gsMicro)
                .foregroundStyle(Palette.inkSecondary)
                .accessibilityAddTraits(.isHeader)

            HStack(alignment: .top, spacing: Spacing.base) {
                ForEach(meterRows(summary), id: \.window) { row in
                    AllowanceCard(
                        row: row,
                        outlineCells: row.window == .monthly
                            ? (summary.forecast?.outlinedCells ?? [])
                            : []
                    )
                }
            }
        }
    }

    private func meterRows(_ summary: OverviewSummary) -> [MeterRowDisplay] {
        switch summary.content {
        case .rows(let rows), .atLimit(_, let rows):
            rows
        case .noKey, .checking, .noReadings, .unavailable:
            []
        }
    }

    @ViewBuilder
    private func lowerSection(_ summary: OverviewSummary) -> some View {
        if let forecast = summary.forecast {
            let forecastCard = forecastView(forecast)
            let ledger = deeperEntries(summary.destinations)

            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: Spacing.section) {
                    forecastCard
                        .frame(maxWidth: .infinity, alignment: .topLeading)

                    ledger
                        .frame(width: OverviewMetrics.ledgerWidth, alignment: .topLeading)
                }
                .frame(minWidth: OverviewMetrics.splitWidth, alignment: .leading)

                VStack(alignment: .leading, spacing: Spacing.section) {
                    forecastCard
                    ledger
                }
            }
        } else {
            deeperEntries(summary.destinations)
        }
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

    private func forecastView(_ forecast: MonthlyForecastDisplay) -> some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            HStack(spacing: Spacing.micro) {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.gsIcon)
                    .foregroundStyle(Palette.meterBlue)
                    .accessibilityHidden(true)

                Text(forecast.title)
                    .font(.gsMicro)
                    .foregroundStyle(Palette.inkSecondary)
            }
            .accessibilityElement(children: .combine)

            Text(forecast.headline)
                .font(.gsHeadline)
                .foregroundStyle(Palette.ink)

            Text(forecast.detail)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                openDestination(.forecasts)
            } label: {
                HStack(spacing: Spacing.micro) {
                    Text("Forecasts")
                    Image(systemName: "chevron.right")
                        .font(.gsLabel)
                }
                .font(.gsLabel)
                .foregroundStyle(Palette.link)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.top, Spacing.gap)
            .accessibilityIdentifier("overview-forecast")
        }
        .padding(Spacing.inset)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(
            Palette.inset,
            in: RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
                .strokeBorder(Palette.separator, lineWidth: SurfaceMetrics.borderWidth)
        }
    }

    private func deeperEntries(_ destinations: [DashboardDestination]) -> some View {
        VStack(alignment: .leading, spacing: Spacing.none) {
            Text("Go deeper")
                .font(.gsMicro)
                .foregroundStyle(Palette.inkSecondary)
                .padding(.bottom, Spacing.tight)

            ForEach(destinations) { destination in
                Button {
                    openDestination(destination)
                } label: {
                    HStack(alignment: .top, spacing: Spacing.tight) {
                        Image(systemName: destination.systemImage)
                            .font(.gsIcon)
                            .foregroundStyle(Palette.meterBlue)
                            .frame(
                                width: OverviewMetrics.ledgerIcon,
                                height: OverviewMetrics.ledgerIcon
                            )
                            .padding(.top, Spacing.gap)
                            .accessibilityHidden(true)

                        VStack(alignment: .leading, spacing: Spacing.gap) {
                            Text(destination.title)
                                .font(.gsBody)
                                .foregroundStyle(Palette.ink)
                            if let summary = destination.summary {
                                Text(summary)
                                    .font(.gsLabel)
                                    .foregroundStyle(Palette.inkSecondary)
                                    .lineLimit(3)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }

                        Spacer(minLength: Spacing.tight)

                        Image(systemName: "chevron.right")
                            .font(.gsLabel)
                            .foregroundStyle(Palette.inkTertiary)
                            .padding(.top, Spacing.micro)
                            .accessibilityHidden(true)
                    }
                    .padding(.vertical, Spacing.base)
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

// MARK: - Allowance card

/// One of the three equal Overview allowance cards. The label, readout, and
/// track share the same vertical order in every card, so the tracks hold one
/// baseline even when reset text wraps.
private struct AllowanceCard: View {
    let row: MeterRowDisplay
    var outlineCells: [Int] = []

    private var attention: Color? {
        row.attentionTone?.color
    }
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            HStack(spacing: Spacing.micro) {
                Text(row.window.label)
                    .font(.gsMicro)
                    .foregroundStyle(Palette.inkSecondary)
                    .lineLimit(1)

                if let word = row.attentionWord {
                    Text(word)
                        .font(.gsMicro)
                        .foregroundStyle(attention ?? Palette.inkSecondary)
                        .lineLimit(1)
                }
            }

            HStack(alignment: .firstTextBaseline, spacing: Spacing.gap) {
                Text("\(row.percent)")
                    .font(.gsMeterReadout)
                    .foregroundStyle(attention ?? Palette.ink)
                Text("%")
                    .font(.gsTitle)
                    .foregroundStyle(Palette.inkSecondary)
            }

            CellTrack(
                fractions: row.cells,
                color: attention ?? Palette.meterBlue,
                height: AllowanceCardTokens.trackHeight,
                cellFill: .topSheen,
                outlineCells: outlineCells
            )
            .padding(.top, Spacing.gap)
            .accessibilityHidden(true)

            Text(row.resetText)
                .font(.gsLabel)
                .foregroundStyle(Palette.inkTertiary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Spacing.inset)
        .frame(
            maxWidth: .infinity,
            minHeight: AllowanceCardTokens.minHeight,
            alignment: .topLeading
        )
        .background(AllowanceCardSurface())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.accessibilityLabel)
    }
}

/// The prototype's inset card with a single-hue meter wash from the top-leading
/// corner and a matching hairline border. The only card gradient in the app.
private struct AllowanceCardSurface: View {
    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
    }

    var body: some View {
        shape
            .fill(Palette.inset)
            .overlay {
                shape.fill(
                    LinearGradient(
                        colors: [
                            Palette.allowanceWashTop,
                            Palette.allowanceWashMid,
                            .clear
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            }
            .overlay {
                shape.strokeBorder(
                    LinearGradient(
                        colors: [Palette.allowanceBorderTop, Palette.separator],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: SurfaceMetrics.borderWidth
                )
            }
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
        .accessibilityIdentifier("\(destination.rawValue)-page")
    }
}
