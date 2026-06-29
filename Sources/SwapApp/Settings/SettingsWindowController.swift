import AppKit
import SwiftUI

/// Manages a dedicated settings window. Used instead of the SwiftUI `Settings`
/// scene, which doesn't reliably open from a menu-bar (accessory) app.
final class SettingsWindowController {
    private var window: NSWindow?
    private let store: ProfileStore

    init(store: ProfileStore) {
        self.store = store
    }

    func show() {
        if window == nil {
            let hosting = NSHostingController(
                rootView: SettingsView().environmentObject(store)
            )
            let win = NSWindow(contentViewController: hosting)
            win.title = "SwapApp Settings"
            win.styleMask = [.titled, .closable, .miniaturizable]
            win.isReleasedWhenClosed = false
            win.setContentSize(NSSize(width: 620, height: 480))
            win.center()
            window = win
        }

        // Bring an accessory app's window to the front reliably.
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
        window?.orderFrontRegardless()
    }
}
