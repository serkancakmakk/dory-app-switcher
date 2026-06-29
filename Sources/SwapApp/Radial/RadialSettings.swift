import AppKit
import Combine

/// User-tunable options for the zero-config radial switcher, persisted in
/// `UserDefaults`. The default trigger is "hold ⌥ Option".
final class RadialSettings: ObservableObject {
    static let shared = RadialSettings()

    /// Visual layout variations for the switcher.
    enum Style: String, CaseIterable, Identifiable {
        case arc        // upward fan (cards above a hub)
        case ring       // full donut/ring of cards
        case peacock    // cards fanning from a single pivot (hand of cards)
        case grid       // AltTab-style strip of app cards
        var id: String { rawValue }

        var displayName: String {
            switch self {
            case .arc: return "Arc (fan)"
            case .ring: return "Ring (donut)"
            case .peacock: return "Peacock"
            case .grid: return "Grid (AltTab)"
            }
        }

        /// Circle-based styles place a hub in the middle.
        var isCircular: Bool { self == .arc || self == .ring }
    }

    /// Where on screen the switcher appears. Also chooses the grid orientation.
    enum Position: String, CaseIterable, Identifiable {
        case center, top, bottom, left, right
        var id: String { rawValue }

        var displayName: String { rawValue.capitalized }

        /// The grid lays out vertically when anchored to a side.
        var isVertical: Bool { self == .left || self == .right }
    }

    /// The held modifier that, combined with Tab, drives the radial switcher.
    enum Trigger: String, CaseIterable, Identifiable {
        case command, option, control
        var id: String { rawValue }

        var displayName: String {
            switch self {
            case .command: return "⌘ Command + Tab"
            case .option: return "⌥ Option + Tab"
            case .control: return "⌃ Control + Tab"
            }
        }

        var modifierFlag: NSEvent.ModifierFlags {
            switch self {
            case .command: return .command
            case .option: return .option
            case .control: return .control
            }
        }

        /// The matching flag in the CGEvent flag namespace (used by the event tap).
        var cgFlag: CGEventFlags {
            switch self {
            case .command: return .maskCommand
            case .option: return .maskAlternate
            case .control: return .maskControl
            }
        }
    }

    @Published var enabled: Bool {
        didSet { defaults.set(enabled, forKey: Keys.enabled); notify() }
    }
    @Published var trigger: Trigger {
        didSet { defaults.set(trigger.rawValue, forKey: Keys.trigger); notify() }
    }
    @Published var holdDelay: Double {
        didSet { defaults.set(holdDelay, forKey: Keys.holdDelay); notify() }
    }
    @Published var maxApps: Int {
        didSet { defaults.set(maxApps, forKey: Keys.maxApps); notify() }
    }
    @Published var style: Style {
        didSet { defaults.set(style.rawValue, forKey: Keys.style); notify() }
    }
    @Published var position: Position {
        didSet { defaults.set(position.rawValue, forKey: Keys.position); notify() }
    }
    /// Optional global hotkey that opens the switcher in click mode (mouse usable).
    @Published var openHotKey: KeyCombo? {
        didSet {
            if let openHotKey {
                defaults.set(try? JSONEncoder().encode(openHotKey), forKey: Keys.openHotKey)
            } else {
                defaults.removeObject(forKey: Keys.openHotKey)
            }
            notify()
        }
    }

    static let changed = Notification.Name("SwapApp.radialSettingsChanged")

    private let defaults = UserDefaults.standard

    private enum Keys {
        static let enabled = "radial.enabled"
        static let trigger = "radial.trigger"
        static let holdDelay = "radial.holdDelay"
        static let maxApps = "radial.maxApps"
        static let style = "radial.style"
        static let position = "radial.position"
        static let openHotKey = "radial.openHotKey"
    }

    private init() {
        defaults.register(defaults: [
            Keys.enabled: true,
            Keys.trigger: Trigger.command.rawValue,
            Keys.holdDelay: 0.18,
            Keys.maxApps: 9,
            Keys.style: Style.arc.rawValue,
            Keys.position: Position.center.rawValue
        ])
        enabled = defaults.bool(forKey: Keys.enabled)
        trigger = Trigger(rawValue: defaults.string(forKey: Keys.trigger) ?? "command") ?? .command
        holdDelay = defaults.double(forKey: Keys.holdDelay)
        maxApps = defaults.integer(forKey: Keys.maxApps)
        style = Style(rawValue: defaults.string(forKey: Keys.style) ?? "arc") ?? .arc
        position = Position(rawValue: defaults.string(forKey: Keys.position) ?? "center") ?? .center
        if let data = defaults.data(forKey: Keys.openHotKey) {
            openHotKey = try? JSONDecoder().decode(KeyCombo.self, from: data)
        } else {
            openHotKey = nil
        }
    }

    private func notify() {
        NotificationCenter.default.post(name: RadialSettings.changed, object: self)
    }
}
