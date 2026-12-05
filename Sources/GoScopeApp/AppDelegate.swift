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
    private var wakeObserver: NSObjectProtocol?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        buildMainMenu()

        store = AppEnvironment.makeStore()
        applyAppearance()
        buildStatusItem()
        buildPanel()
        observeStore()
        observeWake()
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
        meterTimer?.invalidate()
        if let wakeObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(wakeObserver)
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
        updateStatusItem()
    }

    private func updateStatusItem() {
        guard let button = statusItem?.button else { return }
        let state = store.statusItemState
        let word = store.statusWord

        button.title = ""
        button.image = StatusItemImageFactory.make(tone: state.warningTone)
        button.toolTip = "GoScope — \(word)"
        button.setAccessibilityLabel("GoScope, \(word)")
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
        hosting.frame = NSRect(x: 0, y: 0, width: 360, height: 200)

        let panel = PopoverPanel(
            contentRect: NSRect(x: 0, y: 0, width: 360, height: 200),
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
        if abs(panel.frame.height - height) > 0.5 || abs(panel.frame.width - 360) > 0.5 {
            panel.setContentSize(NSSize(width: 360, height: height))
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
        NSApp.setActivationPolicy(.regular)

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
        window.setContentSize(NSSize(width: 580, height: 540))
        window.center()
        settingsWindow = window
    }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow, window === settingsWindow else {
            return
        }
        NSApp.setActivationPolicy(.accessory)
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
        NSApp.mainMenu = mainMenu
    }

    // MARK: Observation, appearance, refresh cadence

    private func observeStore() {
        withObservationTracking {
            _ = self.store.statusItemState
            _ = self.store.statusWord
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
        switch store.appearance {
        case .system:
            NSApp.appearance = nil
        case .light:
            NSApp.appearance = NSAppearance(named: .aqua)
        case .dark:
            NSApp.appearance = NSAppearance(named: .darkAqua)
        }
    }

    private func startMeterTimer() {
        let timer = Timer(timeInterval: 300, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.store.shouldAutoRefresh else { return }
                await self.store.refresh()
            }
        }
        timer.tolerance = 30
        RunLoop.main.add(timer, forMode: .common)
        meterTimer = timer
    }

    private func observeWake() {
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.store.shouldAutoRefresh else { return }
                await self.store.refresh()
            }
        }
    }
}

// MARK: - Panel and status image

final class PopoverPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

private enum StatusItemImageFactory {
    static func make(tone: WarningTone?) -> NSImage {
        let configuration = NSImage.SymbolConfiguration(pointSize: 14, weight: .regular)
        let symbol = NSImage(
            systemSymbolName: "gauge.with.dots.needle.67percent",
            accessibilityDescription: nil
        )?.withSymbolConfiguration(configuration)
            ?? NSImage(systemSymbolName: "gauge", accessibilityDescription: nil)?
                .withSymbolConfiguration(configuration)
            ?? NSImage(size: NSSize(width: 16, height: 16))

        let size = NSSize(width: 20, height: 18)
        let image = NSImage(size: size)
        image.lockFocus()

        let symbolSize = NSSize(width: 16, height: 16)
        tinted(symbol, color: .labelColor, size: symbolSize)
            .draw(in: NSRect(x: 1, y: 1, width: symbolSize.width, height: symbolSize.height))

        if let tone {
            tone.nsColor.setFill()
            NSBezierPath(ovalIn: NSRect(x: 13, y: 1, width: 5, height: 5)).fill()
        }

        image.unlockFocus()
        image.isTemplate = tone == nil
        return image
    }

    private static func tinted(_ image: NSImage, color: NSColor, size: NSSize) -> NSImage {
        let result = NSImage(size: size)
        result.lockFocus()
        color.setFill()
        NSBezierPath(rect: NSRect(origin: .zero, size: size)).fill()
        image.draw(
            in: NSRect(origin: .zero, size: size),
            from: .zero,
            operation: .destinationIn,
            fraction: 1
        )
        result.unlockFocus()
        return result
    }
}

extension WarningTone {
    var nsColor: NSColor {
        switch self {
        case .red: NSColor(srgbRed: 1.00, green: 0.23, blue: 0.19, alpha: 1)
        case .amber: NSColor(srgbRed: 1.00, green: 0.58, blue: 0.00, alpha: 1)
        case .grey: NSColor.systemGray
        }
    }
}
