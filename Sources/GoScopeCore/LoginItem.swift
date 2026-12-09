import Foundation
import Observation

/// The registration state of the main app login item. The app maps
/// `SMAppService.Status` onto these cases; Core owns the meaning and the copy.
public enum LoginItemStatus: Equatable, Sendable {
    case notRegistered
    case enabled
    case requiresApproval
    case notFound
    case unknown

    /// Registered, whether or not macOS still needs the user's approval.
    public var isOn: Bool {
        self == .enabled || self == .requiresApproval
    }
}

/// The OS boundary. The app implements it with `SMAppService.mainApp`; tests
/// use a fake. Registration and approval are never automated.
@MainActor
public protocol LoginItemService: AnyObject {
    var status: LoginItemStatus { get }
    func register() throws
    func unregister() throws
    func openSystemSettings()
}

/// The login item registers the main app bundle, so it is only offered when
/// GoScope runs from a system or per-user Applications folder. A build folder
/// can be deleted, rebuilt, or moved while the registration points at it.
public enum LoginItemInstall {
    public static func isInApplicationsFolder(
        _ bundlePath: String,
        homeDirectory: String
    ) -> Bool {
        let path = URL(fileURLWithPath: bundlePath)
            .resolvingSymlinksInPath()
            .standardizedFileURL.path
        let userApplications = URL(fileURLWithPath: homeDirectory)
            .appendingPathComponent("Applications", isDirectory: true)
            .resolvingSymlinksInPath()
            .standardizedFileURL.path
        return ["/Applications", userApplications].contains { folder in
            path.hasPrefix(folder + "/")
        }
    }
}

/// The fixed wording and the per-state shape of the General Startup row.
public struct LoginItemSettingsPresentation: Equatable, Sendable {
    public let isOn: Bool
    public let isToggleEnabled: Bool
    public let note: String?
    public let showsOpenSystemSettings: Bool

    public init(
        isOn: Bool,
        isToggleEnabled: Bool,
        note: String?,
        showsOpenSystemSettings: Bool
    ) {
        self.isOn = isOn
        self.isToggleEnabled = isToggleEnabled
        self.note = note
        self.showsOpenSystemSettings = showsOpenSystemSettings
    }
}

public enum LoginItemPresentation {
    public static let title = "Launch at login"
    public static let detail = "Open GoScope when you log in."
    public static let moveToApplicationsNote =
        "Move GoScope to your Applications folder to turn this on."
    public static let enabledNote = "GoScope opens when you log in."
    public static let requiresApprovalNote =
        "Allow GoScope in System Settings to finish turning this on."
    public static let failedNote =
        "GoScope couldn’t change this setting. Check Login Items in System Settings."
    public static let notFoundNote =
        "GoScope couldn’t find its login item. Check Login Items in System Settings."

    public static func presentation(
        status: LoginItemStatus,
        isInApplicationsFolder: Bool,
        failed: Bool
    ) -> LoginItemSettingsPresentation {
        guard isInApplicationsFolder else {
            return LoginItemSettingsPresentation(
                isOn: status.isOn,
                isToggleEnabled: false,
                note: moveToApplicationsNote,
                showsOpenSystemSettings: false
            )
        }

        if failed {
            return LoginItemSettingsPresentation(
                isOn: status.isOn,
                isToggleEnabled: true,
                note: failedNote,
                showsOpenSystemSettings: true
            )
        }

        switch status {
        case .notRegistered:
            return LoginItemSettingsPresentation(
                isOn: false,
                isToggleEnabled: true,
                note: nil,
                showsOpenSystemSettings: false
            )
        case .enabled:
            return LoginItemSettingsPresentation(
                isOn: true,
                isToggleEnabled: true,
                note: enabledNote,
                showsOpenSystemSettings: false
            )
        case .requiresApproval:
            return LoginItemSettingsPresentation(
                isOn: true,
                isToggleEnabled: true,
                note: requiresApprovalNote,
                showsOpenSystemSettings: true
            )
        case .notFound:
            return LoginItemSettingsPresentation(
                isOn: false,
                isToggleEnabled: true,
                note: notFoundNote,
                showsOpenSystemSettings: true
            )
        case .unknown:
            return LoginItemSettingsPresentation(
                isOn: status.isOn,
                isToggleEnabled: true,
                note: failedNote,
                showsOpenSystemSettings: true
            )
        }
    }
}

/// Holds the login-item state Settings renders. Registration is a reversible
/// preference, not part of the app identity; the toggle reflects the OS status
/// rather than a stored boolean.
@MainActor
@Observable
final class LoginItemController {
    private(set) var status: LoginItemStatus
    private(set) var hasFailed = false
    let isInApplicationsFolder: Bool

    private let service: any LoginItemService
    private let log: any LogSink
    /// The on/off value the last toggle asked for. It lets a later status check
    /// clear a failure the system has since resolved without hiding one it has
    /// not.
    private var requestedOn: Bool?

    init(
        service: any LoginItemService,
        bundlePath: String,
        homeDirectory: String,
        log: any LogSink = NoopLogSink()
    ) {
        self.service = service
        self.log = log
        self.isInApplicationsFolder = LoginItemInstall.isInApplicationsFolder(
            bundlePath,
            homeDirectory: homeDirectory
        )
        self.status = service.status
    }

    var presentation: LoginItemSettingsPresentation {
        LoginItemPresentation.presentation(
            status: status,
            isInApplicationsFolder: isInApplicationsFolder,
            failed: hasFailed
        )
    }

    /// Re-reads the OS state. Settings calls this when it appears or the app
    /// becomes active, so a change made in System Settings is reflected.
    func refreshStatus() {
        status = service.status
        if let requestedOn, status.isOn == requestedOn {
            self.requestedOn = nil
            hasFailed = false
        }
    }

    func setEnabled(_ enabled: Bool) {
        guard isInApplicationsFolder else { return }

        requestedOn = enabled
        hasFailed = false
        do {
            if enabled {
                try service.register()
            } else {
                try service.unregister()
            }
        } catch {
            hasFailed = true
            log.log(
                .error,
                source: "login item",
                message: enabled ? "register failed" : "unregister failed"
            )
        }
        refreshStatus()
        if !hasFailed && status.isOn != enabled {
            hasFailed = true
            log.log(
                .error,
                source: "login item",
                message: enabled
                    ? "register had no effect"
                    : "unregister had no effect"
            )
        }
    }

    func openSystemSettings() {
        service.openSystemSettings()
    }
}
