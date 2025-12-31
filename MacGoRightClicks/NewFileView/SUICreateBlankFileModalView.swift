//
//  SUICreateBlankFileModalView.swift
//  MacGoRightClicks
//
//   Created by Yu Dayu on 2025/8/22.
//

import SwiftUI

struct SUICreateBlankFileModalView: View {
    @State private var isEnabled = true
    @State private var showIcons = true
    @State private var autoOpenAfterCreate = false
    @State private var newFileItems: [NewFileItem] = []
    @State private var selectedRowIndex: Int? = nil
    @State private var showAddTemplateDialog = false
    @State private var showDeleteConfirmation = false
    @State private var draggingItem: NewFileItem?
    @State private var isDragging = false
    
    var body: some View {
        let threeStateToggleState = calculateThreeStateToggleState()
        let onThreeStateToggle: (Bool) -> Void = { newState in
            toggleAllItems(enabled: newState)
        }
        
        let contentView = VStack(spacing: 0) {
            // 表头
            CreateBlankFileTableHeader()
                .padding(.top, 16)
            
            // 文件类型列表（放在圆角矩形框中，带滚动）
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color("InnerFrame"))
                
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(newFileItems, id: \.id) { item in
                            CreateBlankFileItemRow(
                                item: Binding(
                                    get: {
                                        if let index = newFileItems.firstIndex(where: { $0.id == item.id }) {
                                            return newFileItems[index]
                                        }
                                        return item
                                    },
                                    set: { newValue in
                                        if let index = newFileItems.firstIndex(where: { $0.id == item.id }) {
                                            newFileItems[index] = newValue
                                        }
                                    }
                                ),
                                isSelected: selectedRowIndex == newFileItems.firstIndex(where: { $0.id == item.id }),
                                isDragging: isDragging && draggingItem?.id == item.id,
                                onToggle: { enabled in
                                    if let index = newFileItems.firstIndex(where: { $0.id == item.id }) {
                                        newFileItems[index].isEnabled = enabled
                                        ContexMenuItems.saveNewFileItems(newFileItems)
                                    }
                                },
                                onMainMenuToggle: { enabled in
                                    if let index = newFileItems.firstIndex(where: { $0.id == item.id }) {
                                        newFileItems[index].showInMainMenu = enabled
                                        ContexMenuItems.saveNewFileItems(newFileItems)
                                    }
                                },
                                onSelect: {
                                    if let index = newFileItems.firstIndex(where: { $0.id == item.id }) {
                                        selectedRowIndex = index
                                    }
                                }
                            )
                            .onDrag {
                                draggingItem = item
                                isDragging = true
                                return NSItemProvider(object: item.id.uuidString as NSString)
                            }
                            .onDrop(of: [.text], delegate: CreateBlankFileDropDelegate(
                                item: item,
                                items: $newFileItems,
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
            CreateBlankFileBottomControlArea(
                showIcons: $showIcons,
                autoOpenAfterCreate: $autoOpenAfterCreate,
                onAddTemplate: addFileTemplate,
                onReset: resetToDefaults,
                onDelete: deleteSelectedItem
            )
            .background(Color.clear)
        }
        
        return SUISecondaryPageContainer(
            title: NSLocalizedString("新建空白文件", comment: "Create blank file"),
            description: NSLocalizedString("支持在任意位置新建多种文件，自由添加文件类型", comment: "Create many file types anywhere; freely add templates"),
            icon: Image("newFileImg"),
            threeStateToggleState: threeStateToggleState,
            onThreeStateToggle: onThreeStateToggle
        ) {
            contentView
        }
        .onAppear {
            loadNewFileItems()
            loadSettings()
        }
        .onChange(of: isEnabled) { newValue in
            toggleAllItems(enabled: newValue)
        }
        .onChange(of: showIcons) { newValue in
            saveIconSettings(enabled: newValue)
        }
        .onChange(of: autoOpenAfterCreate) { newValue in
            saveAutoOpenSettings(enabled: newValue)
        }
        .overlay(
            Group {
                if showAddTemplateDialog {
                    AddFileTemplateDialog(isPresented: $showAddTemplateDialog) { path, name in
                        addTemplateItem(path: path, name: name)
                    }
                }
                
                if showDeleteConfirmation {
                    DeleteConfirmationDialog(
                        title: NSLocalizedString("删除文件模板?", comment: ""),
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
        .onChange(of: newFileItems) { _ in
            // 当项目列表发生变化时，自动保存数据
            ContexMenuItems.saveNewFileItems(newFileItems)
        }
    }
    
    // MARK: - 数据加载和保存
    private func loadNewFileItems() {
        newFileItems = ContexMenuItems.loadNewFileItems()
    }
    
    private func loadSettings() {
        // 加载图标显示设置
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            showIcons = sharedDefaults.bool(forKey: UserDefaultsKeys.newFileIconEnable)
            autoOpenAfterCreate = sharedDefaults.bool(forKey: UserDefaultsKeys.newFileAutoOpenEnable)
        }
        
        // 设置主开关状态
        isEnabled = newFileItems.allSatisfy { $0.isEnabled }
    }
    
    private func toggleAllItems(enabled: Bool) {
        newFileItems = newFileItems.map { item in
            var newItem = item
            newItem.isEnabled = enabled
            return newItem
        }
        ContexMenuItems.saveNewFileItems(newFileItems)
    }
    
    private func saveIconSettings(enabled: Bool) {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(enabled, forKey: UserDefaultsKeys.newFileIconEnable)
        }
    }
    
    private func saveAutoOpenSettings(enabled: Bool) {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(enabled, forKey: UserDefaultsKeys.newFileAutoOpenEnable)
        }
    }
    
    private func addFileTemplate() {
        // 首先检查试用期是否已过
        if FeatureGate.isTrialExpired() {
            // 如果试用期已过，异步显示试用提醒面板，避免阻塞界面
            DispatchQueue.main.async {
                TrialReminderPanel.show {}
            }
            return
        }
        
        showAddTemplateDialog = true
    }
    
    private func addTemplateItem(path: String, name: String) {
        // 将模板文件复制到 App Group 目录
        if let templatePath = copyTemplateToAppGroup(sourcePath: path, templateName: name) {
            // 创建 NewFileItem，使用自定义类型
            let newItem = NewFileItem(
                fileType: .Custom,
                title: name,
                templatePath: templatePath
            )
            
            // 添加到列表
            newFileItems.append(newItem)
            
            // 更新UI
            DispatchQueue.main.async {
                selectedRowIndex = newFileItems.count - 1
            }
        }
    }
    
    private func copyTemplateToAppGroup(sourcePath: String, templateName: String) -> String? {
        // 获取 App Group 目录
        guard let appGroupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: UserDefaultsKeys.appGroup) else {
            print("无法获取 App Group 目录")
            return nil
        }
        
        // 创建模板目录
        let templatesDir = appGroupURL.appendingPathComponent("Templates")
        do {
            try FileManager.default.createDirectory(at: templatesDir, withIntermediateDirectories: true, attributes: nil)
        } catch {
            print("创建模板目录失败: \(error)")
            return nil
        }
        
        // 生成目标文件名
        let sourceURL = URL(fileURLWithPath: sourcePath)
        let fileExtension = sourceURL.pathExtension
        let targetFileName = "\(templateName).\(fileExtension)"
        let targetURL = templatesDir.appendingPathComponent(targetFileName)
        
        // 复制文件
        do {
            if FileManager.default.fileExists(atPath: targetURL.path) {
                try FileManager.default.removeItem(at: targetURL)
            }
            try FileManager.default.copyItem(at: sourceURL, to: targetURL)
            return targetURL.path
        } catch {
            print("复制模板文件失败: \(error)")
            return nil
        }
    }
    
    
    private func resetToDefaults() {
        newFileItems = ContexMenuItems.defaultNewFileItems()
        ContexMenuItems.saveNewFileItems(newFileItems)
        loadSettings()
    }
    
    private func deleteSelectedItem() {
        guard selectedRowIndex != nil else { return }
        showDeleteConfirmation = true
    }
    
    private func performDelete() {
        guard let selectedIndex = selectedRowIndex,
              selectedIndex >= 0 && selectedIndex < newFileItems.count else { return }
        
        newFileItems.remove(at: selectedIndex)
        selectedRowIndex = nil
        ContexMenuItems.saveNewFileItems(newFileItems)
    }
    
    private func calculateThreeStateToggleState() -> ThreeStateToggleState {
        if newFileItems.isEmpty {
            return .off
        }
        let allEnabled = newFileItems.allSatisfy { $0.isEnabled }
        let allDisabled = newFileItems.allSatisfy { !$0.isEnabled }
        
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
struct CreateBlankFileTableHeader: View {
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
                .frame(width: 150, alignment: .leading)
            
            // 后缀列 - 文字左对齐
            Text("后缀")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(width: 80, alignment: .leading)
            
            // 主菜单显示列 - 文字左对齐
            Text("在主菜单显示")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 0)
    }
}

// MARK: - 文件类型行
struct CreateBlankFileItemRow: View {
    @Binding var item: NewFileItem
    let isSelected: Bool
    let isDragging: Bool
    let onToggle: (Bool) -> Void
    let onMainMenuToggle: (Bool) -> Void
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
            CreateBlankFileItemIcon(icon: item.icon)
                .frame(width: 60, alignment: .leading)
            
            // 名称列
            Text(item.title)
                .font(.system(size: 12))
                .foregroundColor(.primary)
                .frame(width: 150, alignment: .leading)
            
            // 后缀列
            Text(getFileExtension())
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .frame(width: 80, alignment: .leading)
            
            // 主菜单显示列
            Toggle("", isOn: Binding(
                get: { item.showInMainMenu },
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
        .contentShape(Rectangle()) // 添加这行，让整个区域都可以点击
        .onTapGesture {
            onSelect()
        }
    }
    
    private func getFileExtension() -> String {
        switch item.fileType {
        case .newFile:
            return ""
        case .TXT:
            return "txt"
        case .RTF:
            return "rtf"
        case .Word:
            return "docx"
        case .Excel:
            return "xlsx"
        case .PPT:
            return "pptx"
        case .WPS_Word:
            return "docx"
        case .WPS_Excel:
            return "xlsx"
        case .WPS_PPT:
            return "pptx"
        case .Pages:
            return "pages"
        case .Numbers:
            return "numbers"
        case .Keynote:
            return "keynote"
        case .AI:
            return "ai"
        case .PSD:
            return "psd"
        case .XML:
            return "xml"
        case .MD:
            return "md"
        case .Custom:
            return item.templatePath?.components(separatedBy: ".").last ?? ""
        }
    }
}

// MARK: - 文件类型图标
struct CreateBlankFileItemIcon: View {
    let icon: String?
    
    private var loadedIcon: NSImage? {
        guard let iconPath = icon, !iconPath.isEmpty else {
            return nil
        }
        
        if FileManager.default.fileExists(atPath: iconPath) {
            // 从文件路径加载
            return NSImage(contentsOfFile: iconPath)
        } else {
            // 从应用资源加载
            return NSImage(named: iconPath)
        }
    }
    
    var body: some View {
        Group {
            if let loadedIcon = loadedIcon {
                // 使用加载的图标
                Image(nsImage: loadedIcon)
                    .resizable()
                    .frame(width: 24, height: 24)
                    .foregroundColor(.primary)
            } else {
                // 默认文件图标
                Image(systemName: "doc")
                    .resizable()
                    .frame(width: 24, height: 24)
                    .foregroundColor(.blue)
            }
        }
    }
}

// MARK: - 底部控制区域
struct CreateBlankFileBottomControlArea: View {
    @Binding var showIcons: Bool
    @Binding var autoOpenAfterCreate: Bool
    let onAddTemplate: () -> Void
    let onReset: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        HStack {
            // 左侧：添加文件模版按钮 + 显示图标checkbox + 自动打开checkbox
            HStack(spacing: 16) {
                // 添加文件模版按钮
                Button(action: onAddTemplate) {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 10))
                        Text("添加文件模版")
                            .font(.system(size: 12))
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                
                // 显示图标checkbox
                Toggle("显示图标", isOn: $showIcons)
                    .toggleStyle(.checkbox)
                    .font(.system(size: 12))
                
                // 新建后自动打开文件checkbox
                Toggle("新建后自动打开文件", isOn: $autoOpenAfterCreate)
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
//struct CreateBlankFileButtonStyle: ButtonStyle {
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
struct CreateBlankFileDropDelegate: DropDelegate {
    let item: NewFileItem
    @Binding var items: [NewFileItem]
    @Binding var draggingItem: NewFileItem?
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
        ContexMenuItems.saveNewFileItems(items)
        return true
    }
}

#Preview {
    SUICreateBlankFileModalView()
        .frame(width: 542, height: 604)
}
