// PROTOTYPE — deterministic meter data shaped like OverviewSummary and
// MeterBandPresentation. No store, network, or persistence.

import Foundation

enum MockWindowKind: String, CaseIterable, Identifiable {
    case rolling
    case weekly
    case monthly

    var id: String { rawValue }

    var label: String {
        switch self {
        case .rolling: "5-hour"
        case .weekly: "Weekly"
        case .monthly: "Monthly"
        }
    }

    var shortLabel: String {
        switch self {
        case .rolling: "5 hr"
        case .weekly: "Week"
        case .monthly: "Month"
        }
    }

    var accessibleLabel: String {
        switch self {
        case .rolling: "5-hour window"
        case .weekly: "Weekly window"
        case .monthly: "Monthly window"
        }
    }

    var systemImage: String {
        switch self {
        case .rolling: "clock"
        case .weekly: "calendar"
        case .monthly: "calendar.circle"
        }
    }
}

struct MockMeterWindow: Identifiable {
    let window: MockWindowKind
    let percent: Int
    let resetText: String
    let attentionWord: String?

    var id: MockWindowKind { window }
    var cells: [Double] { MockMeter.cells(percent: percent) }

    var accessibilityLabel: String {
        let attention = attentionWord.map { ", \($0.lowercased())" } ?? ""
        return "\(window.accessibleLabel), \(percent) percent used\(attention). \(resetText)."
    }
}

enum MockMeter {
    static let cellCount = 20
    static let step = 5

    static func cells(percent: Int) -> [Double] {
        let clamped = min(max(percent, 0), 100)
        return (0..<cellCount).map { index in
            let filled = Double(clamped - index * step) / Double(step)
            return min(max(filled, 0), 1)
        }
    }
}

struct MockDestination: Identifiable {
    let title: String
    let summary: String
    let systemImage: String

    var id: String { title }
}

struct MockOverview {
    let windows: [MockMeterWindow]
    let statusText: String
    let liveFreshnessText: String
    let forecastTitle: String
    let forecastHeadline: String
    let forecastDetail: String
    let forecastActionTitle: String
    let destinations: [MockDestination]

    func window(_ kind: MockWindowKind) -> MockMeterWindow? {
        windows.first { $0.window == kind }
    }

    static let live = MockOverview(
        windows: [
            MockMeterWindow(
                window: .rolling,
                percent: 42,
                resetText: "Resets 19:45",
                attentionWord: nil
            ),
            MockMeterWindow(
                window: .weekly,
                percent: 63,
                resetText: "Resets Mon 03:00 local · anchor Mon 00:00 UTC",
                attentionWord: nil
            ),
            MockMeterWindow(
                window: .monthly,
                percent: 68,
                resetText: "Resets Sun, Dec 28, 03:00 local",
                attentionWord: nil
            ),
        ],
        statusText: "Up to date",
        liveFreshnessText: "Updated just now",
        forecastTitle: "Monthly forecast",
        forecastHeadline: "Forecast not available yet",
        forecastDetail: "This release reserves the monthly forecast area. The projection arrives in a later update.",
        forecastActionTitle: "Forecasts",
        destinations: [
            MockDestination(
                title: "Usage history",
                summary: "Requests and tokens by local day, from the OpenCode usage export.",
                systemImage: "chart.bar.xaxis"
            ),
            MockDestination(
                title: "Models",
                summary: "Models used this month, ranked by tokens.",
                systemImage: "cpu"
            ),
            MockDestination(
                title: "Forecasts",
                summary: "The monthly projection, the average behind it, and the method.",
                systemImage: "chart.line.uptrend.xyaxis"
            ),
        ]
    )
}
