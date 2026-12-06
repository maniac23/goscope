import AppKit
import Observation
import SwiftUI
import GoScopeCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var store: GoScopeStore!
    private let navigation = SettingsNavigation()
    private var statusItem: NSStatusItem!
    private var panel: PopoverPanel!
    private var settingsWindow: NSWindow?
    private var keyMonitor: Any?
    private var meterTimer: Timer?
    private var sleepObserver: NSObjectProtocol?
    private var wakeObserver: NSObjectProtocol?
    private var announcedStatusWord: String?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        buildMainMenu()

        store = AppEnvironment.makeStore()
        buildStatusItem()
        buildPanel()
        applyAppearance()
        observeStore()
        observeSleepWake()
        startMeterTimer()

        Task { @MainActor in
            await store.start()
            updateStatusItem()
            if panel.isVisible {
                layoutPanel()
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        stopMeterTimer()
        let center = NSWorkspace.shared.notificationCenter
        if let sleepObserver {
            center.removeObserver(sleepObserver)
        }
        if let wakeObserver {
            center.removeObserver(wakeObserver)
        }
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

    private func updateStatusItem() {
        guard let button = statusItem?.button else { return }
        let state = store.statusItemState
        let word = store.statusWord
        let label = store.statusItemAccessibilityLabel

        button.title = ""
        button.image = StatusItemImageFactory.make(tone: state.warningTone)
        button.toolTip = label
        button.setAccessibilityLabel(label)

        // A state change is a spoken change, not only a dot changing colour.
        // Skip the first assignment so launch does not announce a stale state.
        if let announcedStatusWord, announcedStatusWord != word {
            NSAccessibility.post(
                element: NSApp,
                notification: .announcementRequested,
                userInfo: [
                    .announcement: label,
                    .priority: NSAccessibilityPriorityLevel.medium.rawValue
                ]
            )
        }
        announcedStatusWord = word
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
        let root = PopoverView(store: store) { [weak self] tab in
            self?.openSettings(tab)
        }
        let hosting = NSHostingView(rootView: root)
        hosting.frame = NSRect(x: 0, y: 0, width: PanelMetrics.width, height: 200)

        let panel = PopoverPanel(
            contentRect: NSRect(x: 0, y: 0, width: PanelMetrics.width, height: 200),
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
        panel.hasShadow = true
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
        guard let hosting = panel?.contentView else { return }
        hosting.layoutSubtreeIfNeeded()
        let fitting = hosting.fittingSize
        let height = max(1, ceil(fitting.height))
        if abs(panel.frame.height - height) > 0.5 || abs(panel.frame.width - PanelMetrics.width) > 0.5 {
            panel.setContentSize(NSSize(width: PanelMetrics.width, height: height))
            // The panel resizes to its content; rebuild the shadow for the new shape.
            panel.invalidateShadow()
        }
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

        let width = panel.frame.width
        let height = panel.frame.height
        var x = buttonRect.midX - width / 2
        x = min(max(x, visible.minX + 8), visible.maxX - width - 8)

        var y = buttonRect.minY - height - 4
        y = max(y, visible.minY + 8)
        y = min(y, visible.maxY - height - 8)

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

    // MARK: Settings

    private func openSettings(_ tab: SettingsTab) {
        hidePanel()
        navigation.tab = tab

        if settingsWindow == nil {
            buildSettingsWindow()
        }

        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    private func buildSettingsWindow() {
        let root = SettingsView(store: store, navigation: navigation)
        let hosting = NSHostingController(rootView: root)
        let window = NSWindow(contentViewController: hosting)
        window.title = "GoScope Settings"
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.appearance = preferredAppearance
        window.setContentSize(NSSize(width: 580, height: 540))
        window.center()
        settingsWindow = window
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
            _ = self.store.statusItemState
            _ = self.store.statusWord
            _ = self.store.statusItemAccessibilityLabel
            _ = self.store.connection
            _ = self.store.currentReading
            _ = self.store.isRefreshing
            _ = self.store.isValidatingKey
            _ = self.store.appearance
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.updateStatusItem()
                self.applyAppearance()
                if self.panel.isVisible {
                    self.layoutPanel()
                }
                self.observeStore()
            }
        }
    }

    private func applyAppearance() {
        panel?.appearance = preferredAppearance
        settingsWindow?.appearance = preferredAppearance
    }

    private var preferredAppearance: NSAppearance? {
        switch store.appearance {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }

    private func startMeterTimer() {
        guard meterTimer == nil else { return }

        let timer = Timer(timeInterval: MeterCadence.interval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.store.handleTick()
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
                self.startMeterTimer()
            }
        }
    }
}

// MARK: - Panel and status image

enum PanelMetrics {
    static let width: CGFloat = 360
}

final class PopoverPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

private enum StatusItemImageFactory {
    static func make(tone: WarningTone?) -> NSImage {
        let size = NSSize(width: 20, height: 18)
        let image = NSImage(size: size, flipped: false) { _ in
            let configuration = NSImage.SymbolConfiguration(pointSize: 14, weight: .regular)
            let symbol = (NSImage(
                systemSymbolName: "chart.bar.fill",
                accessibilityDescription: nil
            ) ?? NSImage(
                systemSymbolName: "chart.bar",
                accessibilityDescription: nil
            ))?.withSymbolConfiguration(
                configuration.applying(NSImage.SymbolConfiguration(paletteColors: [.labelColor]))
            )

            symbol?.draw(in: NSRect(x: 1, y: 1, width: 16, height: 16))

            if let tone {
                tone.nsColor.setFill()
                NSBezierPath(ovalIn: NSRect(x: 13, y: 1, width: 5, height: 5)).fill()
            }
            return true
        }
        image.isTemplate = tone == nil
        return image
    }
}
