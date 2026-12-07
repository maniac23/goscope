import AppKit
import SwiftUI
import GoScopeCore

/// Owns the one Settings window. The window is created with
/// `.fullSizeContentView` so macOS 26 can render the liquid glass title bar and
/// sidebar chrome behind the SwiftUI `NavigationSplitView`.
@MainActor
final class SettingsWindowController: NSWindowController, NSWindowDelegate {
    private static let frameAutosaveName = "SettingsWindow"

    private let navigation: SettingsNavigation
    private let onClose: (() -> Void)?

    init(
        store: GoScopeStore,
        navigation: SettingsNavigation,
        onClose: (() -> Void)? = nil
    ) {
        self.navigation = navigation
        self.onClose = onClose

        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: CGSize(width: 700, height: 540)),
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
            rootView: SettingsView(store: store, navigation: navigation)
        )
        window.setContentSize(NSSize(width: 700, height: 540))
        configureWindow(window)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func show(tab: SettingsTab? = nil) {
        if let tab {
            navigation.tab = tab
        }
        showWindow(nil)
    }

    override func showWindow(_ sender: Any?) {
        super.showWindow(sender)
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func windowWillClose(_ notification: Notification) {
        onClose?()
    }

    private func configureWindow(_ window: NSWindow) {
        window.title = "Settings"
        window.identifier = NSUserInterfaceItemIdentifier("settings-window")
        window.setAccessibilityIdentifier("settings-window")
        window.standardWindowButton(.closeButton)?
            .setAccessibilityIdentifier("settings-close")
        window.titleVisibility = .visible
        window.titlebarAppearsTransparent = false
        window.toolbarStyle = .automatic
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 620, height: 460)
        window.delegate = self

        if !window.setFrameUsingName(Self.frameAutosaveName) {
            window.center()
        }
        window.setFrameAutosaveName(Self.frameAutosaveName)
    }
}
