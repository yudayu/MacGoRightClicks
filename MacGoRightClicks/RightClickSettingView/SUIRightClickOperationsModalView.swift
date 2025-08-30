//
//  SUIRightClickOperationsModalView.swift
//  MacGoRightClicks
//
//   Created by Yu Dayu on 2025/8/22.
//

import SwiftUI

struct SUIRightClickOperationsModalView: View {
    @State private var isEnabled = true
    @State private var showIcons = true
    @State private var mergeMenuItems = false
    @State private var menuItems: [MenuItem] = []
    
    var body: some View {
        SUISecondaryPageContainer(
            title: "右键操作功能", 
            description: "右键选中对象，菜单随类型动态变化，支持个性化定制各类选项",
            icon: Image("rightClickSetting"),
            toggleBinding: $isEnabled
        ) {
            VStack(spacing: 0) {
                // 表头
                TableHeader(isEnabled: $isEnabled)
                    .padding(.top, 16)
                
                // 菜单项列表（放在圆角矩形框中，带滚动）
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(.regularMaterial)
                    
                    ScrollView {
                        VStack(spacing: 0) {
                            ForEach(Array(menuItems.enumerated()), id: \.offset) { index, item in
                                MenuItemRow(
                                    item: $menuItems[index],
                                    onToggle: { enabled in
                                        menuItems[index].isEnabled = enabled
                                        ContexMenuItems.saveMenuItems(menuItems)
                                    },
                                    onDropdownChange: { selectedIndex in
                                        menuItems[index].dropdownSeletedIndex = selectedIndex
                                        ContexMenuItems.saveMenuItems(menuItems)
                                        saveDropdownSettings(for: item, selectedIndex: selectedIndex)
                                    }
                                )
                                
                                // 使用自定义Rectangle实现分割线，避免Divider的空隙问题
                                if index < menuItems.count - 1 {
                                    Rectangle()
                                        .fill(Color(hex: "D9D9D914"))
                                        .frame(height: 1)
                                        .padding(.horizontal, 12)
                                }
                            }
                        }
                        .padding(.vertical, 8)
                    }
                    .padding(.horizontal, 0)
                    .padding(.vertical, 8)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                   
                // 底部控制区域
                BottomControlArea(
                    showIcons: $showIcons,
                    mergeMenuItems: $mergeMenuItems,
                    onReset: resetToDefaults
                )
                .background(Color.clear) // 移除系统背景
            }
            .background(Color.yellow.opacity(0.1)) // 调试：黄色背景
        }
        .onAppear {
            loadMenuItems()
            loadSettings()
        }
        .onChange(of: isEnabled) { newValue in
            toggleAllMenuItems(enabled: newValue)
        }
        .onChange(of: showIcons) { newValue in
            saveIconSettings(enabled: newValue)
        }
        .onChange(of: mergeMenuItems) { newValue in
            saveMergeMenuItemsSettings(enabled: newValue)
        }
    }
    
    // MARK: - 数据加载和保存
    private func loadMenuItems() {
        menuItems = ContexMenuItems.loadMenuItems()
    }
    
    private func loadSettings() {
        // 加载图标显示设置
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            showIcons = sharedDefaults.bool(forKey: UserDefaultsKeys.menuItemIconEnable)
            mergeMenuItems = sharedDefaults.bool(forKey: UserDefaultsKeys.mergeMenuItems)
        }
        
        // 设置主开关状态
        isEnabled = menuItems.allSatisfy { $0.isEnabled }
    }
    
    private func toggleAllMenuItems(enabled: Bool) {
        menuItems = menuItems.map { item in
            var newItem = item
            newItem.isEnabled = enabled
            return newItem
        }
        ContexMenuItems.saveMenuItems(menuItems)
    }
    
    private func saveIconSettings(enabled: Bool) {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(enabled, forKey: UserDefaultsKeys.menuItemIconEnable)
        }
    }
    
    private func saveMergeMenuItemsSettings(enabled: Bool) {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(enabled, forKey: UserDefaultsKeys.mergeMenuItems)
        }
    }
    
    private func resetToDefaults() {
        ContexMenuItems.resetContextMenu()
        loadMenuItems()
        loadSettings()
    }
    
    private func saveDropdownSettings(for item: MenuItem, selectedIndex: Int) {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            if item.actionType == .cut {
                sharedDefaults.set(selectedIndex, forKey: UserDefaultsKeys.cutOption)
            } else if item.actionType == .delete {
                sharedDefaults.set(selectedIndex, forKey: UserDefaultsKeys.deleteOption)
            }
            sharedDefaults.synchronize()
        }
    }
}

// MARK: - 表头
struct TableHeader: View {
    @Binding var isEnabled: Bool
    
    var body: some View {
        HStack(spacing: 0) {
            // 启用列 - 复选框左对齐
            HStack(spacing: 0) {
                Toggle("", isOn: $isEnabled)
                    .toggleStyle(RightClickCheckboxToggleStyle())
                    .labelsHidden()
                
                Spacer(minLength: 0)
            }
            .frame(width: 60, alignment: .leading)
            
            // 图标列 - 文字左对齐
            Text("图标")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(width: 60, alignment: .leading)
            
            // 名称列 - 文字左对齐
            Text("名称")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            // 选项列 - 文字左对齐
            Text("选项")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(width: 120, alignment: .leading)
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 0)
    }
}

// MARK: - 菜单项行
struct MenuItemRow: View {
    @Binding var item: MenuItem
    let onToggle: (Bool) -> Void
    let onDropdownChange: (Int) -> Void
    
    var body: some View {
        HStack(spacing: 0) {
            // 启用列
            Toggle("", isOn: Binding(
                get: { item.isEnabled },
                set: { onToggle($0) }
            ))
            .toggleStyle(RightClickCheckboxToggleStyle())
            .labelsHidden()
            .frame(width: 60, alignment: .leading)
            
            // 图标列
            MenuItemIcon(icon: item.icon)
                .frame(width: 60, alignment: .leading)
            
            // 名称列
            Text(item.title)
                .font(.system(size: 12))
                .foregroundColor(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            // 选项列
            MenuItemOptions(
                item: item,
                onDropdownChange: onDropdownChange
            )
            .frame(width: 120, alignment: .leading)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color.clear)
    }
}

// MARK: - 菜单项图标
struct MenuItemIcon: View {
    let icon: String?
    
    var body: some View {
        if let iconName = icon, let icon = NSImage(named: iconName) {
            Image(nsImage: icon)
                .resizable()
                .frame(width: 16, height: 16)
                .foregroundColor(.primary)
        } else {
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.gray.opacity(0.3))
                .frame(width: 16, height: 16)
        }
    }
}

// MARK: - 菜单项选项
struct MenuItemOptions: View {
    let item: MenuItem
    let onDropdownChange: (Int) -> Void
    
    var body: some View {
        switch item.type {
        case .withDropdown:
            if let options = item.dropdownOptions, !options.isEmpty {
                Menu {
                    ForEach(Array(options.enumerated()), id: \.offset) { index, option in
                        Button(option) {
                            onDropdownChange(index)
                        }
                    }
                } label: {
                    HStack {
                        let selectedIndex = item.dropdownSeletedIndex ?? 0
                        Text(selectedIndex < options.count ? options[selectedIndex] : "")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 8))
                            .foregroundColor(.secondary)
                    }
                }
            }
        case .withRadioButtons:
            if let options = item.dropdownOptions, !options.isEmpty {
                // 只显示一个checkbox，根据菜单项类型显示不同选项
                HStack(spacing: 6) {
                    let selectedIndex = item.dropdownSeletedIndex ?? 0
                    let isChecked = selectedIndex == 1 // 第二个选项（隐藏/需要再次确认）缺省勾选
                    
                    Toggle("", isOn: Binding(
                        get: { isChecked },
                        set: { newValue in 
                            // 根据checkbox状态设置选中索引：false=0, true=1
                            onDropdownChange(newValue ? 1 : 0)
                        }
                    ))
                    .toggleStyle(RightClickCheckboxToggleStyle())
                    .labelsHidden()
                    .scaleEffect(0.8)
                    
                    // 根据菜单项类型显示不同文字
                    if item.actionType == .cut {
                        Text("隐藏")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    } else if item.actionType == .delete {
                        Text("需要再次确认")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                }
            }
        default:
            EmptyView()
        }
    }
}

// MARK: - 底部控制区域
struct BottomControlArea: View {
    @Binding var showIcons: Bool
    @Binding var mergeMenuItems: Bool
    let onReset: () -> Void
    
    var body: some View {
        HStack {
            // 左侧两个checkbox水平排布
            HStack(spacing: 32) {
                // 显示图标checkbox
                Toggle("显示图标", isOn: $showIcons)
                    .toggleStyle(RightClickCheckboxToggleStyle())
                    .font(.system(size: 12))
                
                // 合并显示菜单项checkbox
                Toggle("合并显示菜单项", isOn: $mergeMenuItems)
                    .toggleStyle(RightClickCheckboxToggleStyle())
                    .font(.system(size: 12))
            }
            
            Spacer()
            
            // 右侧重置按钮
            Button("重置") {
                onReset()
            }
            .buttonStyle(RightClickResetButtonStyle())
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 16)
    }
}

// MARK: - 自定义样式
struct RightClickCheckboxToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            // Checkbox
            Button(action: {
                configuration.isOn.toggle()
            }) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(configuration.isOn ? Color.green : Color.clear)
                    .frame(width: 16, height: 16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 2)
                            .stroke(Color.green, lineWidth: 1)
                    )
                    .overlay(
                        Image(systemName: "checkmark")
                            .foregroundColor(configuration.isOn ? .white : .clear)
                            .font(.system(size: 10))
                    )
            }
            .buttonStyle(PlainButtonStyle())
            
            // Title 文字
            configuration.label
        }
    }
}

struct RightClickResetButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            Text("重置")
                .font(.system(size: 12))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.gray.opacity(0.3))
        )
        .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
        .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

#Preview {
    SUIRightClickOperationsModalView()
        .frame(width: 542, height: 604)
}
