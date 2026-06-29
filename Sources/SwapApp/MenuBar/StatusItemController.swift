import AppKit
import Combine

/// Owns the menu bar status item and its menu.
final class StatusItemController: NSObject, NSMenuDelegate {
    private let statusItem: NSStatusItem
    private let store: ProfileStore
    private let onOpenSettings: () -> Void
    private let onOpenPalette: () -> Void

    init(
        store: ProfileStore,
        onOpenSettings: @escaping () -> Void,
        onOpenPalette: @escaping () -> Void
    ) {
        self.store = store
        self.onOpenSettings = onOpenSettings
        self.onOpenPalette = onOpenPalette
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()

        if let button = statusItem.button {
            button.image = NSImage(
                systemSymbolName: "square.on.square.dashed",
                accessibilityDescription: "SwapApp"
            )
            button.image?.isTemplate = true
        }

        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
    }

    // MARK: - NSMenuDelegate (rebuild on open so profile list stays fresh)

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let palette = NSMenuItem(title: "Open Palette", action: #selector(openPalette), keyEquivalent: "")
        palette.target = self
        menu.addItem(palette)

        let settings = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)

        menu.addItem(.separator())

        // Profile switcher.
        let header = NSMenuItem(title: "Profiles", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)

        for profile in store.document.profiles {
            let item = NSMenuItem(title: profile.name, action: #selector(selectProfile(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = profile.id
            item.state = (profile.id == store.document.activeProfileID) ? .on : .off
            menu.addItem(item)
        }

        menu.addItem(.separator())

        let quit = NSMenuItem(title: "Quit SwapApp", action: #selector(quit), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)
    }

    // MARK: - Actions

    @objc private func openPalette() { onOpenPalette() }
    @objc private func openSettings() { onOpenSettings() }

    @objc private func selectProfile(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? UUID else { return }
        store.setActiveProfile(id)
    }

    @objc private func quit() { NSApp.terminate(nil) }
}
