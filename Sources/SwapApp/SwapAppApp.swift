import SwiftUI

@main
struct SwapAppApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        // Menu bar agent: settings are shown via a dedicated NSWindow
        // (SettingsWindowController), which is reliable from an accessory app.
        // The Settings scene below only satisfies the App's Scene requirement.
        Settings {
            EmptyView()
        }
    }
}
