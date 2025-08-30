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
    
    var body: some View {
        SUISecondaryPageContainer(
            title: "访问文件夹/网页",
            description: "快速访问常用文件夹和网址，支持自定义配置，提升访问效率",
            icon: Image("quickAccessLink"),
            toggleBinding: $isEnabled,
            threeStateToggleState: calculateThreeStateToggleState(),
            onThreeStateToggle: { enabled in
                toggleAllItems(enabled)
            }
        ) {
            VStack(spacing: 0) {
                // 表头
                AccessFolderWebTableHeader()
                    .padding(.top, 16)
                
                // 文件夹列表
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(.regularMaterial)
                    
                    if getFolderItems().isEmpty {
                        Text("暂无文件夹")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        ScrollView {
                            VStack(spacing: 0) {
                                ForEach(Array(getFolderItems().enumerated()), id: \.offset) { index, item in
                                    let globalIndex = getGlobalIndex(for: item)
                                    AccessFolderWebItemRow(
                                        item: $quickAccessItems[globalIndex],
                                        isSelected: selectedRowIndex == globalIndex,
                                        onToggle: { enabled in
                                            quickAccessItems[globalIndex].isEnabled = enabled
                                        },
                                        onSelect: {
                                            selectedRowIndex = globalIndex
                                        }
                                    )
                                    
                                    if index < getFolderItems().count - 1 {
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
                
                // 网页列表
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(.regularMaterial)
                    
                    if getWebItems().isEmpty {
                        Text("暂无网页")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        ScrollView {
                            VStack(spacing: 0) {
                                ForEach(Array(getWebItems().enumerated()), id: \.offset) { index, item in
                                    let globalIndex = getGlobalIndex(for: item)
                                    AccessFolderWebItemRow(
                                        item: $quickAccessItems[globalIndex],
                                        isSelected: selectedRowIndex == globalIndex,
                                        onToggle: { enabled in
                                            quickAccessItems[globalIndex].isEnabled = enabled
                                        },
                                        onSelect: {
                                            selectedRowIndex = globalIndex
                                        }
                                    )
                                    
                                    if index < getWebItems().count - 1 {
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
                .padding(.top, 4)
                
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
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.directoryURL = FileManager.default.homeDirectoryForCurrentUser
        
        panel.begin { response in
            guard response == .OK,
                  let folderURL = panel.url else { return }
            
            let folderPath = folderURL.path
            let newItem = QuickAccessItem(path: folderPath)
            
            // 找到第一个类型为 .webLink 的项的索引
            if let webLinkIndex = quickAccessItems.firstIndex(where: { $0.type == .webLink }) {
                // 在该索引之前插入 newItem
                quickAccessItems.insert(newItem, at: webLinkIndex)
            } else {
                // 如果没有找到 .webLink 类型的项，则直接添加到末尾
                quickAccessItems.append(newItem)
            }
            
            // 更新UI
            DispatchQueue.main.async {
                selectedRowIndex = getGlobalIndex(for: newItem)
            }
        }
    }
    
    private func addWeb() {
        // TODO: 实现添加网页功能
        print("添加网页")
    }
    
    private func resetToDefaults() {
        quickAccessItems = ContexMenuItems.defaultQuickAccessItems()
        isEnabled = true
    }
    
    private func deleteSelectedItem() {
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
            Text("名称")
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
            Text(item.path)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isSelected ? Color.accentColor.opacity(0.2) : Color.clear)
        )
        .onTapGesture {
            onSelect()
        }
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
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.accentColor)
                    )
                }
                .buttonStyle(PlainButtonStyle())
                
                // 添加文件夹按钮
                Button(action: onAddFolder) {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 10))
                        Text("添加文件夹")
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
                    .buttonStyle(AccessFolderWebButtonStyle())
                    
                    Button("删除") {
                        onDelete()
                    }
                    .buttonStyle(AccessFolderWebButtonStyle())
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 16)
    }
}

// MARK: - 按钮样式
struct AccessFolderWebButtonStyle: ButtonStyle {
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
    SUIAccessFolderWebModalView()
        .frame(width: 542, height: 604)
}
