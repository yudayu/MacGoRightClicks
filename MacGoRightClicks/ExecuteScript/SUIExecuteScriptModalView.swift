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
                    .fill(.regularMaterial)
                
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
                            ForEach(Array(executeScriptItems.enumerated()), id: \.offset) { index, item in
                                ExecuteScriptItemRow(
                                    item: $executeScriptItems[index],
                                    isSelected: selectedItemId == item.id,
                                    onSelect: { selectedItemId = item.id },
                                    onNameEdit: { newName in
                                        executeScriptItems[index].name = newName
                                        ContexMenuItems.saveExecuteScriptItems(executeScriptItems)
                                    },
                                    onShowInMainMenuToggle: { newValue in
                                        executeScriptItems[index].isShowInMainMenu = newValue
                                        ContexMenuItems.saveExecuteScriptItems(executeScriptItems)
                                    }
                                )
                                
                                if index < executeScriptItems.count - 1 {
                                    Rectangle()
                                        .fill(Color.primary.opacity(0.1))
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
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
               
            // 底部控制区域
            ExecuteScriptBottomControlArea(
                onAddScript: addScript,
                onReset: resetToDefaults,
                onDelete: deleteSelectedItem
            )
            .background(Color.clear)
        }
        
        return SUISecondaryPageContainer(
            title: "执行脚本",
            description: "通过右键菜单快速执行自定义脚本，支持Shell、Python、AppleScript等多种脚本类型",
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
                    isShowInMainMenu: false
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
        executeScriptItems = ContexMenuItems.defaultExecuteScriptItems()
        ContexMenuItems.saveExecuteScriptItems(executeScriptItems)
        selectedItemId = nil
    }
    
    private func deleteSelectedItem() {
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
    let onSelect: () -> Void
    let onNameEdit: (String) -> Void
    let onShowInMainMenuToggle: (Bool) -> Void
    
    @State private var isEditingName = false
    @State private var editingName = ""
    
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
            if isEditingName {
                TextField("", text: $editingName)
                    .font(.system(size: 12))
                    .textFieldStyle(PlainTextFieldStyle())
                    .onSubmit {
                        onNameEdit(editingName)
                        isEditingName = false
                    }
                    .onExitCommand {
                        isEditingName = false
                        editingName = item.name
                    }
            } else {
                Text(item.name)
                    .font(.system(size: 12))
                    .foregroundColor(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .onTapGesture(count: 2) {
                        editingName = item.name
                        isEditingName = true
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
        .background(isSelected ? Color.accentColor.opacity(0.2) : Color.clear)
        .onTapGesture {
            onSelect()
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
                .buttonStyle(ExecuteScriptButtonStyle())
                
                Button("删除") {
                    onDelete()
                }
                .buttonStyle(ExecuteScriptButtonStyle())
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 16)
    }
}

// MARK: - 按钮样式
struct ExecuteScriptButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.label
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
    SUIExecuteScriptModalView()
        .frame(width: 542, height: 604)
}
