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
    @State private var showMenuBarIcon = false
    @State private var enableRightClickMenu = false
    @State private var selectedLanguage = 0
    @State private var autoCheckUpdate = false
    @State private var showActivationDialog = false
    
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
                    
                    // 第二行：启用右键菜单
                    HStack {
                        Toggle("启用右键菜单", isOn: $enableRightClickMenu)
                            .toggleStyle(.checkbox)
                            .onChange(of: enableRightClickMenu) { newValue in
                                LaunchAtStartupManager.shared.setContexMenuEnable(newValue)
                            }
                        Spacer()
                    }
                }
                
                // 语言设置
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("语言:")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        VStack(alignment: .center, spacing: 2) {
                            Picker("", selection: $selectedLanguage) {
                                Text("操作系统设置").tag(0)
                                ForEach(0..<languageMapping.count, id: \.self) { index in
                                    Text(languageMapping[index].name).tag(index + 1)
                                }
                            }
                            .pickerStyle(MenuPickerStyle())
                            .frame(width: 200)
                            .onChange(of: selectedLanguage) { newValue in
                                handleLanguageChange(newValue)
                            }
                            
                            Text("选择你想要的语言")
                                .font(.system(size: 10))
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                // 更新设置
                VStack(alignment: .center, spacing: 8) {
                    HStack {
                        Text("更新:")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        Button("检查更新") {
                            checkForUpdates()
                        }
                        .buttonStyle(SecondaryButtonStyle())
                    }
                }

                
                // 软件激活
                VStack(alignment: .center, spacing: 8) {
                    HStack {
                        Text("激活软件:")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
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
                    }
                }
                
                // 权限设置
                VStack(alignment: .leading, spacing: 16) {
                    Text("权限")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.primary)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("需要开启的权限:")
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                            
                            Spacer()
                            
                            HStack(spacing: 13) {
                                Button("访达扩展") {
                                    openFinderExtensionSettings()
                                }
                                .buttonStyle(PermissionButtonStyle())
                                
                                Button("完全磁盘访问权限") {
                                    openFullDiskAccessSettings()
                                }
                                .buttonStyle(PermissionButtonStyle())
                                
                                Button("屏幕录制权限") {
                                    openScreenRecordingSettings()
                                }
                                .buttonStyle(PermissionButtonStyle())
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 20)
            
            Spacer()
        }
        .frame(width: 510, height: 345)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.regularMaterial)
        )
        .onAppear {
            loadCurrentSettings()
        }
        .overlay(
            showActivationDialog ? 
            ActivationCodeDialog(isPresented: $showActivationDialog) { email, code in
                handleActivationCode(email: email, code: code)
            } : nil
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
        
        // 加载语言设置
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           let userLanguage = sharedDefaults.string(forKey: "selectedLanguage") {
            if let index = languageMapping.firstIndex(where: { $0.code == userLanguage }) {
                selectedLanguage = index + 1
            } else {
                selectedLanguage = 0
            }
        } else {
            selectedLanguage = 0
        }
    }
    
    private func handleLanguageChange(_ newValue: Int) {
        if newValue == 0 {
            // 选择了"操作系统设置"选项
            UserDefaults.standard.removeObject(forKey: "AppleLanguages")
            UserDefaults.standard.synchronize()
            
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                sharedDefaults.removeObject(forKey: "selectedLanguage")
                sharedDefaults.synchronize()
                
                DistributedNotificationCenter.default().postNotificationName(
                    .languageChanged,
                    object: nil,
                    userInfo: nil,
                    deliverImmediately: true
                )
            }
        } else {
            // 选择了特定语言
            let adjustedIndex = newValue - 1
            let selectedLanguage = languageMapping[adjustedIndex]
            
            let languageSettings = [selectedLanguage.code]
            UserDefaults.standard.set(languageSettings, forKey: "AppleLanguages")
            UserDefaults.standard.synchronize()
            
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                sharedDefaults.set(selectedLanguage.code, forKey: "selectedLanguage")
                sharedDefaults.synchronize()
                
                DistributedNotificationCenter.default().postNotificationName(
                    .languageChanged,
                    object: nil,
                    userInfo: nil,
                    deliverImmediately: true
                )
            }
        }
    }
    
    private func checkForUpdates() {
        UpdateManager.shared.checkForUpdates()
    }
    
    private func openPurchaseView() {
        NotificationCenter.default.post(name: Notification.Name("OpenActiveView"), object: nil)
    }
    
    private func openActivationView() {
        showActivationDialog = true
    }
    
    private func handleActivationCode(email: String, code: String) {
        // 这里处理激活码验证逻辑
        print("激活码提交: 邮箱=\(email), 激活码=\(code)")
        
        // TODO: 实现激活码验证逻辑
        // 1. 验证激活码格式
        // 2. 发送到服务器验证
        // 3. 根据验证结果显示相应提示
        
        // 示例：简单的本地验证（实际应该调用服务器API）
        if !email.isEmpty && !code.isEmpty {
            // 这里可以调用 ActivationManager 或相关的激活服务
            // ActivationManager.shared.validateActivationCode(email: email, code: code)
            
            // 显示成功或失败提示
            DispatchQueue.main.async {
                // 可以显示 Toast 或 Alert 提示用户激活结果
                print("激活码验证完成")
            }
        }
    }
    
    private func openFinderExtensionSettings() {
        RightClickMenuKit.showExtensionPreferences()
    }
    
    private func openFullDiskAccessSettings() {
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
    }
    
    private func openScreenRecordingSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
            NSWorkspace.shared.open(url)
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
