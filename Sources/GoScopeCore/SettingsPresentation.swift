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

/// The single destructive action in Settings. The wording changes with the
/// stored-key state so the confirmation never claims to remove a key that is
/// not there. Deletion itself is owned by `GoScopeStore`.
public struct DataDeletionPresentation: Equatable, Sendable {
    public let hasKey: Bool

    public init(hasKey: Bool) {
        self.hasKey = hasKey
    }

    public var actionTitle: String {
        hasKey ? "Sign Out and Delete…" : "Delete All Local Data…"
    }

    public var confirmationTitle: String {
        hasKey ? "Sign out and delete all local data?" : "Delete all local data?"
    }

    public var confirmationActionTitle: String {
        hasKey ? "Sign Out and Delete" : "Delete All Local Data"
    }

    public var footer: String {
        hasKey
            ? "Removes the key and all history from this Mac."
            : "Removes all local history from this Mac. No key is stored."
    }

    public var message: String {
        if hasKey {
            return "Your API key and all local history are removed from this Mac. "
                + "Your OpenCode Go account and preferences are unchanged. This can’t be undone."
        }
        return "All local history is removed from this Mac. No API key is stored. "
            + "Your OpenCode Go account and preferences are unchanged. This can’t be undone."
    }
}

/// A local store that could not be cleared. The app stays usable so the user can
/// retry instead of presenting a deleted state over data that is still there.
public enum DataDeletionFailure: Equatable, Sendable {
    case keychain
    case meterHistory
    case usageHistory

    public var message: String {
        switch self {
        case .keychain:
            "GoScope removed your meter readings and usage records but couldn’t remove the key. Try again."
        case .meterHistory:
            "GoScope couldn’t remove your meter readings. Try again."
        case .usageHistory:
            "GoScope removed your meter readings but couldn’t remove your usage records. Try again."
        }
    }
}
