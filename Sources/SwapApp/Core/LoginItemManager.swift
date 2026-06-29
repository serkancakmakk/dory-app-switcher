import Foundation
import ServiceManagement

/// Manages "launch at login" using the modern `SMAppService` API (macOS 13+).
///
/// Note: `SMAppService.mainApp` requires the app to run from a proper bundle
/// (a built `.app`). When run as a bare SPM executable the calls are no-ops.
enum LoginItemManager {

    static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    @discardableResult
    static func setEnabled(_ enabled: Bool) -> Bool {
        do {
            if enabled {
                if SMAppService.mainApp.status != .enabled {
                    try SMAppService.mainApp.register()
                }
            } else {
                if SMAppService.mainApp.status == .enabled {
                    try SMAppService.mainApp.unregister()
                }
            }
            return true
        } catch {
            NSLog("SwapApp: login item toggle failed: \(error)")
            return false
        }
    }
}
