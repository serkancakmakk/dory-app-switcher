import AppKit
import Combine

/// Application lifecycle owner: wires together the store, hotkeys, palette and
/// menu bar item. Created via `@NSApplicationDelegateAdaptor`.
final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = ProfileStore()
    let paletteController = PaletteController()
    let radialController = RadialMenuController()
    private lazy var settingsWindowController = SettingsWindowController(store: store)
    private var statusItemController: StatusItemController?
    private var profilesCancellable: AnyCancellable?
    private var radialCancellable: AnyCancellable?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Menu bar agent: no Dock icon, no main menu app switching.
        NSApp.setActivationPolicy(.accessory)

        statusItemController = StatusItemController(
            store: store,
            onOpenSettings: { [weak self] in self?.showSettings() },
            onOpenPalette: { [weak self] in self?.paletteController.toggle() }
        )

        reloadHotKeys()

        // Radial switcher (the headline, zero-config feature). Global keyboard
        // monitoring needs Accessibility trust, so prompt on first launch.
        if RadialSettings.shared.enabled {
            AccessibilityPermission.requestIfNeeded()
        }
        radialController.startMonitoring()

        // Rebuild hotkeys whenever the profiles change.
        profilesCancellable = NotificationCenter.default
            .publisher(for: ProfileStore.profilesChanged)
            .sink { [weak self] _ in self?.reloadHotKeys() }

        // Re-arm radial monitoring + re-register the open hotkey on settings change.
        radialCancellable = NotificationCenter.default
            .publisher(for: RadialSettings.changed)
            .sink { [weak self] _ in
                guard let self else { return }
                if RadialSettings.shared.enabled {
                    self.radialController.startMonitoring()
                } else {
                    self.radialController.stopMonitoring()
                }
                self.reloadHotKeys()
            }
    }

    private func reloadHotKeys() {
        HotKeyManager.shared.reload(
            with: store.activeProfile,
            paletteAction: { [weak self] in self?.paletteController.toggle() }
        )
        // Optional global hotkey that opens the radial switcher in click mode.
        if let combo = RadialSettings.shared.openHotKey {
            HotKeyManager.shared.register(combo) { [weak self] in
                self?.radialController.toggleViaHotkey()
            }
        }
    }

    /// Opens our dedicated settings window.
    private func showSettings() {
        settingsWindowController.show()
    }
}
