//
//  GeneralSettingsView.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/2/13.
//

import SwiftUI
import Foundation
import Cocoa
//import DistributedNotificationCenter

struct GeneralSettingsView: View {
    @State private var launchAtStartup = false
    @State private var showMenuBarIcon = true
    @State private var enableRightClickMenu = false
    @State private var selectedLanguage = 0
    @State private var selectedUpdateMode = 0
    @State private var previousUpdateMode = 0 // 保存之前的选择
    @State private var autoCheckUpdate = false
    @State private var activationWindowController: ActivationCodeWindowController?
    @State private var purchaseStatus: PurchaseStatus = PurchaseManager.shared.currentStatus
    @State private var showRestartAlert = false
    
    // 语言映射
    private let languageMapping: [(code: String, name: String)] = [
        ("zh-Hans", "简体中文"),
        ("zh-Hant", "繁體中文"),
        ("en", "English"),
        ("ja", "日本語"),
        ("ko", "한국어"),
        ("fr", "Français"),
        ("ar", "العربية"),
        ("de", "Deutsch"),
        ("es", "Español"),
        ("hi", "हिन्दी"),
        ("id", "Bahasa Indonesia"),
        ("it", "Italiano"),
        ("nl", "Nederlands"),
        ("pt", "Português"),
        ("ru", "Русский"),
        ("ta", "தமிழ்"),
        ("tr", "Türkçe")
    ]
    
    // 更新模式映射
    private let updateModeMapping: [String] = [
        NSLocalizedString("自动升级", comment: "Auto update mode"),
        NSLocalizedString("手动升级", comment: "Manual update mode"), 
        NSLocalizedString("立刻检查更新", comment: "Check for updates now")
    ]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 标题
            HStack {
                Text("常规设置")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.primary)
                
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            
            // 设置内容
            VStack(alignment: .leading, spacing: 20) {
                // 启动选项
                VStack(alignment: .leading, spacing: 12) {
                    // 第一行：开机自动启动 + 显示菜单栏图标
                    HStack(spacing: 20) {
                        Toggle("开机自动启动", isOn: $launchAtStartup)
                            .toggleStyle(.checkbox)
                            .onChange(of: launchAtStartup) { newValue in
                                LaunchAtStartupManager.shared.setLaunchAtStartup(enabled: newValue)
                            }
                        Spacer()
                        
                        Toggle("显示菜单栏图标", isOn: $showMenuBarIcon)
                            .toggleStyle(.checkbox)
                            .onChange(of: showMenuBarIcon) { newValue in
                                StatusBarManager.shared.isEnabled = newValue
                            }
                        
                        
                    }
                    
                    // 注意：启用右键菜单选项已隐藏，因为该功能永久启用
                    // 第二行：启用右键菜单 - 已注释掉
//                    HStack {
//                        Toggle("启用右键菜单", isOn: $enableRightClickMenu)
//                            .toggleStyle(.checkbox)
//                            .onChange(of: enableRightClickMenu) { newValue in
//                                LaunchAtStartupManager.shared.setContexMenuEnable(newValue)
//                            }
//                        Spacer()
//                    }
                }
                
                // 语言设置
                HStack(alignment: .firstTextBaseline) {
                    Text("选择你想要的语言")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.primary)
                    
                    Spacer()
                    
                    Picker("", selection: $selectedLanguage) {
                        Text("操作系统设置").tag(0)
                        ForEach(0..<languageMapping.count, id: \.self) { index in
                            Text(languageMapping[index].name).tag(index + 1)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                    .frame(minWidth: 200, maxWidth: 200, alignment: .trailing)
                    .onChange(of: selectedLanguage) { newValue in
                        handleLanguageChange(newValue)
                    }
                }
                .padding(.top, 12)
                
                
                // 更新设置
                HStack(alignment: .firstTextBaseline) {
                    Text("更新")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.primary)
                    
                    Spacer()
                    
                    Picker("", selection: $selectedUpdateMode) {
                        ForEach(0..<updateModeMapping.count, id: \.self) { index in
                            Text(updateModeMapping[index]).tag(index)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                    .frame(minWidth: 200, maxWidth: 200, alignment: .trailing)
                    .onChange(of: selectedUpdateMode) { newValue in
                        handleUpdateModeChange(newValue)
                    }
                }
                
                
                // 软件激活
                VStack(alignment: .center, spacing: 8) {
                    HStack {
                        Text("解锁专业功能")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.primary)
                        
                        Spacer()
                        
                        Group {
                            if isPremium(purchaseStatus) {
                                Button("已经激活") {
                                    openActivationView()
                                }
                                .buttonStyle(SecondaryButtonStyle())
                            } else {
#if APP_STORE
                                Button("购买专业版") {
                                    openPurchaseView()
                                }
                                .buttonStyle(SecondaryButtonStyle())
#else
                                HStack(spacing: 8) {
                                    Button("购买激活码") {
                                        openPurchaseView()
                                    }
                                    .buttonStyle(SecondaryButtonStyle())
                                    
                                    Button("输入激活码") {
                                        openActivationView()
                                    }
                                    .buttonStyle(SecondaryButtonStyle())
                                }
#endif
                            }
                        }
                    }
                }
                
                // 权限设置
                HStack{
                    Text("需要开启的权限")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.primary)
                    
                    
                    Spacer()
                    
                    
                    Button("访达扩展") {
                        openFinderExtensionSettings()
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    
                    Button("完全磁盘访问权限") {
                        openFullDiskAccessSettings()
                    }
                   .buttonStyle(SecondaryButtonStyle())
                    
                    //                                Button("屏幕录制权限") {
                    //                                    openScreenRecordingSettings()
                    //                                }
                    //                                .buttonStyle(PermissionButtonStyle())
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 20)
            
            Spacer()
        }
        .frame(width: 510, height: 292 - 10)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color("InnerFrame"))
        )
        .onAppear {
            loadCurrentSettings()
        }
        .onReceive(NotificationCenter.default.publisher(for: PurchaseManager.purchaseStatusDidChange)) { notif in
            let status = (notif.userInfo?["status"] as? PurchaseStatus) ?? PurchaseManager.shared.currentStatus
            self.purchaseStatus = status
        }
        .overlay(
            // 自定义弹窗，无深色遮罩
            Group {
                if showRestartAlert {
                    ZStack {
                        // 透明背景，无遮罩
                        Color.clear
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .onTapGesture {
                                showRestartAlert = false
                            }
                        
                        // 弹窗内容
                        VStack(spacing: 20) {
                            Text("重启应用")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.primary)
                            
                            Text("语言设置已更改，请重启应用以使更改生效。")
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                            
                            HStack(spacing: 12) {
                                Button("稍后重启") {
                                    showRestartAlert = false
                                }
                                .buttonStyle(SecondaryButtonStyle())
                                
                                Button("现在重启") {
                                    restartApplication()
                                }
                                .buttonStyle(PrimaryButtonStyle())
                            }
                        }
                        .padding(24)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color("InnerFrame"))
                                .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 4)
                        )
                        .frame(width: 320)
                    }
                }
            }
        )
    }
    
    // MARK: - 私有方法
    
    private func loadCurrentSettings() {
        // 加载开机启动设置
        launchAtStartup = LaunchAtStartupManager.shared.isEnabled
        
        // 加载菜单栏图标设置
        showMenuBarIcon = StatusBarManager.shared.isEnabled
        
        // 加载右键菜单设置
        enableRightClickMenu = LaunchAtStartupManager.shared.isContexMenuEnabled
        
        // 加载自动更新设置
        autoCheckUpdate = UserDefaults.standard.bool(forKey: "autoUpdate")
        
        // 加载更新模式设置
        selectedUpdateMode = UserDefaults.standard.integer(forKey: "updateMode")
        previousUpdateMode = selectedUpdateMode
        
        // 加载语言设置 - 从 App Group 中读取保存的语言设置
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           let userLanguage = sharedDefaults.string(forKey: "selectedLanguage") {
            // 查找对应的语言索引
            if let index = languageMapping.firstIndex(where: { $0.code == userLanguage }) {
                selectedLanguage = index + 1
                NSLog("GeneralSettingsView: 加载保存的语言设置: \(userLanguage)")
            } else {
                // 如果找不到对应的语言，使用系统默认
                selectedLanguage = 0
                NSLog("GeneralSettingsView: 未找到语言 \(userLanguage) 的映射，使用系统默认")
            }
        } else {
            // 使用系统默认语言
            selectedLanguage = 0
            NSLog("GeneralSettingsView: 没有保存的语言设置，使用系统默认")
        }
    }
    
    private func handleLanguageChange(_ newValue: Int) {
        // 检查语言是否真的改变了
        let currentLanguage = getCurrentLanguageCode()
        let newLanguage = getLanguageCode(for: newValue)
        
        // 如果语言没有改变，不显示重启确认框
        if currentLanguage == newLanguage {
            NSLog("GeneralSettingsView: 语言设置未改变，跳过重启确认")
            return
        }
        
        if newValue == 0 {
            // 选择了"操作系统设置"选项
            NSLog("GeneralSettingsView: 用户选择使用系统默认语言")
            
            // 使用 LocalizationManager 设置系统默认语言
            LocalizationManager.shared.setLanguage("")
        
            // 清理 UserDefaults 中的语言设置
            UserDefaults.standard.removeObject(forKey: "AppleLanguages")
            UserDefaults.standard.synchronize()
            
            // 保存语言设置到 App Group
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                sharedDefaults.removeObject(forKey: "selectedLanguage")
                sharedDefaults.synchronize()
            }
            
            // 发送语言切换通知
            DistributedNotificationCenter.default().postNotificationName(
                .languageChanged,
                object: nil,
                userInfo: nil,
                deliverImmediately: true
            )
            
            // 显示重启确认弹窗
            showRestartAlert = true
            
        } else {
            // 选择了特定语言
            let adjustedIndex = newValue - 1
            let selectedLanguage = languageMapping[adjustedIndex]
            
            NSLog("GeneralSettingsView: 用户选择语言: \(selectedLanguage.name) (\(selectedLanguage.code))")
            
            // 使用 LocalizationManager 设置指定语言
            LocalizationManager.shared.setLanguage(selectedLanguage.code)
            
            // 设置 UserDefaults 中的语言设置（用于系统级语言切换）
            let languageSettings = [selectedLanguage.code]
            UserDefaults.standard.set(languageSettings, forKey: "AppleLanguages")
            UserDefaults.standard.synchronize()
            
            // 保存语言设置到 App Group
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                sharedDefaults.set(selectedLanguage.code, forKey: "selectedLanguage")
                sharedDefaults.synchronize()
            }
            
            // 发送语言切换通知
            DistributedNotificationCenter.default().postNotificationName(
                .languageChanged,
                object: nil,
                userInfo: nil,
                deliverImmediately: true
            )
            
            // 显示重启确认弹窗
            showRestartAlert = true
        }
    }
    
    private func handleUpdateModeChange(_ newValue: Int) {
        // 根据选择的模式执行相应操作
        switch newValue {
        case 0: // 自动升级
            NSLog("GeneralSettingsView: 用户选择自动升级模式")
            // 保存更新模式设置
            UserDefaults.standard.set(newValue, forKey: "updateMode")
            UserDefaults.standard.synchronize()
            previousUpdateMode = newValue
            break
        case 1: // 手动升级
            NSLog("GeneralSettingsView: 用户选择手动升级模式")
            // 保存更新模式设置
            UserDefaults.standard.set(newValue, forKey: "updateMode")
            UserDefaults.standard.synchronize()
            previousUpdateMode = newValue
            break
        case 2: // 立刻检查更新
            NSLog("GeneralSettingsView: 用户选择立刻检查更新")
            // 执行检查更新操作
            checkForUpdates()
            // 恢复到之前的选择
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                selectedUpdateMode = previousUpdateMode
            }
            break
        default:
            break
        }
    }
    
    private func checkForUpdates() {
        // 通过通知显示更新窗口，由 AppDelegate 统一处理
        NotificationCenter.default.post(name: Notification.Name("ShowUpdateWindow"), object: nil)
    }
    
    private func openPurchaseView() {
#if APP_STORE
        NotificationCenter.default.post(name: .showIAPPurchaseView, object: nil)
#else
        if let url = URL(string: "https://www.macgopro.com/rightflow/buy") {
            NSWorkspace.shared.open(url)
        }
#endif
    }
    
    private func openActivationView() {
#if APP_STORE
        NotificationCenter.default.post(name: .showIAPPurchaseView, object: nil)
#else
        NotificationCenter.default.post(name: .showActiveView, object: nil)
#endif
    }
    
    private func handleActivationCode(email: String, code: String) {
        // 验证输入
        guard !email.isEmpty && !code.isEmpty else {
            showAlert(title: "输入错误", message: "请填写完整的邮箱和激活码")
            return
        }
        
        // 验证邮箱格式
        guard isValidEmail(email) else {
            showAlert(title: "邮箱格式错误", message: "请输入有效的邮箱地址")
            return
        }
        
        // 调用网络服务进行激活
        NetworkService.shared.activateProduct(code: code, email: email) { success, message in
            DispatchQueue.main.async {
                if success {
                    // 激活成功
                    showAlert(title: "激活成功", message: "软件已成功激活，感谢您的支持！")
                    // 刷新界面状态（如果需要）
                    loadCurrentSettings()
                } else {
                    // 激活失败
                    showAlert(title: "激活失败", message: message)
                }
            }
        }
    }
    
    // 验证邮箱格式
    private func isValidEmail(_ email: String) -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: email)
    }
    
    // 显示提示对话框
    private func showAlert(title: String, message: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.alertStyle = title.contains("成功") ? .informational : .warning
        alert.addButton(withTitle: "确定")
        alert.runModal()
    }
    
    private func openFinderExtensionSettings() {
        let currentVersion = ProcessInfo.processInfo.operatingSystemVersion
        
        // 仅在 macOS 15.0-15.1 需要通过命令行设置
        if currentVersion.majorVersion == 15 && currentVersion.minorVersion < 2 {
            // macOS 15.0-15.1，需要命令行启用
            // 复制命令到剪贴板
            let pasteboard = NSPasteboard.general
            pasteboard.clearContents()
            pasteboard.setString("pluginkit -e 'use' -i com.MacGo.RightClicks.FinderSyncExt;killall Finder", forType: .string)
            
            // 打开终端
            let task = Process()
            task.launchPath = "/usr/bin/open"
            task.arguments = ["-a", "Terminal"]
            try? task.run()
        } else {
            // 其他所有版本，打开系统设置
            RightClickMenuKit.showExtensionPreferences()
        }
    }
    
    private func openFullDiskAccessSettings() {
#if APP_STORE
        // APP_STORE 版本：临时测试 - 显示 EnableFinderSyncGuidePanel
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            FullDiskAccessGuidePanel.show()
        }
#else
        // STANDALONE 版本：保持原有逻辑，直接打开系统设置
        let osVersion = ProcessInfo.processInfo.operatingSystemVersion
        if osVersion.majorVersion >= 13 {
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
                NSWorkspace.shared.open(url)
            }
        } else {
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy") {
                NSWorkspace.shared.open(url)
            }
        }
#endif
    }
    
    private func openScreenRecordingSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
            NSWorkspace.shared.open(url)
        }
    }
    
    // MARK: - 语言检查辅助方法
    
    private func getCurrentLanguageCode() -> String {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           let userLanguage = sharedDefaults.string(forKey: "selectedLanguage") {
            return userLanguage
        }
        return "" // 系统默认语言
    }
    
    private func getLanguageCode(for index: Int) -> String {
        if index == 0 {
            return "" // 系统默认语言
        } else {
            let adjustedIndex = index - 1
            return languageMapping[adjustedIndex].code
        }
    }
    
    // MARK: - 应用重启功能
    
    private func restartApplication() {
        NSLog("GeneralSettingsView: 开始重启应用")
        
        // 获取当前应用的路径
        let appPath = Bundle.main.bundlePath
        
#if APP_STORE
        // APP_STORE 版本（沙盒环境）：使用脚本方式重启，脚本保存在 App Group 目录
        NSLog("GeneralSettingsView: APP_STORE 版本，使用脚本重启（保存在 App Group 目录）")
        
        // 获取 App Group 目录
        guard let appGroupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: UserDefaultsKeys.appGroup) else {
            NSLog("GeneralSettingsView: 无法获取 App Group 目录")
            return
        }
        
        // 创建重启脚本
        let script = """
        #!/bin/bash
        sleep 1
        open "\(appPath)"
        """
        
        // 将脚本写入 App Group 目录
        let scriptPath = appGroupURL.appendingPathComponent("restart_app.sh")
        do {
            try script.write(toFile: scriptPath.path, atomically: true, encoding: .utf8)
            
            // 设置脚本执行权限
            let process = Process()
            process.launchPath = "/bin/chmod"
            process.arguments = ["+x", scriptPath.path]
            process.launch()
            process.waitUntilExit()
            
            // 执行重启脚本
            let restartProcess = Process()
            restartProcess.launchPath = "/bin/bash"
            restartProcess.arguments = [scriptPath.path]
            restartProcess.launch()
            
            // 退出当前应用
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                NSApplication.shared.terminate(nil)
            }
            
        } catch {
            NSLog("GeneralSettingsView: 重启脚本创建失败: \(error)")
        }
#else
        // 非 APP_STORE 版本：使用脚本方式重启
        NSLog("GeneralSettingsView: 非 APP_STORE 版本，使用脚本重启")
        
        // 创建重启脚本
        let script = """
        #!/bin/bash
        sleep 1
        open "\(appPath)"
        """
        
        // 将脚本写入临时文件
        let tempScriptPath = "/tmp/restart_app.sh"
        do {
            try script.write(toFile: tempScriptPath, atomically: true, encoding: .utf8)
            
            // 设置脚本执行权限
            let process = Process()
            process.launchPath = "/bin/chmod"
            process.arguments = ["+x", tempScriptPath]
            process.launch()
            process.waitUntilExit()
            
            // 执行重启脚本
            let restartProcess = Process()
            restartProcess.launchPath = "/bin/bash"
            restartProcess.arguments = [tempScriptPath]
            restartProcess.launch()
            
            // 退出当前应用
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                NSApplication.shared.terminate(nil)
            }
            
        } catch {
            NSLog("GeneralSettingsView: 重启脚本创建失败: \(error)")
        }
#endif
    }
    
    // MARK: - 测试 LocalizationManager 功能
    
    private func testLocalizationManager() {
        NSLog("=== LocalizationManager 功能测试 ===")
        
        // 测试本地化字符串
        let testKey = "查找所有重复文件"
        let localizedString = LocalizationManager.shared.localizedString(testKey, comment: "")
        NSLog("测试本地化字符串 '\(testKey)': '\(localizedString)'")
        
        // 测试设置语言
        LocalizationManager.shared.setLanguage("en")
        let englishString = LocalizationManager.shared.localizedString(testKey, comment: "")
        NSLog("英文版本: '\(englishString)'")
        
        // 恢复中文
        LocalizationManager.shared.setLanguage("zh-Hans")
        let chineseString = LocalizationManager.shared.localizedString(testKey, comment: "")
        NSLog("中文版本: '\(chineseString)'")
        
        NSLog("=== LocalizationManager 功能测试完成 ===")
    }
    
}

// MARK: - 状态展示
extension GeneralSettingsView {
    private func isPremium(_ status: PurchaseStatus) -> Bool {
        status == .lifetime || status == .activeSubscription || status == .activeOneYear
    }
    
    private func statusText(for status: PurchaseStatus) -> String {
        switch status {
        case .lifetime:
            return "已购买：终身会员"
        case .activeSubscription:
            return "订阅有效"
        case .activeOneYear:
            return "会员有效（1年）"
        case .expiredSubscription:
            return "订阅已过期"
        case .expiredTrial:
            return "试用已过期"
        case .never:
            return "试用期内"
        }
    }
}

// MARK: - 自定义样式（按钮样式已迁移至 Shared/ButtonStyles.swift）

struct CheckboxToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            Image(systemName: configuration.isOn ? "checkmark.square.fill" : "square")
                .foregroundColor(configuration.isOn ? Color("AccentColor") : .secondary)
                .font(.system(size: 16))
                .onTapGesture {
                    configuration.isOn.toggle()
                }
            
            configuration.label
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.primary)
        }
    }
}

// SecondaryButtonStyle 与 PermissionButtonStyle 定义现位于 Shared/ButtonStyles.swift

// 使用 Shared/MenuItem.swift 中已定义的通知名称和 UserDefaultsKeys

#Preview {
    GeneralSettingsView()
        .environment(\.colorScheme, .dark)
}
