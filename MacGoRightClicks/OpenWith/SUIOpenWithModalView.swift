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
    
    let onBackTap: () -> Void
    
    var body: some View {
        let threeStateToggleState = calculateThreeStateToggleState()
        let onThreeStateToggle: (Bool) -> Void = { newState in
            toggleAllItems(enabled: newState)
        }
        
        let contentView = VStack(spacing: 0) {
            // 表头
            OpenWithTableHeader()
                .padding(.top, 16)
            
            // 应用列表（放在圆角矩形框中，带滚动）
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(.regularMaterial)
                
                if openWithItems.isEmpty {
                    // 空状态显示
                    VStack(spacing: 12) {
                        Image(systemName: "app")
                            .font(.system(size: 32))
                            .foregroundColor(.secondary)
                        Text("暂无打开方式应用")
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                        Text("点击下方添加应用按钮开始添加")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        VStack(spacing: 0) {
                            ForEach(Array(openWithItems.enumerated()), id: \.offset) { index, item in
                                OpenWithItemRow(
                                    item: $openWithItems[index],
                                    isSelected: selectedItemId == item.id,
                                    onSelect: { selectedItemId = item.id },
                                    onToggle: { isEnabled in
                                        openWithItems[index].isEnabled = isEnabled
                                        saveOpenWithItems()
                                    },
                                    onDelete: {
                                        openWithItems.remove(at: index)
                                        saveOpenWithItems()
                                    }
                                )
                                
                                if index < openWithItems.count - 1 {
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
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
               
            // 底部控制区域
            OpenWithBottomControlArea(
                onAddApp: addNewApp,
                onReset: resetToDefault,
                onDelete: deleteSelectedItem
            )
            .background(Color.clear)
        }
        
        return SUISecondaryPageContainer(
            title: "打开方式",
            description: "管理右键菜单中的打开方式选项，可以添加、删除和配置应用程序",
            icon: Image("openWith"),
            threeStateToggleState: threeStateToggleState,
            onThreeStateToggle: onThreeStateToggle
        ) {
            contentView
        }
        .onAppear {
            loadOpenWithItems()
        }
        .onChange(of: openWithItems) { _ in
            // 当项目列表发生变化时，自动保存数据
            saveOpenWithItems()
        }
    }
    
    // MARK: - 数据加载和保存
    private func loadOpenWithItems() {
        openWithItems = ContexMenuItems.loadOpenWithItems()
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
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [UTType.application]
        panel.title = "选择应用程序"
        
        if panel.runModal() == .OK {
            guard let url = panel.url else { return }
            
            let appPath = url.path
            let bundle = Bundle(url: url)
            
            let appName = bundle?.infoDictionary?["CFBundleDisplayName"] as? String
                ?? bundle?.infoDictionary?["CFBundleName"] as? String
                ?? url.deletingPathExtension().lastPathComponent
            
            let bundleID = bundle?.bundleIdentifier ?? ""
            
            // 获取应用图标
            let appIcon = NSWorkspace.shared.icon(forFile: appPath)
            let resizedIcon = ContexMenuItems.resizeIcon(appIcon, to: NSSize(width: 20, height: 20))
            let iconPath = ContexMenuItems.saveIconToSandbox(resizedIcon, withName: appName)
            
            let newItem = OpenWithItem(
                icon: iconPath,
                name: appName,
                bundleIdentifier: bundleID,
                path: appPath,
                isEnabled: true,
                isShowInMainMenu: false
            )
            
            openWithItems.append(newItem)
            selectedItemId = newItem.id
            saveOpenWithItems()
        }
    }
    
    private func resetToDefault() {
        openWithItems = ContexMenuItems.defaultOpenWithItems()
        saveOpenWithItems()
        selectedItemId = nil
    }
    
    private func deleteSelectedItem() {
        if let selectedId = selectedItemId {
            openWithItems.removeAll { $0.id == selectedId }
            selectedItemId = nil
            saveOpenWithItems()
        }
    }
    
    private func saveOpenWithItems() {
        ContexMenuItems.saveOpenWithItems(openWithItems)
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

// MARK: - 应用项行
struct OpenWithItemRow: View {
    @Binding var item: OpenWithItem
    let isSelected: Bool
    let onSelect: () -> Void
    let onToggle: (Bool) -> Void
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
            
            // 图标列
            OpenWithItemIcon(icon: item.icon)
                .frame(width: 60, alignment: .leading)
            
            // 名称列
            Text(item.name)
                .font(.system(size: 12))
                .foregroundColor(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            // 选项列
            OpenWithItemOptions(
                item: item,
                onShowInMainMenuToggle: { newValue in
                    var updatedItem = item
                    updatedItem.isShowInMainMenu = newValue
                    onToggle(updatedItem.isEnabled) // 触发保存
                }
            )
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

// MARK: - 应用项图标
struct OpenWithItemIcon: View {
    let icon: String
    
    var body: some View {
        if let image = NSImage(contentsOfFile: icon) {
            Image(nsImage: image)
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

// MARK: - 应用项选项
struct OpenWithItemOptions: View {
    let item: OpenWithItem
    let onShowInMainMenuToggle: (Bool) -> Void
    
    var body: some View {
        Toggle("", isOn: Binding(
            get: { item.isShowInMainMenu },
            set: { onShowInMainMenuToggle($0) }
        ))
        .toggleStyle(.checkbox)
        .labelsHidden()
        .scaleEffect(0.8)
    }
}

// MARK: - 底部控制区域
struct OpenWithBottomControlArea: View {
    let onAddApp: () -> Void
    let onReset: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        HStack {
            // 左侧：添加应用按钮
            Button(action: onAddApp) {
                HStack(spacing: 4) {
                    Image(systemName: "plus")
                        .font(.system(size: 10))
                    Text("添加应用")
                        .font(.system(size: 12))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.accentColor)
                )
            }
            .buttonStyle(PlainButtonStyle())
            
            Spacer()
            
            // 右侧：重置和删除按钮
            HStack(spacing: 8) {
                Button("重置") {
                    onReset()
                }
                .buttonStyle(OpenWithButtonStyle())
                
                Button("删除") {
                    onDelete()
                }
                .buttonStyle(OpenWithButtonStyle())
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 16)
    }
}

// MARK: - 按钮样式
struct OpenWithButtonStyle: ButtonStyle {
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
    SUIOpenWithModalView(onBackTap: {})
        .frame(width: 542, height: 604)
}
