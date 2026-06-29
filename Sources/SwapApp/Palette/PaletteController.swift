import AppKit
import SwiftUI

/// Borderless panel that is still allowed to become key so its search field can
/// receive keystrokes.
final class KeyablePanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

/// Owns the floating search-palette panel and its show/hide lifecycle.
final class PaletteController: NSObject, NSWindowDelegate {
    private var panel: NSPanel?
    private let viewModel = PaletteViewModel()

    override init() {
        super.init()
        viewModel.onActivate = { [weak self] app in
            self?.handleActivation(app)
        }
    }

    /// Toggles palette visibility.
    func toggle() {
        if let panel, panel.isVisible {
            hide()
        } else {
            show()
        }
    }

    func show() {
        viewModel.prepare()

        let panel = panel ?? makePanel()
        self.panel = panel

        centerOnActiveScreen(panel)
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
    }

    func hide() {
        panel?.orderOut(nil)
    }

    // MARK: - Activation

    private func handleActivation(_ app: CatalogApp?) {
        hide()
        guard let app else { return }
        AppActivator.activate(bundleIdentifier: app.bundleIdentifier)
    }

    // MARK: - Panel setup

    private func makePanel() -> NSPanel {
        let hosting = NSHostingView(rootView: PaletteView(viewModel: viewModel))
        hosting.translatesAutoresizingMaskIntoConstraints = false

        let panel = KeyablePanel(
            contentRect: NSRect(x: 0, y: 0, width: 560, height: 420),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .floating
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = true
        panel.isMovableByWindowBackground = false
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.delegate = self
        panel.contentView = hosting
        panel.worksWhenModal = true
        return panel
    }

    private func centerOnActiveScreen(_ panel: NSPanel) {
        guard let screen = NSScreen.main else { return }
        panel.layoutIfNeeded()
        let size = panel.frame.size
        let visible = screen.visibleFrame
        let x = visible.midX - size.width / 2
        let y = visible.midY - size.height / 2 + visible.height * 0.1
        panel.setFrameOrigin(NSPoint(x: x, y: y))
    }

    // MARK: - NSWindowDelegate

    func windowDidResignKey(_ notification: Notification) {
        hide()
    }
}
