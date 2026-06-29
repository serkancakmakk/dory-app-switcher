import AppKit
import SwiftUI

/// Drives the radial switcher with a classic Command+Tab interaction, rendered as
/// a fan of app icons (the most-used apps, learned over time).
///
/// Interaction model:
///   • Hold ⌘ and press Tab → the fan appears and selection moves to the next
///     app. Each extra Tab advances; ⇧Tab goes back.
///   • Type an app's letter → switch to it instantly.
///   • Release ⌘ → switch to the highlighted app.
///   • Esc → dismiss without switching.
///
/// A `CGEvent` tap is used (not `NSEvent` monitors) so the Tab key can be
/// *consumed*, overriding the system Command+Tab switcher. Requires Accessibility
/// permission.
final class RadialMenuController: NSObject, NSWindowDelegate {
    private let model = RadialMenuModel()
    private var panel: KeyablePanel?

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var trustPollTimer: Timer?

    private var isVisible = false
    /// True when opened by holding the trigger (Cmd+Tab) — releasing it commits.
    /// False when opened via the assigned hotkey — stays open for mouse/keyboard.
    private var holdMode = false
    private let settings = RadialSettings.shared

    private let tabKey: Int64 = 48
    private let escKey: Int64 = 53
    private let leftKey: Int64 = 123
    private let rightKey: Int64 = 124

    // MARK: - Lifecycle

    func startMonitoring() {
        stopMonitoring()
        guard settings.enabled else { return }

        // Overriding the system Command+Tab requires Accessibility trust. If it
        // isn't granted yet, poll until the user grants it (no app restart needed).
        guard AccessibilityPermission.isTrusted else {
            NSLog("SwapApp: radial switcher needs Accessibility permission; waiting for it…")
            startTrustPolling()
            return
        }

        let mask: CGEventMask =
            (1 << CGEventType.keyDown.rawValue) |
            (1 << CGEventType.flagsChanged.rawValue)

        let callback: CGEventTapCallBack = { _, type, event, refcon in
            guard let refcon else { return Unmanaged.passUnretained(event) }
            let controller = Unmanaged<RadialMenuController>.fromOpaque(refcon).takeUnretainedValue()
            return controller.handle(type: type, event: event)
        }

        // HID-level head insert: earliest point, lets us consume Cmd+Tab before
        // the WindowServer's built-in switcher sees it (the approach AltTab uses).
        guard let tap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: callback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            NSLog("SwapApp: failed to create event tap (Accessibility permission?)")
            return
        }

        eventTap = tap
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        runLoopSource = source
        CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
    }

    func stopMonitoring() {
        trustPollTimer?.invalidate()
        trustPollTimer = nil
        if let tap = eventTap { CGEvent.tapEnable(tap: tap, enable: false) }
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(), source, .commonModes)
        }
        eventTap = nil
        runLoopSource = nil
    }

    private func startTrustPolling() {
        trustPollTimer?.invalidate()
        trustPollTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            guard let self else { return }
            if AccessibilityPermission.isTrusted {
                self.trustPollTimer?.invalidate()
                self.trustPollTimer = nil
                self.startMonitoring()
            }
        }
    }

    // MARK: - Event tap handling

    private func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        // Re-enable the tap if the system disabled it.
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap = eventTap { CGEvent.tapEnable(tap: tap, enable: true) }
            return Unmanaged.passUnretained(event)
        }

        let triggerHeld = event.flags.contains(settings.trigger.cgFlag)

        if type == .flagsChanged {
            // In hold mode (Cmd+Tab), releasing the trigger commits the selection.
            // In hotkey/click mode the menu stays open for the mouse.
            if isVisible && holdMode && !triggerHeld {
                DispatchQueue.main.async { self.commitSelection() }
            }
            return Unmanaged.passUnretained(event)
        }

        guard type == .keyDown else { return Unmanaged.passUnretained(event) }

        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)

        // Start / advance: trigger + Tab.
        if keyCode == tabKey && triggerHeld {
            let backwards = event.flags.contains(.maskShift)
            DispatchQueue.main.async { self.tabPressed(backwards: backwards) }
            return nil // consume → overrides system Command+Tab
        }

        guard isVisible else { return Unmanaged.passUnretained(event) }

        // While the fan is open, consume navigation and selection keys.
        switch keyCode {
        case escKey:
            DispatchQueue.main.async { self.hide() }
            return nil
        case leftKey:
            DispatchQueue.main.async { self.moveSelection(by: -1) }
            return nil
        case rightKey:
            DispatchQueue.main.async { self.moveSelection(by: 1) }
            return nil
        default:
            if let letter = character(from: event),
               let index = model.index(forLetter: letter) {
                DispatchQueue.main.async {
                    self.model.selectedIndex = index
                    self.commitSelection()
                }
            }
            return nil // swallow other keys while open
        }
    }

    private func character(from event: CGEvent) -> Character? {
        var length = 0
        var chars = [UniChar](repeating: 0, count: 4)
        event.keyboardGetUnicodeString(maxStringLength: 4, actualStringLength: &length, unicodeString: &chars)
        guard length > 0 else { return nil }
        return String(utf16CodeUnits: chars, count: length).first
    }

    // MARK: - Selection

    private func tabPressed(backwards: Bool) {
        if !isVisible {
            show(clickMode: false)
            // Classic behaviour: first Tab highlights the next (previous) app.
            model.selectedIndex = model.items.count > 1 ? (backwards ? model.items.count - 1 : 1) : 0
        } else {
            moveSelection(by: backwards ? -1 : 1)
        }
    }

    /// Toggles the switcher in click mode via the assigned open hotkey. The panel
    /// becomes key so the mouse (hover + click) works, and it stays open until a
    /// selection, Esc, or focus loss.
    func toggleViaHotkey() {
        if isVisible {
            hide()
        } else {
            show(clickMode: true)
        }
    }

    private func moveSelection(by delta: Int) {
        guard !model.items.isEmpty else { return }
        model.selectedIndex = (model.selectedIndex + delta + model.items.count) % model.items.count
    }

    // MARK: - Presentation

    private func show(clickMode: Bool) {
        let apps = UsageTracker.shared.rankedApps(limit: settings.maxApps)
        guard !apps.isEmpty else { return }
        holdMode = !clickMode
        model.style = settings.style
        model.position = settings.position
        model.gridVertical = settings.position.isVertical
        model.appeared = false
        model.configure(with: apps)

        let panel = panel ?? makePanel()
        self.panel = panel

        guard let screen = activeScreen() else { return }
        panel.setFrame(screen.frame, display: true)
        model.center = anchoredCenter(screen: screen)

        if clickMode {
            // Become key + active so SwiftUI hover/click on tiles works.
            NSApp.activate(ignoringOtherApps: true)
            panel.makeKeyAndOrderFront(nil)
        } else {
            // Hold mode: don't steal focus from the app being switched away from.
            panel.orderFrontRegardless()
        }
        isVisible = true
        DispatchQueue.main.async { self.model.appeared = true } // play entrance
    }

    /// Computes the overlay anchor point from the chosen style and position.
    private func anchoredCenter(screen: NSScreen) -> CGPoint {
        let w = screen.frame.width, h = screen.frame.height

        switch settings.style {
        case .arc: model.radius = 160
        case .ring: model.radius = 170
        default: break
        }

        // Distance of the anchor point from the screen edge. Edge modes hug the
        // edge (small inset); grid keeps a comfortable strip margin.
        let inset: CGFloat
        switch settings.style {
        case .grid: inset = settings.position.isVertical ? 110 : 90
        default: inset = 44 // half-circle flush to the edge
        }

        var c: CGPoint
        switch settings.position {
        case .center: c = CGPoint(x: w / 2, y: h / 2)
        case .top:    c = CGPoint(x: w / 2, y: inset)
        case .bottom: c = CGPoint(x: w / 2, y: h - inset)
        case .left:   c = CGPoint(x: inset, y: h / 2)
        case .right:  c = CGPoint(x: w - inset, y: h / 2)
        }

        // Peacock fans away from its pivot, so push the pivot opposite the
        // opening direction (e.g. below the fan when it opens upward).
        if settings.style == .peacock {
            c.x -= 110 * cos(model.facingAngle)
            c.y -= 110 * sin(model.facingAngle)
        }
        return c
    }

    private func hide() {
        isVisible = false
        model.appeared = false
        panel?.orderOut(nil)
    }

    private func commitSelection() {
        guard isVisible else { return }
        let item = model.selectedItem
        hide()
        if let item {
            AppActivator.activate(bundleIdentifier: item.id)
        }
    }

    // MARK: - Geometry / panel

    private func activeScreen() -> NSScreen? {
        let mouse = NSEvent.mouseLocation
        return NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
    }

    private func makePanel() -> KeyablePanel {
        let hosting = NSHostingView(rootView: RadialMenuView(
            model: model,
            onActivate: { [weak self] item in
                guard let self else { return }
                self.model.selectedIndex = self.model.items.firstIndex { $0.id == item.id } ?? 0
                self.commitSelection()
            },
            onDismiss: { [weak self] in self?.hide() }
        ))

        let panel = KeyablePanel(
            contentRect: NSScreen.main?.frame ?? .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .popUpMenu
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.ignoresMouseEvents = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.delegate = self
        panel.contentView = hosting
        return panel
    }

    // MARK: - NSWindowDelegate

    func windowDidResignKey(_ notification: Notification) {
        // Only click mode makes the panel key; if it loses focus, dismiss.
        if isVisible && !holdMode {
            hide()
        }
    }
}
