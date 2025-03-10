import Foundation
import Cocoa

/// IAP功能检查类，用于检查用户是否有权访问高级功能
class IAPFeatureCheck {
    // 单例模式
    static let shared = IAPFeatureCheck()
    
    // 私有初始化方法
    private init() {}
    
    // MARK: - 公共方法
    
    /// 检查用户是否有权访问高级功能
    func canAccessPremiumFeature(_ feature: PremiumFeature) -> Bool {
        // 如果用户有高级访问权限，则可以访问所有高级功能
        if IAPHelper.shared.hasPremiumAccess() {
            return true
        }
        
        // 如果是免费功能，则所有用户都可以访问
        if !feature.isPremium {
            return true
        }
        
        // 否则，用户无法访问高级功能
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
        alert.messageText = NSLocalizedString("Premium Feature", comment: "Premium feature alert title")
        alert.informativeText = String(format: NSLocalizedString("%@ is a premium feature. Would you like to upgrade to access this and all other premium features?", comment: "Premium feature alert message"), feature.name)
        
        alert.addButton(withTitle: NSLocalizedString("Upgrade", comment: "Upgrade button"))
        alert.addButton(withTitle: NSLocalizedString("Cancel", comment: "Cancel button"))
        
        alert.beginSheetModal(for: viewController.view.window!) { response in
            if response == .alertFirstButtonReturn {
                // 用户点击了"升级"按钮
//                IAPHelper.shared.showIAPWindow()
            }
        }
    }
}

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
            return NSLocalizedString("Quick Launch", comment: "Feature name")
        case .customRightClickMenu:
            return NSLocalizedString("Custom Right-Click Menu", comment: "Feature name")
        case .batchFileOperations:
            return NSLocalizedString("Batch File Operations", comment: "Feature name")
        case .advancedFileManagement:
            return NSLocalizedString("Advanced File Management", comment: "Feature name")
        case .customShortcuts:
            return NSLocalizedString("Custom Shortcuts", comment: "Feature name")
        case .themes:
            return NSLocalizedString("Themes", comment: "Feature name")
        case .cloudSync:
            return NSLocalizedString("Cloud Sync", comment: "Feature name")
        case .automation:
            return NSLocalizedString("Automation", comment: "Feature name")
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
            return NSLocalizedString("Quickly launch your favorite apps and files.", comment: "Feature description")
        case .customRightClickMenu:
            return NSLocalizedString("Customize your right-click menu with your most used actions.", comment: "Feature description")
        case .batchFileOperations:
            return NSLocalizedString("Perform operations on multiple files at once.", comment: "Feature description")
        case .advancedFileManagement:
            return NSLocalizedString("Advanced file management tools for power users.", comment: "Feature description")
        case .customShortcuts:
            return NSLocalizedString("Create custom keyboard shortcuts for your most used actions.", comment: "Feature description")
        case .themes:
            return NSLocalizedString("Customize the app's appearance with different themes.", comment: "Feature description")
        case .cloudSync:
            return NSLocalizedString("Sync your settings across multiple devices.", comment: "Feature description")
        case .automation:
            return NSLocalizedString("Automate repetitive tasks with custom scripts.", comment: "Feature description")
        }
    }
} 
