import SwiftUI
import GoScopeCore

struct PopoverView: View {
    let store: GoScopeStore
    let openSettings: (SettingsTab) -> Void
    let openDashboard: (DashboardDestination?) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.inset) {
            header
            contentSection
            VStack(alignment: .leading, spacing: Spacing.none) {
                footer
                // Fill the hosting view so the glass surface rounds the bottom edge
                // too, without adding stack spacing below the footer.
                Spacer(minLength: 0)
            }
        }
        .padding(Spacing.frame)
        .frame(width: 360)
        .panelSurface()
        .background(PanelShadow())
        .padding(.horizontal, SurfaceMetrics.popoverShadowMargin)
        .padding(.bottom, SurfaceMetrics.popoverShadowMargin)
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center, spacing: Spacing.base) {
            Text("GoScope")
                .font(.gsTitle)
                .foregroundStyle(Palette.ink)

            Spacer(minLength: 9)

            TimelineView(
                .periodic(from: .now, by: StatusDerivation.headerRefreshInterval)
            ) { context in
                let display = StatusDerivation.header(
                    connection: store.connection,
                    reading: store.currentReading,
                    isRefreshing: store.isRefreshing,
                    now: context.date
                )

                HStack(spacing: Spacing.micro) {
                    if store.isRefreshing || store.connection == .checking {
                        ProgressView()
                            .controlSize(.mini)
                            .frame(width: 8, height: 8)
                    } else {
                        Circle()
                            .fill(
                                display.isFresh
                                    ? Palette.green
                                    : (display.tone?.color ?? Palette.inkTertiary)
                            )
                            .frame(width: 6, height: 6)
                    }
                    Text(display.text)
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkSecondary)
                        .lineLimit(1)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(display.accessibilityLabel)
            }

            Button {
                Task { await store.refresh() }
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.gsIcon)
                    .foregroundStyle(Palette.inkSecondary)
                    .frame(width: IconButtonMetrics.target, height: IconButtonMetrics.target)
            }
            .buttonStyle(.plain)
            .disabled(store.connection == .checking || store.isRefreshing)
            .accessibilityLabel(store.isRefreshing ? "Refreshing" : "Refresh now")
        }
    }

    // MARK: State

    private var contentSection: some View {
        TimelineView(
            .periodic(from: .now, by: StatusDerivation.headerRefreshInterval)
        ) { context in
            contentBody(now: context.date)
        }
    }

    @ViewBuilder
    private func contentBody(now: Date) -> some View {
        refreshFailureNotice
        connectionNotice

        switch PopoverMeterContent.derive(
            connection: store.connection,
            reading: store.currentReading,
            now: now
        ) {
        case .noKey(let message), .noReadings(let message):
            messageSection(message)
        case .checking(let message):
            checkingSection(message)
        case .rows(let rows):
            let forecast = MonthlyForecastDisplay.derive(
                store.monthlyForecast(now: now),
                now: now
            )
            meterCards(rows, forecast: forecast)
        case .atLimit(let notice, let rows):
            limitSection(notice)
            meterCards(rows, forecast: nil)
        case .unavailable:
            EmptyView()
        }
    }

    /// A transient failure that kept the connection and the last reading.
    /// Offline, rejected, and no-access states have their own notices.
    @ViewBuilder
    private var refreshFailureNotice: some View {
        if store.connection == .connected, let failure = store.refreshFailure {
            VStack(alignment: .leading, spacing: Spacing.base) {
                NoticeView(
                    tone: .grey,
                    title: "Couldn’t refresh",
                    text: failureDetail(failure)
                )
                PrimaryActionButton(title: "Try Again") {
                    Task { await store.checkAgain() }
                }
            }
        }
    }

    private func failureDetail(_ failure: RefreshFailure?) -> String {
        let lead: String = switch failure {
        case .unusableResponse: "OpenCode Go couldn’t return a reading this time."
        case .unreachable, .none: "GoScope couldn’t reach OpenCode Go."
        }
        guard let date = store.currentReading?.observedAt else {
            return "\(lead) Check your connection and try again."
        }
        return "\(lead) Showing the last reading from \(Formatting.dayAndTime(date))."
    }

    @ViewBuilder
    private var connectionNotice: some View {
        if let notice = ConnectionNotice.derive(
            connection: store.connection,
            keySuffix: store.keySuffix
        ) {
            keyNoticeSection(notice)
        } else if store.connection == .offline {
            offlineSection
        }
    }

    private func keyNoticeSection(_ notice: ConnectionNotice) -> some View {
        ConnectionNoticeView(notice: notice, openSettings: openSettings)
    }

    private func limitSection(_ notice: LimitNotice) -> some View {
        NoticeView(
            tone: .red,
            title: notice.title,
            text: notice.detail
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(notice.accessibilityLabel)
    }

    private var offlineSection: some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            NoticeView(
                tone: .grey,
                title: "Offline",
                text: failureDetail(store.refreshFailure)
            )
            PrimaryActionButton(title: "Try Again") {
                Task { await store.checkAgain() }
            }
        }
    }

    private func messageSection(_ message: MeterMessage) -> some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            Text(message.title)
                .font(.gsHeadline)
                .foregroundStyle(Palette.ink)
            Text(message.detail)
                .font(.gsBody)
                .foregroundStyle(Palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if let action = message.action {
                PrimaryActionButton(title: action.title) {
                    perform(action)
                }
            }
        }
    }

    private func checkingSection(_ message: MeterMessage) -> some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            HStack(spacing: Spacing.base) {
                ProgressView()
                    .controlSize(.small)
                VStack(alignment: .leading, spacing: Spacing.gap) {
                    Text(message.title)
                        .font(.gsTitle)
                        .foregroundStyle(Palette.ink)
                    Text(message.detail)
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkSecondary)
                }
            }
            if let action = message.action {
                PrimaryActionButton(title: action.title) {
                    perform(action)
                }
            }
        }
    }

    private func perform(_ action: PopoverAction) {
        action.perform(on: store, openSettings: openSettings)
    }

    private func meterCards(
        _ rows: [MeterRowDisplay],
        forecast: MonthlyForecastDisplay?
    ) -> some View {
        VStack(alignment: .leading, spacing: Spacing.base) {
            ForEach(rows, id: \.window) { row in
                PopoverMeterCard(
                    row: row,
                    forecast: row.window == .monthly ? forecast : nil,
                    outlineCells: row.window == .monthly
                        ? (forecast?.outlinedCells ?? [])
                        : []
                )
            }
            if let forecast {
                forecastView(forecast)
            }
        }
    }

    // MARK: Forecast

    /// The forecast strip under the cards: a hairline, the title and
    /// confidence, the headline, and the explanation when it adds detail.
    private func forecastView(_ forecast: MonthlyForecastDisplay) -> some View {
        VStack(alignment: .leading, spacing: Spacing.none) {
            Rectangle()
                .fill(Palette.separator)
                .frame(height: SurfaceMetrics.borderWidth)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.tight) {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.base) {
                    Text(forecast.title)
                        .font(.gsMicro)
                        .foregroundStyle(Palette.inkSecondary)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    if let annotation = forecast.annotation {
                        Text(annotation)
                            .font(.gsLabel)
                            .foregroundStyle(Palette.inkSecondary)
                            .lineLimit(1)
                    }
                }

                Text(forecast.headline)
                    .font(.gsBody)
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, Spacing.tight)

            if forecast.detail != forecast.annotation {
                Text(forecast.detail)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Spacing.gap)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(forecast.accessibilityLabel)
        .accessibilityIdentifier("popover-monthly-forecast")
    }

    // MARK: Footer

    private var footer: some View {
        VStack(alignment: .leading, spacing: Spacing.base) {
            Rectangle()
                .fill(Palette.separator)
                .frame(height: SurfaceMetrics.borderWidth)
            HStack(spacing: Spacing.base) {
                Button {
                    openDashboard(nil)
                } label: {
                    HStack(spacing: Spacing.micro) {
                        Image(systemName: "rectangle.grid.2x2")
                            .font(.gsIcon)
                            .accessibilityHidden(true)
                        Text("Dashboard")
                            .font(.gsBody)
                    }
                    .foregroundStyle(Palette.link)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Open Dashboard")
                .accessibilityIdentifier("popover-dashboard")

                Spacer()

                Button {
                    openSettings(.connection)
                } label: {
                    Image(systemName: "gearshape")
                        .font(.gsIcon)
                        .foregroundStyle(Palette.inkSecondary)
                        .frame(width: IconButtonMetrics.target, height: IconButtonMetrics.target)
                }
                .buttonStyle(.plain)
                .help("Settings…")
                .accessibilityLabel("Open Settings")
                .accessibilityIdentifier("popover-settings")

                Button {
                    NSApp.terminate(nil)
                } label: {
                    Image(systemName: "power")
                        .font(.gsIcon)
                        .foregroundStyle(Palette.inkSecondary)
                        .frame(width: IconButtonMetrics.target, height: IconButtonMetrics.target)
                }
                .buttonStyle(.plain)
                .help("Quit GoScope")
                .accessibilityLabel("Quit GoScope")
            }
        }
    }
}

// MARK: - Meter card

/// One of the popover's three equal meter cards. The label and readout hold the
/// left column so every track starts at the same x, and the reset line sits
/// beneath the card content.
struct PopoverMeterCard: View {
    let row: MeterRowDisplay
    var forecast: MonthlyForecastDisplay?
    var outlineCells: [Int] = []

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            HStack(alignment: .center, spacing: Spacing.inset) {
                VStack(alignment: .leading, spacing: Spacing.gap) {
                    Text(row.window.label)
                        .font(.gsMicro)
                        .foregroundStyle(Palette.inkSecondary)
                        .lineLimit(1)

                    HStack(alignment: .firstTextBaseline, spacing: Spacing.gap) {
                        Text("\(row.percent)")
                            .font(.gsPopoverReadout)
                            .foregroundStyle(valueColor)
                        Text("%")
                            .font(.gsLabel)
                            .foregroundStyle(Palette.inkSecondary)
                    }
                }
                .frame(width: PopoverMetrics.cardReadoutColumn, alignment: .leading)

                CellTrack(
                    fractions: row.cells,
                    color: fillColor,
                    height: PopoverMetrics.cardTrackHeight,
                    cellFill: .topSheen,
                    outlineCells: outlineCells
                )
            }

            HStack(spacing: Spacing.micro) {
                if let word = row.attentionWord {
                    Text(word)
                        .font(.gsLabel)
                        .foregroundStyle(valueColor)
                        .lineLimit(1)
                    Text("·")
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkTertiary)
                        .accessibilityHidden(true)
                }
                Text(row.resetText)
                    .font(.gsLabel)
                    .foregroundStyle(Palette.inkTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(Spacing.inset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MeterCardSurface())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            [row.accessibilityLabel, forecast?.accessibilityLabel]
                .compactMap { $0 }
                .joined(separator: " ")
        )
    }

    private var attentionColor: Color? {
        row.attentionTone?.color
    }

    private var fillColor: Color { attentionColor ?? Palette.meterBlue }

    private var valueColor: Color { attentionColor ?? Palette.ink }
}

/// How a filled cell is painted. The Overview allowance cards use the sheen;
/// every other track stays flat.
enum CellFill {
    case flat
    case topSheen

    func style(for color: Color) -> AnyShapeStyle {
        switch self {
        case .flat:
            AnyShapeStyle(color)
        case .topSheen:
            AnyShapeStyle(
                LinearGradient(
                    colors: [color.opacity(AllowanceCardTokens.cellSheenTop), color],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
    }
}

struct CellTrack: View {
    let fractions: [Double]
    let color: Color
    var height: CGFloat = 4
    var cellFill: CellFill = .flat
    /// Five-percent cells that carry the forecast as an outline.
    var outlineCells: [Int] = []

    var body: some View {
        HStack(spacing: Spacing.gap) {
            ForEach(Array(fractions.enumerated()), id: \.offset) { index, fraction in
                MeterCell(
                    fraction: fraction,
                    color: color,
                    index: index,
                    cellFill: cellFill,
                    isOutlined: outlineCells.contains(index)
                )
            }
        }
        .frame(height: height)
    }
}

private struct MeterCell: View {
    let fraction: Double
    let color: Color
    let index: Int
    var cellFill: CellFill = .flat
    var isOutlined = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var fillRise = false

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: Radius.cell, style: .continuous)
                    .fill(Palette.cellEmpty)
                RoundedRectangle(cornerRadius: Radius.cell, style: .continuous)
                    .fill(cellFill.style(for: color))
                    .frame(width: geometry.size.width * fraction)
                    .scaleEffect(y: isRaised ? 1 : 0.35, anchor: .bottom)
                    .opacity(isRaised ? 1 : 0.35)
                if isOutlined {
                    RoundedRectangle(cornerRadius: Radius.cell, style: .continuous)
                        .fill(Palette.forecastCellFill)
                    RoundedRectangle(cornerRadius: Radius.cell, style: .continuous)
                        .strokeBorder(
                            Palette.amber,
                            lineWidth: MeterCellTokens.forecastRingWidth
                        )
                }
            }
        }
        .frame(maxWidth: .infinity)
        .task(id: fraction) {
            if fraction == 0 {
                fillRise = false
            } else if !fillRise {
                guard !reduceMotion else {
                    fillRise = true
                    return
                }
                withAnimation(.easeOut(duration: 0.18).delay(Double(index) * 0.009)) {
                    fillRise = true
                }
            }
        }
        .accessibilityHidden(true)
    }

    private var isRaised: Bool {
        reduceMotion || fillRise
    }
}

// MARK: - Small controls

struct PrimaryActionButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(title, action: action)
            .font(.gsBody)
            .buttonStyle(.glassProminent)
            .buttonBorderShape(.roundedRectangle(radius: Radius.control))
            .tint(Palette.meterFill)
    }
}

private enum NoticeMetrics {
    /// The notice component's vertical padding in `DESIGN.md`.
    static let verticalPadding: CGFloat = 6
}

struct NoticeView: View {
    let tone: WarningTone
    let title: String
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.gap) {
            Text(title)
                .font(.gsMicro)
            Text(text)
                .font(.gsLabel)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(inkColor)
        .padding(.vertical, NoticeMetrics.verticalPadding)
        .padding(.horizontal, Spacing.base)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(backgroundColor, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
    }

    private var backgroundColor: Color {
        switch tone {
        case .amber: Palette.noticeAmberBackground
        case .red: Palette.noticeRedBackground
        case .grey: Palette.inset
        }
    }

    private var inkColor: Color {
        switch tone {
        case .amber: Palette.noticeAmberInk
        case .red: Palette.noticeRedInk
        case .grey: Palette.inkSecondary
        }
    }
}

/// The connection notice shared by the popover and the dashboard Overview.
struct ConnectionNoticeView: View {
    let notice: ConnectionNotice
    let openSettings: (SettingsTab) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.base) {
            VStack(alignment: .leading, spacing: Spacing.micro) {
                NoticeView(tone: notice.tone, title: notice.title, text: notice.detail)
                if let ending = notice.keyEnding {
                    Text(ending)
                        .font(.gsLabel)
                        .foregroundStyle(Palette.inkSecondary)
                        .padding(.leading, Spacing.gap)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(notice.accessibilityLabel)

            HStack(spacing: Spacing.base) {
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
            }
        }
    }
}

extension PopoverAction {
    @MainActor
    func perform(on store: GoScopeStore, openSettings: (SettingsTab) -> Void) {
        switch self {
        case .addKey:
            store.beginKeyEntry()
            openSettings(.connection)
        case .refresh:
            Task { await store.refresh() }
        case .openSettings:
            openSettings(.connection)
        }
    }
}
