import Foundation

/// The four dashboard destinations. Overview is the landing page; the other
/// three are peers in the sidebar and are built in later slices.
public enum DashboardDestination: String, CaseIterable, Identifiable, Sendable {
    case overview
    case usageHistory
    case models
    case forecasts

    public var id: Self { self }

    public var title: String {
        switch self {
        case .overview: "Overview"
        case .usageHistory: "Usage history"
        case .models: "Models"
        case .forecasts: "Forecasts"
        }
    }

    /// The one-line description used by the Overview entries and the sidebar.
    public var summary: String? {
        switch self {
        case .overview: nil
        case .usageHistory: "30 days of requests and tokens, by local day."
        case .models: "Models used this month, ranked by tokens."
        case .forecasts: "The monthly projection, the pace behind it, and the method."
        }
    }

    /// A destination that has not been built yet says so plainly.
    public var placeholderTitle: String? {
        switch self {
        case .overview: nil
        case .usageHistory: "Usage history is not here yet"
        case .models: "The model ledger is not here yet"
        case .forecasts: "The forecast page is not here yet"
        }
    }

    public var placeholderDetail: String? {
        switch self {
        case .overview: nil
        case .usageHistory: "Usage history arrives with the OpenCode usage export. Until then, the meter band and Overview show live allowance only."
        case .models: "The model ledger arrives with the OpenCode usage export. It will rank models by tokens, never by allowance."
        case .forecasts: "The Forecasts page arrives once GoScope has meter readings to project from. The Overview already reserves the monthly forecast area."
        }
    }
}

/// The self-contained monthly forecast area shown before GoScope has enough
/// meter readings. It never mentions the weekly or five-hour windows.
public struct MonthlyForecastPlaceholder: Equatable, Sendable {
    public let title: String
    public let headline: String
    public let detail: String
    public let actionTitle: String

    public init(
        title: String = "Monthly forecast",
        headline: String = "Not enough history yet",
        detail: String = "GoScope needs a few meter readings before it can project the end of the monthly window.",
        actionTitle: String = "How the forecast works"
    ) {
        self.title = title
        self.headline = headline
        self.detail = detail
        self.actionTitle = actionTitle
    }

    public static let standard = MonthlyForecastPlaceholder()
}

/// Everything the Overview renders, derived outside the app target so its copy
/// and state can be tested without AppKit or SwiftUI.
public struct OverviewSummary: Equatable, Sendable {
    public let title: String
    public let subtitle: String
    public let content: PopoverMeterContent
    public let forecast: MonthlyForecastPlaceholder
    public let destinations: [DashboardDestination]
    public let unavailableMessage: String?

    public var showsWindows: Bool {
        switch content {
        case .rows, .atLimit: true
        case .noKey, .checking, .noReadings, .unavailable: false
        }
    }

    public static func derive(
        connection: ConnectionState,
        reading: MeterReading?,
        now: Date,
        resetFormat: ResetTimeFormat = ResetTimeFormat(),
        freshnessFormat: FreshnessFormat = FreshnessFormat()
    ) -> OverviewSummary {
        let content = PopoverMeterContent.derive(
            connection: connection,
            reading: reading,
            now: now,
            resetFormat: resetFormat,
            freshnessFormat: freshnessFormat
        )

        let forecast: MonthlyForecastPlaceholder
        switch content {
        case .rows, .atLimit:
            forecast = .standard
        case .noKey, .checking, .noReadings, .unavailable:
            forecast = MonthlyForecastPlaceholder(
                headline: "Forecast paused",
                detail: "The monthly forecast resumes when GoScope has a live meter reading."
            )
        }

        return OverviewSummary(
            title: "Overview",
            subtitle: "Live from the meter. History comes from your daily OpenCode export.",
            content: content,
            forecast: forecast,
            destinations: [.usageHistory, .models, .forecasts],
            unavailableMessage: unavailableMessage(connection: connection, content: content)
        )
    }

    private static func unavailableMessage(
        connection: ConnectionState,
        content: PopoverMeterContent
    ) -> String? {
        switch content {
        case .rows, .atLimit:
            return nil
        case .noKey:
            return "Add a read-only key in Settings to see live allowance. History and models appear here as they arrive."
        case .checking:
            return "Trying OpenCode Go."
        case .noReadings:
            return "GoScope hasn’t received a reading yet. The first one appears here."
        case .unavailable:
            switch connection {
            case .rejected:
                return "The meter needs a working key. Live allowance is paused until OpenCode accepts it again. History and models remain available."
            case .noUsageAccess:
                return "The key can’t read Go usage. Live allowance is paused. History and models remain available."
            case .offline:
                return "GoScope couldn’t reach OpenCode Go. Live allowance resumes when the connection returns."
            case .notConnected, .checking, .connected:
                return "Live allowance is unavailable."
            }
        }
    }
}

extension UsageWindow {
    /// The compact name used by the persistent band.
    public var bandLabel: String {
        switch self {
        case .rolling: "5 hr"
        case .weekly: "Week"
        case .monthly: "Month"
        }
    }
}

/// One compact, equal-weight cell in the persistent band.
public struct MeterBandItem: Equatable, Sendable {
    public let window: UsageWindow
    public let label: String
    public let percent: Int?
    public let cells: [Double]
    public let attentionTone: WarningTone?
    public let detailText: String
    public let accessibilityLabel: String

    public var percentText: String {
        percent.map(String.init) ?? "—"
    }

    public static func reading(
        window: UsageWindow,
        usage: WindowUsage,
        resetFormat: ResetTimeFormat,
        observedAt: Date,
        now: Date,
        freshnessFormat: FreshnessFormat
    ) -> MeterBandItem {
        let row = MeterRowDisplay(window: window, usage: usage, resetFormat: resetFormat)
        let freshness = freshnessFormat.text(observedAt: observedAt, now: now)

        return MeterBandItem(
            window: window,
            label: window.bandLabel,
            percent: row.percent,
            cells: row.cells,
            attentionTone: row.attentionTone,
            detailText: "\(window.bandLabel) · \(row.resetText) · \(freshness)",
            accessibilityLabel: "\(window.accessibleLabel), \(row.percent) percent used. \(row.resetText). \(freshness)."
        )
    }

    public static func unavailable(window: UsageWindow) -> MeterBandItem {
        MeterBandItem(
            window: window,
            label: window.bandLabel,
            percent: nil,
            cells: Array(repeating: 0, count: MeterCells.count),
            attentionTone: nil,
            detailText: "\(window.bandLabel) · No reading yet",
            accessibilityLabel: "\(window.accessibleLabel), no reading yet."
        )
    }
}

/// The band always shows the three windows at equal weight. When a reading is
/// missing it keeps the tracks and names the missing reading instead of hiding
/// the meter.
public struct MeterBandPresentation: Equatable, Sendable {
    public let items: [MeterBandItem]
    public let statusText: String
    public let tone: WarningTone?
    public let isFresh: Bool

    public static func derive(
        connection: ConnectionState,
        reading: MeterReading?,
        isRefreshing: Bool,
        now: Date,
        resetFormat: ResetTimeFormat = ResetTimeFormat(),
        freshnessFormat: FreshnessFormat = FreshnessFormat()
    ) -> MeterBandPresentation {
        let header = StatusDerivation.header(
            connection: connection,
            reading: reading,
            isRefreshing: isRefreshing,
            now: now,
            format: freshnessFormat
        )

        let items: [MeterBandItem]
        if let reading {
            items = UsageWindow.allCases.map { window in
                .reading(
                    window: window,
                    usage: reading[window],
                    resetFormat: resetFormat,
                    observedAt: reading.observedAt,
                    now: now,
                    freshnessFormat: freshnessFormat
                )
            }
        } else {
            items = UsageWindow.allCases.map(MeterBandItem.unavailable)
        }

        let statusText = header.text.isEmpty ? "Up to date" : header.text
        return MeterBandPresentation(
            items: items,
            statusText: statusText,
            tone: header.tone,
            isFresh: header.isFresh
        )
    }
}
