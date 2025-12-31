//
//  SUIOpenWithModalView.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/9/14.
//

import SwiftUI
import UniformTypeIdentifiers

struct SUIOpenWithModalView: View {
    @State private var isEnabled = true
    @State private var openWithItems: [OpenWithItem] = []
    @State private var selectedItemId: UUID?
    @State private var isScanning = false
    @State private var scanStartAt: Date? = nil
    @State private var showDeleteConfirmation = false
    @State private var draggingItem: OpenWithItem?
    @State private var isDragging = false
    @State private var showAlert = false
    @State private var alertMessage = ""
    @State private var showIcons = false
    
    let onBackTap: () -> Void
    
    var body: some View {
        SUISecondaryPageContainer(
            title: NSLocalizedString("打开方式", comment: "Open With"),
            description: NSLocalizedString("管理右键菜单中的打开方式选项，可以添加、删除和配置应用程序", comment: "Manage 'Open With' entries in context menu; add/remove/configure apps"),
            icon: Image("openWithRight"),
            threeStateToggleState: calculateThreeStateToggleState(),
            onThreeStateToggle: { newState in
                toggleAllItems(enabled: newState)
            }
        ) {
            VStack(spacing: 0) {
                // 表头
                OpenWithTableHeader()
                    .padding(.top, 16)
                
                // 应用列表（放在圆角矩形框中，带滚动）
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color("InnerFrame"))
                    
                    ScrollView {
                        VStack(spacing: 0) {
                            ForEach(openWithItems, id: \.id) { item in
                                OpenWithItemRow(
                                    item: Binding(
                                        get: { item },
                                        set: { newValue in
                                            if let index = openWithItems.firstIndex(where: { $0.id == item.id }) {
                                                openWithItems[index] = newValue
                                            }
                                        }
                                    ),
                                    isSelected: selectedItemId == item.id,
                                    isDragging: isDragging && draggingItem?.id == item.id,
                                    onSelect: { selectedItemId = item.id },
                                    onToggle: { isEnabled in
                                        if let index = openWithItems.firstIndex(where: { $0.id == item.id }) {
                                            openWithItems[index].isEnabled = isEnabled
                                            saveOpenWithItems()
                                        }
                                    },
                                    onMainMenuToggle: { isShowInMainMenu in
                                        if let index = openWithItems.firstIndex(where: { $0.id == item.id }) {
                                            openWithItems[index].isShowInMainMenu = isShowInMainMenu
                                            saveOpenWithItems()
                                        }
                                    },
                                    onDelete: {
                                        if let index = openWithItems.firstIndex(where: { $0.id == item.id }) {
                                            openWithItems.remove(at: index)
                                            saveOpenWithItems()
                                        }
                                    }
                                )
                                .onDrag {
                                    draggingItem = item
                                    isDragging = true
                                    return NSItemProvider(object: item.id.uuidString as NSString)
                                }
                                .onDrop(of: [.text], delegate: OpenWithDropDelegate(
                                    item: item,
                                    items: $openWithItems,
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
                OpenWithBottomControlArea(
                    showIcons: $showIcons,
                    onAddApp: addNewApp,
                    onReset: resetToDefault,
                    onDelete: deleteSelectedItem,
                    onShowIconsChange: { newValue in
                        saveShowIconsSetting(newValue)
                    }
                )
                .background(Color.clear)
            }
        }
        .onAppear {
            // 优先加载已有配置
            loadOpenWithItems()
        }
        .overlay(
            Group {
                if isScanning {
                    ZStack {
                        VStack(spacing: 12) {
                            ProgressView()
                                .scaleEffect(1.1)
                            Text("正在扫描已安装的应用…")
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 24)
                        .padding(.horizontal, 28)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color("InnerFrame"))
                        )
                        .shadow(radius: 8)
                    }
                }
                
                if showDeleteConfirmation {
                    DeleteConfirmationDialog(
                        title: NSLocalizedString("删除打开方式?", comment: ""),
                        onCancel: { showDeleteConfirmation = false },
                        onConfirm: {
                            showDeleteConfirmation = false
                            performDelete()
                        }
                    )
                    .zIndex(1000)
                }
                
                if showAlert {
                    VStack(spacing: 32) {
                        Text(alertMessage)
                            .font(.system(size: 13))
                            .foregroundColor(.primary)
                            .multilineTextAlignment(.center)
                        
                        Button("确定") {
                            showAlert = false
                        }
                        .buttonStyle(PrimaryButtonStyle())
                    }
                    .padding(.vertical, 16)
                    .padding(.horizontal, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color("InnerFrame"))
                    )
                    .shadow(radius: 8)
                    .zIndex(1001)
                }
            }
        )
        .onChange(of: openWithItems) { _ in
            // 当项目列表发生变化时，自动保存数据
            saveOpenWithItems()
        }
    }
    
    // MARK: - 数据加载和保存
    private func loadOpenWithItems() {
        openWithItems = ContexMenuItems.loadOpenWithItems()
        
        // 加载显示图标设置
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            showIcons = sharedDefaults.bool(forKey: UserDefaultsKeys.openWithIconEnable)
        }
    }
    
    private func toggleAllItems(enabled: Bool) {
        openWithItems = openWithItems.map { item in
            var newItem = item
            newItem.isEnabled = enabled
            return newItem
        }
        saveOpenWithItems()
    }
    
    private func addNewApp() {
        // 使用 NSOpenPanel 让用户选择应用
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        
        // 设置文件过滤器，只显示 .app 文件
        panel.allowedFileTypes = ["app"]
        
        // 使用扩展方法自动保存访问书签
        panel.beginWithAutoBookmarkSingle { selectedURL in
            if let selectedURL = selectedURL {
                self.addSelectedApp(url: selectedURL)
            }
        }
    }
    
    private func addSelectedApp(url: URL) {
        // 检查是否为有效的应用程序
        guard let bundle = Bundle(url: url),
              let bundleID = bundle.bundleIdentifier else {
            alertMessage = NSLocalizedString("选择的文件不是有效的应用程序", comment: "Selected file is not a valid application")
            showAlert = true
            return
        }
        
        // 检查应用是否已经在列表中
        let existingBundleIDs = Set(openWithItems.map { $0.bundleIdentifier })
        if existingBundleIDs.contains(bundleID) {
            alertMessage = NSLocalizedString("该应用程序已存在于列表中", comment: "This application already exists in the list")
            showAlert = true
            return
        }
        
        // 获取应用信息
        let appPath = url.path
        let appName = bundle.infoDictionary?["CFBundleDisplayName"] as? String
            ?? bundle.infoDictionary?["CFBundleName"] as? String
            ?? url.deletingPathExtension().lastPathComponent
        
        // 保存应用图标到沙盒
        let iconPath = ContexMenuItems.saveAppIconToSandbox(bundleIdentifier: bundleID, name: appName, targetSize: NSSize(width: 64, height: 64))
        
        // 创建新的 OpenWithItem
        let newItem = OpenWithItem(
            icon: iconPath,
            name: appName,
            bundleIdentifier: bundleID,
            path: appPath,
            isEnabled: true,
            isShowInMainMenu: false
        )
        
        // 添加到列表并保存
        openWithItems.append(newItem)
        saveOpenWithItems()
    }
    
    private func resetToDefault() {
        // 清空并触发重新扫描
        openWithItems = []
        selectedItemId = nil
        saveOpenWithItems()
        scanAndMergeApps()
    }
    
    private func deleteSelectedItem() {
        guard selectedItemId != nil else { return }
        showDeleteConfirmation = true
    }
    
    private func performDelete() {
        if let selectedId = selectedItemId {
            openWithItems.removeAll { $0.id == selectedId }
            selectedItemId = nil
            saveOpenWithItems()
        }
    }
    
    private func saveOpenWithItems() {
        ContexMenuItems.saveOpenWithItems(openWithItems)
    }
    
    // 保存显示图标设置
    private func saveShowIconsSetting(_ value: Bool) {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(value, forKey: UserDefaultsKeys.openWithIconEnable)
            sharedDefaults.synchronize()
        }
    }
    
    // MARK: - 扫描并合并（供添加应用时触发）
    private func scanAndMergeApps() {
        let scannedItems = ContexMenuItems.scanInstalledDirectoryEditors()
        var existingItems = self.openWithItems
        let existingBundleIDs = Set(existingItems.map { $0.bundleIdentifier })
        let newItems = scannedItems.filter { !existingBundleIDs.contains($0.bundleIdentifier) }
        existingItems.append(contentsOf: newItems)
        self.openWithItems = existingItems
        self.saveOpenWithItems()
    }

    private func startScanAndMerge() {
        isScanning = true
        scanStartAt = Date()
        DispatchQueue.global(qos: .userInitiated).async {
            let scannedItems = ContexMenuItems.scanInstalledDirectoryEditors()
            DispatchQueue.main.async {
                var existingItems = self.openWithItems
                let existingBundleIDs = Set(existingItems.map { $0.bundleIdentifier })
                let newItems = scannedItems.filter { !existingBundleIDs.contains($0.bundleIdentifier) }
                existingItems.append(contentsOf: newItems)
                self.openWithItems = existingItems
                self.saveOpenWithItems()
                let elapsed = Date().timeIntervalSince(self.scanStartAt ?? Date())
                let minDuration: TimeInterval = 3.0
                let remaining = max(0, minDuration - elapsed)
                DispatchQueue.main.asyncAfter(deadline: .now() + remaining) {
                    self.isScanning = false
                    self.scanStartAt = nil
                }
            }
        }
    }
    
    private func calculateThreeStateToggleState() -> ThreeStateToggleState {
        if openWithItems.isEmpty {
            return .off
        }
        let allEnabled = openWithItems.allSatisfy { $0.isEnabled }
        let allDisabled = openWithItems.allSatisfy { !$0.isEnabled }
        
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
struct OpenWithTableHeader: View {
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
                .frame(width: 200, alignment: .leading)
            
            // 在主菜单显示列 - 文字左对齐
            Text("在主菜单显示")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 0)
    }
}

// MARK: - 应用项行
struct OpenWithItemRow: View {
    @Binding var item: OpenWithItem
    let isSelected: Bool
    let isDragging: Bool
    let onSelect: () -> Void
    let onToggle: (Bool) -> Void
    let onMainMenuToggle: (Bool) -> Void
    let onDelete: () -> Void
    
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
            
            // 图标列（与 QuickLaunch 保持一致：运行时从应用路径取图标）
            OpenWithItemIcon(appPath: item.path)
                .frame(width: 60, alignment: .leading)
            
            // 名称列
            Text(item.name)
                .font(.system(size: 12))
                .foregroundColor(.primary)
                .frame(width: 200, alignment: .leading)
            
            // 在主菜单显示列
            Toggle("", isOn: Binding(
                get: { item.isShowInMainMenu },
                set: { onMainMenuToggle($0) }
            ))
            .toggleStyle(.checkbox)
            .labelsHidden()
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
}

// MARK: - 应用项图标（从应用路径实时获取）
struct OpenWithItemIcon: View {
    let appPath: String
    
    var body: some View {
        let appIcon = NSWorkspace.shared.icon(forFile: appPath)
        Image(nsImage: appIcon)
            .resizable()
            .interpolation(.high)
            .antialiased(true)
            .frame(width: 24, height: 24)
            .foregroundColor(.primary)
    }
}

// 选项列已移除

// MARK: - 底部控制区域
struct OpenWithBottomControlArea: View {
    @Binding var showIcons: Bool
    let onAddApp: () -> Void
    let onReset: () -> Void
    let onDelete: () -> Void
    let onShowIconsChange: (Bool) -> Void
    
    var body: some View {
        HStack {
            // 左侧：添加应用按钮和显示图标勾选框
            HStack(spacing: 16) {
                Button(action: onAddApp) {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 10))
                        Text("添加应用")
                            .font(.system(size: 12))
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                
                Toggle("显示图标", isOn: Binding(
                    get: { showIcons },
                    set: { newValue in
                        showIcons = newValue
                        onShowIconsChange(newValue)
                    }
                ))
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
//struct OpenWithButtonStyle: ButtonStyle {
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
struct OpenWithDropDelegate: DropDelegate {
    let item: OpenWithItem
    @Binding var items: [OpenWithItem]
    @Binding var draggingItem: OpenWithItem?
    @Binding var isDragging: Bool

    func dropEntered(info: DropInfo) {
        guard let draggingItem = draggingItem,
              draggingItem.id != item.id,
              let from = items.firstIndex(where: { $0.id == draggingItem.id }),
              let to = items.firstIndex(where: { $0.id == item.id }) else { return }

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
        ContexMenuItems.saveOpenWithItems(items)
        return true
    }
}

#Preview {
    SUIOpenWithModalView(onBackTap: {})
        .frame(width: 542, height: 604)
}
