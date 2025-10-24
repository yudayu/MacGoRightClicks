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
    // 白名单：加入“显示隐藏文件/隐藏文件”，“新建 TXT/RTF”，“恢复原图标”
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
}

// 确保键的关联类型可用于 Set
extension MenuItemActionType: Hashable {}
extension NewFileType: Hashable {}
