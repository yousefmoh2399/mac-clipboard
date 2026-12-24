import Foundation
import ServiceManagement

/// Launch at login via SMAppService (macOS 13+), the modern replacement
/// for login-item helper apps and LaunchAgents.
enum LaunchAtLogin {
    static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    @discardableResult
    static func set(_ enabled: Bool) -> Bool {
        do {
            if enabled {
                if SMAppService.mainApp.status != .enabled {
                    try SMAppService.mainApp.register()
                }
            } else {
                try SMAppService.mainApp.unregister()
            }
            return true
        } catch {
            NSLog("ClipVault launch-at-login error: \(error)")
            return false
        }
    }
}
