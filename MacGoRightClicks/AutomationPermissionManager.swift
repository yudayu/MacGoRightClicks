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
    
    /// 检查是否有自动化权限
    public func hasAutomationPermission() -> Bool {
        // 尝试执行一个简单的 AppleScript 来测试权限
        let testScript = """
        tell application "System Events"
            return "test"
        end tell
        """
        
        if let script = NSAppleScript(source: testScript) {
            var error: NSDictionary?
            let result = script.executeAndReturnError(&error)
            
            if let error = error {
                logger.warning("自动化权限检查失败: \(error)")
                return false
            }
            
            if result.stringValue == "test" {
                logger.info("✅ 自动化权限已授予")
                return true
            }
        }
        
        logger.warning("❌ 自动化权限未授予")
        return false
    }
    
    /// 检查特定应用的自动化权限
    public func hasAutomationPermission(for application: String) -> Bool {
        let testScript = """
        tell application "\(application)"
            return "test"
        end tell
        """
        
        if let script = NSAppleScript(source: testScript) {
            var error: NSDictionary?
            let result = script.executeAndReturnError(&error)
            
            if let error = error {
                logger.warning("对 \(application) 的自动化权限检查失败: \(error)")
                return false
            }
            
            if result.stringValue == "test" {
                logger.info("✅ 对 \(application) 的自动化权限已授予")
                return true
            }
        }
        
        logger.warning("❌ 对 \(application) 的自动化权限未授予")
        return false
    }
    
    // MARK: - 权限请求
    
    /// 请求自动化权限（这会触发系统权限弹窗）
    public func requestAutomationPermission() {
        logger.info("🚀 开始请求自动化权限...")
        
        // 方法1：使用系统 API 直接触发权限请求
        triggerSystemPermissionRequest()
        
        // 方法2：直接尝试获取 Finder 窗口路径（这会触发权限弹窗）
        let pathScript = """
        tell application "Finder"
            if (count of windows) is not 0 then
                set theTarget to (target of front window as alias)
                POSIX path of theTarget
            else
                ""
            end if
        end tell
        """
        
        if let script = NSAppleScript(source: pathScript) {
            var error: NSDictionary?
            let result = script.executeAndReturnError(&error)
            
            if let error = error {
                logger.info("❌ 路径脚本失败: \(error)")
                // 如果路径脚本失败，尝试其他方法
                tryAlternativePermissionMethods()
            } else {
                logger.info("✅ 路径脚本成功: \(result.stringValue ?? "无结果")")
            }
        }
        
        // 方法3：尝试控制 Finder 窗口（并行执行）
        DispatchQueue.global().async {
            let windowScript = """
            tell application "Finder"
                set windowList to every window
                set windowCount to count of windowList
                return "Found " & windowCount & " windows"
            end tell
            """
            
            if let script = NSAppleScript(source: windowScript) {
                var error: NSDictionary?
                let result = script.executeAndReturnError(&error)
                
                if let error = error {
                    self.logger.info("❌ 窗口脚本失败: \(error)")
                } else {
                    self.logger.info("✅ 窗口脚本成功: \(result.stringValue ?? "无结果")")
                }
            }
        }
    }
    
    /// 强制触发权限弹窗（使用最直接的方法）
    public func forceTriggerPermissionDialog() {
        logger.info("🚀 强制触发权限弹窗...")
        
        // 方法1：使用系统 API 直接触发权限请求
        triggerSystemPermissionRequest()
        
        // 方法2：直接尝试获取 Finder 窗口路径（这会触发权限弹窗）
        let pathScript = """
        tell application "Finder"
            if (count of windows) is not 0 then
                set theTarget to (target of front window as alias)
                POSIX path of theTarget
            else
                ""
            end if
        end tell
        """
        
        if let script = NSAppleScript(source: pathScript) {
            var error: NSDictionary?
            let result = script.executeAndReturnError(&error)
            
            if let error = error {
                logger.info("❌ 路径脚本失败: \(error)")
                // 如果路径脚本失败，尝试其他方法
                tryAlternativePermissionMethods()
            } else {
                logger.info("✅ 路径脚本成功: \(result.stringValue ?? "无结果")")
            }
        }
        
        // 方法3：尝试控制 Finder 窗口（并行执行）
        DispatchQueue.global().async {
            let windowScript = """
            tell application "Finder"
                set windowList to every window
                set windowCount to count of windowList
                return "Found " & windowCount & " windows"
            end tell
            """
            
            if let script = NSAppleScript(source: windowScript) {
                var error: NSDictionary?
                let result = script.executeAndReturnError(&error)
                
                if let error = error {
                    self.logger.info("❌ 窗口脚本失败: \(error)")
                } else {
                    self.logger.info("✅ 窗口脚本成功: \(result.stringValue ?? "无结果")")
                }
            }
        }
    }
    
    /// 强制触发系统权限弹窗（最直接的方法）
    public func forceTriggerSystemPermissionDialog() {
        logger.info("🚀 强制触发系统权限弹窗...")
        
        // 立即执行多个权限请求操作
        DispatchQueue.global(qos: .userInitiated).async {
            // 并行执行多个权限请求
            let group = DispatchGroup()
            
            group.enter()
            DispatchQueue.global().async {
                self.executePermissionRequestScript()
                group.leave()
            }
            
            group.enter()
            DispatchQueue.global().async {
                self.executeWindowRequestScript()
                group.leave()
            }
            
            group.enter()
            DispatchQueue.global().async {
                self.executePathRequestScript()
                group.leave()
            }
            
            group.enter()
            DispatchQueue.global().async {
                self.executeSelectionRequestScript()
                group.leave()
            }
            
            group.wait()
            
            // 再次尝试
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                self.executePermissionRequestScript()
            }
        }
    }
    
    /// 执行权限请求脚本
    private func executePermissionRequestScript() {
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
                logger.info("❌ 权限请求脚本失败: \(error)")
            } else {
                logger.info("✅ 权限请求脚本成功: \(result.stringValue ?? "无结果")")
            }
        }
    }
    
    /// 执行窗口请求脚本
    private func executeWindowRequestScript() {
        let script = """
        tell application "Finder"
            set windowList to every window
            set windowCount to count of windowList
            return "Found " & windowCount & " windows"
        end tell
        """
        
        if let appleScript = NSAppleScript(source: script) {
            var error: NSDictionary?
            let result = appleScript.executeAndReturnError(&error)
            
            if let error = error {
                logger.info("❌ 窗口请求脚本失败: \(error)")
            } else {
                logger.info("✅ 窗口请求脚本成功: \(result.stringValue ?? "无结果")")
            }
        }
    }
    
    /// 执行路径请求脚本
    private func executePathRequestScript() {
        let script = """
        tell application "Finder"
            if (count of windows) is not 0 then
                set theTarget to (target of front window as alias)
                POSIX path of theTarget
            else
                ""
            end if
        end tell
        """
        
        if let appleScript = NSAppleScript(source: script) {
            var error: NSDictionary?
            let result = appleScript.executeAndReturnError(&error)
            
            if let error = error {
                logger.info("❌ 路径请求脚本失败: \(error)")
            } else {
                logger.info("✅ 路径请求脚本成功: \(result.stringValue ?? "无结果")")
            }
        }
    }
    
    /// 执行选择请求脚本
    private func executeSelectionRequestScript() {
        let script = """
        tell application "Finder"
            set selection to selection
            return count of selection
        end tell
        """
        
        if let appleScript = NSAppleScript(source: script) {
            var error: NSDictionary?
            let result = appleScript.executeAndReturnError(&error)
            
            if let error = error {
                logger.info("❌ 选择请求脚本失败: \(error)")
            } else {
                logger.info("✅ 选择请求脚本成功: \(result.stringValue ?? "无结果")")
            }
        }
    }
    
    /// 触发系统权限请求
    private func triggerSystemPermissionRequest() {
        logger.info("🔧 触发系统权限请求...")
        
        // 方法1：尝试获取 Finder 进程信息
        let finderApps = NSWorkspace.shared.runningApplications.filter { 
            $0.bundleIdentifier == "com.apple.finder" 
        }
        
        if let finderApp = finderApps.first {
            logger.info("📱 找到 Finder 应用，PID: \(finderApp.processIdentifier)")
            
            // 尝试访问 Finder 的窗口信息（这会触发权限弹窗）
            let finderElement = AXUIElementCreateApplication(finderApp.processIdentifier)
            var windows: CFArray?
            let result = AXUIElementCopyAttributeValues(finderElement, kAXWindowsAttribute as CFString, 0, 100, &windows)
            
            if result == .success {
                logger.info("✅ 成功访问 Finder 窗口信息")
            } else {
                logger.info("❌ 无法访问 Finder 窗口信息，错误代码: \(result.rawValue)")
            }
        } else {
            logger.warning("❌ 未找到 Finder 应用")
        }
        
        // 方法2：尝试获取 System Events 进程信息
        let systemEventsApps = NSWorkspace.shared.runningApplications.filter { 
            $0.bundleIdentifier == "com.apple.systemevents" 
        }
        
        if let systemEventsApp = systemEventsApps.first {
            logger.info("📱 找到 System Events 应用，PID: \(systemEventsApp.processIdentifier)")
            
            // 尝试访问 System Events 的窗口信息
            let systemEventsElement = AXUIElementCreateApplication(systemEventsApp.processIdentifier)
            var windows: CFArray?
            let result = AXUIElementCopyAttributeValues(systemEventsElement, kAXWindowsAttribute as CFString, 0, 100, &windows)
            
            if result == .success {
                logger.info("✅ 成功访问 System Events 窗口信息")
            } else {
                logger.info("❌ 无法访问 System Events 窗口信息，错误代码: \(result.rawValue)")
            }
        } else {
            logger.warning("❌ 未找到 System Events 应用")
        }
    }
    
    /// 尝试替代的权限请求方法
    private func tryAlternativePermissionMethods() {
        logger.info("🔄 尝试替代的权限请求方法...")
        
        // 方法1：尝试激活 Finder
        let activateScript = """
        tell application "Finder"
            activate
        end tell
        """
        
        if let script = NSAppleScript(source: activateScript) {
            var error: NSDictionary?
            let result = script.executeAndReturnError(&error)
            
            if let error = error {
                logger.info("❌ 激活 Finder 失败: \(error)")
            } else {
                logger.info("✅ 激活 Finder 成功: \(result.stringValue ?? "无结果")")
            }
        }
        
        // 方法2：尝试获取 Finder 信息
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            let infoScript = """
            tell application "Finder"
                return name
            end tell
            """
            
            if let script = NSAppleScript(source: infoScript) {
                var error: NSDictionary?
                let result = script.executeAndReturnError(&error)
                
                if let error = error {
                    self.logger.info("❌ 获取 Finder 信息失败: \(error)")
                } else {
                    self.logger.info("✅ 获取 Finder 信息成功: \(result.stringValue ?? "无结果")")
                }
            }
        }
        
        // 方法3：尝试控制 Finder 选择
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            let selectionScript = """
            tell application "Finder"
                set selection to selection
                return count of selection
            end tell
            """
            
            if let script = NSAppleScript(source: selectionScript) {
                var error: NSDictionary?
                let result = script.executeAndReturnError(&error)
                
                if let error = error {
                    self.logger.info("❌ 获取 Finder 选择失败: \(error)")
                } else {
                    self.logger.info("✅ 获取 Finder 选择成功: \(result.stringValue ?? "无结果")")
                }
            }
        }
    }
    
    /// 测试权限弹窗（最简单的方法）
    public func testPermissionDialog() {
        logger.info("🧪 测试权限弹窗...")
        
        // 使用需要高级权限的 AppleScript 来触发权限弹窗
        let advancedScript = """
        tell application "Finder"
            set frontWindow to front window
            set targetPath to POSIX path of (target of frontWindow as alias)
            return targetPath
        end tell
        """
        
        if let script = NSAppleScript(source: advancedScript) {
            var error: NSDictionary?
            let result = script.executeAndReturnError(&error)
            
            if let error = error {
                logger.info("❌ 高级脚本执行失败: \(error)")
                // 如果高级脚本失败，尝试简单脚本
                trySimpleScripts()
            } else {
                logger.info("✅ 高级脚本执行成功: \(result.stringValue ?? "无结果")")
            }
        }
    }
    
    /// 尝试简单脚本
    private func trySimpleScripts() {
        // 尝试控制 Finder 窗口
        let finderWindowScript = """
        tell application "Finder"
            set windowList to every window
            set windowCount to count of windowList
            return "Found " & windowCount & " windows"
        end tell
        """
        
        if let script = NSAppleScript(source: finderWindowScript) {
            var error: NSDictionary?
            let result = script.executeAndReturnError(&error)
            
            if let error = error {
                logger.info("❌ Finder 窗口脚本失败: \(error)")
            } else {
                logger.info("✅ Finder 窗口脚本成功: \(result.stringValue ?? "无结果")")
            }
        }
        
        // 尝试控制 System Events
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            let systemEventsScript = """
            tell application "System Events"
                set processList to every process
                set processCount to count of processList
                return "Found " & processCount & " processes"
            end tell
            """
            
            if let script = NSAppleScript(source: systemEventsScript) {
                var error: NSDictionary?
                let result = script.executeAndReturnError(&error)
                
                if let error = error {
                    self.logger.info("❌ System Events 脚本失败: \(error)")
                } else {
                    self.logger.info("✅ System Events 脚本成功: \(result.stringValue ?? "无结果")")
                }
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
    
    // MARK: - 权限状态监控
    
    /// 开始监控权限状态变化
    public func startPermissionMonitoring() {
        // 监听应用激活事件，用户从系统设置返回时可能权限已改变
        NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { _ in
            self.checkAndNotifyPermissionChange()
        }
        
        logger.info("🔍 开始监控自动化权限状态变化")
    }
    
    /// 检查并通知权限变化
    private func checkAndNotifyPermissionChange() {
        let hasPermission = hasAutomationPermission()
        
        if hasPermission {
            logger.info("✅ 自动化权限已获得")
            // 可以在这里发送通知或更新 UI
            NotificationCenter.default.post(name: .automationPermissionGranted, object: nil)
        } else {
            logger.info("❌ 自动化权限仍未获得")
            NotificationCenter.default.post(name: .automationPermissionDenied, object: nil)
        }
    }
    
    // MARK: - 权限状态轮询
    
    /// 开始权限状态轮询检测
    public func startPermissionPolling() {
        Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { _ in
            self.checkAndNotifyPermissionChange()
        }
        
        logger.info("🔍 开始自动化权限状态轮询检测")
    }
    
    /// 详细检查自动化权限状态
    public func checkDetailedAutomationPermission() -> [String: Any] {
        var results: [String: Any] = [:]
        
        // 检查 Finder 权限
        let finderScript = """
        tell application "Finder"
            return "Finder accessible"
        end tell
        """
        
        if let script = NSAppleScript(source: finderScript) {
            var error: NSDictionary?
            let result = script.executeAndReturnError(&error)
            
            if let error = error {
                results["Finder"] = ["status": "error", "message": error.description]
            } else {
                results["Finder"] = ["status": "success", "message": result.stringValue ?? "无结果"]
            }
        }
        
        // 检查 System Events 权限
        let systemEventsScript = """
        tell application "System Events"
            return "System Events accessible"
        end tell
        """
        
        if let script = NSAppleScript(source: systemEventsScript) {
            var error: NSDictionary?
            let result = script.executeAndReturnError(&error)
            
            if let error = error {
                results["System Events"] = ["status": "error", "message": error.description]
            } else {
                results["System Events"] = ["status": "success", "message": result.stringValue ?? "无结果"]
            }
        }
        
        // 检查应用是否在自动化列表中
        results["App Bundle ID"] = Bundle.main.bundleIdentifier ?? "未知"
        results["App Name"] = Bundle.main.infoDictionary?["CFBundleName"] as? String ?? "未知"
        
        return results
    }
}

// MARK: - 通知扩展

extension Notification.Name {
    static let automationPermissionGranted = Notification.Name("automationPermissionGranted")
    static let automationPermissionDenied = Notification.Name("automationPermissionDenied")
}

// MARK: - 权限检查辅助方法

extension AutomationPermissionManager {
    
    /// 检查对 Finder 的自动化权限
    public func hasFinderAutomationPermission() -> Bool {
        return hasAutomationPermission(for: "Finder")
    }
    
    /// 检查对 System Events 的自动化权限
    public func hasSystemEventsAutomationPermission() -> Bool {
        return hasAutomationPermission(for: "System Events")
    }
    
    /// 获取详细的权限状态信息
    public func getDetailedPermissionStatus() -> [String: Bool] {
        return [
            "Finder": hasFinderAutomationPermission(),
            "System Events": hasSystemEventsAutomationPermission(),
            "General": hasAutomationPermission()
        ]
    }
}