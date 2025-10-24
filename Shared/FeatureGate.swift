import Foundation

public enum FeatureKey: Hashable {
    case action(MenuItemActionType)
    case quickLaunch
    case quickAccess
    case newFile
    case newFileType(NewFileType)
    case screenCapture
    case duplicateFileCleanup
    case customIcon
    case customIconReset
    case openWith
    case executeScript
    case copyMove
}

public struct FeatureGate {
    // Finder Sync 扩展中使用白名单；主应用中置空（例如 iCloud 目录等场景）
    #if FINDER_SYNC
    public static let basicAllowlist: Set<FeatureKey> = [
        .action(.showHiddenFiles),
        .action(.hideFiles),
        .newFileType(.TXT),
        .newFileType(.RTF),
        .customIconReset,
        .action(.openTerminal),
        .action(.airdrop),
        .action(.fileInfo),
        .action(.sendToDesktop),
        .screenCapture,
        .duplicateFileCleanup,
        .quickAccess,
        .quickAccess,
        .openWith,
        .copyMove,
    ]
    #else
    public static let basicAllowlist: Set<FeatureKey> = []
    #endif
    
    // 规则：
    // - appEnable == true → 全部可用
    // - appEnable == false → 仅白名单可用
    public static func canUse(feature: FeatureKey) -> Bool {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) else {
            // 若无法读取共享偏好，默认放行，避免误杀
            return true
        }
        let appEnabled = sharedDefaults.bool(forKey: UserDefaultsKeys.appEnable)
        if appEnabled { return true }
        return basicAllowlist.contains(feature)
    }

    // 公共：判断试用期是否已过（不依赖主 App 专属模块）
    // 使用 Shared 的 ActivationManager 进行判定，适用于主应用与 Finder Sync
#if FINDER_SYNC
    public static func isTrialExpired() -> Bool {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) else {
            // 若无法读取共享偏好，默认放行，避免误杀
            return true
        }
        return sharedDefaults.bool(forKey: UserDefaultsKeys.appEnable)
    }
#else
    public static func isTrialExpired() -> Bool {
        return ActivationManager.shared.currentState == .trialExpired
    }
#endif
}

// 确保键的关联类型可用于 Set
extension MenuItemActionType: Hashable {}
extension NewFileType: Hashable {}
