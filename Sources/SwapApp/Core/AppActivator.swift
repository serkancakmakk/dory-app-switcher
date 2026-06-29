import AppKit

/// Activates, launches, hides, and cycles applications in response to hotkeys.
enum AppActivator {

    /// Brings the app for `bundleIdentifier` to the front, launching it if needed.
    /// Honors the shortcut's toggle and window-cycling options.
    static func handle(_ shortcut: AppShortcut) {
        activate(
            bundleIdentifier: shortcut.bundleIdentifier,
            toggle: shortcut.toggleEnabled,
            cycleWindows: shortcut.cycleWindows
        )
    }

    /// Activates the app with the given bundle id. Used by both the hotkey layer
    /// and the search palette (palette passes toggle/cycle = false).
    static func activate(
        bundleIdentifier: String,
        toggle: Bool = false,
        cycleWindows: Bool = false
    ) {
        UsageTracker.shared.record(bundleIdentifier: bundleIdentifier)
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundleIdentifier)

        guard let app = running.first else {
            launch(bundleIdentifier: bundleIdentifier)
            return
        }

        let isFrontmost = app.isActive

        if cycleWindows && isFrontmost {
            WindowCycler.shared.cycle(for: app)
            return
        }

        if toggle && isFrontmost {
            app.hide()
            return
        }

        WindowCycler.shared.reset(pid: app.processIdentifier)
        if cycleWindows {
            WindowCycler.shared.cycle(for: app)
        } else {
            app.activate(options: [.activateAllWindows])
        }
    }

    private static func launch(bundleIdentifier: String) {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) else {
            NSLog("SwapApp: could not locate app for \(bundleIdentifier)")
            return
        }
        let config = NSWorkspace.OpenConfiguration()
        config.activates = true
        NSWorkspace.shared.openApplication(at: url, configuration: config) { _, error in
            if let error {
                NSLog("SwapApp: failed to launch \(bundleIdentifier): \(error)")
            }
        }
    }
}
