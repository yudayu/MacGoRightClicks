import Foundation
import Cocoa

/// 高级功能枚举
enum PremiumFeature {
    case quickLaunch
    case customRightClickMenu
    case batchFileOperations
    case advancedFileManagement
    case customShortcuts
    case themes
    case cloudSync
    case automation
    
    /// 功能名称
    var name: String {
        switch self {
        case .quickLaunch:
            return NSLocalizedString("快速启动", comment: "Feature name")
        case .customRightClickMenu:
            return NSLocalizedString("自定义右键菜单", comment: "Feature name")
        case .batchFileOperations:
            return NSLocalizedString("批量文件操作", comment: "Feature name")
        case .advancedFileManagement:
            return NSLocalizedString("高级文件管理", comment: "Feature name")
        case .customShortcuts:
            return NSLocalizedString("自定义快捷键", comment: "Feature name")
        case .themes:
            return NSLocalizedString("主题", comment: "Feature name")
        case .cloudSync:
            return NSLocalizedString("云同步", comment: "Feature name")
        case .automation:
            return NSLocalizedString("自动化", comment: "Feature name")
        }
    }
    
    /// 是否为高级功能
    var isPremium: Bool {
        switch self {
        case .quickLaunch, .customRightClickMenu:
            // 基本功能，所有用户都可以使用
            return false
        case .batchFileOperations, .advancedFileManagement, .customShortcuts, .themes, .cloudSync, .automation:
            // 高级功能，只有高级用户才能使用
            return true
        }
    }
    
    /// 功能描述
    var description: String {
        switch self {
        case .quickLaunch:
            return NSLocalizedString("快速启动您喜欢的应用和文件。", comment: "Feature description")
        case .customRightClickMenu:
            return NSLocalizedString("使用最常用的操作自定义右键菜单。", comment: "Feature description")
        case .batchFileOperations:
            return NSLocalizedString("同时对多个文件执行操作。", comment: "Feature description")
        case .advancedFileManagement:
            return NSLocalizedString("为高级用户提供的文件管理工具。", comment: "Feature description")
        case .customShortcuts:
            return NSLocalizedString("为最常用的操作创建自定义快捷键。", comment: "Feature description")
        case .themes:
            return NSLocalizedString("使用不同的主题自定义应用外观。", comment: "Feature description")
        case .cloudSync:
            return NSLocalizedString("在多个设备之间同步您的设置。", comment: "Feature description")
        case .automation:
            return NSLocalizedString("使用自定义脚本自动化重复性任务。", comment: "Feature description")
        }
    }
}

/// IAP功能检查类，用于检查用户是否有权访问高级功能
@MainActor
final class IAPFeatureCheck {
    // 单例模式
    static let shared = IAPFeatureCheck()
    
    // 私有初始化方法
    private init() {}
    
    // MARK: - 公共方法
    
    /// 检查用户是否有权访问高级功能
    func canAccessPremiumFeature(_ feature: PremiumFeature) -> Bool {
        // 如果是免费功能，则所有用户都可以访问
        if !feature.isPremium {
            return true
        }
        
        // 检查是否购买了终身会员
        if IAPManager.shared.isPurchased(productIdentifier: IAPProduct.lifetimeAccess.rawValue) {
            return true
        }
        
        // 检查是否有有效的年度订阅
        if IAPManager.shared.isPurchased(productIdentifier: IAPProduct.annualSubscription.rawValue) {
            return true
        }
        
        return false
    }
    
    /// 检查用户是否有权访问高级功能，如果没有，则显示升级提示
    func checkAccessAndPromptIfNeeded(for feature: PremiumFeature, in viewController: NSViewController) -> Bool {
        // 检查用户是否有权访问高级功能
        if canAccessPremiumFeature(feature) {
            return true
        }
        
        // 显示升级提示
        showUpgradePrompt(for: feature, in: viewController)
        return false
    }
    
    // MARK: - 私有方法
    
    /// 显示升级提示
    private func showUpgradePrompt(for feature: PremiumFeature, in viewController: NSViewController) {
        let alert = NSAlert()
        alert.messageText = NSLocalizedString("高级功能", comment: "Premium feature alert title")
        alert.informativeText = String(format: NSLocalizedString("%@是高级功能。您想要升级以访问此功能和所有其他高级功能吗？", comment: "Premium feature alert message"), feature.name)
        
        alert.addButton(withTitle: NSLocalizedString("升级", comment: "Upgrade button"))
        alert.addButton(withTitle: NSLocalizedString("取消", comment: "Cancel button"))
        
        alert.beginSheetModal(for: viewController.view.window!) { response in
            if response == .alertFirstButtonReturn {
                // 用户点击了"升级"按钮
                // 这里需要显示IAP购买界面
                // 您需要实现显示IAP购买界面的逻辑
            }
        }
    }
} 
