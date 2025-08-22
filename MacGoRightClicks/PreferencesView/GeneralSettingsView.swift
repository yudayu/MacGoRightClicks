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
                            .toggleStyle(CheckboxToggleStyle())
                            .onChange(of: launchAtStartup) { newValue in
                                LaunchAtStartupManager.shared.setLaunchAtStartup(enabled: newValue)
                            }
                        Spacer()
                        
                        Toggle("显示菜单栏图标", isOn: $showMenuBarIcon)
                            .toggleStyle(CheckboxToggleStyle())
                            .onChange(of: showMenuBarIcon) { newValue in
                                StatusBarManager.shared.isEnabled = newValue
                            }
                        
                        
                    }
                    
                    // 第二行：启用右键菜单
                    HStack {
                        Toggle("启用右键菜单", isOn: $enableRightClickMenu)
                            .toggleStyle(CheckboxToggleStyle())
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
        NotificationCenter.default.post(name: Notification.Name("OpenActiveView"), object: nil)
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

// MARK: - 自定义样式

struct CheckboxToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            Image(systemName: configuration.isOn ? "checkmark.square.fill" : "square")
                .foregroundColor(configuration.isOn ? .accentColor : .secondary)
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

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 11, weight: .medium))
            .foregroundColor(.primary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color(.controlBackgroundColor))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color(.separatorColor), lineWidth: 0.5)
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct PermissionButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 11, weight: .medium))
            .foregroundColor(.primary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 5)
                    .fill(Color(.controlBackgroundColor))
                    .overlay(
                        RoundedRectangle(cornerRadius: 5)
                            .stroke(Color(.separatorColor), lineWidth: 0.5)
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

// 使用 Shared/MenuItem.swift 中已定义的通知名称和 UserDefaultsKeys

#Preview {
    GeneralSettingsView()
        .environment(\.colorScheme, .dark)
}
