import Foundation
import Testing
import GoScopeTestSupport
@testable import GoScopeCore

@MainActor
@Suite("Launch at login")
struct LoginItemTests {
    private let home = "/Users/maniac"

    private func makeController(
        service: FakeLoginItemService,
        bundlePath: String = "/Applications/GoScope.app",
        log: any LogSink = NoopLogSink()
    ) -> LoginItemController {
        LoginItemController(
            service: service,
            bundlePath: bundlePath,
            homeDirectory: home,
            log: log
        )
    }

    // MARK: Install path

    @Test("only a bundle inside an Applications folder can register")
    func installPath() {
        #expect(LoginItemInstall.isInApplicationsFolder(
            "/Applications/GoScope.app",
            homeDirectory: home
        ))
        #expect(LoginItemInstall.isInApplicationsFolder(
            "/Users/maniac/Applications/GoScope.app",
            homeDirectory: home
        ))
        #expect(LoginItemInstall.isInApplicationsFolder(
            "/Applications/Utilities/GoScope.app",
            homeDirectory: home
        ))

        #expect(!LoginItemInstall.isInApplicationsFolder(
            "/Users/maniac/Developer/Projects/goscope/GoScope.app",
            homeDirectory: home
        ))
        #expect(!LoginItemInstall.isInApplicationsFolder(
            "/Users/maniac/Applications Backup/GoScope.app",
            homeDirectory: home
        ))
        #expect(!LoginItemInstall.isInApplicationsFolder(
            "/Applications",
            homeDirectory: home
        ))
        #expect(!LoginItemInstall.isInApplicationsFolder(
            "/Users/other/Applications/GoScope.app",
            homeDirectory: home
        ))
    }

    @Test("a trailing slash on the home folder does not change the check")
    func installPathNormalizesHome() {
        #expect(LoginItemInstall.isInApplicationsFolder(
            "/Users/maniac/Applications/GoScope.app",
            homeDirectory: "/Users/maniac/"
        ))
        #expect(!LoginItemInstall.isInApplicationsFolder(
            "/Users/maniac/Developer/GoScope.app",
            homeDirectory: "/Users/maniac/"
        ))
    }

    // MARK: Status mapping

    @Test("a registered item follows the OS and explains that it is on")
    func enabledPresentation() {
        let presentation = LoginItemPresentation.presentation(
            status: .enabled,
            isInApplicationsFolder: true,
            failed: false
        )

        #expect(presentation.isOn)
        #expect(presentation.isToggleEnabled)
        #expect(presentation.note == LoginItemPresentation.enabledNote)
        #expect(!presentation.showsOpenSystemSettings)
    }

    @Test("an unregistered item is off with no note")
    func notRegisteredPresentation() {
        let presentation = LoginItemPresentation.presentation(
            status: .notRegistered,
            isInApplicationsFolder: true,
            failed: false
        )

        #expect(!presentation.isOn)
        #expect(presentation.isToggleEnabled)
        #expect(presentation.note == nil)
        #expect(!presentation.showsOpenSystemSettings)
    }

    @Test("approval keeps the toggle on and offers System Settings")
    func requiresApprovalPresentation() {
        let presentation = LoginItemPresentation.presentation(
            status: .requiresApproval,
            isInApplicationsFolder: true,
            failed: false
        )

        #expect(presentation.isOn)
        #expect(presentation.isToggleEnabled)
        #expect(presentation.note == LoginItemPresentation.requiresApprovalNote)
        #expect(presentation.showsOpenSystemSettings)
    }

    @Test("a missing login item explains what to try")
    func notFoundPresentation() {
        let presentation = LoginItemPresentation.presentation(
            status: .notFound,
            isInApplicationsFolder: true,
            failed: false
        )

        #expect(!presentation.isOn)
        #expect(presentation.isToggleEnabled)
        #expect(presentation.note == LoginItemPresentation.notFoundNote)
        #expect(presentation.showsOpenSystemSettings)
    }

    @Test("a failure explains the problem and offers System Settings")
    func failurePresentation() {
        let presentation = LoginItemPresentation.presentation(
            status: .notRegistered,
            isInApplicationsFolder: true,
            failed: true
        )

        #expect(!presentation.isOn)
        #expect(presentation.isToggleEnabled)
        #expect(presentation.note == LoginItemPresentation.failedNote)
        #expect(presentation.showsOpenSystemSettings)
    }

    @Test("an unknown status is treated as a failure, not as off")
    func unknownPresentation() {
        let presentation = LoginItemPresentation.presentation(
            status: .unknown,
            isInApplicationsFolder: true,
            failed: false
        )

        #expect(!presentation.isOn)
        #expect(presentation.isToggleEnabled)
        #expect(presentation.note == LoginItemPresentation.failedNote)
        #expect(presentation.showsOpenSystemSettings)
    }

    @Test("a moved app disables the toggle and keeps the real state")
    func movedAppPresentation() {
        let presentation = LoginItemPresentation.presentation(
            status: .enabled,
            isInApplicationsFolder: false,
            failed: false
        )

        #expect(presentation.isOn)
        #expect(!presentation.isToggleEnabled)
        #expect(presentation.note == LoginItemPresentation.moveToApplicationsNote)
        #expect(!presentation.showsOpenSystemSettings)
    }

    // MARK: Controller

    @Test("registering and unregistering follow the OS status")
    func registerAndUnregister() {
        let service = FakeLoginItemService()
        let controller = makeController(service: service)

        #expect(!controller.presentation.isOn)

        controller.setEnabled(true)
        #expect(service.registerCount == 1)
        #expect(controller.status == .enabled)
        #expect(controller.presentation.isOn)
        #expect(controller.presentation.note == LoginItemPresentation.enabledNote)
        #expect(!controller.hasFailed)

        controller.setEnabled(false)
        #expect(service.unregisterCount == 1)
        #expect(controller.status == .notRegistered)
        #expect(!controller.presentation.isOn)
        #expect(!controller.hasFailed)
    }

    @Test("registration that needs approval shows the approval note")
    func registrationRequiresApproval() {
        let service = FakeLoginItemService(statusAfterRegister: .requiresApproval)
        let controller = makeController(service: service)

        controller.setEnabled(true)

        #expect(controller.status == .requiresApproval)
        #expect(controller.presentation.isOn)
        #expect(controller.presentation.note == LoginItemPresentation.requiresApprovalNote)
        #expect(controller.presentation.showsOpenSystemSettings)
    }

    @Test("a thrown registration is an inline failure")
    func registrationFailure() {
        let log = RecordingLogSink()
        let service = FakeLoginItemService()
        service.registerError = LoginItemFailure.registration
        let controller = makeController(service: service, log: log)

        controller.setEnabled(true)

        #expect(controller.hasFailed)
        #expect(controller.status == .notRegistered)
        #expect(!controller.presentation.isOn)
        #expect(controller.presentation.note == LoginItemPresentation.failedNote)
        #expect(controller.presentation.showsOpenSystemSettings)
        #expect(log.events.map(\.message) == ["register failed"])
    }

    @Test("a thrown unregistration stays visible while the item is still on")
    func unregistrationFailure() {
        let service = FakeLoginItemService(status: .enabled)
        service.unregisterError = LoginItemFailure.removal
        let controller = makeController(service: service)

        controller.setEnabled(false)

        #expect(controller.hasFailed)
        #expect(controller.presentation.isOn)
        #expect(controller.presentation.note == LoginItemPresentation.failedNote)
    }

    @Test("refreshing clears a failure the system has since resolved")
    func refreshClearsResolvedFailure() {
        let service = FakeLoginItemService()
        service.registerError = LoginItemFailure.registration
        let controller = makeController(service: service)

        controller.setEnabled(true)
        #expect(controller.hasFailed)

        service.status = .requiresApproval
        controller.refreshStatus()

        #expect(!controller.hasFailed)
        #expect(controller.status == .requiresApproval)
        #expect(controller.presentation.note == LoginItemPresentation.requiresApprovalNote)
    }

    @Test("a build-folder copy cannot register")
    func buildFolderCannotRegister() {
        let service = FakeLoginItemService()
        let controller = makeController(
            service: service,
            bundlePath: "/Users/maniac/Developer/Projects/goscope/GoScope.app"
        )

        controller.setEnabled(true)

        #expect(service.registerCount == 0)
        #expect(!controller.presentation.isToggleEnabled)
        #expect(controller.presentation.note == LoginItemPresentation.moveToApplicationsNote)
    }

    @Test("opening Login Items goes through the OS boundary")
    func openSystemSettings() {
        let service = FakeLoginItemService()
        let controller = makeController(service: service)

        controller.openSystemSettings()

        #expect(service.openSystemSettingsCount == 1)
    }

    @Test("a registration that does not take effect is an inline failure")
    func registrationThatDoesNotTakeEffect() {
        let service = FakeLoginItemService(statusAfterRegister: .notRegistered)
        let controller = makeController(service: service)

        controller.setEnabled(true)

        #expect(controller.hasFailed)
        #expect(!controller.presentation.isOn)
        #expect(controller.presentation.note == LoginItemPresentation.failedNote)
    }

    @Test("a symlinked bundle outside Applications cannot register")
    func symlinkedBundle() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("goscope-login-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }

        let applications = root.appendingPathComponent("Applications", isDirectory: true)
        let build = root.appendingPathComponent("Build", isDirectory: true)
        let bundle = build.appendingPathComponent("GoScope.app", isDirectory: true)
        try FileManager.default.createDirectory(
            at: applications,
            withIntermediateDirectories: true
        )
        try FileManager.default.createDirectory(at: bundle, withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(
            at: applications.appendingPathComponent("GoScope.app"),
            withDestinationURL: bundle
        )

        #expect(!LoginItemInstall.isInApplicationsFolder(
            applications.appendingPathComponent("GoScope.app").path,
            homeDirectory: root.path
        ))
    }

    @Test("the store exposes the login item to views")
    func storeDrivesLoginItem() {
        let service = FakeLoginItemService()
        let store = StoreFactory.make(
            transport: StubHTTPTransport(status: 200, data: Data()),
            loginItem: service
        )

        #expect(!store.launchAtLogin.isOn)

        store.setLaunchAtLogin(true)
        #expect(service.registerCount == 1)
        #expect(store.launchAtLogin.isOn)

        store.openLoginItemsSettings()
        #expect(service.openSystemSettingsCount == 1)
    }
}
