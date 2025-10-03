//
//  CloudSettingsView.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/2/13.
//

import SwiftUI
import Foundation
import AXSwift
import ApplicationServices

// MARK: - 通知名称
extension Notification.Name {
    static let cloudMenuSettingsChanged = Notification.Name("cloudMenuSettingsChanged")
}

struct CloudSettingsView: View {
    @State private var isEnabled = false
    @State private var useModifierKey = false
    @State private var useMiddleClick = false
    @State private var useThreeFingerTap = false
    @State private var selectedModifierKey = 0
    @State private var showUsageGuide = false
    @State private var hasAutomationPermission = false
    @State private var showAutomationPermissionAlert = false
    
    // 修饰键映射
    private let modifierKeyMapping: [(code: String, name: String)] = [
        ("shift", "Shift"),
        ("command", "Command"),
        ("option", "Option"),
        ("control", "Control")
    ]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 标题
            HStack(spacing: 4) {
                Text("在iCloud、One Drive文件夹中使用右键菜单")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.primary)
                // 信息图标按钮
                Button {
                    showUsageGuide.toggle()
                } label: {
                    Image(systemName: "info.circle")
                        .foregroundColor(.secondary)
                        .font(.system(size: 14))
                }
                .buttonStyle(PlainButtonStyle())
                .popover(isPresented: $showUsageGuide) {
                    UsageGuideView()
                        .frame(width: 200, height: 42)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            
            // 启用/禁用开关
            HStack(spacing: 8) {
                Toggle("开启", isOn: $isEnabled)
                            .toggleStyle(.checkbox)
                            .onChange(of: isEnabled) { newValue in
                                if newValue {
                                    // 当开启时，检查辅助功能权限
                                    checkAccessibilityPermission { hasPermission in
                                        if hasPermission {
                                            // 有权限，保存设置
                                            saveSettings()
                                        } else {
                                            // 没有权限，重置Toggle状态
                                            DispatchQueue.main.async {
                                                isEnabled = false
                                            }
                                        }
                                    }
                                } else {
                                    // 当关闭时，直接保存设置
                                    saveSettings()
                                }
                }
                .onTapGesture {
                    // 添加点击手势，方便用户重新检查权限
                    if !isEnabled {
                        // 如果当前是关闭状态，点击时检查权限
                        checkAccessibilityPermission { hasPermission in
                            if hasPermission {
                                DispatchQueue.main.async {
                                    isEnabled = true
                                    saveSettings()
                                }
                            }
                        }
                    }
                }
                
                // 权限状态指示器 / 授权按钮
                if AXSwift.checkIsProcessTrusted() {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                            .font(.system(size: 12))
                        Text("辅助功能已授权")
                            .font(.system(size: 11))
                            .foregroundColor(.green)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.green.opacity(0.1))
                    )
                    .onTapGesture { refreshPermissionStatus() }
                } else {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle")
                            .foregroundColor(.orange)
                            .font(.system(size: 12))
                        Text("授权辅助功能")
                            .foregroundColor(.orange)
                            .font(.system(size: 11))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.orange.opacity(0.30))
                    )
                    .onTapGesture {
                        triggerSystemPermissionRequest()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                            openAccessibilitySettings()
                        }
                    }
                }
                
                // 自动化权限状态指示器 / 授权按钮
                if hasAutomationPermission {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                            .font(.system(size: 12))
                        Text("自动化已授权")
                            .font(.system(size: 11))
                            .foregroundColor(.green)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.green.opacity(0.1))
                    )
                } else {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle")
                            .foregroundColor(.orange)
                            .font(.system(size: 12))
                        Text("授权自动化")
                            .foregroundColor(.orange)
                            .font(.system(size: 11))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.orange.opacity(0.30))
                    )
                    .onTapGesture {
                        requestAutomationPermission()
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
                
            VStack(alignment: .leading, spacing: 12) {
                // 第一项：修饰键 + 右键点击
                HStack(spacing: 8) {
                    Toggle("按住修饰键", isOn: $useModifierKey)
                        .toggleStyle(.checkbox)
                        .onChange(of: useModifierKey) { newValue in
                            saveSettings()
                        }
                    
                    Picker("", selection: $selectedModifierKey) {
                        ForEach(0..<modifierKeyMapping.count, id: \.self) { index in
                            Text(modifierKeyMapping[index].name).tag(index)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                    .frame(width: 100)
                    .onChange(of: selectedModifierKey) { newValue in
                        saveSettings()
                    }
                    
                    Text("鼠标右键点击")
                        .font(.system(size: 13))
                        .foregroundColor(.primary)
                }
                
                // 第二项：鼠标中键点击
                HStack {
                    Toggle("鼠标中键点击", isOn: $useMiddleClick)
                        .toggleStyle(.checkbox)
                        .onChange(of: useMiddleClick) { newValue in
                            saveSettings()
                        }
                    Spacer()
                }
                
                // 第三项：触摸板三指轻拍
                HStack {
                    Toggle("触摸板上三指轻拍", isOn: $useThreeFingerTap)
                        .toggleStyle(.checkbox)
                        .onChange(of: useThreeFingerTap) { newValue in
                            saveSettings()
                        }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 28)
            
            Spacer()
        }
        .frame(width: 510, height: 190)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.regularMaterial)
        )
        .onAppear {
            loadCurrentSettings()
            checkAutomationPermission()
        }
        .alert("需要自动化权限", isPresented: $showAutomationPermissionAlert) {
            Button("去设置") {
                openAutomationSettings()
            }
            Button("取消", role: .cancel) { }
        } message: {
            Text("此功能需要自动化权限才能执行 AppleScript。请在系统偏好设置中允许此应用控制其他应用。")
        }
    }
    
    // MARK: - 私有方法
    
    /// 检查自动化权限
    private func checkAutomationPermission() {
        // 只检查 Finder 的自动化权限
        let finderPermission = AutomationPermissionManager.shared.hasFinderAutomationPermission()
        
        // 只有 Finder 权限才认为有完整的自动化权限
        hasAutomationPermission = finderPermission
        
        print("🔍 自动化权限状态 - Finder: \(finderPermission), 综合: \(hasAutomationPermission)")
    }
    
    /// 请求自动化权限
    private func requestAutomationPermission() {
        print("🚀 开始请求自动化权限...")
        
        // 主动执行 AppleScript 来触发权限申请
        executePermissionRequestScript()
        
        // 延迟检查权限状态
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            self.checkAutomationPermission()
            if !self.hasAutomationPermission {
                self.showAutomationPermissionAlert = true
            }
        }
    }
    
    /// 执行权限请求脚本
    private func executePermissionRequestScript() {
        print("🔧 执行权限请求脚本...")
        
        // 执行需要权限的 AppleScript 来触发系统权限弹窗
        let permissionScript = """
        tell application "Finder"
            activate
            set frontWindow to front window
            set targetPath to POSIX path of (target of frontWindow as alias)
            return targetPath
        end tell
        """
        
        if let script = NSAppleScript(source: permissionScript) {
            var error: NSDictionary?
            let result = script.executeAndReturnError(&error)
            
            if let error = error {
                print("❌ 权限请求脚本失败: \(error)")
                // 如果失败，尝试更简单的脚本
                trySimplePermissionScript()
            } else {
                print("✅ 权限请求脚本成功: \(result.stringValue ?? "无结果")")
            }
        }
    }
    
    /// 尝试简单的权限脚本
    private func trySimplePermissionScript() {
        print("🔄 尝试简单的权限脚本...")
        
        let simpleScript = """
        tell application "Finder"
            return name
        end tell
        """
        
        if let script = NSAppleScript(source: simpleScript) {
            var error: NSDictionary?
            let result = script.executeAndReturnError(&error)
            
            if let error = error {
                print("❌ 简单权限脚本失败: \(error)")
            } else {
                print("✅ 简单权限脚本成功: \(result.stringValue ?? "无结果")")
            }
        }
    }
    
    /// 打开自动化设置
    private func openAutomationSettings() {
        AutomationPermissionManager.shared.openAutomationSettings()
    }
    
    /// 检查辅助功能权限
    private func checkAccessibilityPermission(completion: @escaping (Bool) -> Void) {
        // 检查是否已经有权限
        let hasPermission = AXSwift.checkIsProcessTrusted()
        print("当前权限状态: \(hasPermission)")
        
        if hasPermission {
            completion(true)
        } else {
            // 没有权限，触发系统权限请求弹窗
            // 这会显示类似"辅助功能访问"的系统弹窗
            print("开始触发系统权限请求...")
            triggerSystemPermissionRequest()
            
            // 开始轮询检测权限状态变化
            startPermissionPolling()
            
            // 不立即显示自定义弹窗，让系统弹窗自然显示
            // 用户会在系统弹窗中选择同意或拒绝
            completion(false)
        }
    }
    
    /// 触发系统权限请求（这会将应用添加到辅助功能列表）
    private func triggerSystemPermissionRequest() {
        // 尝试多种方法来触发系统权限弹窗
        
        // 方法1：使用AXSwift直接触发权限请求弹窗
        print("尝试使用AXSwift触发权限请求...")
        let axSwiftResult = AXSwift.checkIsProcessTrusted()
        print("方法1 - AXSwift.checkIsProcessTrusted()结果: \(axSwiftResult)")
        
        // 方法2：使用系统API触发权限请求弹窗
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true]
        let trusted = AXIsProcessTrustedWithOptions(options as CFDictionary)
        print("方法2 - AXIsProcessTrustedWithOptions结果: \(trusted)")
        
        // 方法3：尝试执行需要权限的操作来触发弹窗
        let appRef = AXUIElementCreateApplication(NSRunningApplication.current.processIdentifier)
        var value: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(appRef, kAXTitleAttribute as CFString, &value)
        print("方法3 - AXUIElementCopyAttributeValue结果: \(result)")
        
        // 方法4：尝试获取系统范围的辅助功能元素
        let systemWide = AXUIElementCreateSystemWide()
        var element: AXUIElement?
        let positionResult = AXUIElementCopyElementAtPosition(systemWide, 0.0, 0.0, &element)
        print("方法4 - AXUIElementCopyElementAtPosition结果: \(positionResult)")
        
        // 方法5：尝试获取当前活跃应用的窗口
        if let frontmostApp = NSWorkspace.shared.frontmostApplication {
            let frontAppRef = AXUIElementCreateApplication(frontmostApp.processIdentifier)
            var windows: CFArray?
            let windowResult = AXUIElementCopyAttributeValues(frontAppRef, kAXWindowsAttribute as CFString, 0, 100, &windows)
            print("方法5 - 获取活跃应用窗口结果: \(windowResult)")
        }
        
        // 方法6：延迟后再次尝试，有时需要时间触发
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            print("延迟重试AXSwift权限请求...")
            let retryAxSwiftResult = AXSwift.checkIsProcessTrusted()
            print("方法6 - 延迟重试AXSwift结果: \(retryAxSwiftResult)")
        }
    }
    
    /// 打开系统偏好设置的辅助功能页面
    private func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
    
    /// 刷新权限状态
    private func refreshPermissionStatus() {
        // 重新检查权限状态
        let hasPermission = AXSwift.checkIsProcessTrusted()
        
        if hasPermission && !isEnabled {
            // 如果现在有权限了，但Toggle还是关闭状态，自动开启
            DispatchQueue.main.async {
                self.isEnabled = true
                self.saveSettings()
            }
        }
        
        // 检查自动化权限状态
        checkAutomationPermission()
        
        // 强制刷新UI
        DispatchQueue.main.async {
            // 这里可以添加UI刷新逻辑
        }
    }
    
    /// 开始权限状态轮询检测
    private func startPermissionPolling() {
        // 每2秒检查一次权限状态
        Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { _ in
            self.checkPermissionAndUpdateUI()
        }
        
        // 同时监听应用激活事件，用户从系统设置返回时可能权限已改变
        NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { _ in
            self.checkPermissionAndUpdateUI()
        }
        
        print("🔍 开始权限状态检测（轮询 + 应用激活监听）")
    }
    
    /// 检查权限并更新UI
    private func checkPermissionAndUpdateUI() {
        let hasPermission = AXSwift.checkIsProcessTrusted()
        
        DispatchQueue.main.async {
            if hasPermission && !self.isEnabled {
                // 权限已获得，自动开启Toggle
                self.isEnabled = true
                self.saveSettings()
                print("✅ 检测到权限已获得，自动开启Toggle")
                
                // 停止轮询
                self.stopPermissionPolling()
            }
            
            // 同时检查自动化权限状态
            self.checkAutomationPermission()
        }
    }
    
    /// 停止权限状态轮询
    private func stopPermissionPolling() {
        // 移除通知监听
        NotificationCenter.default.removeObserver(
            self,
            name: NSApplication.didBecomeActiveNotification,
            object: nil
        )
        
        print("🛑 停止权限状态检测")
    }
    
    private func loadCurrentSettings() {
        // 从UserDefaults加载设置
        let defaults = UserDefaults.standard
        
        isEnabled = defaults.bool(forKey: "cloudMenuEnabled")
        useModifierKey = defaults.bool(forKey: "cloudMenuUseModifierKey")
        useMiddleClick = defaults.bool(forKey: "cloudMenuUseMiddleClick")
        useThreeFingerTap = defaults.bool(forKey: "cloudMenuUseThreeFingerTap")
        selectedModifierKey = defaults.integer(forKey: "cloudMenuModifierKey")
        
        // 确保selectedModifierKey在有效范围内
        if selectedModifierKey >= modifierKeyMapping.count {
            selectedModifierKey = 0
        }
    }
    
    private func saveSettings() {
        // 保存设置到UserDefaults
        let defaults = UserDefaults.standard
        
        defaults.set(isEnabled, forKey: "cloudMenuEnabled")
        defaults.set(useModifierKey, forKey: "cloudMenuUseModifierKey")
        defaults.set(useMiddleClick, forKey: "cloudMenuUseMiddleClick")
        defaults.set(useThreeFingerTap, forKey: "cloudMenuUseThreeFingerTap")
        defaults.set(selectedModifierKey, forKey: "cloudMenuModifierKey")
        
        defaults.synchronize()
        
        // 通知 CloudHotkeyDetector 设置已改变
        NotificationCenter.default.post(name: .cloudMenuSettingsChanged, object: nil)
    }
}

// MARK: - 使用说明视图
struct UsageGuideView: View {
    var body: some View {
        Button {
            openUsageGuide()
        } label: {
            HStack(spacing: 4) {
                Text("点击此处查看如何使用")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.primary)
                
                Image(systemName: "chevron.forward")
                    .font(.system(size: 10))
                    .foregroundColor(.primary)
            }
        }
        .buttonStyle(.plain)
        .padding(16)
    }
    
    private func openUsageGuide() {
        // 打开使用说明链接
        if let url = URL(string: "https://example.com/cloud-menu-usage") {
            NSWorkspace.shared.open(url)
        }
    }
}

#Preview {
    CloudSettingsView()
        .environment(\.colorScheme, .dark)
}
