import AppKit
import Observation
import SwiftUI
import GoScopeCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var store: GoScopeStore!
    private let navigation = SettingsNavigation()
    private let dashboardNavigation = DashboardNavigation()
    private var statusItem: NSStatusItem!
    private var panel: PopoverPanel!
    private var settingsController: SettingsWindowController?
    private var dashboardController: DashboardWindowController?
    private var keyMonitor: Any?
    private var meterTimer: Timer?
    private var sleepObserver: NSObjectProtocol?
    private var wakeObserver: NSObjectProtocol?
    private var appearanceObservation: NSKeyValueObservation?
    private var announcedStatusLabel: String?
    private var observedIsSignedIn: Bool?
    private var hasStarted = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        buildMainMenu()

        store = AppEnvironment.makeStore()
        buildStatusItem()
        observeMenuBarAppearance()
        buildPanel()
        applyAppearance()
        observeStore()
        observeSleepWake()
        observeWindowCloses()
        updateMeterTimer()

        Task { @MainActor in
            await store.start()
            hasStarted = true
            updateStatusItem()
            if panel.isVisible {
                layoutPanel()
            }
            // The catalog is public and optional; never delay the first status
            // item update on it.
            await store.refreshModelCatalogIfNeeded()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        stopMeterTimer()
        appearanceObservation?.invalidate()
        let center = NSWorkspace.shared.notificationCenter
        if let sleepObserver {
            center.removeObserver(sleepObserver)
        }
        if let wakeObserver {
            center.removeObserver(wakeObserver)
        }
        NotificationCenter.default.removeObserver(
            self,
            name: NSWindow.willCloseNotification,
            object: nil
        )
        removeKeyMonitor()
    }

    // MARK: Status item

    private func buildStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = statusItem.button else { return }
        button.title = ""
        button.imagePosition = .imageOnly
        button.target = self
        button.action = #selector(statusItemClicked(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.setAccessibilityIdentifier("status-item")
        updateStatusItem()
    }

    /// The non-template mark resolves `labelColor` when it draws, so a cached
    /// image would keep the old appearance's ink. Rebuild whenever the menu
    /// bar's effective appearance changes.
    private func observeMenuBarAppearance() {
        appearanceObservation = NSApp.observe(\.effectiveAppearance, options: [.new]) { [weak self] _, _ in
            Task { @MainActor in
                self?.updateStatusItem()
            }
        }
    }

    private func updateStatusItem(announceChanges: Bool = false) {
        guard let button = statusItem?.button else { return }
        let presentation = store.statusItemPresentation
        let label = presentation.accessibilityLabel

        button.title = ""
        button.image = StatusItemImageFactory.make(tone: presentation.state.warningTone)
        button.toolTip = label
        button.setAccessibilityLabel(label)

        // A state change is a spoken change, not only the counter changing
        // colour. Launch seeds the label silently so it does not announce a
        // stale state.
        if announceChanges, let announcedStatusLabel, announcedStatusLabel != label,
           let app = NSApp {
            NSAccessibility.post(
                element: app,
                notification: .announcementRequested,
                userInfo: [
                    .announcement: label,
                    .priority: NSAccessibilityPriorityLevel.medium.rawValue
                ]
            )
        }
        announcedStatusLabel = label
    }

    @objc private func statusItemClicked(_ sender: Any?) {
        let event = NSApp.currentEvent
        let isRightClick = event?.type == .rightMouseUp
        let isControlClick = event?.modifierFlags.contains(.control) == true

        if isRightClick || isControlClick {
            showStatusMenu()
        } else {
            togglePanel()
        }
    }

    private func showStatusMenu() {
        hidePanel()
        let menu = NSMenu()

        let settings = NSMenuItem(
            title: "Settings…",
            action: #selector(openSettingsAction),
            keyEquivalent: ","
        )
        settings.target = self
        menu.addItem(settings)

        let refresh = NSMenuItem(
            title: "Refresh Now",
            action: #selector(refreshAction),
            keyEquivalent: "r"
        )
        refresh.target = self
        menu.addItem(refresh)

        menu.addItem(.separator())

        let quit = NSMenuItem(
            title: "Quit GoScope",
            action: #selector(quitAction),
            keyEquivalent: "q"
        )
        quit.target = self
        menu.addItem(quit)

        if let button = statusItem.button {
            menu.popUp(
                positioning: nil,
                at: NSPoint(x: 0, y: button.bounds.height + 2),
                in: button
            )
        }
    }

    // MARK: Popover panel

    private func buildPanel() {
        let root = PopoverView(
            store: store,
            openSettings: { [weak self] tab in
                self?.openSettings(tab)
            },
            openDashboard: { [weak self] destination in
                self?.openDashboard(destination: destination)
            }
        )
        let hosting = NSHostingView(rootView: root)
        let initialFrame = NSRect(
            x: 0,
            y: 0,
            width: PanelMetrics.windowWidth,
            height: 200 + SurfaceMetrics.popoverShadowMargin
        )
        hosting.frame = initialFrame

        let panel = PopoverPanel(
            contentRect: initialFrame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.becomesKeyOnlyIfNeeded = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        // The system window shadow's contact edge reads as a hard dark line
        // where it meets the glass, so the shell draws its own soft shadow
        // (PanelShadow) and the window supplies only transparent room for it.
        panel.hasShadow = false
        panel.onOutsideClick = { [weak self] in self?.hidePanel() }
        panel.delegate = self
        panel.setAccessibilityIdentifier("popover")
        panel.contentView = hosting
        self.panel = panel

        layoutPanel()
    }

    private func togglePanel() {
        if panel.isVisible {
            hidePanel()
        } else {
            showPanel()
        }
    }

    private func showPanel() {
        layoutPanel()
        positionPanel()
        panel.makeKeyAndOrderFront(nil)
        installKeyMonitor()
        Task { @MainActor in await store.refreshUnlessPaused() }
    }

    private func hidePanel() {
        guard panel?.isVisible == true else { return }
        panel.orderOut(nil)
        removeKeyMonitor()
    }

    private func layoutPanel() {
        guard let panel, let hosting = panel.contentView else { return }
        hosting.layoutSubtreeIfNeeded()
        let fitting = hosting.fittingSize
        let size = NSSize(width: ceil(fitting.width), height: max(1, ceil(fitting.height)))
        if abs(panel.frame.height - size.height) > 0.5 || abs(panel.frame.width - size.width) > 0.5 {
            panel.setContentSize(size)
        }

        let margin = SurfaceMetrics.popoverShadowMargin
        panel.glassRect = NSRect(
            x: margin,
            y: margin,
            width: max(1, panel.frame.width - margin * 2),
            height: max(1, panel.frame.height - margin)
        )
        positionPanel()
    }

    private func positionPanel() {
        guard
            let panel,
            let button = statusItem?.button,
            let window = button.window
        else { return }

        let buttonRect = window.convertToScreen(button.convert(button.bounds, to: nil))
        let screen = window.screen ?? NSScreen.main
        let visible = screen?.visibleFrame ?? .zero

        // The window is the glass plus a transparent shadow margin to the
        // sides and below, so position and clamp the glass, not the window
        // frame. The window's top edge is the glass's top edge, which keeps it
        // clear of the status item.
        let margin = SurfaceMetrics.popoverShadowMargin
        let glassWidth = panel.frame.width - margin * 2

        var x = buttonRect.midX - glassWidth / 2 - margin
        x = min(max(x, visible.minX + 8 - margin), visible.maxX - 8 - glassWidth - margin)

        var y = buttonRect.minY - 4 - panel.frame.height
        y = max(y, visible.minY + 8 - margin)
        y = min(y, visible.maxY - 8 - panel.frame.height)

        panel.setFrameOrigin(NSPoint(x: x, y: y))
    }

    private func installKeyMonitor() {
        removeKeyMonitor()
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, self.panel.isVisible else { return event }

            if event.keyCode == 53 {
                self.hidePanel()
                return nil
            }

            if event.modifierFlags.contains(.command) {
                switch event.charactersIgnoringModifiers {
                case "r":
                    Task { @MainActor in await self.store.refresh() }
                    return nil
                case ",":
                    self.openSettings(.connection)
                    return nil
                default:
                    break
                }
            }
            return event
        }
    }

    private func removeKeyMonitor() {
        if let keyMonitor {
            NSEvent.removeMonitor(keyMonitor)
            self.keyMonitor = nil
        }
    }

    func windowDidResignKey(_ notification: Notification) {
        if let window = notification.object as? NSWindow, window === panel {
            hidePanel()
        }
    }

    // MARK: Dashboard

    private func openDashboard(destination: DashboardDestination? = nil) {
        hidePanel()

        if dashboardController == nil {
            dashboardController = DashboardWindowController(
                store: store,
                navigation: dashboardNavigation,
                openSettings: { [weak self] tab in
                    self?.openSettings(tab)
                }
            )
        }

        dashboardController?.window?.appearance = preferredAppearance
        dashboardController?.show(destination: destination)
    }

    private func observeWindowCloses() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(anyWindowWillClose(_:)),
            name: NSWindow.willCloseNotification,
            object: nil
        )
    }

    @objc private func anyWindowWillClose(_ notification: Notification) {
        windowDidClose()
    }

    private func windowDidClose() {
        // Only the last visible app window hands activation back to the menu bar
        // utility. The status-level popover is not an app window; normal-level
        // windows include the dashboard, Settings, and the standard About panel.
        DispatchQueue.main.async {
            guard NSApp.activationPolicy() == .regular else { return }
            let hasVisibleWindow = NSApp.windows.contains {
                $0.isVisible && $0.level == .normal
            }
            if !hasVisibleWindow {
                NSApp.setActivationPolicy(.accessory)
            }
        }
    }

    // MARK: Settings

    private func openSettings(_ tab: SettingsTab) {
        hidePanel()

        if settingsController == nil {
            settingsController = SettingsWindowController(
                store: store,
                navigation: navigation
            )
        }

        settingsController?.window?.appearance = preferredAppearance
        settingsController?.show(tab: tab)
    }

    // MARK: Menu actions

    @objc private func openSettingsAction() {
        openSettings(navigation.tab)
    }

    @objc private func refreshAction() {
        Task { @MainActor in await store.refresh() }
    }

    @objc private func quitAction() {
        NSApp.terminate(nil)
    }

    private func buildMainMenu() {
        let mainMenu = NSMenu()
        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)

        let appMenu = NSMenu()
        appMenu.addItem(
            withTitle: "About GoScope",
            action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)),
            keyEquivalent: ""
        )
        appMenu.addItem(.separator())

        let settings = NSMenuItem(
            title: "Settings…",
            action: #selector(openSettingsAction),
            keyEquivalent: ","
        )
        settings.target = self
        appMenu.addItem(settings)

        let refresh = NSMenuItem(
            title: "Refresh Now",
            action: #selector(refreshAction),
            keyEquivalent: "r"
        )
        refresh.target = self
        appMenu.addItem(refresh)

        appMenu.addItem(.separator())
        appMenu.addItem(
            withTitle: "Quit GoScope",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )

        appMenuItem.submenu = appMenu

        let editMenuItem = NSMenuItem()
        mainMenu.addItem(editMenuItem)

        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(
            withTitle: "Undo",
            action: Selector(("undo:")),
            keyEquivalent: "z"
        )
        let redo = NSMenuItem(
            title: "Redo",
            action: Selector(("redo:")),
            keyEquivalent: "z"
        )
        redo.keyEquivalentModifierMask = [.command, .shift]
        editMenu.addItem(redo)
        editMenu.addItem(.separator())
        editMenu.addItem(
            withTitle: "Cut",
            action: #selector(NSText.cut(_:)),
            keyEquivalent: "x"
        )
        editMenu.addItem(
            withTitle: "Copy",
            action: #selector(NSText.copy(_:)),
            keyEquivalent: "c"
        )
        editMenu.addItem(
            withTitle: "Paste",
            action: #selector(NSText.paste(_:)),
            keyEquivalent: "v"
        )
        editMenu.addItem(
            withTitle: "Select All",
            action: #selector(NSText.selectAll(_:)),
            keyEquivalent: "a"
        )
        editMenuItem.submenu = editMenu

        NSApp.mainMenu = mainMenu
    }

    // MARK: Observation, appearance, refresh cadence

    private func observeStore() {
        withObservationTracking {
            _ = self.store.statusItemPresentation
            _ = self.store.connection
            _ = self.store.currentReading
            _ = self.store.isRefreshing
            _ = self.store.isValidatingKey
            _ = self.store.appearance
            _ = self.store.isSignedIn
            _ = self.store.isAsleep
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.updateStatusItem(announceChanges: self.hasStarted)
                self.applyAppearance()
                self.updateMeterTimer()
                self.refreshCatalogIfKeyAppeared()
                if self.panel.isVisible {
                    self.layoutPanel()
                }
                self.observeStore()
            }
        }
    }

    private func applyAppearance() {
        // App windows follow the preference. The status item is intentionally
        // left alone so it always follows the system menu bar.
        panel?.appearance = preferredAppearance
        settingsController?.window?.appearance = preferredAppearance
        dashboardController?.window?.appearance = preferredAppearance
    }

    private var preferredAppearance: NSAppearance? {
        guard let name = store.appearance.appearanceName else { return nil }
        return NSAppearance(named: NSAppearance.Name(rawValue: name))
    }

    /// A key added after a keyless launch should not wait for the next cadence
    /// to populate the Models page. Catalog work still respects its daily due
    /// check and the stored-key gate.
    private func refreshCatalogIfKeyAppeared() {
        let isSignedIn = store.isSignedIn
        guard isSignedIn != observedIsSignedIn else { return }
        observedIsSignedIn = isSignedIn
        guard isSignedIn else { return }
        Task { @MainActor [weak self] in
            await self?.store.refreshModelCatalogIfNeeded()
        }
    }

    /// The cadence timer only runs while a key is stored. Signing out stops it,
    /// and adding a key starts it again.
    private func updateMeterTimer() {
        if store.shouldRunMeterTimer {
            startMeterTimer()
        } else {
            stopMeterTimer()
        }
    }

    private func startMeterTimer() {
        guard meterTimer == nil else { return }

        let timer = Timer(timeInterval: MeterCadence.interval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.store.handleTick()
                await self?.store.refreshModelCatalogIfNeeded()
            }
        }
        timer.tolerance = MeterCadence.tolerance
        RunLoop.main.add(timer, forMode: .common)
        meterTimer = timer
    }

    private func stopMeterTimer() {
        meterTimer?.invalidate()
        meterTimer = nil
    }

    private func observeSleepWake() {
        let center = NSWorkspace.shared.notificationCenter

        sleepObserver = center.addObserver(
            forName: NSWorkspace.willSleepNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.stopMeterTimer()
                self.store.systemWillSleep()
            }
        }

        wakeObserver = center.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                await self.store.systemDidWake()
                self.updateMeterTimer()
                await self.store.refreshModelCatalogIfNeeded()
            }
        }
    }
}

// MARK: - Panel and status image

enum PanelMetrics {
    /// The visible glass width.
    static let width: CGFloat = 360

    /// The window frame: the glass plus the transparent shadow margin.
    static var windowWidth: CGFloat {
        width + SurfaceMetrics.popoverShadowMargin * 2
    }
}

final class PopoverPanel: NSPanel {
    /// The visible glass shell in window coordinates. The shadow margin around
    /// it is transparent and counts as an outside click.
    var glassRect: NSRect = .zero
    var onOutsideClick: (() -> Void)?

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .leftMouseDown || event.type == .rightMouseDown,
           glassRect != .zero,
           !glassRect.contains(event.locationInWindow) {
            onOutsideClick?()
            return
        }
        super.sendEvent(event)
    }
}
