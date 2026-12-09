import Foundation

/// A source GoScope refreshes on a cadence. Settings shows these as read-only
/// facts so the user can see what updates each surface and how often.
public enum SettingsRefreshTarget: String, CaseIterable, Equatable, Sendable, Identifiable {
    case allowance
    case usageHistory
    case models

    public var id: String { rawValue }

    public var name: String {
        switch self {
        case .allowance: "Allowance"
        case .usageHistory: "Usage history"
        case .models: "Models"
        }
    }

    public var detail: String {
        switch self {
        case .allowance: "The live meter."
        case .usageHistory: "Daily requests and tokens."
        case .models: "Names, families, and prices from the catalog."
        }
    }

    /// The cadence in plain words, derived from the one Core constant that
    /// drives the source so the copy cannot drift from the scheduler.
    public var cadence: String {
        switch self {
        case .allowance: Self.cadenceText(MeterCadence.interval)
        case .usageHistory: Self.cadenceText(ExportCadence.interval)
        case .models: Self.cadenceText(ModelCatalogCadence.interval)
        }
    }

    private static func cadenceText(_ interval: TimeInterval) -> String {
        let minutes = Int((interval / 60).rounded())
        if minutes >= 24 * 60 { return "about once a day" }
        if minutes <= 1 { return "about every minute" }
        return "about every \(minutes) minutes"
    }
}

/// Fixed copy and values for the Settings panes that are not clock-dependent.
/// The live export status stays on the store, which already derives paused and
/// retry wording for every surface.
public enum SettingsPresentation {
    public static let refreshTargetsNote =
        "Targets, not guarantees. GoScope catches up when your Mac wakes."
    public static let dataNote =
        "Readings live in a local store in GoScope’s sandbox. The key lives in the macOS Keychain. Nothing is synced or uploaded."
    public static let retentionValue = "Keep \(UsageRetention.days) days"
    public static let storageValue = "This Mac only"
    public static let historyNotFetchedValue = "Not fetched yet"
}
