//
//  AutomationPermissionManager.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/2/13.
//

import Cocoa
import OSLog
import ApplicationServices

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
        #if APP_STORE
        // App Store 版本（沙盒环境）：使用应用名称
        return checkPermissionInSandbox(for: bundleID)
        #elseif STANDALONE
        // 独立版本（非沙盒环境）：使用 bundle identifier
        return checkPermissionStandard(for: bundleID)
        #else
        // 默认环境：使用 bundle identifier
        return checkPermissionStandard(for: bundleID)
        #endif
    }
    
    /// 沙盒环境下的权限检查（不触发弹窗）
    private func checkPermissionInSandbox(for bundleID: String) -> Bool {
        logger.info("🔍 沙盒环境：权限检查(系统API)...")
        return systemAutomationPermission(bundleID: bundleID, askIfNeeded: false)
    }
    
    /// 使用系统 API(AEDeterminePermissionToAutomateTarget) 测试/请求权限
    private func systemAutomationPermission(bundleID: String, askIfNeeded: Bool) -> Bool {
        // 构建多种目标描述符，尽量避免 procNotFound(-600)
        var targets: [NSAppleEventDescriptor] = []
        // 1) 运行中进程 PID 描述符（若 Finder 正在运行）
        if let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first {
            let pidDesc = NSAppleEventDescriptor(processIdentifier: running.processIdentifier)
            targets.append(pidDesc)
            logger.info("🔎 权限检查目标: PID=\(running.processIdentifier)")
        }
        // 2) 应用 URL 描述符（通过 bundleID 解析 URL）
        if let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            let urlDesc = NSAppleEventDescriptor(applicationURL: appURL)
            targets.append(urlDesc)
            logger.info("🔎 权限检查目标: URL=\(appURL.path)")
        }
        // 3) Bundle ID 描述符（兜底）
        let bundleDesc = NSAppleEventDescriptor(bundleIdentifier: bundleID)
        targets.append(bundleDesc)
        logger.info("🔎 权限检查目标: BundleID=\(bundleID)")

        // 使用具体事件组合，避免 -50/-600
        let eventPairs: [(AEEventClass, AEEventID, String)] = [
            (AEEventClass(kCoreEventClass), AEEventID(kAEOpenApplication), "kAEOpenApplication"),
            (AEEventClass(kCoreEventClass), AEEventID(kAEReopenApplication), "kAEReopenApplication"),
            (AEEventClass(kCoreEventClass), AEEventID(kAEOpenDocuments), "kAEOpenDocuments")
        ]

        // 依次尝试目标与事件组合
        for target in targets {
            for (cls, eid, label) in eventPairs {
                let status = AEDeterminePermissionToAutomateTarget(
                    target.aeDesc,
                    cls,
                    eid,
                    askIfNeeded
                )
                if status == noErr {
                    logger.info("✅ 系统API：对 \(bundleID) 的自动化权限已授予 (ask=\(askIfNeeded), event=\(label))")
                    return true
                }
                logger.warning("❌ 系统API：权限检查失败 status=\(status) (ask=\(askIfNeeded), event=\(label))，继续尝试…")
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
        #if APP_STORE
        // App Store 版本（沙盒环境）：使用更简单的脚本
        executeSandboxPermissionScript()
        #elseif STANDALONE
        // 独立版本（非沙盒环境）：使用标准脚本
        executeStandardPermissionScript()
        #else
        // 默认环境：使用标准脚本
        executeStandardPermissionScript()
        #endif
    }
    
    /// 沙盒环境下的权限请求（优先系统API，失败回退 AppleScript by bundle id）
    private func executeSandboxPermissionScript() {
        logger.info("🔍 沙盒环境：尝试请求自动化权限(系统API)...")
        let granted = systemAutomationPermission(bundleID: "com.apple.finder", askIfNeeded: true)
        if granted {
            return
        }
        logger.info("🔄 系统API触发失败，回退 AppleScript (by bundle id)")
        executeSimplePermissionScriptByBundleID("com.apple.finder")
    }
    
    /// 执行简单的权限请求脚本（通过 bundle identifier 指定应用，更稳妥）
    private func executeSimplePermissionScriptByBundleID(_ bundleID: String) {
        let simpleScript = """
        tell application id "\(bundleID)"
            activate
            return name
        end tell
        """
        if let appleScript = NSAppleScript(source: simpleScript) {
            var error: NSDictionary?
            let result = appleScript.executeAndReturnError(&error)
            if let error = error {
                logger.info("❌ AppleScript(by id) 触发失败: \(error)")
                openAutomationSettings()
            } else {
                logger.info("✅ AppleScript(by id) 触发成功: \(result.stringValue ?? "无结果")")
            }
        } else {
            openAutomationSettings()
        }
    }
    
    /// 非沙盒环境下的权限请求（系统API触发TCC弹窗）
    private func executeStandardPermissionScript() {
        logger.info("🔍 非沙盒：尝试请求自动化权限(系统API)...")
        let granted = systemAutomationPermission(bundleID: "com.apple.finder", askIfNeeded: true)
        if !granted {
            // 无法触发或被拒绝，则打开系统设置
            openAutomationSettings()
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
