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
            // RightFlow Menu 现在永久启用，始终返回 true
            // 注意：虽然 UserDefaults 中可能保存了此设置，但我们忽略它
            return true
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
