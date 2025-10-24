//
//  SUIRightClickOperationsModalView.swift
//  MacGoRightClicks
//
//   Created by Yu Dayu on 2025/8/22.
//

import SwiftUI
import Combine

struct SUIRightClickOperationsModalView: View {
    @State private var isEnabled = true
    @State private var showIcons = true
    @State private var mergeMenuItems = false
    @State private var menuItems: [MenuItem] = []
    @State private var showDeleteConfirmation = false
    @State private var selectedRowIndex: Int? = nil
    @State private var draggingItem: MenuItem?
    @State private var isDragging = false
    
    var body: some View {
        SUISecondaryPageContainer(
            title: NSLocalizedString("右键操作功能", comment: "Right-click operations"),
            description: NSLocalizedString("右键选中对象,菜单随类型动态变化,支持个性化定制各类选项", comment: "Context menu varies by type; customizable options"),
            icon: Image("rightClickSetting"),
            threeStateToggleState: calculateThreeStateToggleState(),
            onThreeStateToggle: { newState in
                toggleAllMenuItems(enabled: newState)
            }
        ) {
            VStack(spacing: 0) {
                // 表头
                TableHeader(isEnabled: $isEnabled)
                    .padding(.top, 16)
                
                // 菜单项列表（放在圆角矩形框中，带滚动）
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color("InnerFrame"))
                    
                    ScrollView {
                        VStack(spacing: 0) {
                            ForEach(menuItems, id: \.id) { item in
                                MenuItemRow(
                                    item: Binding(
                                        get: { item },
                                        set: { newValue in
                                            if let index = menuItems.firstIndex(where: { $0.id == item.id }) {
                                                menuItems[index] = newValue
                                            }
                                        }
                                    ),
                                    isSelected: selectedRowIndex == menuItems.firstIndex(where: { $0.id == item.id }),
                                    isDragging: isDragging && draggingItem?.id == item.id,
                                    onToggle: { enabled in
                                        if let index = menuItems.firstIndex(where: { $0.id == item.id }) {
                                            menuItems[index].isEnabled = enabled
                                            ContexMenuItems.saveMenuItems(menuItems)
                                        }
                                    },
                                    onDropdownChange: { selectedIndex in
                                        if let index = menuItems.firstIndex(where: { $0.id == item.id }) {
                                            menuItems[index].dropdownSelectedIndex = selectedIndex
                                            ContexMenuItems.saveMenuItems(menuItems)
                                            saveDropdownSettings(for: item, selectedIndex: selectedIndex)
                                        }
                                    },
                                    onSelect: {
                                        if let index = menuItems.firstIndex(where: { $0.id == item.id }) {
                                            selectedRowIndex = index
                                        }
                                    }
                                )
                                .onDrag {
                                    draggingItem = item
                                    isDragging = true
                                    return NSItemProvider(object: item.id.uuidString as NSString)
                                }
                                .onDrop(of: [.text], delegate: RightClickOperationsDropDelegate(
                                    item: item,
                                    items: $menuItems,
                                    draggingItem: $draggingItem,
                                    isDragging: $isDragging
                                ))
                                .onHover { isHovering in
                                    if isHovering {
                                        NSCursor.closedHand.push()
                                    } else {
                                        NSCursor.pop()
                                    }
                                }
                                
                                Rectangle()
                                    .fill(Color.primary.opacity(0.1))
                                    .frame(height: 1)
                                    .padding(.horizontal, 12)
                            }
                        }
                        .padding(.vertical, 0)
                    }
                    .padding(.horizontal, 0)
                    .padding(.top, 0)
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
        }
        .onAppear {
            loadMenuItems()
            loadSettings()
        }
        .onReceive(NotificationCenter.default.publisher(for: .languageChanged)) { _ in
            // 语言切换时重新加载菜单项以更新显示
            loadMenuItems()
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
        .overlay(
            Group {
                if showDeleteConfirmation {
                    DeleteConfirmationDialog(
                        title: NSLocalizedString("删除菜单项?", comment: ""),
                        onCancel: { showDeleteConfirmation = false },
                        onConfirm: {
                            showDeleteConfirmation = false
                            performDelete()
                        }
                    )
                    .zIndex(1000)
                }
            }
        )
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
    
    private func deleteSelectedItem() {
        guard selectedRowIndex != nil else { return }
        showDeleteConfirmation = true
    }
    
    private func performDelete() {
        guard let selectedIndex = selectedRowIndex,
              selectedIndex >= 0 && selectedIndex < menuItems.count else { return }
        
        menuItems.remove(at: selectedIndex)
        selectedRowIndex = nil
        ContexMenuItems.saveMenuItems(menuItems)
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
    
    private func calculateThreeStateToggleState() -> ThreeStateToggleState {
        let allEnabled = menuItems.allSatisfy { $0.isEnabled }
        let allDisabled = menuItems.allSatisfy { !$0.isEnabled }
        
        if allEnabled {
            return .on
        } else if allDisabled {
            return .off
        } else {
            return .mixed
        }
    }
}

// MARK: - 表头
struct TableHeader: View {
    @Binding var isEnabled: Bool
    
    var body: some View {
        HStack(spacing: 0) {
            // 启用列 - 文字左对齐
            HStack(spacing: 0) {
                Text("启用")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                
                Spacer(minLength: 0)
            }
            .frame(width: 60, alignment: .leading)
            
            // 图标列 - 文字左对齐
            Text("图标")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(width: 60, alignment: .leading)
            
            // 名称列 - 文字左对齐
            Text("菜单名称")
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
    let isSelected: Bool
    let isDragging: Bool
    let onToggle: (Bool) -> Void
    let onDropdownChange: (Int) -> Void
    let onSelect: () -> Void
    
    var body: some View {
        HStack(spacing: 0) {
            // 启用列
            Toggle("", isOn: Binding(
                get: { item.isEnabled },
                set: { onToggle($0) }
            ))
            .toggleStyle(.checkbox)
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
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isSelected ? Color.accentColor.opacity(0.2) : Color.clear)
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
        )
        .opacity(isDragging ? 0.0 : 1.0)
        .contentShape(Rectangle())
        .onTapGesture {
            onSelect()
        }
    }
}

// MARK: - 菜单项图标
struct MenuItemIcon: View {
    let icon: String?
    
    var body: some View {
        if let iconName = icon, let nsImage = NSImage(named: iconName) {
            Image(nsImage: nsImage)
                .resizable()
                .frame(width: 24, height: 24)
                .foregroundColor(.primary)
        } else {
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.gray.opacity(0.3))
                .frame(width: 24, height: 24)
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
                        let selectedIndex = item.dropdownSelectedIndex ?? 0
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
                    let selectedIndex = item.dropdownSelectedIndex ?? 0
                    // 对于删除操作：索引0="需要再次确认"，索引1="不需要再次确认"
                    // 对于剪切操作：索引0="显示"，索引1="隐藏"
                    let isChecked = selectedIndex == 0 // 第一个选项（需要再次确认/显示）缺省勾选
                    
                    Toggle("", isOn: Binding(
                        get: { isChecked },
                        set: { newValue in 
                            // 根据checkbox状态设置选中索引：true=0, false=1
                            onDropdownChange(newValue ? 0 : 1)
                        }
                    ))
                    .toggleStyle(.checkbox)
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
                    .toggleStyle(.checkbox)
                    .font(.system(size: 12))
                
                // 合并显示菜单项checkbox
                Toggle("合并显示菜单项", isOn: $mergeMenuItems)
                    .toggleStyle(.checkbox)
                    .font(.system(size: 12))
            }
            
            Spacer()
            
            // 右侧重置按钮
            Button("重置") {
                onReset()
            }
            .buttonStyle(SecondaryButtonStyle())
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 16)
    }
}

// MARK: - 自定义样式
//struct RightClickResetButtonStyle: ButtonStyle {
//    func makeBody(configuration: Configuration) -> some View {
//        HStack {
//            Text("重置")
//                .font(.system(size: 12))
//                .foregroundColor(.white)
//        }
//        .padding(.horizontal, 16)
//        .padding(.vertical, 6)
//        .background(
//            RoundedRectangle(cornerRadius: 4)
//                .fill(Color.gray.opacity(0.3))
//        )
//        .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
//        .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
//    }
//}

// MARK: - 拖拽代理
struct RightClickOperationsDropDelegate: DropDelegate {
    let item: MenuItem
    @Binding var items: [MenuItem]
    @Binding var draggingItem: MenuItem?
    @Binding var isDragging: Bool

    func dropEntered(info: DropInfo) {
        guard let draggingItem = draggingItem,
              draggingItem.id != item.id,
              let from = items.firstIndex(where: { $0.id == draggingItem.id }),
              let to = items.firstIndex(where: { $0.id == item.id }) else { return }

        print("🔄 拖拽移动: 从 \(from) 到 \(to)")
        
        withAnimation(.easeInOut(duration: 0.25)) {
            let itemToMove = items.remove(at: from)
            let newIndex = to > from ? to - 1 : to
            items.insert(itemToMove, at: newIndex)
        }
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }
    
    func dropExited(info: DropInfo) {
        // 拖拽离开时的处理，这里可以添加一些清理逻辑
    }

    func performDrop(info: DropInfo) -> Bool {
        print("✅ 拖拽完成，保存数据")
        draggingItem = nil
        isDragging = false
        ContexMenuItems.saveMenuItems(items)
        return true
    }
}

#Preview {
    SUIRightClickOperationsModalView()
        .frame(width: 542, height: 604)
}
