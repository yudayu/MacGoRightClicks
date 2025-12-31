//
//  SUIAccessFolderWebModalView.swift
//  MacGoRightClicks
//
//   Created by Yu Dayu on 2025/8/22.
//

import SwiftUI
import AppKit

struct SUIAccessFolderWebModalView: View {
    @State private var isEnabled = true
    @State private var showIcons = false
    @State private var quickAccessItems: [QuickAccessItem] = []
    @State private var selectedRowIndex: Int? = nil
    @State private var showAddWebDialog = false
    @State private var showAddFolderDialog = false
    @State private var showDeleteConfirmation = false
    @State private var draggingItem: QuickAccessItem?
    @State private var isDragging = false
    
    var body: some View {
        SUISecondaryPageContainer(
            title: NSLocalizedString("访问文件夹/网页", comment: "Access Folders / Web"),
            description: NSLocalizedString("快速访问常用文件夹和网址，支持自定义配置，提升访问效率", comment: "Quickly access folders and URLs; customizable; improve efficiency"),
            icon: Image("quickAccessLink"),
            toggleBinding: $isEnabled,
            threeStateToggleState: calculateThreeStateToggleState(),
            onThreeStateToggle: { newState in
                toggleAllItems(newState)
            }
        ) {
            VStack(spacing: 8) {
                // 表头
                AccessFolderWebTableHeader()
                    .padding(.top, 16)
                
                // 文件夹列表
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color("InnerFrame"))
                    
                    if getFolderItems().isEmpty {
                        Text("暂无文件夹")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        ScrollView {
                            VStack(spacing: 0) {
                                ForEach(getFolderItems(), id: \.path) { item in
                                    let globalIndex = getGlobalIndex(for: item)
                                    AccessFolderWebItemRow(
                                        item: Binding(
                                            get: { item },
                                            set: { newValue in
                                                if let index = quickAccessItems.firstIndex(where: { $0.path == item.path && $0.type == item.type }) {
                                                    quickAccessItems[index] = newValue
                                                }
                                            }
                                        ),
                                        isSelected: selectedRowIndex == globalIndex,
                                        isDragging: isDragging && draggingItem?.path == item.path && draggingItem?.type == item.type,
                                        onToggle: { enabled in
                                            if let index = quickAccessItems.firstIndex(where: { $0.path == item.path && $0.type == item.type }) {
                                                quickAccessItems[index].isEnabled = enabled
                                            }
                                        },
                                        onSelect: {
                                            selectedRowIndex = globalIndex
                                        }
                                    )
                                    .onDrag {
                                        draggingItem = item
                                        isDragging = true
                                        return NSItemProvider(object: "\(item.path)_\(item.type.rawValue)" as NSString)
                                    }
                                    .onDrop(of: [.text], delegate: QuickAccessDropDelegate(
                                        item: item,
                                        items: $quickAccessItems,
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
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 0)
                
                // 网页列表
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color("InnerFrame"))
                    
                    if getWebItems().isEmpty {
                        Text("暂无网页")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        ScrollView {
                            VStack(spacing: 0) {
                                ForEach(getWebItems(), id: \.path) { item in
                                    let globalIndex = getGlobalIndex(for: item)
                                    AccessFolderWebItemRow(
                                        item: Binding(
                                            get: { item },
                                            set: { newValue in
                                                if let index = quickAccessItems.firstIndex(where: { $0.path == item.path && $0.type == item.type }) {
                                                    quickAccessItems[index] = newValue
                                                }
                                            }
                                        ),
                                        isSelected: selectedRowIndex == globalIndex,
                                        isDragging: isDragging && draggingItem?.path == item.path && draggingItem?.type == item.type,
                                        onToggle: { enabled in
                                            if let index = quickAccessItems.firstIndex(where: { $0.path == item.path && $0.type == item.type }) {
                                                quickAccessItems[index].isEnabled = enabled
                                            }
                                        },
                                        onSelect: {
                                            selectedRowIndex = globalIndex
                                        }
                                    )
                                    .onDrag {
                                        draggingItem = item
                                        isDragging = true
                                        return NSItemProvider(object: "\(item.path)_\(item.type.rawValue)" as NSString)
                                    }
                                    .onDrop(of: [.text], delegate: QuickAccessDropDelegate(
                                        item: item,
                                        items: $quickAccessItems,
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
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                
                // 底部控制区域
                AccessFolderWebBottomControlArea(
                    showIcons: $showIcons,
                    onAddFolder: addFolder,
                    onAddWeb: addWeb,
                    onReset: resetToDefaults,
                    onDelete: deleteSelectedItem
                )
                .background(Color.clear)
            }
        }
        .overlay(
            Group {
                if showAddWebDialog {
                    AddWebDialog(isPresented: $showAddWebDialog) { url, name in
                        addWebItem(url: url, name: name)
                    }
                }
                
                if showAddFolderDialog {
                    AddFolderDialog(isPresented: $showAddFolderDialog) { path, name, autoSync in
                        addFolderItem(path: path, name: name, autoSync: autoSync)
                    }
                }
                
                if showDeleteConfirmation {
                    DeleteConfirmationDialog(
                        title: NSLocalizedString("删除访问项?", comment: ""),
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
        .onAppear {
            loadSettings()
        }
        .onChange(of: quickAccessItems) { _ in
            saveSettings()
        }
    }
    
    // MARK: - 私有方法
    
    private func calculateThreeStateToggleState() -> ThreeStateToggleState {
        if quickAccessItems.isEmpty {
            return .off
        } else if quickAccessItems.allSatisfy({ $0.isEnabled }) {
            return .on
        } else if quickAccessItems.allSatisfy({ !$0.isEnabled }) {
            return .off
        } else {
            return .mixed
        }
    }
    
    private func toggleAllItems(_ enabled: Bool) {
        for index in quickAccessItems.indices {
            quickAccessItems[index].isEnabled = enabled
        }
        isEnabled = enabled
    }
    
    private func loadSettings() {
        quickAccessItems = ContexMenuItems.loadQuickAccessItems()
        
        // 加载显示图标设置
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            showIcons = sharedDefaults.bool(forKey: UserDefaultsKeys.quickAccessIconEnable)
        }
        
        // 计算启用状态
        isEnabled = !quickAccessItems.isEmpty && quickAccessItems.allSatisfy { $0.isEnabled }
    }
    
    private func saveSettings() {
        ContexMenuItems.saveQuickAccessItems(quickAccessItems)
        
        // 保存显示图标设置
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(showIcons, forKey: UserDefaultsKeys.quickAccessIconEnable)
        }
    }
    
    private func getFolderItems() -> [QuickAccessItem] {
        return quickAccessItems.filter { $0.type == .folder }
    }
    
    private func getWebItems() -> [QuickAccessItem] {
        return quickAccessItems.filter { $0.type == .webLink }
    }
    
    private func getGlobalIndex(for item: QuickAccessItem) -> Int {
        return quickAccessItems.firstIndex(where: { $0.path == item.path && $0.type == item.type }) ?? 0
    }
    
    private func addFolder() {
        // 首先检查试用期是否已过
        if FeatureGate.isTrialExpired() {
            // 如果试用期已过，异步显示试用提醒面板，避免阻塞界面
            DispatchQueue.main.async {
                TrialReminderPanel.show {}
            }
            return
        }
        
        showAddFolderDialog = true
    }
    
    private func addFolderItem(path: String, name: String, autoSync: Bool) {
        // 使用 QuickAccessItem(path:) 初始化方法，它会自动获取系统文件夹图标
        var newItem = QuickAccessItem(path: path)
        // 更新用户自定义的名称
        newItem.title = name
        
        // 找到第一个类型为 .webLink 的项的索引
        if let webLinkIndex = quickAccessItems.firstIndex(where: { $0.type == .webLink }) {
            // 在该索引之前插入 newItem
            quickAccessItems.insert(newItem, at: webLinkIndex)
        } else {
            // 如果没有找到 .webLink 类型的项，则直接添加到末尾
            quickAccessItems.append(newItem)
        }
        
        // 如果启用了自动同步，添加到快速移动/复制列表
        if autoSync {
            syncToQuickMoveCopy(path: path, name: name)
        }
        
        // 更新UI
        DispatchQueue.main.async {
            selectedRowIndex = getGlobalIndex(for: newItem)
        }
    }
    
    private func syncToQuickMoveCopy(path: String, name: String) {
        // 将路径转换为绝对路径
        let absolutePath: String
        if path.hasPrefix("~/") {
            if let pw = getpwuid(getuid()) {
                let homeDir = String(cString: pw.pointee.pw_dir)
                let relativePath = String(path.dropFirst(2))
                absolutePath = (homeDir as NSString).appendingPathComponent(relativePath)
            } else {
                absolutePath = path
            }
        } else {
            absolutePath = path
        }
        
        // 获取系统文件夹图标并保存到沙盒
        let folderIcon = NSWorkspace.shared.icon(forFile: absolutePath)
        let resizedIcon = ContexMenuItems.resizeIcon(folderIcon, to: NSSize(width: 64, height: 64))
        let iconPath = ContexMenuItems.saveIconToSandbox(resizedIcon, withName: name)
        
        // 创建 CopyAndMoveItem，使用用户自定义的名称和系统文件夹图标
        let copyAndMoveItem = CopyAndMoveItem(
            icon: iconPath,
            title: name,
            path: path
        )
        
        // 加载现有的快速移动/复制项目
        var existingItems = ContexMenuItems.loadCopyAndMoveItems()
        
        // 检查是否已存在相同路径的项目
        if !existingItems.contains(where: { $0.path == path }) {
            existingItems.append(copyAndMoveItem)
            ContexMenuItems.saveCopyAndMoveItems(existingItems)
        }
    }
    
    private func addWeb() {
        // 首先检查试用期是否已过
        if FeatureGate.isTrialExpired() {
            // 如果试用期已过，异步显示试用提醒面板，避免阻塞界面
            DispatchQueue.main.async {
                TrialReminderPanel.show {}
            }
            return
        }
        
        showAddWebDialog = true
    }
    
    private func addWebItem(url: String, name: String) {
        // 如果 URL 没有包含 http:// 或 https://，自动添加 https://
        var finalUrl = url.trimmingCharacters(in: .whitespacesAndNewlines)
        if !finalUrl.isEmpty {
            let lowercased = finalUrl.lowercased()
            if !lowercased.hasPrefix("http://") && !lowercased.hasPrefix("https://") {
                finalUrl = "https://\(finalUrl)"
            }
        }
        
        let newItem = QuickAccessItem(icon: "globe", title: name, path: finalUrl, type: .webLink)
        quickAccessItems.append(newItem)
        
        // 更新UI
        DispatchQueue.main.async {
            selectedRowIndex = getGlobalIndex(for: newItem)
        }
    }
    
    private func resetToDefaults() {
        quickAccessItems = ContexMenuItems.defaultQuickAccessItems()
        isEnabled = true
    }
    
    private func deleteSelectedItem() {
        guard selectedRowIndex != nil else { return }
        showDeleteConfirmation = true
    }
    
    private func performDelete() {
        guard let selectedIndex = selectedRowIndex,
              selectedIndex >= 0 && selectedIndex < quickAccessItems.count else { return }
        
        quickAccessItems.remove(at: selectedIndex)
        selectedRowIndex = nil
    }
}

// MARK: - 表头
struct AccessFolderWebTableHeader: View {
    var body: some View {
        HStack(spacing: 0) {
            // 启用列
            Text("启用")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(width: 60, alignment: .leading)
            
            // 图标列
            Text("图标")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(width: 60, alignment: .leading)
            
            // 名称列
            Text("菜单名称")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            // 路径列
            Text("路径")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 0)
    }
}

// MARK: - 访问项目行
struct AccessFolderWebItemRow: View {
    @Binding var item: QuickAccessItem
    let isSelected: Bool
    let isDragging: Bool
    let onToggle: (Bool) -> Void
    let onSelect: () -> Void
    
    var body: some View {
        HStack(spacing: 0) {
            // 启用 checkbox
            Toggle("", isOn: Binding(
                get: { item.isEnabled },
                set: { newValue in
                    item.isEnabled = newValue
                    onToggle(newValue)
                }
            ))
            .toggleStyle(.checkbox)
            .labelsHidden()
            .frame(width: 60, alignment: .leading)
            
            // 图标
            AccessFolderWebItemIcon(item: item)
                .frame(width: 60, alignment: .leading)
            
            // 名称
            Text(item.title)
                .font(.system(size: 12))
                .foregroundColor(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            // 路径
            Text(abbreviatedPath(item.path))
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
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
    
    private func abbreviatedPath(_ path: String) -> String {
        // 获取用户主目录
        let homeDirectory = FileManager.default.homeDirectoryForCurrentUser.path
        
        // 如果路径以用户主目录开头，用 ~ 替代
        if path.hasPrefix(homeDirectory) {
            let relativePath = String(path.dropFirst(homeDirectory.count))
            return "~\(relativePath)"
        }
        
        // 对于其他路径，如果太长则截断显示
        if path.count > 30 {
            let components = path.components(separatedBy: "/")
            if components.count > 3 {
                // 显示最后两个组件
                let lastTwo = components.suffix(2).joined(separator: "/")
                return ".../\(lastTwo)"
            }
        }
        
        return path
    }
}

// MARK: - 访问项目图标
struct AccessFolderWebItemIcon: View {
    let item: QuickAccessItem
    
    var body: some View {
        Group {
            if item.type == .folder {
                // 获取系统文件夹图标
                let folderIcon = getSystemFolderIcon()
                Image(nsImage: folderIcon)
                    .resizable()
                    .frame(width: 24, height: 24)
                    .foregroundColor(.primary)
            } else {
                // 网页图标使用系统图标
                Image(systemName: "globe")
                    .font(.system(size: 16))
                    .foregroundColor(.primary)
                    .frame(width: 24, height: 24)
            }
        }
    }
    
    private func getSystemFolderIcon() -> NSImage {
        // 将带波浪号的路径转换为绝对路径
        let absolutePath: String
        
        if item.path.hasPrefix("~/") {
            // 使用 getpwuid 获取真实的用户主目录
            if let pw = getpwuid(getuid()) {
                let homeDir = String(cString: pw.pointee.pw_dir)
                let relativePath = String(item.path.dropFirst(2)) // 移除 "~/"
                absolutePath = (homeDir as NSString).appendingPathComponent(relativePath)
            } else {
                absolutePath = item.path
                print("无法获取用户主目录")
            }
        } else {
            absolutePath = item.path
        }
        
        // 获取系统文件夹图标
        return NSWorkspace.shared.icon(forFile: absolutePath)
    }
}

// MARK: - 底部控制区域
struct AccessFolderWebBottomControlArea: View {
    @Binding var showIcons: Bool
    let onAddFolder: () -> Void
    let onAddWeb: () -> Void
    let onReset: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        HStack {
            // 左侧：添加按钮
            HStack(spacing: 12) {
                // 添加网页按钮
                Button(action: onAddWeb) {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 10))
                        Text("添加网页")
                        .font(.system(size: 12))
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                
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
            }
            
            Spacer()
            
            // 右侧：显示图标 checkbox + 重置和删除按钮
            HStack(spacing: 16) {
                // 显示图标checkbox
                Toggle("显示图标", isOn: $showIcons)
                    .toggleStyle(.checkbox)
                    .font(.system(size: 12))
                
                // 重置和删除按钮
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
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 16)
    }
}

// MARK: - 按钮样式
//struct AccessFolderWebButtonStyle: ButtonStyle {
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
struct QuickAccessDropDelegate: DropDelegate {
    let item: QuickAccessItem
    @Binding var items: [QuickAccessItem]
    @Binding var draggingItem: QuickAccessItem?
    @Binding var isDragging: Bool

    func dropEntered(info: DropInfo) {
        guard let draggingItem = draggingItem,
              !(draggingItem.path == item.path && draggingItem.type == item.type),
              let from = items.firstIndex(where: { $0.path == draggingItem.path && $0.type == draggingItem.type }),
              let to = items.firstIndex(where: { $0.path == item.path && $0.type == item.type }) else { return }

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
        ContexMenuItems.saveQuickAccessItems(items)
        return true
    }
}

#Preview {
    SUIAccessFolderWebModalView()
        .frame(width: 542, height: 604)
}
