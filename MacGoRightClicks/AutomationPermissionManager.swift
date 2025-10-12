//
//  AutomationPermissionManager.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/2/13.
//

import Cocoa
import OSLog

/// 自动化权限管理器 - 负责请求和管理 AppleScript 自动化权限
public class AutomationPermissionManager {
    public static let shared = AutomationPermissionManager()
    
    private let logger = Logger(subsystem: "com.macgo.rightclicks", category: "AutomationPermission")
    
    private init() {}
    
    // MARK: - 权限检查
    
    /// 检查是否有自动化权限（不触发权限申请弹窗）
    public func hasAutomationPermission() -> Bool {
        // 使用系统API检查权限状态，而不是AppleScript
        return checkAutomationPermissionUsingSystemAPI()
    }
    
    /// 使用系统API检查自动化权限
    private func checkAutomationPermissionUsingSystemAPI() -> Bool {
        // 检查对 Finder 的权限
        return checkAutomationPermissionForBundleID("com.apple.finder")
    }
    
    /// 检查对指定应用的自动化权限
    private func checkAutomationPermissionForBundleID(_ bundleID: String) -> Bool {
        // 检测沙盒环境
        let isSandboxed = ProcessInfo.processInfo.environment["APP_SANDBOX_CONTAINER_ID"] != nil
        
        if isSandboxed {
            // 沙盒环境：使用应用名称
            return checkPermissionInSandbox(for: bundleID)
        } else {
            // 非沙盒环境：使用 bundle identifier
            return checkPermissionStandard(for: bundleID)
        }
    }
    
    /// 沙盒环境下的权限检查
    private func checkPermissionInSandbox(for bundleID: String) -> Bool {
        logger.info("🔍 沙盒环境：权限检查...")
        
        // 在沙盒环境中，尝试使用 AppleScript 来检查权限
        return testPermissionWithSimpleScript(for: bundleID)
    }
    
    /// 使用简单脚本测试沙盒环境权限
    private func testPermissionWithSimpleScript(for bundleID: String) -> Bool {
        let appName = getAppNameFromBundleID(bundleID)
        
        // 使用最简单的 AppleScript 来测试权限
        let simpleScript = """
        tell application "\(appName)"
            return name
        end tell
        """
        
        if let appleScript = NSAppleScript(source: simpleScript) {
            var error: NSDictionary?
            let result = appleScript.executeAndReturnError(&error)
            
            if let error = error {
                if let errorNumber = error[NSAppleScript.errorNumber] as? Int {
                    logger.warning("❌ 沙盒环境：权限检查失败，错误代码: \(errorNumber)")
                    
                    switch errorNumber {
                    case -1743: // 用户取消
                        logger.info("用户取消了权限请求")
                        return false
                    case -1744: // 权限被拒绝
                        logger.info("权限被用户拒绝")
                        return false
                    case -1745: // 应用未运行
                        logger.info("目标应用未运行")
                        return false
                    case -1746: // 权限不足
                        logger.info("自动化权限不足")
                        return false
                    default:
                        logger.info("其他错误: \(errorNumber)")
                        return false
                    }
                } else {
                    logger.warning("❌ 沙盒环境：权限检查失败: \(error)")
                    return false
                }
            } else {
                logger.info("✅ 沙盒环境：权限检查成功，权限已授予")
                return true
            }
        }
        
        return false
    }
    
    
    /// 非沙盒环境下的权限检查
    private func checkPermissionStandard(for bundleID: String) -> Bool {
        let desc = NSAppleEventDescriptor(bundleIdentifier: bundleID)
        
        let status = AEDeterminePermissionToAutomateTarget(
            desc.aeDesc,
            typeWildCard,
            typeWildCard,
            false
        )
        
        if status == noErr {
            logger.info("✅ 非沙盒环境：对 \(bundleID) 的自动化权限已授予")
            return true
        } else {
            logger.warning("❌ 非沙盒环境：对 \(bundleID) 的自动化权限未授予，错误代码: \(status)")
            return false
        }
    }
    
    /// 根据 Bundle ID 获取应用名称
    private func getAppNameFromBundleID(_ bundleID: String) -> String {
        switch bundleID {
        case "com.apple.finder":
            return "Finder"
        case "com.apple.systemevents":
            return "System Events"
        default:
            return bundleID
        }
    }
    
    
    /// 检查特定应用的自动化权限（不触发权限申请弹窗）
    public func hasAutomationPermission(for application: String) -> Bool {
        // 使用系统API检查特定应用的权限状态
        return checkSpecificAppPermission(application)
    }
    
    /// 检查特定应用的权限
    private func checkSpecificAppPermission(_ application: String) -> Bool {
        // 将应用名称转换为 bundle ID
        let bundleID = getBundleID(for: application)
        return checkAutomationPermissionForBundleID(bundleID)
    }
    
    /// 获取应用的 bundle ID
    private func getBundleID(for application: String) -> String {
        switch application {
        case "Finder":
            return "com.apple.finder"
        case "System Events":
            return "com.apple.systemevents"
        default:
            // 对于其他应用，尝试通过名称查找 bundle ID
            let runningApps = NSWorkspace.shared.runningApplications.filter { 
                $0.localizedName?.lowercased() == application.lowercased()
            }
            return runningApps.first?.bundleIdentifier ?? application
        }
    }
    
    
    // MARK: - 权限请求
    
    /// 请求自动化权限（这会触发系统权限弹窗）
    public func requestAutomationPermission() {
        logger.info("🚀 开始请求自动化权限...")
        
        // 执行需要权限的 AppleScript 来触发权限申请弹窗
        executePermissionRequestScript()
    }
    
    
    /// 执行权限请求脚本
    private func executePermissionRequestScript() {
        // 检测沙盒环境
        let isSandboxed = ProcessInfo.processInfo.environment["APP_SANDBOX_CONTAINER_ID"] != nil
        
        if isSandboxed {
            // 沙盒环境：使用更简单的脚本
            executeSandboxPermissionScript()
        } else {
            // 非沙盒环境：使用标准脚本
            executeStandardPermissionScript()
        }
    }
    
    /// 沙盒环境下的权限请求脚本
    private func executeSandboxPermissionScript() {
        logger.info("🔍 沙盒环境：尝试请求自动化权限...")
        
        // 在沙盒环境中，使用简单的 AppleScript 来触发权限请求
        executeSimplePermissionScript()
    }
    
    /// 执行简单的权限请求脚本
    private func executeSimplePermissionScript() {
        let appName = getAppNameFromBundleID("com.apple.finder")
        
        let simpleScript = """
        tell application "\(appName)"
            return name
        end tell
        """
        
        if let appleScript = NSAppleScript(source: simpleScript) {
            var error: NSDictionary?
            let result = appleScript.executeAndReturnError(&error)
            
            if let error = error {
                logger.info("❌ 沙盒权限请求脚本失败: \(error)")
                // 如果失败，打开系统设置
                openAutomationSettings()
            } else {
                logger.info("✅ 沙盒权限请求脚本成功: \(result.stringValue ?? "无结果")")
            }
        }
    }
    
    /// 非沙盒环境下的权限请求脚本
    private func executeStandardPermissionScript() {
        let script = """
        tell application "Finder"
            activate
            return "Finder activated"
        end tell
        """
        
        if let appleScript = NSAppleScript(source: script) {
            var error: NSDictionary?
            let result = appleScript.executeAndReturnError(&error)
            
            if let error = error {
                logger.info("❌ 标准权限请求脚本失败: \(error)")
            } else {
                logger.info("✅ 标准权限请求脚本成功: \(result.stringValue ?? "无结果")")
            }
        }
    }
    
    
    
    // MARK: - 系统设置
    
    /// 打开系统偏好设置的自动化页面
    public func openAutomationSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation") {
            NSWorkspace.shared.open(url)
            logger.info("🔧 已打开系统偏好设置的自动化页面")
        } else {
            logger.error("❌ 无法打开系统偏好设置的自动化页面")
        }
    }
    
    /// 打开系统偏好设置的应用权限页面
    public func openAppPermissionsSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_App") {
            NSWorkspace.shared.open(url)
            logger.info("🔧 已打开系统偏好设置的应用权限页面")
        } else {
            logger.error("❌ 无法打开系统偏好设置的应用权限页面")
        }
    }
    
}

// MARK: - 权限检查辅助方法

extension AutomationPermissionManager {
    
    /// 检查对 Finder 的自动化权限
    public func hasFinderAutomationPermission() -> Bool {
        return hasAutomationPermission(for: "Finder")
    }
}
