import Foundation

/// A binding between a global hotkey and a target application.
struct AppShortcut: Codable, Identifiable, Equatable {
    var id: UUID
    var bundleIdentifier: String
    var displayName: String
    var keyCombo: KeyCombo?

    /// When true, pressing the hotkey while the app is already frontmost hides it.
    var toggleEnabled: Bool

    /// When true, repeated presses cycle through the app's open windows instead of
    /// just bringing it to the front.
    var cycleWindows: Bool

    init(
        id: UUID = UUID(),
        bundleIdentifier: String,
        displayName: String,
        keyCombo: KeyCombo? = nil,
        toggleEnabled: Bool = true,
        cycleWindows: Bool = false
    ) {
        self.id = id
        self.bundleIdentifier = bundleIdentifier
        self.displayName = displayName
        self.keyCombo = keyCombo
        self.toggleEnabled = toggleEnabled
        self.cycleWindows = cycleWindows
    }
}
