import AppKit
import SwiftUI
import GoScopeCore

/// Owns the one dashboard window. The dashboard switches the menu bar utility
/// to a regular activation policy while it is open so the window can hold focus,
/// then hands the policy back through `onClose`.
@MainActor
final class DashboardWindowController: NSWindowController, NSWindowDelegate {
    private static let frameAutosaveName = "DashboardWindow"

    private let navigation: DashboardNavigation
    private let onClose: () -> Void

    init(
        store: GoScopeStore,
        navigation: DashboardNavigation,
        openSettings: @escaping (SettingsTab) -> Void,
        onClose: @escaping () -> Void
    ) {
        self.navigation = navigation
        self.onClose = onClose

        let window = NSWindow(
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

    func windowWillClose(_ notification: Notification) {
        onClose()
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
        window.minSize = NSSize(width: 840, height: 560)
        window.delegate = self

        if !window.setFrameUsingName(Self.frameAutosaveName) {
            window.center()
        }
        window.setFrameAutosaveName(Self.frameAutosaveName)
    }
}
