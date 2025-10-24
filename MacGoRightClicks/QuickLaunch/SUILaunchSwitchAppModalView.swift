//
//  SUILaunchSwitchAppModalView.swift
//  MacGoRightClicks
//
//   Created by Yu Dayu on 2025/8/22.
//

import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct SUILaunchSwitchAppModalView: View {
    @State private var isEnabled = true
    @State private var showIcons = false
    @State private var quickLaunchItems: [QuickLaunchItem] = []
    @State private var selectedRowIndex: Int? = nil
    @State private var showDeleteConfirmation = false
    @State private var draggingItem: QuickLaunchItem?
    @State private var isDragging = false
    
    var body: some View {
        SUISecondaryPageContainer(
            title: NSLocalizedString("启动/切换应用", comment: "Launch / Switch Apps"),
            description: NSLocalizedString("右键快速启动常用应用，自定义列表，高效便捷", comment: "Quickly launch/switch apps from context menu; customizable list"),
            icon: Image("launchApp"),
            toggleBinding: $isEnabled,
            threeStateToggleState: calculateThreeStateToggleState(),
            onThreeStateToggle: { enabled in
                toggleAllItems(enabled)
            }
        ) {
            VStack(spacing: 0) {
                // 表头
                LaunchSwitchAppTableHeader()
                    .padding(.top, 16)
                
                // 应用列表（放在圆角矩形框中，带滚动）
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color("InnerFrame"))
                    
                    if quickLaunchItems.isEmpty {
                        Text("暂无应用")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        ScrollView {
                            VStack(spacing: 0) {
                                ForEach(quickLaunchItems, id: \.path) { item in
                                    LaunchSwitchAppItemRow(
                                        item: Binding(
                                            get: { item },
                                            set: { newValue in
                                                if let index = quickLaunchItems.firstIndex(where: { $0.path == item.path }) {
                                                    quickLaunchItems[index] = newValue
                                                }
                                            }
                                        ),
                                        isSelected: selectedRowIndex == quickLaunchItems.firstIndex(where: { $0.path == item.path }),
                                        isDragging: isDragging && draggingItem?.path == item.path,
                                        onToggle: { enabled in
                                            if let index = quickLaunchItems.firstIndex(where: { $0.path == item.path }) {
                                                quickLaunchItems[index].isEnabled = enabled
                                            }
                                        },
                                        onMainMenuToggle: { enabled in
                                            if let index = quickLaunchItems.firstIndex(where: { $0.path == item.path }) {
                                                quickLaunchItems[index].isShowInMainMenu = enabled
                                            }
                                        },
                                        onSelect: {
                                            if let index = quickLaunchItems.firstIndex(where: { $0.path == item.path }) {
                                                selectedRowIndex = index
                                            }
                                        }
                                    )
                                    .onDrag {
                                        draggingItem = item
                                        isDragging = true
                                        return NSItemProvider(object: item.path as NSString)
                                    }
                                    .onDrop(of: [.text], delegate: QuickLaunchDropDelegate(
                                        item: item,
                                        items: $quickLaunchItems,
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
                                    
                                    // 分割线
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
                .padding(.vertical, 8)
                
                // 底部控制区域
                LaunchSwitchAppBottomControlArea(
                    showIcons: $showIcons,
                    onAddApp: addApp,
                    onReset: resetToDefaults,
                    onDelete: deleteSelectedItem
                )
                .background(Color.clear) // 移除系统背景
            }
        }
        .onAppear {
            loadSettings()
        }
        .onChange(of: quickLaunchItems) { _ in
            saveSettings()
        }
        .overlay(
            Group {
                if showDeleteConfirmation {
                    DeleteConfirmationDialog(
                        title: NSLocalizedString("删除快速启动项?", comment: ""),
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
    
    // MARK: - 私有方法
    
    private func calculateThreeStateToggleState() -> ThreeStateToggleState {
        if quickLaunchItems.isEmpty {
            return .off
        } else if quickLaunchItems.allSatisfy({ $0.isEnabled }) {
            return .on
        } else if quickLaunchItems.allSatisfy({ !$0.isEnabled }) {
            return .off
        } else {
            return .mixed
        }
    }
    
    private func toggleAllItems(_ enabled: Bool) {
        for index in quickLaunchItems.indices {
            quickLaunchItems[index].isEnabled = enabled
        }
        isEnabled = enabled
    }
    
    private func loadSettings() {
        quickLaunchItems = ContexMenuItems.loadQuickLaunchItems()
        
        // 加载显示图标设置
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            showIcons = sharedDefaults.bool(forKey: UserDefaultsKeys.quickLauchIconEnable)
        }
        
        // 计算启用状态
        isEnabled = !quickLaunchItems.isEmpty && quickLaunchItems.allSatisfy { $0.isEnabled }
    }
    
    private func saveSettings() {
        ContexMenuItems.saveQuickLaunchItems(quickLaunchItems)
        
        // 保存显示图标设置
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(showIcons, forKey: UserDefaultsKeys.quickLauchIconEnable)
        }
    }
    
    private func addApp() {
        // 首先检查试用期是否已过
        if FeatureGate.isTrialExpired() {
            // 如果试用期已过，异步显示试用提醒面板，避免阻塞界面
            DispatchQueue.main.async {
                TrialReminderPanel.show {}
            }
            return
        }
        
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        
        // 设置只允许选择 .app 文件
        panel.allowedFileTypes = ["app"]
        
        // 设置标题和消息
        panel.title = "选择应用程序"
        panel.message = "请选择要添加的应用程序"
        
        // 设置默认目录为应用程序文件夹
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        
        // 设置使用图标显示方式
        panel.canCreateDirectories = false
        panel.showsHiddenFiles = false
        panel.treatsFilePackagesAsDirectories = false
        
        panel.begin { response in
            guard response == .OK,
                  let appURL = panel.url else { return }
            
            // 获取应用程序信息
            if let bundle = Bundle(url: appURL) {
                let appPath = appURL.path
                let appName = bundle.localizedInfoDictionary?["CFBundleDisplayName"] as? String 
                    ?? bundle.infoDictionary?["CFBundleDisplayName"] as? String 
                    ?? bundle.infoDictionary?["CFBundleName"] as? String 
                    ?? appURL.deletingPathExtension().lastPathComponent
                
                let appIcon = NSWorkspace.shared.icon(forFile: appPath)
                
                // 缩放图标并保存到沙盒
                let resizedIcon = AppHelper.resizeIcon(appIcon, to: NSSize(width: 64, height: 64))
                let iconPath = AppHelper.saveIconToSandbox(resizedIcon, withName: appName)
                
                // 创建新的QuickLaunchItem
                let newItem = QuickLaunchItem(
                    icon: iconPath,
                    title: appName,
                    path: appPath,
                    isEnabled: true,
                    isShowInMainMenu: false
                )
                
                // 添加到数据源
                quickLaunchItems.append(newItem)
                
                // 更新UI
                DispatchQueue.main.async {
                    selectedRowIndex = quickLaunchItems.count - 1
                }
            }
        }
    }
    
    private func resetToDefaults() {
        quickLaunchItems = ContexMenuItems.defaultQuickLaunchItems()
        isEnabled = true
    }
    
    private func deleteSelectedItem() {
        guard selectedRowIndex != nil else { return }
        showDeleteConfirmation = true
    }
    
    private func performDelete() {
        guard let selectedIndex = selectedRowIndex,
              selectedIndex >= 0 && selectedIndex < quickLaunchItems.count else { return }
        
        quickLaunchItems.remove(at: selectedIndex)
        selectedRowIndex = nil
    }
}

// MARK: - 表头
struct LaunchSwitchAppTableHeader: View {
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
            
            // 在主菜单显示列
            Text("在主菜单显示")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(width: 120, alignment: .leading)
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 0)
    }
}

// MARK: - 应用行
struct LaunchSwitchAppItemRow: View {
    @Binding var item: QuickLaunchItem
    let isSelected: Bool
    let isDragging: Bool
    let onToggle: (Bool) -> Void
    let onMainMenuToggle: (Bool) -> Void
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
            
            // 图标 - 直接从应用路径获取
            LaunchSwitchAppItemIconFromPath(appPath: item.path)
                .frame(width: 60, alignment: .leading)
            
            // 名称
            Text(item.title)
                .font(.system(size: 12))
                .foregroundColor(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            // 在主菜单显示 checkbox
            Toggle("", isOn: Binding(
                get: { item.isShowInMainMenu },
                set: { newValue in
                    item.isShowInMainMenu = newValue
                    onMainMenuToggle(newValue)
                }
            ))
            .toggleStyle(.checkbox)
            .labelsHidden()
            .frame(width: 100, alignment: .leading)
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

// MARK: - 从应用路径获取图标
struct LaunchSwitchAppItemIconFromPath: View {
    let appPath: String
    
    var body: some View {
        Group {
            let appIcon = NSWorkspace.shared.icon(forFile: appPath)
            Image(nsImage: appIcon)
                .resizable()
                .frame(width: 24, height: 24)
                .foregroundColor(.primary)
        }
    }
}

// MARK: - 底部控制区域
struct LaunchSwitchAppBottomControlArea: View {
    @Binding var showIcons: Bool
    let onAddApp: () -> Void
    let onReset: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        HStack {
            // 左侧：添加应用按钮 + 显示图标checkbox
            HStack(spacing: 16) {
                // 添加常用应用按钮
                Button(action: onAddApp) {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 10))
                        Text("添加常用应用")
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
//struct LaunchSwitchAppButtonStyle: ButtonStyle {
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
struct QuickLaunchDropDelegate: DropDelegate {
    let item: QuickLaunchItem
    @Binding var items: [QuickLaunchItem]
    @Binding var draggingItem: QuickLaunchItem?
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
        ContexMenuItems.saveQuickLaunchItems(items)
        return true
    }
}

#Preview {
    SUILaunchSwitchAppModalView()
        .frame(width: 542, height: 604)
}
