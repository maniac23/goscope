// PROTOTYPE — deterministic mock data for the menu bar popover exploration.
// No store, network, persistence, or production types are used here.

import Foundation

enum PrototypeWindow: String, CaseIterable, Identifiable {
    case fiveHour
    case weekly
    case monthly

    var id: String { rawValue }

    var label: String {
        switch self {
        case .fiveHour: "5-hour"
        case .weekly: "Weekly"
        case .monthly: "Monthly"
        }
    }

    var accessibilityName: String {
        switch self {
        case .fiveHour: "5-hour window"
        case .weekly: "Weekly window"
        case .monthly: "Monthly window"
        }
    }
}

enum MockAttention: String {
    case near = "Near limit"
    case at = "At limit"
}

enum MockStatusTone {
    case green
    case amber
    case red
    case grey
}

enum MockNoticeTone {
    case amber
    case red
    case grey
}

enum MockActionKind {
    case settings
    case console
    case retry
}

struct MockStatus {
    let word: String?
    let freshness: String?
    let tone: MockStatusTone?
    let isChecking: Bool
    let menuBarTone: MockStatusTone?

    var text: String {
        [word, freshness].compactMap { $0 }.joined(separator: " · ")
    }

    var accessibilityLabel: String {
        isChecking ? "Checking" : text
    }
}

struct MockMeterWindow: Identifiable {
    let window: PrototypeWindow
    let percent: Int
    let resetText: String
    var attention: MockAttention? = nil

    var id: String { window.rawValue }

    var cells: [Double] {
        (0..<20).map { index in
            min(max(Double(percent) / 5 - Double(index), 0), 1)
        }
    }

    var accessibilityLabel: String {
        [
            window.accessibilityName,
            "\(percent) percent used",
            resetText,
            attention?.rawValue
        ]
        .compactMap { $0 }
        .joined(separator: ". ")
    }
}

struct MockForecast {
    let title: String
    let headline: String
    let annotation: String
    let outlinedCells: [Int]

    static let live = MockForecast(
        title: "Monthly forecast",
        headline: "At reset 78–86%",
        annotation: "Medium confidence",
        outlinedCells: [15, 16, 17]
    )

    static let nearLimit = MockForecast(
        title: "Monthly forecast",
        headline: "At reset 97–100%",
        annotation: "Medium confidence",
        outlinedCells: [19]
    )
}

struct MockNoticeAction: Identifiable {
    let title: String
    let kind: MockActionKind
    let isPrimary: Bool

    var id: String { title }
}

struct MockNotice {
    let tone: MockNoticeTone
    let title: String
    let detail: String
    let keyEnding: String?
    let actions: [MockNoticeAction]

    static let keyRejected = MockNotice(
        tone: .red,
        title: "Key rejected",
        detail: "OpenCode Go didn’t accept the stored key. Your key and history are still here. Add a new Read only key in Settings, or check the key in the OpenCode Console.",
        keyEnding: "Key ending ••••7F2A",
        actions: [
            MockNoticeAction(title: "Open Settings", kind: .settings, isPrimary: true),
            MockNoticeAction(title: "Open Console", kind: .console, isPrimary: false)
        ]
    )

    static let noAccess = MockNotice(
        tone: .amber,
        title: "No usage access",
        detail: "The key is valid, but the plan can’t read Go usage. Check that the account has an active Go plan and that the key has usage access in the OpenCode Console.",
        keyEnding: "Key ending ••••7F2A",
        actions: [
            MockNoticeAction(title: "Open Settings", kind: .settings, isPrimary: true),
            MockNoticeAction(title: "Open Console", kind: .console, isPrimary: false)
        ]
    )

    static let offline = MockNotice(
        tone: .grey,
        title: "Offline",
        detail: "GoScope couldn’t reach OpenCode Go. Showing the last reading from Tue, Dec 8, 21:14.",
        keyEnding: nil,
        actions: [
            MockNoticeAction(title: "Try Again", kind: .retry, isPrimary: true)
        ]
    )

    static let atLimit = MockNotice(
        tone: .red,
        title: "At limit",
        detail: "The monthly window is at its limit. New requests that need it are refused until it resets.",
        keyEnding: nil,
        actions: []
    )
}

struct MockMessage {
    let title: String
    let detail: String
    let actionTitle: String
    let actionKind: MockActionKind
    let isChecking: Bool

    static let noKey = MockMessage(
        title: "No key",
        detail: "Add a read-only key to see your allowance. It stays in the macOS Keychain.",
        actionTitle: "Add Key",
        actionKind: .settings,
        isChecking: false
    )

    static let checking = MockMessage(
        title: "Checking…",
        detail: "Trying OpenCode Go.",
        actionTitle: "Open Settings",
        actionKind: .settings,
        isChecking: true
    )
}

struct MockPopover {
    let status: MockStatus
    let windows: [MockMeterWindow]
    let forecast: MockForecast?
    let notice: MockNotice?
    let message: MockMessage?

    var showsMeters: Bool { message == nil }

    var monthly: MockMeterWindow? {
        windows.first { $0.window == .monthly }
    }

    private static let standardWindows = [
        MockMeterWindow(
            window: .fiveHour,
            percent: 42,
            resetText: "Resets 18:40"
        ),
        MockMeterWindow(
            window: .weekly,
            percent: 63,
            resetText: "Resets Fri 09:00 local · anchor Fri 09:00 UTC"
        ),
        MockMeterWindow(
            window: .monthly,
            percent: 68,
            resetText: "Resets Wed, Jan 7, 09:00 local"
        )
    ]

    static let live = MockPopover(
        status: MockStatus(
            word: nil,
            freshness: "Updated just now",
            tone: .green,
            isChecking: false,
            menuBarTone: .green
        ),
        windows: standardWindows,
        forecast: .live,
        notice: nil,
        message: nil
    )

    static let keyRejected = MockPopover(
        status: MockStatus(
            word: "Key rejected",
            freshness: "Updated 12 min ago",
            tone: .red,
            isChecking: false,
            menuBarTone: .red
        ),
        windows: standardWindows,
        forecast: .live,
        notice: .keyRejected,
        message: nil
    )

    static let noAccess = MockPopover(
        status: MockStatus(
            word: "No usage access",
            freshness: "Updated just now",
            tone: .amber,
            isChecking: false,
            menuBarTone: .amber
        ),
        windows: standardWindows,
        forecast: .live,
        notice: .noAccess,
        message: nil
    )

    static let noKey = MockPopover(
        status: MockStatus(
            word: "Not connected",
            freshness: nil,
            tone: nil,
            isChecking: false,
            menuBarTone: nil
        ),
        windows: standardWindows,
        forecast: nil,
        notice: nil,
        message: .noKey
    )

    static let checking = MockPopover(
        status: MockStatus(
            word: "Checking…",
            freshness: nil,
            tone: nil,
            isChecking: true,
            menuBarTone: nil
        ),
        windows: standardWindows,
        forecast: nil,
        notice: nil,
        message: .checking
    )

    static let offline = MockPopover(
        status: MockStatus(
            word: "Offline",
            freshness: "Updated 12 min ago",
            tone: .grey,
            isChecking: false,
            menuBarTone: .grey
        ),
        windows: standardWindows,
        forecast: .live,
        notice: .offline,
        message: nil
    )

    static let nearLimit = MockPopover(
        status: MockStatus(
            word: "Near limit",
            freshness: "Updated just now",
            tone: .amber,
            isChecking: false,
            menuBarTone: .amber
        ),
        windows: [
            standardWindows[0],
            standardWindows[1],
            MockMeterWindow(
                window: .monthly,
                percent: 92,
                resetText: "Resets Wed, Jan 7, 09:00 local",
                attention: .near
            )
        ],
        forecast: .nearLimit,
        notice: nil,
        message: nil
    )

    static let atLimit = MockPopover(
        status: MockStatus(
            word: "At limit",
            freshness: "Updated just now",
            tone: .red,
            isChecking: false,
            menuBarTone: .red
        ),
        windows: [
            standardWindows[0],
            standardWindows[1],
            MockMeterWindow(
                window: .monthly,
                percent: 100,
                resetText: "Resets Wed, Jan 7, 09:00 local",
                attention: .at
            )
        ],
        forecast: nil,
        notice: .atLimit,
        message: nil
    )
}
