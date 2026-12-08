import AppKit
import SwiftUI
import GoScopeCore

/// Owns the one dashboard window. The dashboard switches the menu bar utility
/// to a regular activation policy while it is open so the window can hold focus.
/// AppDelegate returns the policy to accessory when the last app window closes.
@MainActor
final class DashboardWindowController: NSWindowController {
    private static let frameAutosaveName = "DashboardWindow"

    private let navigation: DashboardNavigation

    init(
        store: GoScopeStore,
        navigation: DashboardNavigation,
        openSettings: @escaping (SettingsTab) -> Void
    ) {
        self.navigation = navigation

        let window = DashboardWindow(
            contentRect: NSRect(origin: .zero, size: CGSize(width: 920, height: 620)),
            styleMask: [
                .titled,
                .closable,
                .miniaturizable,
                .resizable,
                .fullSizeContentView,
            ],
            backing: .buffered,
            defer: false
        )

        super.init(window: window)

        window.onCancel = { [weak navigation] in
            navigation?.dismissBandDetail()
        }
        window.contentViewController = NSHostingController(
            rootView: DashboardView(
                store: store,
                navigation: navigation,
                openSettings: openSettings
            )
        )
        window.setContentSize(NSSize(width: 920, height: 620))
        configureWindow(window)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func show(destination: DashboardDestination? = nil) {
        if let destination {
            navigation.destination = destination
        }
        showWindow(nil)
    }

    override func showWindow(_ sender: Any?) {
        NSApp.setActivationPolicy(.regular)
        super.showWindow(sender)
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func configureWindow(_ window: NSWindow) {
        window.title = "GoScope"
        window.identifier = NSUserInterfaceItemIdentifier("dashboard-window")
        window.setAccessibilityIdentifier("dashboard-window")
        window.standardWindowButton(.closeButton)?
            .setAccessibilityIdentifier("dashboard-close")
        window.titleVisibility = .visible
        window.titlebarAppearsTransparent = false
        window.toolbarStyle = .unified
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 980, height: 700)

        WindowFrame.restore(window, autosaveName: Self.frameAutosaveName)
    }
}

/// Escape reaches the key window even when SwiftUI focus is outside the band.
final class DashboardWindow: NSWindow {
    var onCancel: (() -> Void)?

    override func cancelOperation(_ sender: Any?) {
        guard let onCancel else {
            super.cancelOperation(sender)
            return
        }
        onCancel()
    }
}
