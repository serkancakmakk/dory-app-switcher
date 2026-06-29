import AppKit
import Carbon.HIToolbox

/// Registers global hotkeys via the Carbon `RegisterEventHotKey` API and routes
/// presses to closures. A single Carbon event handler dispatches all hotkeys.
final class HotKeyManager {
    static let shared = HotKeyManager()

    private struct Registration {
        let ref: EventHotKeyRef
        let action: () -> Void
    }

    private var registrations: [UInt32: Registration] = [:]
    private var nextID: UInt32 = 1
    private var eventHandler: EventHandlerRef?
    private let signature: OSType = {
        // Four-char code 'SWAP'
        let chars: [UInt8] = Array("SWAP".utf8)
        return chars.reduce(OSType(0)) { ($0 << 8) + OSType($1) }
    }()

    private init() {
        installHandler()
    }

    // MARK: - Public API

    /// Removes all registered hotkeys.
    func unregisterAll() {
        for (_, reg) in registrations {
            UnregisterEventHotKey(reg.ref)
        }
        registrations.removeAll()
    }

    /// Registers a single hotkey. Returns false if registration failed (e.g. the
    /// combo is already claimed by the system or another app).
    @discardableResult
    func register(_ combo: KeyCombo, action: @escaping () -> Void) -> Bool {
        let id = nextID
        nextID += 1

        var hotKeyRef: EventHotKeyRef?
        let hotKeyID = EventHotKeyID(signature: signature, id: id)
        let status = RegisterEventHotKey(
            combo.keyCode,
            combo.modifiers,
            hotKeyID,
            GetEventDispatcherTarget(),
            0,
            &hotKeyRef
        )

        guard status == noErr, let ref = hotKeyRef else {
            NSLog("SwapApp: RegisterEventHotKey failed for \(combo.displayString) (status \(status))")
            return false
        }

        registrations[id] = Registration(ref: ref, action: action)
        return true
    }

    /// Rebuilds all hotkeys from the active profile.
    func reload(with profile: Profile, paletteAction: @escaping () -> Void) {
        unregisterAll()

        for shortcut in profile.shortcuts {
            guard let combo = shortcut.keyCombo else { continue }
            register(combo) {
                AppActivator.handle(shortcut)
            }
        }

        if let paletteCombo = profile.paletteHotKey {
            register(paletteCombo, action: paletteAction)
        }
    }

    // MARK: - Carbon handler

    private func installHandler() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let callback: EventHandlerUPP = { _, eventRef, userData -> OSStatus in
            guard let eventRef, let userData else { return noErr }
            let manager = Unmanaged<HotKeyManager>.fromOpaque(userData).takeUnretainedValue()
            return manager.handle(eventRef)
        }

        InstallEventHandler(
            GetEventDispatcherTarget(),
            callback,
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &eventHandler
        )
    }

    private func handle(_ event: EventRef) -> OSStatus {
        var hotKeyID = EventHotKeyID()
        let status = GetEventParameter(
            event,
            EventParamName(kEventParamDirectObject),
            EventParamType(typeEventHotKeyID),
            nil,
            MemoryLayout<EventHotKeyID>.size,
            nil,
            &hotKeyID
        )
        guard status == noErr else { return status }

        if let registration = registrations[hotKeyID.id] {
            DispatchQueue.main.async { registration.action() }
        }
        return noErr
    }
}
