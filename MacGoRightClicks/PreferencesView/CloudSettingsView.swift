//
//  CloudSettingsView.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/2/13.
//

import SwiftUI
import Foundation

struct CloudSettingsView: View {
    @State private var isEnabled = false
    @State private var useModifierKey = false
    @State private var useMiddleClick = false
    @State private var useThreeFingerTap = false
    @State private var selectedModifierKey = 0
    @State private var showUsageGuide = false
    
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
            
            Toggle("开启", isOn: $isEnabled)
                        .toggleStyle(CheckboxToggleStyle())
                        .onChange(of: isEnabled) { newValue in
                            saveSettings()
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
                
            VStack(alignment: .leading, spacing: 12) {
                // 第一项：修饰键 + 右键点击
                HStack(spacing: 8) {
                    Toggle("按住修饰键", isOn: $useModifierKey)
                        .toggleStyle(CheckboxToggleStyle())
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
                        .toggleStyle(CheckboxToggleStyle())
                        .onChange(of: useMiddleClick) { newValue in
                            saveSettings()
                        }
                    Spacer()
                }
                
                // 第三项：触摸板三指轻拍
                HStack {
                    Toggle("触摸板上三指轻拍", isOn: $useThreeFingerTap)
                        .toggleStyle(CheckboxToggleStyle())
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
        }
    }
    
    // MARK: - 私有方法
    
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
