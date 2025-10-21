//
//  SUIQuickMoveCopyModalView.swift
//  MacGoRightClicks
//
//  Created by Assistant on 2024.
//

import SwiftUI

struct SUIQuickMoveCopyModalView: View {
    @State private var isEnabled = true
    @State private var showIcons = true
    @State private var copyAndMoveItems: [CopyAndMoveItem] = []
    @State private var showAddMoveCopyDialog = false
    @State private var selectedRowIndex: Int? = nil
    @State private var showDeleteConfirmation = false
    @State private var draggingItem: CopyAndMoveItem?
    @State private var isDragging = false
    
    var body: some View {
        let threeStateToggleState = calculateThreeStateToggleState()
        let onThreeStateToggle: (Bool) -> Void = { newState in
            toggleAllItems(enabled: newState)
        }
        
        let contentView = VStack(spacing: 0) {
            // 表头
            QuickMoveCopyTableHeader()
                .padding(.top, 16)
            
            // 项目列表（放在圆角矩形框中，带滚动）
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color("InnerFrame"))
                
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(copyAndMoveItems, id: \.path) { item in
                            QuickMoveCopyItemRow(
                                item: Binding(
                                    get: { item },
                                    set: { newValue in
                                        if let index = copyAndMoveItems.firstIndex(where: { $0.path == item.path }) {
                                            copyAndMoveItems[index] = newValue
                                        }
                                    }
                                ),
                                isSelected: selectedRowIndex == copyAndMoveItems.firstIndex(where: { $0.path == item.path }),
                                isDragging: isDragging && draggingItem?.path == item.path,
                                onSelect: {
                                    if let index = copyAndMoveItems.firstIndex(where: { $0.path == item.path }) {
                                        selectedRowIndex = index
                                    }
                                }
                            )
                            .onDrag {
                                draggingItem = item
                                isDragging = true
                                return NSItemProvider(object: item.path as NSString)
                            }
                            .onDrop(of: [.text], delegate: CopyAndMoveDropDelegate(
                                item: item,
                                items: $copyAndMoveItems,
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
            QuickMoveCopyBottomControlArea(
                showIcons: $showIcons,
                onAddFolder: addFolder,
                onReset: resetToDefaults,
                onDelete: deleteSelectedItem
            )
            .background(Color.clear)
        }
        
        return SUISecondaryPageContainer(
            title: NSLocalizedString("快速移动/复制", comment: "Quick Move/Copy"),
            description: NSLocalizedString("便捷移动和复制文件，无需多窗口操作，支持自定义常用位置", comment: "Convenient move/copy files; no multiple windows; customizable common locations"),
            icon: Image("moveCopy"),
            threeStateToggleState: threeStateToggleState,
            onThreeStateToggle: onThreeStateToggle
        ) {
            contentView
        }
        .onAppear {
            loadCopyAndMoveItems()
            loadSettings()
        }
        .onChange(of: isEnabled) { newValue in
            toggleAllItems(enabled: newValue)
        }
        .onChange(of: showIcons) { newValue in
            saveIconSettings(enabled: newValue)
        }
        .overlay(
            Group {
                if showAddMoveCopyDialog {
                    AddMoveCopyDialog(isPresented: $showAddMoveCopyDialog) { path, name, autoSync in
                        addMoveCopyItem(path: path, name: name, autoSync: autoSync)
                    }
                }
                
                if showDeleteConfirmation {
                    DeleteConfirmationDialog(
                        title: NSLocalizedString("删除移动项?", comment: "Delete move item?"),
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
        .onChange(of: copyAndMoveItems) { _ in
            // 当项目列表发生变化时，自动保存数据
            ContexMenuItems.saveCopyAndMoveItems(copyAndMoveItems)
            
            // 检查是否有任何项目被启用，更新主开关状态
            let hasEnabledItems = copyAndMoveItems.contains { $0.isEnabled }
            updateMainToggleState(enabled: hasEnabledItems)
        }
    }
    
    // MARK: - 数据加载和保存
    private func loadCopyAndMoveItems() {
        copyAndMoveItems = ContexMenuItems.loadCopyAndMoveItems()
    }
    
    private func loadSettings() {
        // 加载图标显示设置
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            showIcons = sharedDefaults.bool(forKey: UserDefaultsKeys.copyAndMoveIconEnable)
        }
        
        // 设置主开关状态 - 检查是否有任何项目被启用
        isEnabled = copyAndMoveItems.contains { $0.isEnabled }
    }
    
    private func toggleAllItems(enabled: Bool) {
        copyAndMoveItems = copyAndMoveItems.map { item in
            var newItem = item
            newItem.isEnabled = enabled
            return newItem
        }
        ContexMenuItems.saveCopyAndMoveItems(copyAndMoveItems)
        
        // 更新主功能开关
        updateMainToggleState(enabled: enabled)
    }
    
    private func saveIconSettings(enabled: Bool) {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(enabled, forKey: UserDefaultsKeys.copyAndMoveIconEnable)
        }
    }
    
    private func updateMainToggleState(enabled: Bool) {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(enabled, forKey: UserDefaultsKeys.copyAndMoveEnable)
            sharedDefaults.synchronize()
        }
    }
    
    private func addFolder() {
        showAddMoveCopyDialog = true
    }
    
    private func addMoveCopyItem(path: String, name: String, autoSync: Bool) {
        // 获取系统文件夹图标
        let folderIcon = getSystemFolderIcon(for: path)
        
        // 创建 CopyAndMoveItem
        let newItem = CopyAndMoveItem(
            icon: folderIcon,
            title: name,
            path: path
        )
        
        // 添加到列表
        copyAndMoveItems.append(newItem)
        
        // 如果启用了自动同步，添加到快速访问列表
        if autoSync {
            syncToQuickAccess(path: path, name: name)
        }
    }
    
    private func getSystemFolderIcon(for path: String) -> String {
        // 将带波浪号的路径转换为绝对路径
        let absolutePath: String
        
        if path.hasPrefix("~/") {
            // 使用 getpwuid 获取真实的用户主目录
            if let pw = getpwuid(getuid()) {
                let homeDir = String(cString: pw.pointee.pw_dir)
                let relativePath = String(path.dropFirst(2)) // 移除 "~/"
                absolutePath = (homeDir as NSString).appendingPathComponent(relativePath)
            } else {
                absolutePath = path
                print("无法获取用户主目录")
            }
        } else {
            absolutePath = path
        }
        
        // 获取系统文件夹图标（暂时不使用，直接返回通用图标名称）
        _ = NSWorkspace.shared.icon(forFile: absolutePath)
        
        // 返回通用的文件夹图标名称
        return "folder"
    }
    
    private func syncToQuickAccess(path: String, name: String) {
        // 创建 QuickAccessItem
        let quickAccessItem = QuickAccessItem(
            icon: getSystemFolderIcon(for: path),
            title: name,
            path: path,
            type: .folder
        )
        
        // 加载现有的快速访问项目
        var existingItems = ContexMenuItems.loadQuickAccessItems()
        
        // 检查是否已存在相同路径的项目
        if !existingItems.contains(where: { $0.path == path && $0.type == .folder }) {
            existingItems.append(quickAccessItem)
            ContexMenuItems.saveQuickAccessItems(existingItems)
        }
    }
    
    private func resetToDefaults() {
        copyAndMoveItems = ContexMenuItems.defaultCopyAndMoveItems()
        ContexMenuItems.saveCopyAndMoveItems(copyAndMoveItems)
        loadSettings()
    }
    
    private func deleteSelectedItem() {
        guard selectedRowIndex != nil else { return }
        showDeleteConfirmation = true
    }
    
    private func performDelete() {
        guard let selectedIndex = selectedRowIndex,
              selectedIndex >= 0 && selectedIndex < copyAndMoveItems.count else { return }
        
        copyAndMoveItems.remove(at: selectedIndex)
        selectedRowIndex = nil
        ContexMenuItems.saveCopyAndMoveItems(copyAndMoveItems)
    }
    
    private func calculateThreeStateToggleState() -> ThreeStateToggleState {
        if copyAndMoveItems.isEmpty {
            return .off
        }
        let allEnabled = copyAndMoveItems.allSatisfy { $0.isEnabled }
        let allDisabled = copyAndMoveItems.allSatisfy { !$0.isEnabled }
        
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
struct QuickMoveCopyTableHeader: View {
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
            
            // 路径列 - 文字左对齐
            Text("路径")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(width: 200, alignment: .leading)
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 0)
    }
}

// MARK: - 项目行
struct QuickMoveCopyItemRow: View {
    @Binding var item: CopyAndMoveItem
    let isSelected: Bool
    let isDragging: Bool
    let onSelect: () -> Void
    
    var body: some View {
        HStack(spacing: 0) {
            // 启用列
            Toggle("", isOn: Binding(
                get: { item.isEnabled },
                set: { newValue in
                    item.isEnabled = newValue
                }
            ))
            .toggleStyle(.checkbox)
            .labelsHidden()
            .frame(width: 60, alignment: .leading)
            
            // 图标列
            QuickMoveCopyItemIcon(icon: item.icon, path: item.path)
                .frame(width: 60, alignment: .leading)
            
            // 名称列
            Text(item.title)
                .font(.system(size: 12))
                .foregroundColor(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            // 路径列
            Text(item.path)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(width: 200, alignment: .leading)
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

// MARK: - 项目图标
struct QuickMoveCopyItemIcon: View {
    let icon: String?
    let path: String
    
    var body: some View {
        Group {
            if let iconName = icon, !iconName.isEmpty, let icon = NSImage(named: iconName) {
                // 使用自定义图标
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 24, height: 24)
                    .foregroundColor(.primary)
            } else {
                // 获取系统文件夹图标
                let folderIcon = getSystemFolderIcon()
                Image(nsImage: folderIcon)
                    .resizable()
                    .frame(width: 24, height: 24)
                    .foregroundColor(.primary)
            }
        }
    }
    
    private func getSystemFolderIcon() -> NSImage {
        // 将带波浪号的路径转换为绝对路径
        let absolutePath: String
        
        if path.hasPrefix("~/") {
            // 使用 getpwuid 获取真实的用户主目录
            if let pw = getpwuid(getuid()) {
                let homeDir = String(cString: pw.pointee.pw_dir)
                let relativePath = String(path.dropFirst(2)) // 移除 "~/"
                absolutePath = (homeDir as NSString).appendingPathComponent(relativePath)
            } else {
                absolutePath = path
                print("无法获取用户主目录")
            }
        } else {
            absolutePath = path
        }
        
        // 获取系统文件夹图标
        return NSWorkspace.shared.icon(forFile: absolutePath)
    }
}

// MARK: - 底部控制区域
struct QuickMoveCopyBottomControlArea: View {
    @Binding var showIcons: Bool
    let onAddFolder: () -> Void
    let onReset: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        HStack {
            // 左侧：显示图标checkbox + 添加文件夹按钮
            HStack(spacing: 16) {
                // 添加文件夹按钮
                Button(action: onAddFolder) {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 10))
                        Text("添加文件夹")
                            .font(.system(size: 12))
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                
                // 显示图标checkbox
                Toggle("显示图标", isOn: $showIcons)
                    .toggleStyle(.checkbox)
                    .font(.system(size: 12))
            }
            
            Spacer()
            
            // 右侧：重置和删除按钮
            HStack(spacing: 8) {
                Button("重置") {
                    onReset()
                }
                .buttonStyle(SecondaryButtonStyle())
                
                Button("删除") {
                    onDelete()
                }
                .buttonStyle(SecondaryButtonStyle())
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 16)
    }
}

// MARK: - 按钮样式
//struct QuickMoveCopyButtonStyle: ButtonStyle {
//    func makeBody(configuration: Configuration) -> some View {
//        HStack {
//            configuration.label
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
struct CopyAndMoveDropDelegate: DropDelegate {
    let item: CopyAndMoveItem
    @Binding var items: [CopyAndMoveItem]
    @Binding var draggingItem: CopyAndMoveItem?
    @Binding var isDragging: Bool

    func dropEntered(info: DropInfo) {
        guard let draggingItem = draggingItem,
              draggingItem.path != item.path,
              let from = items.firstIndex(where: { $0.path == draggingItem.path }),
              let to = items.firstIndex(where: { $0.path == item.path }) else { return }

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
        ContexMenuItems.saveCopyAndMoveItems(items)
        return true
    }
}

#Preview {
    SUIQuickMoveCopyModalView()
        .frame(width: 542, height: 604)
}
