//
//  SUIExecuteScriptModalView.swift
//  MacGoRightClicks
//
//   Created by Yu Dayu on 2025/8/22.
//

import SwiftUI

struct SUIExecuteScriptModalView: View {
    @State private var isEnabled = true
    @State private var executeScriptItems: [ExecuteScriptItem] = []
    @State private var selectedItemId: UUID?
    @State private var editingItemId: UUID? = nil  // 跟踪当前正在编辑的项目
    @State private var showAddScriptSheet = false
    @State private var showDeleteConfirmation = false
    @State private var draggingItem: ExecuteScriptItem?
    @State private var isDragging = false
    
    var body: some View {
        let threeStateToggleState = calculateThreeStateToggleState()
        let onThreeStateToggle: (Bool) -> Void = { newState in
            toggleAllItems(enabled: newState)
        }
        
        let contentView = VStack(spacing: 0) {
            // 表头
            ExecuteScriptTableHeader()
                .padding(.top, 16)
            
            // 脚本列表（放在圆角矩形框中，带滚动）
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color("InnerFrame"))
                
                if executeScriptItems.isEmpty {
                    // 空状态显示
                    VStack(spacing: 12) {
                        Image(systemName: "terminal")
                            .font(.system(size: 32))
                            .foregroundColor(.secondary)
                        Text("暂无执行脚本")
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                        Text("点击下方添加脚本按钮开始添加")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        VStack(spacing: 0) {
                            ForEach(executeScriptItems, id: \.id) { item in
                                ExecuteScriptItemRow(
                                    item: Binding(
                                        get: { item },
                                        set: { newValue in
                                            if let index = executeScriptItems.firstIndex(where: { $0.id == item.id }) {
                                                executeScriptItems[index] = newValue
                                            }
                                        }
                                    ),
                                    isSelected: selectedItemId == item.id,
                                    isEditing: editingItemId == item.id,
                                    isDragging: isDragging && draggingItem?.id == item.id,
                                    onSelect: { 
                                        // 如果选择了另一行，先退出当前编辑态
                                        if editingItemId != nil && editingItemId != item.id {
                                            editingItemId = nil
                                        }
                                        selectedItemId = item.id 
                                    },
                                    onNameEdit: { newName in
                                        if let index = executeScriptItems.firstIndex(where: { $0.id == item.id }) {
                                            executeScriptItems[index].name = newName
                                            ContexMenuItems.saveExecuteScriptItems(executeScriptItems)
                                        }
                                        editingItemId = nil
                                    },
                                    onStartEdit: { editingItemId = item.id },
                                    onCancelEdit: { editingItemId = nil },
                                    onShowInMainMenuToggle: { newValue in
                                        if let index = executeScriptItems.firstIndex(where: { $0.id == item.id }) {
                                            executeScriptItems[index].isShowInMainMenu = newValue
                                            ContexMenuItems.saveExecuteScriptItems(executeScriptItems)
                                        }
                                    }
                                )
                                .onDrag {
                                    draggingItem = item
                                    isDragging = true
                                    return NSItemProvider(object: item.id.uuidString as NSString)
                                }
                                .onDrop(of: [.text], delegate: ExecuteScriptDropDelegate(
                                    item: item,
                                    items: $executeScriptItems,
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
            .padding(.vertical, 8)
               
            // 底部控制区域
            ExecuteScriptBottomControlArea(
                onAddScript: { showAddScriptSheet = true },
                onReset: resetToDefaults,
                onDelete: deleteSelectedItem
            )
            .background(Color.clear)
        }
        
        return SUISecondaryPageContainer(
            title: NSLocalizedString("执行脚本", comment: "Execute Script"),
            description: NSLocalizedString("通过右键菜单快速执行自定义脚本，支持Shell、Python、AppleScript等多种脚本类型", comment: "Execute custom scripts via context menu; supports Shell, Python, AppleScript, etc."),
            icon: Image("executeScript"),
            threeStateToggleState: threeStateToggleState,
            onThreeStateToggle: onThreeStateToggle
        ) {
            contentView
        }
        .onAppear {
            loadExecuteScriptItems()
        }
        .onChange(of: executeScriptItems) { _ in
            // 当项目列表发生变化时，自动保存数据
            ContexMenuItems.saveExecuteScriptItems(executeScriptItems)
        }
        .overlay(alignment: .center) {
            if showAddScriptSheet {
                AddScriptSheetView(
                    onCancel: { showAddScriptSheet = false },
                    onConfirm: { name, fileURL, acceptsFileParameter in
                        let fileExtension = fileURL.pathExtension.lowercased()
                        let scriptType: ScriptType
                        switch fileExtension {
                        case "sh":
                            scriptType = .shell
                        case "py":
                            scriptType = .python
                        case "scpt":
                            scriptType = .appleScript
                        case "js":
                            scriptType = .javascript
                        default:
                            scriptType = .shell
                        }
                        let newItem = ExecuteScriptItem(
                            name: name,
                            scriptPath: fileURL.path,
                            scriptType: scriptType,
                            isEnabled: true,
                            isShowInMainMenu: false,
                            acceptsFileParameter: acceptsFileParameter
                        )
                        executeScriptItems.append(newItem)
                        selectedItemId = newItem.id
                        do {
                            try ScriptManager.shared.installScript(newItem)
                        } catch {
                            NSLog("❌ 脚本安装失败: \(error.localizedDescription)")
                        }
                        ContexMenuItems.saveExecuteScriptItems(executeScriptItems)
                        showAddScriptSheet = false
                    }
                )
                .zIndex(1)
            }
            
            if showDeleteConfirmation {
                DeleteConfirmationDialog(
                    title: NSLocalizedString("删除脚本?", comment: ""),
                    onCancel: { showDeleteConfirmation = false },
                    onConfirm: {
                        showDeleteConfirmation = false
                        performDelete()
                    }
                )
                .zIndex(1000)
            }
        }
    }
    
    // MARK: - 数据加载和保存
    private func loadExecuteScriptItems() {
        executeScriptItems = ContexMenuItems.loadExecuteScriptItems()
    }
    
    private func toggleAllItems(enabled: Bool) {
        executeScriptItems = executeScriptItems.map { item in
            var newItem = item
            newItem.isEnabled = enabled
            return newItem
        }
        ContexMenuItems.saveExecuteScriptItems(executeScriptItems)
    }
    
    private func addScript() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.data] // 允许所有文件类型
        panel.title = "选择脚本文件"
        panel.message = "请选择一个脚本文件（支持 .sh, .py, .scpt, .js 等）"
        
        panel.begin { response in
            if response == .OK, let url = panel.url {
                // 获取文件信息
                let fileExtension = url.pathExtension.lowercased()
                
                // 根据文件扩展名确定脚本类型
                let scriptType: ScriptType
                switch fileExtension {
                case "sh":
                    scriptType = .shell
                case "py":
                    scriptType = .python
                case "scpt":
                    scriptType = .appleScript
                case "js":
                    scriptType = .javascript
                default:
                    scriptType = .shell // 默认为Shell
                }
                
                // 生成唯一名称
                let baseName = url.deletingPathExtension().lastPathComponent
                let newName = generateUniqueName(baseName: baseName)
                
                // 创建新的执行脚本项
                let newItem = ExecuteScriptItem(
                    name: newName,
                    scriptPath: url.path,
                    scriptType: scriptType,
                    isEnabled: true,
                    isShowInMainMenu: false,
                    acceptsFileParameter: false
                )
                
                // 添加到列表
                executeScriptItems.append(newItem)
                selectedItemId = newItem.id
                
                // 安装脚本到沙盒
                do {
                    try ScriptManager.shared.installScript(newItem)
                } catch {
                    NSLog("❌ 脚本安装失败: \(error.localizedDescription)")
                    // 这里可以添加用户通知
                }
                
                // 保存数据
                ContexMenuItems.saveExecuteScriptItems(executeScriptItems)
            }
        }
    }
    
    private func generateUniqueName(baseName: String) -> String {
        var name = baseName
        var counter = 1
        
        while executeScriptItems.contains(where: { $0.name == name }) {
            name = "\(baseName) \(counter)"
            counter += 1
        }
        
        return name
    }
    
    private func resetToDefaults() {
        // 删除所有现有脚本文件
        for item in executeScriptItems {
            ScriptManager.shared.uninstallScript(item)
        }
        
        // 清空所有现有脚本
        executeScriptItems.removeAll()
        
        // 创建两个默认脚本
        let disableScreensaverScript = ExecuteScriptItem(
            name: "禁止屏幕保护程序",
            scriptPath: "", // 空路径，将使用bundledScriptPath
            scriptType: .shell,
            isEnabled: true,
            isShowInMainMenu: false,
            acceptsFileParameter: false
        )
        
        let restoreScreensaverScript = ExecuteScriptItem(
            name: "恢复屏幕保护程序",
            scriptPath: "", // 空路径，将使用bundledScriptPath
            scriptType: .shell,
            isEnabled: true,
            isShowInMainMenu: false,
            acceptsFileParameter: false
        )
        
        // 添加默认脚本到列表
        executeScriptItems.append(disableScreensaverScript)
        executeScriptItems.append(restoreScreensaverScript)
        
        // 安装脚本到沙盒目录
        do {
            try ScriptManager.shared.installScript(disableScreensaverScript)
            try ScriptManager.shared.installScript(restoreScreensaverScript)
        } catch {
            NSLog("❌ 默认脚本安装失败: \(error.localizedDescription)")
        }
        
        // 保存更新后的脚本列表
        ContexMenuItems.saveExecuteScriptItems(executeScriptItems)
        selectedItemId = nil
    }
    
    private func deleteSelectedItem() {
        guard selectedItemId != nil else { return }
        showDeleteConfirmation = true
    }
    
    private func performDelete() {
        if let selectedId = selectedItemId,
           let itemToDelete = executeScriptItems.first(where: { $0.id == selectedId }) {
            // 从沙盒中删除脚本文件
            ScriptManager.shared.uninstallScript(itemToDelete)
            
            // 从列表中删除
            executeScriptItems.removeAll { $0.id == selectedId }
            selectedItemId = nil
            ContexMenuItems.saveExecuteScriptItems(executeScriptItems)
        }
    }
    
    private func calculateThreeStateToggleState() -> ThreeStateToggleState {
        if executeScriptItems.isEmpty {
            return .off
        }
        let allEnabled = executeScriptItems.allSatisfy { $0.isEnabled }
        let allDisabled = executeScriptItems.allSatisfy { !$0.isEnabled }
        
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
struct ExecuteScriptTableHeader: View {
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
            
            // 脚本类型列 - 文字左对齐
            Text("类型")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(width: 80, alignment: .leading)
            
            // 名称列 - 文字左对齐
            Text("名称 (双击名称进行编辑)")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            // 在主菜单显示列 - 文字左对齐
            Text("在主菜单显示")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(width: 120, alignment: .leading)
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 0)
    }
}

// MARK: - 项目行
struct ExecuteScriptItemRow: View {
    @Binding var item: ExecuteScriptItem
    let isSelected: Bool
    let isEditing: Bool
    let isDragging: Bool
    let onSelect: () -> Void
    let onNameEdit: (String) -> Void
    let onStartEdit: () -> Void
    let onCancelEdit: () -> Void
    let onShowInMainMenuToggle: (Bool) -> Void
    
    @State private var editingName = ""
    @FocusState private var isTextFieldFocused: Bool
    @State private var isCanceling: Bool = false  // 标记是否通过 ESC 取消
    @State private var previousEditingState: Bool = false  // 跟踪之前的编辑状态
    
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
            
            // 脚本类型列
            Text(item.scriptType.displayName)
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(width: 80, alignment: .leading)
            
            // 名称列
            if isEditing {
                TextField("", text: $editingName)
                    .font(.system(size: 12))
                    .textFieldStyle(PlainTextFieldStyle())
                    .focused($isTextFieldFocused)
                    .onSubmit {
                        // 回车时立即保存并退出编辑
                        onNameEdit(editingName)
                    }
                    .onExitCommand {
                        // ESC 键取消编辑
                        isCanceling = true
                        onCancelEdit()
                        editingName = item.name
                    }
                    .onAppear {
                        // 进入编辑态时设置当前名称并自动聚焦
                        editingName = item.name
                        isCanceling = false
                        // 延迟聚焦以确保 TextField 已经渲染
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            isTextFieldFocused = true
                        }
                    }
            } else {
                Text(item.name)
                    .font(.system(size: 12))
                    .foregroundColor(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture(count: 2) {
                        // 双击开始编辑（阻止事件传播到行的单击）
                        onStartEdit()
                    }
                    .onTapGesture {
                        // 单击名称列时也选择行（但双击会优先触发）
                        if !isEditing {
                            onSelect()
                        }
                    }
            }
            
            // 在主菜单显示列
            Toggle("", isOn: Binding(
                get: { item.isShowInMainMenu },
                set: { newValue in
                    onShowInMainMenuToggle(newValue)
                }
            ))
            .toggleStyle(.checkbox)
            .labelsHidden()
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
            // 单击行时选择（点击名称列时会通过名称列的 onTapGesture 处理）
            // 如果正在编辑，onChange(of: isEditing) 会处理保存
            onSelect()
        }
        .onChange(of: isEditing) { newValue in
            // 当编辑状态从 true 变为 false 时，如果不是取消操作，就保存
            // 这样可以确保无论是通过点击其他地方还是其他方式结束编辑，都能保存
            if !newValue && previousEditingState && !isCanceling {
                // 捕获当前的 editingName 值（在视图更新之前，立即捕获）
                let currentEditingName = editingName
                // 保存当前编辑的名称（使用最新的 editingName 值）
                let currentName = currentEditingName.isEmpty ? item.name : currentEditingName
                if currentName != item.name {
                    // 立即保存，确保在状态更新前保存
                    onNameEdit(currentName)
                }
            }
            // 更新之前的编辑状态（必须在保存之后更新）
            previousEditingState = newValue
            // 重置取消标记
            if !newValue {
                isCanceling = false
            }
        }
        .onAppear {
            // 初始化之前的编辑状态
            previousEditingState = isEditing
        }
    }
}

// MARK: - 底部控制区域
struct ExecuteScriptBottomControlArea: View {
    let onAddScript: () -> Void
    let onReset: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        HStack {
            // 左侧：添加脚本按钮
            Button(action: onAddScript) {
                HStack(spacing: 4) {
                    Image(systemName: "plus")
                        .font(.system(size: 10))
                    Text("添加脚本")
                        .font(.system(size: 12))
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            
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

// MARK: - 新增：添加脚本弹窗
struct AddScriptSheetView: View {
    let onCancel: () -> Void
    let onConfirm: (String, URL, Bool) -> Void
    
    @State private var scriptName: String = ""
    @State private var selectedFileURL: URL?
    @State private var fileDisplayName: String = "请选择脚本文件"
    @State private var acceptsFileParameter: Bool = false
    
    var body: some View {
        VStack(spacing: 0) {
            // 标题（居中，15号，semibold，上边距16）
            HStack { Spacer() }
                .frame(height: 0)
                .padding(.top, 16)
            Text("添加脚本")
                .font(.system(size: 15, weight: .semibold))
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.bottom, 12)
            // 分割线：标题下方12px，左右与输入框一致（16）
            Rectangle()
                .fill(Color.primary.opacity(0.1))
                .frame(height: 1)
                .padding(.horizontal, 16)
                .padding(.bottom, 24) // 12(分割线下间距) + 24 = 与标题到第一行总间距36
            
            // 表单
            VStack(alignment: .leading, spacing: 16) {
                // 名称输入（无副标题，使用占位提示）
                TextField("请输入脚本名称", text: $scriptName)
                    .font(.system(size: 13))
                    .textFieldStyle(PlainTextFieldStyle())
                    .padding(.horizontal, 10)
                    .frame(height: 42)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.08)))
                
                // 脚本文件选择（按钮在框内靠右）
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.primary.opacity(0.08))
                    HStack(spacing: 8) {
                        Text(selectedFileURL == nil ? NSLocalizedString("请选择脚本文件", comment: ""): fileDisplayName)
                            .font(.system(size: 13))
                            .foregroundColor(selectedFileURL == nil ? Color(nsColor: .placeholderTextColor) : Color.primary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Button("选择") { pickFile() }
                            .buttonStyle(SecondaryButtonStyle())
                    }
                    .padding(.horizontal, 10)
                }
                .frame(height: 42)
                
                // 文件参数选项
                HStack {
                    Toggle("接收选中的文件作为参数", isOn: $acceptsFileParameter)
                        .font(.system(size: 13))
                        .toggleStyle(.checkbox)
                }
                .padding(.top, 4)
                
                // 这部分屏蔽掉 
                // VStack(alignment: .leading, spacing: 6) {
                //     Text("设置执行参数（可在执行时设置）")
                //         .font(.system(size: 12))
                //         .foregroundColor(.secondary)
                //     RoundedRectangle(cornerRadius: 8)
                //         .fill(Color.primary.opacity(0.08))
                //         .frame(height: 160)
                //         .overlay(
                //             Text("输入执行参数")
                //                 .font(.system(size: 12))
                //                 .foregroundColor(.secondary)
                //                 .padding(.leading, 8), alignment: .topLeading
                //         )
                // }
            }
            .padding(.horizontal, 16)
//            .padding(.top, 12)
            
            Spacer()
            
            // 底部按钮
            HStack {
                Spacer()
                Button("取消") { onCancel() }
                    .buttonStyle(SecondaryButtonStyle())
                Button("确定") {
                    if let url = selectedFileURL {
                        onConfirm(scriptName.isEmpty ? (url.deletingPathExtension().lastPathComponent) : scriptName, url, acceptsFileParameter)
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(selectedFileURL == nil)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
        }
        .frame(width: 350, height: 300)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .appFill()
                .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
        )
    }
    
    private func pickFile() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.data]
        panel.title = "选择脚本文件"
        panel.message = "请选择一个脚本文件（支持 .sh, .py, .scpt, .js 等）"
        if panel.runModal() == .OK, let url = panel.url {
            selectedFileURL = url
            fileDisplayName = url.lastPathComponent
            if scriptName.isEmpty {
                scriptName = url.deletingPathExtension().lastPathComponent
            }
        }
    }
}

// MARK: - 拖拽代理
struct ExecuteScriptDropDelegate: DropDelegate {
    let item: ExecuteScriptItem
    @Binding var items: [ExecuteScriptItem]
    @Binding var draggingItem: ExecuteScriptItem?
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
        ContexMenuItems.saveExecuteScriptItems(items)
        return true
    }
}

#Preview {
    SUIExecuteScriptModalView()
        .frame(width: 542, height: 604)
}
