import AppKit

/// Restores a saved window frame and keeps it on a currently attached display.
enum WindowFrame {
    static func restore(_ window: NSWindow, autosaveName: String) {
        if !window.setFrameUsingName(autosaveName) {
            window.center()
        }

        // A display can disappear between launches. Constrain the restored frame
        // to whichever screen still contains it, falling back to the main screen.
        let screen = window.screen
            ?? NSScreen.screens.first { $0.frame.intersects(window.frame) }
            ?? NSScreen.main
        window.setFrame(window.constrainFrameRect(window.frame, to: screen), display: false)
        window.setFrameAutosaveName(autosaveName)
    }
}
