//
//  SUICustomIconsModalView.swift
//  MacGoRightClicks
//
//   Created by Yu Dayu on 2025/8/22.
//

import SwiftUI
import AppKit

struct SUICustomIconsModalView: View {
    @State private var isEnabled = true
    @State private var customIconItems: [CustomIconItem] = []
    @State private var selectedItemId: UUID?
    @State private var showAddIconSheet = false
    
    var body: some View {
        let threeStateToggleState = calculateThreeStateToggleState()
        let onThreeStateToggle: (Bool) -> Void = { newState in
            toggleAllItems(enabled: newState)
            // 同步全局启用状态，供 FinderSync 读取
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                sharedDefaults.set(newState, forKey: UserDefaultsKeys.customIconsEnable)
                sharedDefaults.synchronize()
            }
        }
        
        let contentView = VStack(spacing: 0) {
            // 表头
            CustomIconsTableHeader()
                .padding(.top, 16)
            
            // 图标列表（放在圆角矩形框中，带滚动）
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(.regularMaterial)
                
                if customIconItems.isEmpty {
                    // 空状态显示
                    VStack(spacing: 12) {
                        Image(systemName: "photo")
                            .font(.system(size: 32))
                            .foregroundColor(.secondary)
                        Text("暂无自定义图标")
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                        Text("点击下方添加图标按钮开始添加")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        VStack(spacing: 0) {
                            ForEach(Array(customIconItems.enumerated()), id: \.offset) { index, item in
                                CustomIconsItemRow(
                                    item: $customIconItems[index],
                                    isSelected: selectedItemId == item.id,
                                    onSelect: { selectedItemId = item.id },
                                    onNameEdit: { newName in
                                        customIconItems[index].name = newName
                                        ContexMenuItems.saveCustomIconItems(customIconItems)
                                    }
                                )
                                
                                if index < customIconItems.count - 1 {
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
            CustomIconsBottomControlArea(
                onAddIcon: { showAddIconSheet = true },
                onReset: resetToDefaults,
                onDelete: deleteSelectedItem
            )
            .background(Color.clear)
        }
        
        return SUISecondaryPageContainer(
            title: "自定义图标",
            description: "为文件和文件夹设置自定义图标,提升视觉识别与分类效率,支持图库或自定义图片",
            icon: Image("customIcon_big"),
            threeStateToggleState: threeStateToggleState,
            onThreeStateToggle: onThreeStateToggle
        ) {
            contentView
        }
        .onAppear {
            loadCustomIconItems()
        }
        .onChange(of: customIconItems) { _ in
            // 当项目列表发生变化时，自动保存数据
            ContexMenuItems.saveCustomIconItems(customIconItems)
        }
        .overlay(alignment: .center) {
            if showAddIconSheet {
                AddIconSheetView(
                    onCancel: { showAddIconSheet = false },
                    onConfirm: { name, fileURL in
                        let baseName = fileURL.deletingPathExtension().lastPathComponent
                        let finalName = name.isEmpty ? baseName : name
                        let uniqueName = generateUniqueName(baseName: finalName)
                        let newItem = CustomIconItem(
                            icon: fileURL.lastPathComponent,
                            size: "128*128",
                            name: uniqueName,
                            isEnabled: true
                        )
                        customIconItems.append(newItem)
                        selectedItemId = newItem.id
                        ContexMenuItems.saveCustomIconItems(customIconItems)
                        showAddIconSheet = false
                    }
                )
                .frame(width: 400, height: 530)
                .background(Color(nsColor: .windowBackgroundColor))
                .cornerRadius(16)
                .shadow(color: Color.black.opacity(0.2), radius: 20, x: 0, y: 8)
                .zIndex(1)
            }
        }
    }
    
    // MARK: - 数据加载和保存
    private func loadCustomIconItems() {
        customIconItems = ContexMenuItems.loadCustomIconItems()
    }
    
    private func toggleAllItems(enabled: Bool) {
        customIconItems = customIconItems.map { item in
            var newItem = item
            newItem.isEnabled = enabled
            return newItem
        }
        ContexMenuItems.saveCustomIconItems(customIconItems)
    }
    
    private func addIcon() { }
    
    private func generateUniqueName(baseName: String) -> String {
        var name = baseName
        var counter = 1
        
        while customIconItems.contains(where: { $0.name == name }) {
            name = "\(baseName) \(counter)"
            counter += 1
        }
        
        return name
    }
    
    private func resetToDefaults() {
        customIconItems = ContexMenuItems.defaultCustomIconItems()
        ContexMenuItems.saveCustomIconItems(customIconItems)
        selectedItemId = nil
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            let enabled = customIconItems.contains { $0.isEnabled }
            sharedDefaults.set(enabled, forKey: UserDefaultsKeys.customIconsEnable)
            sharedDefaults.synchronize()
        }
    }
    
    private func deleteSelectedItem() {
        if let selectedId = selectedItemId {
            customIconItems.removeAll { $0.id == selectedId }
            selectedItemId = nil
            ContexMenuItems.saveCustomIconItems(customIconItems)
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                let enabled = customIconItems.contains { $0.isEnabled }
                sharedDefaults.set(enabled, forKey: UserDefaultsKeys.customIconsEnable)
                sharedDefaults.synchronize()
            }
        }
    }
    
    private func calculateThreeStateToggleState() -> ThreeStateToggleState {
        if customIconItems.isEmpty {
            return .off
        }
        let allEnabled = customIconItems.allSatisfy { $0.isEnabled }
        let allDisabled = customIconItems.allSatisfy { !$0.isEnabled }
        
        if allEnabled {
            return .on
        } else if allDisabled {
            return .off
        } else {
            return .mixed
        }
    }
}

// MARK: - 添加图标弹窗
struct AddIconSheetView: View {
    let onCancel: () -> Void
    let onConfirm: (String, URL) -> Void
    
    @State private var iconName: String = ""
    @State private var selectedFileURL: URL?
    @State private var fileDisplayName: String = "请选择图标文件"
    @State private var targetType: IconTargetType = .file
    @State private var themeColor: Color = Color(hex: "56C1FF")
    
    var body: some View {
        VStack(spacing: 0) {
            HStack { Spacer() }
                .frame(height: 0)
                .padding(.top, 16)
            Text("添加图标")
                .font(.system(size: 15, weight: .semibold))
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.bottom, 12)
            Rectangle()
                .fill(Color.primary.opacity(0.1))
                .frame(height: 1)
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            
            HStack {
                Spacer()
                ZStack {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.primary.opacity(0.06))
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(Color.primary.opacity(0.12), lineWidth: 1)
                        )
                    HStack(spacing: 0) {
                        Button(action: { targetType = .file }) {
                            Text("文件图标")
                                .font(.system(size: 13))
                                .foregroundColor(targetType == .file ? Color("AccentColor") : .secondary)
                                .frame(width: 184, height: 28)
                                .background(
                                    RoundedRectangle(cornerRadius: 6)
                                    .fill(Color.white.opacity(targetType == .file ? 0.3 : 0.0))
                                )
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Button(action: { targetType = .folder }) {
                            Text("文件夹图标")
                                .font(.system(size: 13))
                                .foregroundColor(targetType == .folder ? Color("AccentColor") : .secondary)
                                .frame(width: 184, height: 28)
                                .background(
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(Color.white.opacity(targetType == .folder ? 0.3 : 0.0))
                                )
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    .frame(width: 368, height: 28)
                }
                .frame(width: 368, height: 28)
                Spacer()
            }
            .padding(.bottom, 16)
            
            Group {
                if targetType == .file {
                    FileIconFormView(
                        iconName: $iconName,
                        selectedFileURL: $selectedFileURL,
                        fileDisplayName: $fileDisplayName,
                        onPickFile: { pickFile() }
                    )
                } else {
                    FolderIconFormView(
                        iconName: $iconName,
                        selectedFileURL: $selectedFileURL,
                        fileDisplayName: $fileDisplayName,
                        onPickFile: { pickFile() },
                        themeColor: $themeColor
                    )
                }
            }
            .padding(.horizontal, 16)
            
            Spacer()
            
            HStack {
                Spacer()
                Button("取消") { onCancel() }
                    .buttonStyle(SecondaryButtonStyle())
                Button("确定") {
                    if let url = selectedFileURL {
                        let fallbackName = url.deletingPathExtension().lastPathComponent
                        onConfirm(iconName.isEmpty ? fallbackName : iconName, url)
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(selectedFileURL == nil)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
        }
        .frame(width: 400, height: 530)
    }
    
    private func pickFile() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.image]
        panel.title = "选择图标文件"
        panel.message = "请选择一个图片文件作为自定义图标"
        if panel.runModal() == .OK, let url = panel.url {
            selectedFileURL = url
            fileDisplayName = url.lastPathComponent
            if iconName.isEmpty {
                iconName = url.deletingPathExtension().lastPathComponent
            }
        }
    }
}

private enum IconTargetType: String {
    case file
    case folder
}

// MARK: - 文件图标表单
private struct FileIconFormView: View {
    @Binding var iconName: String
    @Binding var selectedFileURL: URL?
    @Binding var fileDisplayName: String
    let onPickFile: () -> Void
    
    var body: some View {
        VStack { Spacer(minLength: 0) }
    }
}

// MARK: - 文件夹图标表单
private struct FolderIconFormView: View {
    @Binding var iconName: String
    @Binding var selectedFileURL: URL?
    @Binding var fileDisplayName: String
    let onPickFile: () -> Void
    @Binding var themeColor: Color
    @State private var initialThemeColor: Color = Color(hex: "56C1FF")
    @State private var iconSize: Double = 100
    @State private var isEmojiExpanded: Bool = false
    @State private var allEmojis: [String] = []
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 32) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.white.opacity(0.3))
                    Image("folderIcon")
                        .resizable()
                        .renderingMode(.original)
                        .colorMultiply(themeColor)
                        .frame(width: 100, height: 100)
                }
                .frame(width: 116, height: 116)

                VStack(alignment: .leading, spacing: 8) {
                    Text("主题颜色")
                        .font(.system(size: 13))
                        .foregroundColor(.primary)
                    HStack(spacing: 8) {
                        FolderThemeColorSelector(themeColor: $themeColor)
                        Button("重置") {
                            themeColor = initialThemeColor
                        }
                        .buttonStyle(PlainButtonStyle())
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        
                        Spacer()
                    }

                    // 图标大小
                    VStack(spacing: 8) {
                        Text("图标大小")
                            .font(.system(size: 13))
                            .foregroundColor(.primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Slider(value: $iconSize, in: 60...116)
                            .tint(Color("AccentColor"))
                            .controlSize(.small)
//                            .padding(.trailing, 16)
                    }
                    .padding(.top, 12)
                    
                    // emoji 列表（可展开/收起）
                    HStack {
                        Text("emoji列表")
                            .font(.system(size: 13))
                            .foregroundColor(.primary)
                        Spacer()
                        Button(action: { withAnimation(.easeInOut(duration: 0.2)) { isEmojiExpanded.toggle() } }) {
                            Image(systemName: isEmojiExpanded ? "chevron.down" : "chevron.right")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.primary)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 8)

                    if isEmojiExpanded {
                        let columns = Array(repeating: GridItem(.flexible(minimum: 40), spacing: 4, alignment: .center), count: 5)
                        ScrollView {
                            LazyVGrid(columns: columns, spacing: 4) {
                                ForEach(allEmojis, id: \.self) { emoji in
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 6)
                                            .fill(Color.white.opacity(0.10))
                                        Text(emoji)
                                            .font(.system(size: 20))
                                    }
                                    .frame(height: 40)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        // 仅网格区域可滚动，高度最多显示5行
                        .frame(height: 4 * 40 + 3 * 4 + 8)
                    }
                }
            }
            Spacer()
        }
        .onAppear {
            initialThemeColor = themeColor
            if allEmojis.isEmpty {
                allEmojis = generateSystemEmojiList()
            }
        }
    }
}

// 生成系统可渲染的 Emoji 列表（基于常见 Unicode 区段并用 isEmoji 过滤）
private func generateSystemEmojiList() -> [String] {
    // 常见 Emoji 所在的 Unicode 区段集合（并非完整，但覆盖 macOS 常用范围）
    let ranges: [ClosedRange<Int>] = [
        0x2600...0x26FF,   // Misc symbols
        0x2700...0x27BF,   // Dingbats
        0x1F300...0x1F5FF, // Misc Symbols and Pictographs
        0x1F600...0x1F64F, // Emoticons
        0x1F680...0x1F6FF, // Transport and Map
        0x1F700...0x1F77F, // Alchemical Symbols
        0x1F780...0x1F7FF, // Geometric Shapes Extended
        0x1F800...0x1F8FF, // Supplemental Arrows-C
        0x1F900...0x1F9FF, // Supplemental Symbols and Pictographs
        0x1FA00...0x1FAFF  // Symbols and Pictographs Extended-A
    ]

    var set = Set<String>()
    for range in ranges {
        for code in range {
            if let scalar = UnicodeScalar(code) {
                if scalar.properties.isEmoji { // 仅取具有 emoji 属性的字符
                    let s = String(scalar)
                    // 过滤不可见控制字符
                    if !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        set.insert(s)
                    }
                }
            }
        }
    }
    // 粗略升序排序，保证稳定展示
    let sorted = set.sorted { $0 < $1 }
    return sorted
}

// MARK: - 表头
struct CustomIconsTableHeader: View {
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
            
            // 尺寸列 - 文字左对齐
            Text("尺寸")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(width: 80, alignment: .leading)
            
            // 名称列 - 文字左对齐
            Text("名称 (双击名称进行编辑)")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 0)
    }
}

// MARK: - 项目行
struct CustomIconsItemRow: View {
    @Binding var item: CustomIconItem
    let isSelected: Bool
    let onSelect: () -> Void
    let onNameEdit: (String) -> Void
    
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
            
            // 图标列
            CustomIconsItemIcon(icon: item.icon)
                .frame(width: 60, alignment: .leading)
            
            // 尺寸列
            Text(item.size)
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
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(isSelected ? Color.accentColor.opacity(0.2) : Color.clear)
        .onTapGesture {
            onSelect()
        }
    }
}

// MARK: - 项目图标
struct CustomIconsItemIcon: View {
    let icon: String
    
    var body: some View {
        Group {
            if let iconImage = NSImage(named: icon) {
                Image(nsImage: iconImage)
                    .resizable()
                    .frame(width: 24, height: 24)
                    .foregroundColor(.primary)
            } else {
                // 默认图标
                Image(systemName: "photo")
                    .font(.system(size: 20))
                    .foregroundColor(.secondary)
            }
        }
    }
}

// MARK: - 底部控制区域
struct CustomIconsBottomControlArea: View {
    let onAddIcon: () -> Void
    let onReset: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        HStack {
            // 左侧：添加图标按钮
            Button(action: onAddIcon) {
                HStack(spacing: 4) {
                    Image(systemName: "plus")
                        .font(.system(size: 10))
                    Text("添加图标")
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
                .buttonStyle(CustomIconsButtonStyle())
                
                Button("删除") {
                    onDelete()
                }
                .buttonStyle(CustomIconsButtonStyle())
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 16)
    }
}

// MARK: - 按钮样式
struct CustomIconsButtonStyle: ButtonStyle {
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
    SUICustomIconsModalView()
        .frame(width: 542, height: 604)
}
