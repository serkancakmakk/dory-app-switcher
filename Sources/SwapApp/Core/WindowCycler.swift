import AppKit
import ApplicationServices

/// Cycles through a running application's windows using the Accessibility API.
///
/// Tracks the last raised window per process so successive hotkey presses move to
/// the next window in round-robin order.
final class WindowCycler {
    static let shared = WindowCycler()

    /// Index of the last raised window, keyed by process id.
    private var lastIndexByPID: [pid_t: Int] = [:]

    private init() {}

    /// Raises the next window of `app`, cycling back to the first after the last.
    /// Returns false if the AX API is unavailable or the app has no windows.
    @discardableResult
    func cycle(for app: NSRunningApplication) -> Bool {
        guard AccessibilityPermission.isTrusted else {
            _ = AccessibilityPermission.requestIfNeeded()
            return false
        }

        let pid = app.processIdentifier
        let appElement = AXUIElementCreateApplication(pid)

        var value: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(appElement, kAXWindowsAttribute as CFString, &value)
        guard result == .success, let windows = value as? [AXUIElement], !windows.isEmpty else {
            // No windows to cycle — just activate the app.
            app.activate(options: [.activateAllWindows])
            return false
        }

        let previous = lastIndexByPID[pid] ?? -1
        let target = (previous + 1) % windows.count
        lastIndexByPID[pid] = target

        let window = windows[target]
        AXUIElementPerformAction(window, kAXRaiseAction as CFString)
        AXUIElementSetAttributeValue(window, kAXMainAttribute as CFString, kCFBooleanTrue)
        app.activate(options: [.activateAllWindows])
        return true
    }

    /// Resets the cached cycle position for an app so cycling starts fresh.
    func reset(pid: pid_t) {
        lastIndexByPID[pid] = nil
    }
}
