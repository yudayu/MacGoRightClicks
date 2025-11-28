import Foundation
import ServiceManagement

class LaunchAtStartupManager {
    static let shared = LaunchAtStartupManager()
    
    private let launcherBundleIdentifier = "com.MacGo.RightClicks"
    
    var isEnabled: Bool {
        get {
            if #available(macOS 13.0, *) {
                return SMAppService.mainApp.status == .enabled
            } else {
                return SMLoginItemSetEnabled(launcherBundleIdentifier as CFString, true)
            }
        }
    }
    
    func setLaunchAtStartup(enabled: Bool) {
        if #available(macOS 13.0, *) {
            do {
                if enabled {
                    if SMAppService.mainApp.status == .enabled { return }
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                print("Failed to \(enabled ? "enable" : "disable") launch at startup: \(error)")
            }
        } else {
            SMLoginItemSetEnabled(launcherBundleIdentifier as CFString, enabled)
        }
    }
    
    var isContexMenuEnabled: Bool {
        get {
            guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) else { return false}
            // 如果 key 不存在，object(forKey:) 返回 nil，此时默认为 true
            return (sharedDefaults.object(forKey: UserDefaultsKeys.contexMenuEnable) as? Bool) ?? true
        }
    }
    
    @MainActor
    func setContexMenuEnable(_ enabled: Bool){
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) else { return}
        sharedDefaults.set(enabled, forKey: UserDefaultsKeys.contexMenuEnable)
        sharedDefaults.synchronize()
    }
    
    func setAppEnable(_ enabled: Bool){
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) else { return}
        sharedDefaults.set(enabled, forKey: UserDefaultsKeys.appEnable)
        sharedDefaults.synchronize()
    }
    
}
