//
//  SUIScreenRecordScreenshotModalView.swift
//  MacGoRightClicks
//
//   Created by Yu Dayu on 2025/8/22.
//

import SwiftUI
import Combine

struct SUIScreenRecordScreenshotModalView: View {
    @State private var isEnabled = true
    @State private var showIcons = true
    @State private var screenCaptureItems: [ScreenCaptureItem] = []
    @State private var selectedRowIndex: Int? = nil
    @State private var showingLocationDialog = false
    @State private var showDeleteConfirmation = false
    @State private var draggingItem: ScreenCaptureItem?
    @State private var isDragging = false
    
    var body: some View {
        let threeStateToggleState = calculateThreeStateToggleState()
        let onThreeStateToggle: (Bool) -> Void = { newState in
            toggleAllItems(enabled: newState)
        }
        
        let contentView = VStack(spacing: 0) {
            // 表头
            ScreenCaptureTableHeader()
                .padding(.top, 16)
            
            // 菜单项列表（放在圆角矩形框中，带滚动）
            ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color("InnerFrame"))
                
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(screenCaptureItems, id: \.title) { item in
                            ScreenCaptureItemRow(
                                item: Binding(
                                    get: { item },
                                    set: { newValue in
                                        if let index = screenCaptureItems.firstIndex(where: { $0.title == item.title }) {
                                            screenCaptureItems[index] = newValue
                                        }
                                    }
                                ),
                                isSelected: selectedRowIndex == screenCaptureItems.firstIndex(where: { $0.title == item.title }),
                                isDragging: isDragging && draggingItem?.title == item.title,
                                onToggle: { enabled in
                                    if let index = screenCaptureItems.firstIndex(where: { $0.title == item.title }) {
                                        screenCaptureItems[index].isEnabled = enabled
                                    }
                                },
                                onSelect: {
                                    if let index = screenCaptureItems.firstIndex(where: { $0.title == item.title }) {
                                        selectedRowIndex = index
                                    }
                                }
                            )
                            .onDrag {
                                draggingItem = item
                                isDragging = true
                                return NSItemProvider(object: item.title as NSString)
                            }
                            .onDrop(of: [.text], delegate: ScreenCaptureDropDelegate(
                                item: item,
                                items: $screenCaptureItems,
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
            ScreenCaptureBottomControlArea(
                showIcons: $showIcons,
                onAddLocation: addScreenshotLocation,
                onReset: resetToDefaults,
                onDelete: deleteSelectedItem
            )
            .background(Color.clear)
        }
        
        return SUISecondaryPageContainer(
            title: NSLocalizedString("录屏/截屏", comment: "Screen Record / Screenshot"),
            description: NSLocalizedString("提供便捷截图录屏，支持自定义区域和设置，快速捕捉屏幕内容", comment: "Convenient screenshot/record; customizable; capture quickly"),
            icon: Image("ScreenShotImg"),
            threeStateToggleState: threeStateToggleState,
            onThreeStateToggle: onThreeStateToggle
        ) {
            contentView
        }
        .overlay(
            Group {
                if showingLocationDialog {
                    ScreenshotLocationDialog(isPresented: $showingLocationDialog) { selectedPath in
                        addScreenshotLocation(path: selectedPath)
                    }
                    .zIndex(1000)
                }
                
                if showDeleteConfirmation {
                    DeleteConfirmationDialog(
                        title: NSLocalizedString("删除录屏项?", comment: "Delete screen record item?"),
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
            loadScreenCaptureItems()
            loadSettings()
        }
        .onReceive(NotificationCenter.default.publisher(for: .languageChanged)) { _ in
            // 语言切换时重新加载菜单项以更新显示
            loadScreenCaptureItems()
        }
        .onChange(of: isEnabled) { newValue in
            toggleAllItems(enabled: newValue)
        }
        .onChange(of: showIcons) { newValue in
            saveIconSettings(enabled: newValue)
        }
        .onChange(of: screenCaptureItems) { _ in
            // 当项目列表发生变化时，自动保存数据
            saveScreenCaptureItems()
            updateScreenCaptureEnableState()
        }
    }
    
    // MARK: - 数据加载和保存
    private func loadScreenCaptureItems() {
        screenCaptureItems = ContexMenuItems.loadScreenCaptureItems()
    }
    
    private func saveScreenCaptureItems() {
        ContexMenuItems.saveScreenCaptureItems(screenCaptureItems)
    }
    
    private func getDefaultScreenCaptureItems() -> [ScreenCaptureItem] {
        return ContexMenuItems.defaultScreenCaptureItems()
    }
    
    private func loadSettings() {
        // 加载图标显示设置
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            showIcons = sharedDefaults.bool(forKey: UserDefaultsKeys.screenCaptureIconEnable)
        }
        
        // 计算启用状态 - 根据子项目状态动态计算
        isEnabled = !screenCaptureItems.isEmpty && screenCaptureItems.allSatisfy { $0.isEnabled }
    }
    
    private func toggleAllItems(enabled: Bool) {
        screenCaptureItems = screenCaptureItems.map { item in
            var newItem = item
            newItem.isEnabled = enabled
            return newItem
        }
        saveScreenCaptureItems()
        updateScreenCaptureEnableState()
    }
    
    private func saveIconSettings(enabled: Bool) {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(enabled, forKey: UserDefaultsKeys.screenCaptureIconEnable)
        }
    }
    
    private func updateScreenCaptureEnableState() {
        // 检查是否有任何项目被启用
        let hasEnabledItems = screenCaptureItems.contains { $0.isEnabled }
        
        // 更新 UserDefaults 中的启用状态
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(hasEnabledItems, forKey: UserDefaultsKeys.screenCaptureEnable)
            sharedDefaults.synchronize()
        }
    }
    
    private func addScreenshotLocation() {
        // 首先检查试用期是否已过
        if FeatureGate.isTrialExpired() {
            // 如果试用期已过，异步显示试用提醒面板，避免阻塞界面
            DispatchQueue.main.async {
                TrialReminderPanel.show {}
            }
            return
        }
        
        showingLocationDialog = true
    }
    
    private func addScreenshotLocation(path: String) {
        // 创建新的截图保存位置菜单项
        let newItem = ScreenCaptureItem(
            title: "截图并保存到 %@",  // 存储原始键，不进行本地化
            actionType: .screenshot,
            storagePath: path
        )
        
        // 添加到列表
        screenCaptureItems.append(newItem)
        
        // 保存到 UserDefaults
        saveScreenCaptureItems()
        updateScreenCaptureEnableState()
    }
    
    private func resetToDefaults() {
        screenCaptureItems = getDefaultScreenCaptureItems()
        loadSettings()
    }
    
    private func deleteSelectedItem() {
        guard selectedRowIndex != nil else { return }
        showDeleteConfirmation = true
    }
    
    private func performDelete() {
        guard let selectedIndex = selectedRowIndex,
              selectedIndex >= 0 && selectedIndex < screenCaptureItems.count else {
            return
        }
        
        // 删除选中的项目
        screenCaptureItems.remove(at: selectedIndex)
        selectedRowIndex = nil
        
        // 保存更改
        saveScreenCaptureItems()
        updateScreenCaptureEnableState()
    }
    
    private func calculateThreeStateToggleState() -> ThreeStateToggleState {
        if screenCaptureItems.isEmpty {
            return .off
        }
        let allEnabled = screenCaptureItems.allSatisfy { $0.isEnabled }
        let allDisabled = screenCaptureItems.allSatisfy { !$0.isEnabled }
        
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
struct ScreenCaptureTableHeader: View {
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
            
            // 存储位置列 - 文字左对齐
            Text("存储位置")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(width: 140, alignment: .leading)
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 0)
    }
}

// MARK: - 菜单项行
struct ScreenCaptureItemRow: View {
    @Binding var item: ScreenCaptureItem
    let isSelected: Bool
    let isDragging: Bool
    let onToggle: (Bool) -> Void
    let onSelect: () -> Void
    
    var body: some View {
        HStack(spacing: 0) {
            // 启用列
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
            
            // 图标列
            ScreenCaptureItemIcon(actionType: item.actionType)
                .frame(width: 60, alignment: .leading)
            
            // 名称列
            Text(item.title)
                .font(.system(size: 12))
                .foregroundColor(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            // 存储位置列
            Text(getStoragePath())
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .frame(width: 140, alignment: .leading)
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
    
    private func getStoragePath() -> String {
        switch item.actionType {
        case .screenRecording:
            return "" // 录屏无存储路径
        case .screenshot:
            if item.storagePath.isEmpty {
                return NSLocalizedString("剪贴板", comment: "Clipboard") // 默认到剪贴板
            }
            return item.storagePath
        case .screenshotSaveAs:
            return NSLocalizedString("选择保存位置", comment: "Select save location") // 截图并保存到...
        }
    }
}

// MARK: - 菜单项图标
struct ScreenCaptureItemIcon: View {
    let actionType: ScreenCaptureActionType
    
    var body: some View {
        Group {
            switch actionType {
            case .screenRecording:
                // 录屏图标
                Image("screenRecord")
                    .resizable()
                    .frame(width: 24, height: 24)
            case .screenshot:
                // 截图图标
                Image("screenshotIcon")
                    .resizable()
                    .frame(width: 24, height: 24)
            case .screenshotSaveAs:
                // 截图保存到...图标
                Image("screenshotIcon")
                    .resizable()
                    .frame(width: 24, height: 24)
            }
        }
    }
}

// MARK: - 底部控制区域
struct ScreenCaptureBottomControlArea: View {
    @Binding var showIcons: Bool
    let onAddLocation: () -> Void
    let onReset: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        HStack {
            // 左侧：添加截图保存位置按钮 + 显示图标checkbox
            HStack(spacing: 16) {
                // 添加截图保存位置按钮
                Button(action: onAddLocation) {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 10))
                        Text("截图保存位置")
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
//struct ScreenCaptureButtonStyle: ButtonStyle {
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
struct ScreenCaptureDropDelegate: DropDelegate {
    let item: ScreenCaptureItem
    @Binding var items: [ScreenCaptureItem]
    @Binding var draggingItem: ScreenCaptureItem?
    @Binding var isDragging: Bool

    func dropEntered(info: DropInfo) {
        guard let draggingItem = draggingItem,
              draggingItem.title != item.title,
              let from = items.firstIndex(where: { $0.title == draggingItem.title }),
              let to = items.firstIndex(where: { $0.title == item.title }) else { return }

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
        ContexMenuItems.saveScreenCaptureItems(items)
        return true
    }
}

#Preview {
    SUIScreenRecordScreenshotModalView()
        .frame(width: 542, height: 604)
}
