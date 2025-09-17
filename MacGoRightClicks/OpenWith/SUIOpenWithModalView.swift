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
    @State private var scanProgress: Double = 0.0
    
    let onBackTap: () -> Void
    
    var body: some View {
        SUISecondaryPageContainer(
            title: "打开方式",
            description: "管理右键菜单中的打开方式选项，可以添加、删除和配置应用程序",
            icon: Image("openWith"),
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
                        .fill(.regularMaterial)
                    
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
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                   
                // 扫描进度指示器
                if isScanning {
                    VStack(spacing: 8) {
                        ProgressView(value: scanProgress, total: 1.0)
                            .progressViewStyle(LinearProgressViewStyle())
                            .frame(height: 4)
                        
                        Text("正在扫描已安装的应用程序...")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                }
                
                // 底部控制区域
                OpenWithBottomControlArea(
                    onAddApp: addNewApp,
                    onReset: resetToDefault,
                    onDelete: deleteSelectedItem,
                    onScanApps: scanInstalledApps,
                    isScanning: isScanning
                )
                .background(Color.clear)
            }
        }
        .onAppear {
            // 优先加载已有配置
            loadOpenWithItems()
            // 首次进入且未配置过则自动扫描，避免显示任何默认/QuickLaunch 风格列表
            if !ContexMenuItems.checkOpenWithAvailable() {
                openWithItems = []
                scanInstalledApps()
            }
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
        // 清空并触发重新扫描
        openWithItems = []
        selectedItemId = nil
        saveOpenWithItems()
        scanInstalledApps()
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
    
    // MARK: - 自动扫描功能
    private func scanInstalledApps() {
        isScanning = true
        scanProgress = 0.0
        
        DispatchQueue.global(qos: .userInitiated).async {
            // 模拟扫描进度
            DispatchQueue.main.async {
                self.scanProgress = 0.3
            }
            
            // 执行扫描
            let scannedItems = ContexMenuItems.scanInstalledDirectoryEditors()
            
            DispatchQueue.main.async {
                self.scanProgress = 0.7
            }
            
            // 合并现有项目和扫描到的项目（去重）
            var existingItems = self.openWithItems
            let existingBundleIDs = Set(existingItems.map { $0.bundleIdentifier })
            
            let newItems = scannedItems.filter { !existingBundleIDs.contains($0.bundleIdentifier) }
            existingItems.append(contentsOf: newItems)
            
            DispatchQueue.main.async {
                self.scanProgress = 1.0
                
                // 更新列表
                self.openWithItems = existingItems
                self.saveOpenWithItems()
                
                // 延迟隐藏进度条
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    self.isScanning = false
                    self.scanProgress = 0.0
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
    let onScanApps: () -> Void
    let isScanning: Bool
    
    var body: some View {
        HStack {
            // 左侧：添加应用和扫描应用按钮
            HStack(spacing: 8) {
                Button(action: onAddApp) {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 10))
                        Text("添加应用")
                            .font(.system(size: 12))
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                
                Button(action: onScanApps) {
                    HStack(spacing: 4) {
                        if isScanning {
                            ProgressView()
                                .scaleEffect(0.6)
                        } else {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 10))
                        }
                        Text(isScanning ? "扫描中..." : "扫描应用")
                            .font(.system(size: 12))
                    }
                }
                .buttonStyle(OpenWithButtonStyle())
                .disabled(isScanning)
            }
            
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
