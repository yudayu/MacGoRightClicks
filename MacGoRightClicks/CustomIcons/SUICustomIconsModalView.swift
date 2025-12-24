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
    @State private var editingItemId: UUID? = nil  // 跟踪当前正在编辑的项目
    @State private var showAddIconSheet = false
    @State private var showDeleteConfirmation = false
    @State private var draggingItem: CustomIconItem?
    @State private var isDragging = false
    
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
                    .fill(Color("InnerFrame"))
                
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
                            ForEach(customIconItems, id: \.id) { item in
                                CustomIconsItemRow(
                                    item: Binding(
                                        get: { item },
                                        set: { newValue in
                                            if let index = customIconItems.firstIndex(where: { $0.id == item.id }) {
                                                customIconItems[index] = newValue
                                            }
                                        }
                                    ),
                                    isSelected: selectedItemId == item.id,
                                    isEditing: editingItemId == item.id,
                                    isDragging: isDragging && draggingItem?.id == item.id,
                                    onSelect: { 
                                        // 如果选择了另一行，先退出当前编辑态
                                        // 编辑状态的结束会触发 onChange(of: isEditing) 自动保存
                                        if editingItemId != nil && editingItemId != item.id {
                                            editingItemId = nil
                                        }
                                        selectedItemId = item.id 
                                    },
                                    onNameEdit: { newName in
                                        if let index = customIconItems.firstIndex(where: { $0.id == item.id }) {
                                            customIconItems[index].name = newName
                                            ContexMenuItems.saveCustomIconItems(customIconItems)
                                        }
                                        editingItemId = nil
                                    },
                                    onStartEdit: { editingItemId = item.id },
                                    onCancelEdit: { editingItemId = nil }
                                )
                                .onDrag {
                                    draggingItem = item
                                    isDragging = true
                                    return NSItemProvider(object: item.id.uuidString as NSString)
                                }
                                .onDrop(of: [.text], delegate: CustomIconsDropDelegate(
                                    item: item,
                                    items: $customIconItems,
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
                    .padding(.top, -0)

                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
               
            // 底部控制区域
            CustomIconsBottomControlArea(
                onAddIcon: addIcon,
                onReset: resetToDefaults,
                onDelete: deleteSelectedItem
            )
            .background(Color.clear)
        }
        
        return SUISecondaryPageContainer(
            title: NSLocalizedString("自定义图标", comment: "Custom Icons"),
            description: NSLocalizedString("为文件和文件夹设置自定义图标,提升视觉识别与分类效率,支持图库或自定义图片", comment: "Set custom icons for files and folders; improve visual recognition and classification; support library or custom images"),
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
                            icon: fileURL.path,
                            size: "1024*1024",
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
                .cornerRadius(16)
                .shadow(color: Color.black.opacity(0.2), radius: 20, x: 0, y: 8)
                .zIndex(1)
            }
            
            if showDeleteConfirmation {
                DeleteConfirmationDialog(
                    title: NSLocalizedString("删除图标?", comment: "Delete icon?"),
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
    
    private func addIcon() {
        // 首先检查试用期是否已过
        if FeatureGate.isTrialExpired() {
            // 如果试用期已过，异步显示试用提醒面板，避免阻塞界面
            DispatchQueue.main.async {
                TrialReminderPanel.show {}
            }
            return
        }
        
        showAddIconSheet = true
    }
    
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
        guard selectedItemId != nil else { return }
        showDeleteConfirmation = true
    }
    
    private func performDelete() {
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
    // Hoisted states for folder editor
    @State private var folderIconSize: Double = 25
    @State private var folderSelectedEmoji: String? = nil
    @State private var folderSelectedSFSymbol: String? = nil
    @State private var folderSelectedLocalImageURL: URL? = nil
    // Hoisted states for file editor
    @State private var fileSelectedEmoji: String? = nil
    @State private var fileSelectedSFSymbol: String? = nil
    @State private var fileSelectedLocalImageURL: URL? = nil
 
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
                                .frame(width: 183, height: 28)
                                .background(
                                    RoundedRectangle(cornerRadius: 6)
                                    .fill(Color.white.opacity(targetType == .file ? 0.5 : 0.0))
                                )
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        
                        // 垂直分割线
                        Rectangle()
                            .fill(Color.primary.opacity(0.12))
                            .frame(width: 1, height: 20)
                        
                        Button(action: { targetType = .folder }) {
                            Text("文件夹图标")
                                .font(.system(size: 13))
                                .foregroundColor(targetType == .folder ? Color("AccentColor") : .secondary)
                                .frame(width: 183, height: 28)
                                .background(
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(Color.white.opacity(targetType == .folder ? 0.5 : 0.0))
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
                        onPickFile: { pickFile() },
                        selectedEmoji: $fileSelectedEmoji,
                        selectedSFSymbol: $fileSelectedSFSymbol,
                        selectedLocalImageURL: $fileSelectedLocalImageURL,
                        onPickLocalImage: { pickLocalImage() }
                    )
                } else {
                    FolderIconFormView(
                        iconName: $iconName,
                        selectedFileURL: $selectedFileURL,
                        fileDisplayName: $fileDisplayName,
                        onPickFile: { pickFile() },
                        themeColor: $themeColor,
                        iconSize: $folderIconSize,
                        selectedEmoji: $folderSelectedEmoji,
                        selectedSFSymbol: $folderSelectedSFSymbol,
                        selectedLocalImageURL: $folderSelectedLocalImageURL,
                        onPickLocalImage: { pickLocalImageForFolder() }
                    )
                }
            }
            .padding(.horizontal, 16)
            
            Spacer()
            
            HStack {
                // 跳转链接按钮
                Button(action: {
                    // 打开教程链接
                    if let url = URL(string: "https://www.macgopro.com/tutorial") {
                        NSWorkspace.shared.open(url)
                    }
                }) {
                    Text(NSLocalizedString("如何快速制作Mac图标集？", comment: "How to quickly create Mac icon set?"))
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                
                Spacer()
                
                Button(NSLocalizedString("取消", comment: "Cancel button")) { onCancel() }
                    .buttonStyle(SecondaryButtonStyle())
                Button(action: {
                    if targetType == .file {
                        // 如果选择了本地图片，保存到 App Group；否则渲染 emoji 或 SF Symbol
                        if let localImageURL = fileSelectedLocalImageURL,
                           let image = NSImage(contentsOf: localImageURL) {
                            // 将本地图片保存到 App Group
                            do {
                                let savedURL = try savePNGToAppGroup(image: image, fileName: iconName.isEmpty ? nil : iconName)
                                onConfirm(iconName.isEmpty ? savedURL.deletingPathExtension().lastPathComponent : iconName, savedURL)
                            } catch {
                                NSLog("❌ 图标保存失败: \(error.localizedDescription)")
                            }
                        } else if let image = renderFileIconImage(emoji: fileSelectedEmoji, sfSymbol: fileSelectedSFSymbol) {
                            // 渲染文件图标（透明背景）
                            do {
                                let savedURL = try savePNGToAppGroup(image: image, fileName: iconName.isEmpty ? nil : iconName)
                                onConfirm(iconName.isEmpty ? savedURL.deletingPathExtension().lastPathComponent : iconName, savedURL)
                            } catch {
                                NSLog("❌ 图标保存失败: \(error.localizedDescription)")
                            }
                        }
                    } else {
                        // 渲染并保存到 App Group
                        if let image = renderFolderPreviewImage(themeColor: themeColor, emoji: folderSelectedEmoji, sfSymbol: folderSelectedSFSymbol, localImageURL: folderSelectedLocalImageURL, pointSize: folderIconSize, offsetY: 8) {
                            do {
                                let savedURL = try savePNGToAppGroup(image: image, fileName: iconName.isEmpty ? nil : iconName)
                                onConfirm(iconName.isEmpty ? savedURL.deletingPathExtension().lastPathComponent : iconName, savedURL)
                            } catch {
                                NSLog("❌ 图标保存失败: \(error.localizedDescription)")
                            }
                        }
                    }
                }) { Text(NSLocalizedString("保存", comment: "Save button")) }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(targetType == .file && fileSelectedEmoji == nil && fileSelectedSFSymbol == nil && fileSelectedLocalImageURL == nil)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .frame(width: 400, height: 530)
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
        panel.allowedContentTypes = [.image]
        panel.title = NSLocalizedString("选择图标文件", comment: "")
        panel.message = NSLocalizedString("请选择一个图片文件作为自定义图标", comment: "")
        // 使用扩展方法自动保存访问书签
        if let url = panel.runModalWithAutoBookmarkSingle() {
            selectedFileURL = url
            fileDisplayName = url.lastPathComponent
            if iconName.isEmpty {
                iconName = url.deletingPathExtension().lastPathComponent
            }
        }
    }
    
    private func pickLocalImage() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.image]
        panel.title = NSLocalizedString("选择图片", comment: "Select image")
        panel.message = NSLocalizedString("请选择一张图片作为图标", comment: "Please select an image as icon")
        // 使用扩展方法自动保存访问书签
        if let url = panel.runModalWithAutoBookmarkSingle() {
            fileSelectedLocalImageURL = url
            // 清除 emoji 和 SF Symbol 选择
            fileSelectedEmoji = nil
            fileSelectedSFSymbol = nil
        }
    }
    
    private func pickLocalImageForFolder() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.image]
        panel.title = NSLocalizedString("选择图片", comment: "Select image")
        panel.message = NSLocalizedString("请选择一张图片作为图标", comment: "Please select an image as icon")
        
        // 使用扩展方法自动保存访问书签
        if let url = panel.runModalWithAutoBookmarkSingle() {
            folderSelectedLocalImageURL = url
            // 清除 emoji 和 SF Symbol 选择
            folderSelectedEmoji = nil
            folderSelectedSFSymbol = nil
        }
    }
    
    // MARK: - 渲染与保存（局部实现，避免外部依赖）
    private func renderFileIconImage(emoji: String?, sfSymbol: String?) -> NSImage? {
        let canvas = NSSize(width: 1024, height: 1024)
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(canvas.width),
            pixelsHigh: Int(canvas.height),
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else { return nil }
        let img = NSImage(size: canvas)
        img.addRepresentation(rep)
        NSGraphicsContext.saveGraphicsState()
        guard let ctx = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
        NSGraphicsContext.current = ctx
        ctx.cgContext.clear(NSRect(origin: .zero, size: canvas))
        
        // 渲染 emoji 或 SF 符号到透明背景
        if let e = emoji {
            let font = NSFont.systemFont(ofSize: 800) // 大尺寸字体
            let asr = NSAttributedString(string: e, attributes: [.font: font])
            let sz = asr.size()
            let x = (canvas.width - sz.width) / 2
            let y = (canvas.height - sz.height) / 2
            asr.draw(in: NSRect(x: x, y: y, width: sz.width, height: sz.height))
        } else if let sf = sfSymbol {
            let config = NSImage.SymbolConfiguration(pointSize: 800, weight: .regular)
            if let symbol = NSImage(systemSymbolName: sf, accessibilityDescription: nil)?.withSymbolConfiguration(config) {
                let sz = symbol.size
                let x = (canvas.width - sz.width) / 2
                let y = (canvas.height - sz.height) / 2
                symbol.draw(in: NSRect(x: x, y: y, width: sz.width, height: sz.height))
            }
        }
        
        ctx.flushGraphics()
        NSGraphicsContext.current = nil
        NSGraphicsContext.restoreGraphicsState()
        return img
    }
    
    private func renderFolderPreviewImage(themeColor: Color, emoji: String?, sfSymbol: String?, localImageURL: URL?, pointSize: Double, offsetY: CGFloat) -> NSImage? {
        let canvas = NSSize(width: 1024, height: 1024)
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(canvas.width),
            pixelsHigh: Int(canvas.height),
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else { return nil }
        let img = NSImage(size: canvas)
        img.addRepresentation(rep)
        NSGraphicsContext.saveGraphicsState()
        guard let ctx = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
        NSGraphicsContext.current = ctx
        ctx.cgContext.clear(NSRect(origin: .zero, size: canvas))
        // 绘制基础文件夹，采用 cover 策略并加 overscan 贴边
        if let base = NSImage(named: "folderIcon")?.copy() as? NSImage {
            let rect = coverRect(aspect: base.size, into: NSRect(origin: .zero, size: canvas), overscan: 1.06)
            base.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1)
            // 主题色覆盖（使用 CGBlendMode.sourceAtop 实现着色）
            ctx.cgContext.saveGState()
            ctx.cgContext.setBlendMode(.sourceAtop)
            ctx.cgContext.setFillColor(NSColor(themeColor).cgColor)
            ctx.cgContext.fill(rect)
            ctx.cgContext.restoreGState()
        }
        // 叠加
        if let localImageURL = localImageURL,
           let localImage = NSImage(contentsOf: localImageURL) {
            // 叠加本地图片
            let scale = canvas.width / 116.0
            let targetSize = min(canvas.width * 0.6, canvas.height * 0.6) // 图片大小约为画布的 60%
            let imageSize = localImage.size
            let imageAspectRatio = imageSize.width / max(imageSize.height, 1)
            let targetWidth = targetSize
            let targetHeight = targetSize / imageAspectRatio
            let x = (canvas.width - targetWidth) / 2
            let y = (canvas.height - targetHeight) / 2 - (offsetY * scale)
            localImage.draw(in: NSRect(x: x, y: y, width: targetWidth, height: targetHeight), from: .zero, operation: .sourceOver, fraction: 1.0)
        } else if let e = emoji {
            // 导出时对 emoji 做 1.2 的视觉增益
            let scale = (canvas.width / 116.0) * 1.2
            let font = NSFont.systemFont(ofSize: CGFloat(pointSize) * scale)
            let asr = NSAttributedString(string: e, attributes: [.font: font])
            let sz = asr.size()
            let x = (canvas.width - sz.width)/2
            let y = (canvas.height - sz.height)/2 - (offsetY * scale)
            asr.draw(in: NSRect(x: x, y: y, width: sz.width, height: sz.height))
        } else if let sf = sfSymbol {
            let scale = canvas.width / 116.0
            let config = NSImage.SymbolConfiguration(pointSize: CGFloat(pointSize) * scale, weight: .regular)
            if let configured = NSImage(systemSymbolName: sf, accessibilityDescription: nil)?.withSymbolConfiguration(config) {
                let symbol = configured
                symbol.isTemplate = true
                let sz = symbol.size
                let x = (canvas.width - sz.width)/2
                let y = (canvas.height - sz.height)/2 - (offsetY * scale)
                NSColor.black.set()
                symbol.draw(in: NSRect(x: x, y: y, width: sz.width, height: sz.height), from: .zero, operation: .sourceAtop, fraction: 0.3)
            }
        }
        ctx.flushGraphics()
        NSGraphicsContext.current = nil
        NSGraphicsContext.restoreGraphicsState()
        return img
    }
    
    private func fitRect(aspect: NSSize, into bounds: NSRect, inset: CGFloat) -> NSRect {
        let target = bounds.insetBy(dx: inset, dy: inset)
        let rw = target.width / max(aspect.width, 1)
        let rh = target.height / max(aspect.height, 1)
        let scale = min(rw, rh)
        let w = aspect.width * scale
        let h = aspect.height * scale
        let x = target.midX - w/2
        let y = target.midY - h/2
        return NSRect(x: x, y: y, width: w, height: h)
    }
    private func coverRect(aspect: NSSize, into bounds: NSRect, overscan: CGFloat = 1.0) -> NSRect {
        let target = bounds
        let rw = target.width / max(aspect.width, 1)
        let rh = target.height / max(aspect.height, 1)
        let scale = max(rw, rh) * max(overscan, 0.01)
        let w = aspect.width * scale
        let h = aspect.height * scale
        let x = target.midX - w/2
        let y = target.midY - h/2
        return NSRect(x: x, y: y, width: w, height: h)
    }
    
    private func savePNGToAppGroup(image: NSImage, fileName: String?) throws -> URL {
        guard let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.32PM2B225A.MacGo.RightMenu") else {
            throw NSError(domain: "Save", code: -1, userInfo: [NSLocalizedDescriptionKey: "无法获取App Group目录"]) }
        let dir = container.appendingPathComponent("CustomIcons", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true, attributes: nil)
        }
        let name = (fileName ?? UUID().uuidString) + ".png"
        let url = dir.appendingPathComponent(name)
        guard let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff), let data = rep.representation(using: .png, properties: [:]) else {
            throw NSError(domain: "Save", code: -2, userInfo: [NSLocalizedDescriptionKey: "PNG 编码失败"]) }
        try data.write(to: url)
        return url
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
    @Binding var selectedEmoji: String?
    @Binding var selectedSFSymbol: String?
    @Binding var selectedLocalImageURL: URL?
    let onPickLocalImage: () -> Void
    @State private var isEmojiExpanded: Bool = false
    @State private var allEmojis: [String] = []
    @State private var emojiCategories: [(title: String, emojis: [String])] = []
    @State private var selectedCategoryIndex: Int = 0
    @State private var isSFSymbolsExpanded: Bool = false
    @State private var sfSymbolCategories: [(title: String, symbols: [String])] = []
    @State private var selectedSFSymbolCategoryIndex: Int = 0
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            // emoji 列表（可展开/收起）
            Button(action: { withAnimation(.easeInOut(duration: 0.2)) { isEmojiExpanded.toggle(); if isEmojiExpanded { isSFSymbolsExpanded = false } } }) {
                HStack {
                    Text("emoji列表")
                        .font(.system(size: 13))
                        .foregroundColor(.primary)
                    Spacer()
                    Image(systemName: isEmojiExpanded ? "chevron.down" : "chevron.up")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.primary)
                }
            }
            .buttonStyle(.plain)
            
            if isEmojiExpanded { emojiSectionView() }

            // SF 符号（可展开/收起，和 emoji 互斥）
            Button(action: { withAnimation(.easeInOut(duration: 0.2)) { isSFSymbolsExpanded.toggle(); if isSFSymbolsExpanded { isEmojiExpanded = false } } }) {
                HStack {
                    Text("SF 符号")
                        .font(.system(size: 13))
                        .foregroundColor(.primary)
                    Spacer()
                    Image(systemName: isSFSymbolsExpanded ? "chevron.down" : "chevron.up")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.primary)
                }
            }
            .buttonStyle(.plain)
            .padding(.top, 8)

            if isSFSymbolsExpanded { sfsSectionView() }
            
            // 本地上传（在 SF 符号之后）
            Button(action: {
                onPickLocalImage()
                // 收起其他选项
                isEmojiExpanded = false
                isSFSymbolsExpanded = false
            }) {
                HStack {
                    Text(NSLocalizedString("本地上传", comment: "Local upload"))
                        .font(.system(size: 13))
                        .foregroundColor(.primary)
                    Spacer()
                }
            }
            .buttonStyle(.plain)
            .padding(.top, 8)
            
            // 显示选中的本地图片预览
            if let localImageURL = selectedLocalImageURL,
               let image = NSImage(contentsOf: localImageURL) {
                HStack {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 52, height: 52)
                        .cornerRadius(6)
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(Color("AccentColor"), lineWidth: 2)
                        )
                    VStack(alignment: .leading, spacing: 2) {
                        Text(localImageURL.lastPathComponent)
                            .font(.system(size: 12))
                            .foregroundColor(.primary)
                            .lineLimit(1)
                        Text(String(format: "%.0f × %.0f", image.size.width, image.size.height))
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }
                .padding(.top, 4)
            }
            
            Spacer()
        }
        .onAppear {
            if allEmojis.isEmpty {
                allEmojis = generateSystemEmojiList()
                emojiCategories = generateEmojiCategories()
                sfSymbolCategories = generateSFSymbolCategories()
            }
        }
    }

    @ViewBuilder
    private func emojiSectionView() -> some View {
        // 分类选择条
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(Array(emojiCategories.enumerated()), id: \.offset) { idx, cat in
                    Button(action: { selectedCategoryIndex = idx }) {
                        Text(cat.title)
                            .font(.system(size: 12))
                            .foregroundColor(idx == selectedCategoryIndex ? Color("AccentColor") : .secondary)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(Color.white.opacity(idx == selectedCategoryIndex ? 0.14 : 0.08))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.vertical, 2)

        let columns: [GridItem] = Array(repeating: GridItem(.flexible(minimum: 52), spacing: 4, alignment: .center), count: 6)
        ScrollView {
            LazyVGrid(columns: columns, spacing: 4) {
                let source: [String] = emojiCategories.indices.contains(selectedCategoryIndex) ? emojiCategories[selectedCategoryIndex].emojis : allEmojis
                ForEach(source, id: \.self) { emoji in
                    ZStack {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.white.opacity(0.10))
                        Text(emoji)
                            .font(.system(size: 20))
                    }
                    .frame(width: 52, height: 52)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(selectedEmoji == emoji ? Color("AccentColor") : Color.clear, lineWidth: 2)
                    )
                    .onTapGesture {
                        selectedEmoji = emoji
                        selectedSFSymbol = nil
                        selectedLocalImageURL = nil
                    }
                }
            }
            .padding(.vertical, 2)
        }
        .frame(height: 4 * 52 + 3 * 4 + 2)
    }

    @ViewBuilder
    private func sfsSectionView() -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(Array(sfSymbolCategories.enumerated()), id: \.offset) { idx, cat in
                    Button(action: { selectedSFSymbolCategoryIndex = idx }) {
                        Text(cat.title)
                            .font(.system(size: 12))
                            .foregroundColor(idx == selectedSFSymbolCategoryIndex ? Color("AccentColor") : .secondary)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(Color.white.opacity(idx == selectedSFSymbolCategoryIndex ? 0.14 : 0.08))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.vertical, 2)

        let columns2: [GridItem] = Array(repeating: GridItem(.flexible(minimum: 52), spacing: 4, alignment: .center), count: 6)
        ScrollView {
            LazyVGrid(columns: columns2, spacing: 4) {
                let source: [String] = sfSymbolCategories.indices.contains(selectedSFSymbolCategoryIndex) ? sfSymbolCategories[selectedSFSymbolCategoryIndex].symbols : []
                ForEach(source, id: \.self) { name in
                    ZStack {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.white.opacity(0.10))
                        Image(systemName: name)
                            .font(.system(size: 18, weight: .regular))
                            .foregroundColor(.primary)
                    }
                    .frame(width: 52, height: 52)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(selectedSFSymbol == name ? Color("AccentColor") : Color.clear, lineWidth: 2)
                    )
                    .onTapGesture {
                        selectedSFSymbol = name
                        selectedEmoji = nil
                        selectedLocalImageURL = nil
                    }
                }
            }
            .padding(.vertical, 2)
        }
        .frame(height: 4 * 52 + 3 * 4 + 2)
    }
}

// MARK: - 文件夹图标表单
private struct FolderIconFormView: View {
    @Binding var iconName: String
    @Binding var selectedFileURL: URL?
    @Binding var fileDisplayName: String
    let onPickFile: () -> Void
    @Binding var themeColor: Color
    @Binding var iconSize: Double
    @Binding var selectedEmoji: String?
    @Binding var selectedSFSymbol: String?
    @Binding var selectedLocalImageURL: URL?
    let onPickLocalImage: () -> Void
    @State private var initialThemeColor: Color = Color(hex: "56C1FF")
    @State private var isEmojiExpanded: Bool = false
    @State private var allEmojis: [String] = []
    @State private var emojiCategories: [(title: String, emojis: [String])] = []
    @State private var selectedCategoryIndex: Int = 0
    @State private var isSFSymbolsExpanded: Bool = false
    @State private var sfSymbolCategories: [(title: String, symbols: [String])] = []
    @State private var selectedSFSymbolCategoryIndex: Int = 0
 
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 32) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.white.opacity(0.3))
                    Image("white")
                        .resizable()
                        .renderingMode(.original)
                        .frame(width: 95, height: 95)
                    
                    Image("folderIcon")
                        .resizable()
                        .renderingMode(.original)
                        .colorMultiply(themeColor)
                        .frame(width: 100, height: 100)
                    if let localImageURL = selectedLocalImageURL,
                       let localImage = NSImage(contentsOf: localImageURL) {
                        Image(nsImage: localImage)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: CGFloat(iconSize), height: CGFloat(iconSize))
                            .offset(y: 8)
                    } else if let emoji = selectedEmoji {
                        Text(emoji)
                            .font(.system(size: iconSize))
                            .shadow(color: Color.black.opacity(0.15), radius: 1, x: 0, y: 0)
                            .offset(y: 8)
                    } else if let sf = selectedSFSymbol {
                        Image(systemName: sf)
                            .font(.system(size: iconSize, weight: .regular))
                            .foregroundColor(Color.black.opacity(0.3))
                            .offset(y: 8)
                    }
                }
                .frame(width: 116, height: 116)
 
                VStack(alignment: .leading, spacing: 4) {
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
                    VStack(spacing: 4) {
                        Text("图标大小")
                            .font(.system(size: 13))
                            .foregroundColor(.primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Slider(value: $iconSize, in: 10...40)
                            .tint(Color("AccentColor"))
                            .controlSize(.small)
 //                            .padding(.trailing, 16)
                    }
                    .padding(.top, 10)
                     
                     // emoji 列表（可展开/收起）
                     Button(action: { withAnimation(.easeInOut(duration: 0.2)) { isEmojiExpanded.toggle(); if isEmojiExpanded { isSFSymbolsExpanded = false } } }) {
                         HStack {
                             Text("emoji列表")
                                 .font(.system(size: 13))
                                 .foregroundColor(.primary)
                             Spacer()
                             Image(systemName: isEmojiExpanded ? "chevron.down" : "chevron.up")
                                 .font(.system(size: 14, weight: .medium))
                                 .foregroundColor(.primary)
                         }
                     }
                     .buttonStyle(.plain)
                     
                     if isEmojiExpanded {
                         // 分类选择条
                         ScrollView(.horizontal, showsIndicators: false) {
                             HStack(spacing: 4) {
                                 ForEach(Array(emojiCategories.enumerated()), id: \.offset) { idx, cat in
                                     Button(action: { selectedCategoryIndex = idx }) {
                                         Text(cat.title)
                                             .font(.system(size: 12))
                                             .foregroundColor(idx == selectedCategoryIndex ? Color("AccentColor") : .secondary)
                                             .padding(.horizontal, 4)
                                             .padding(.vertical, 4)
                                             .background(
                                                 RoundedRectangle(cornerRadius: 6)
                                                     .fill(Color.white.opacity(idx == selectedCategoryIndex ? 0.14 : 0.08))
                                             )
                                     }
                                     .buttonStyle(.plain)
                                 }
                             }
                        }
                        .padding(.vertical, 2)

                        let columns = Array(repeating: GridItem(.flexible(minimum: 40), spacing: 2, alignment: .center), count: 5)
                         ScrollView {
                             LazyVGrid(columns: columns, spacing: 2) {
                                 let source = emojiCategories.indices.contains(selectedCategoryIndex) ? emojiCategories[selectedCategoryIndex].emojis : allEmojis
                                 ForEach(source, id: \.self) { emoji in
                                     ZStack {
                                         RoundedRectangle(cornerRadius: 6)
                                             .fill(Color.white.opacity(0.10))
                                         Text(emoji)
                                             .font(.system(size: 20))
                                     }
                                     .frame(height: 34)
                                     .overlay(
                                         RoundedRectangle(cornerRadius: 6)
                                             .stroke(selectedEmoji == emoji ? Color("AccentColor") : Color.clear, lineWidth: 2)
                                     )
                                    .onTapGesture {
                                        selectedEmoji = emoji
                                        selectedSFSymbol = nil
                                        selectedLocalImageURL = nil
                                    }
                                 }
                             }
                             .padding(.vertical, 1)
                        }
                        // 仅网格区域可滚动，高度最多显示4行
                        .frame(height: 4 * 34 + 3 * 2 + 2)
                     }
 
                     // SF 符号（可展开/收起，和 emoji 互斥）
                     Button(action: { withAnimation(.easeInOut(duration: 0.2)) { isSFSymbolsExpanded.toggle(); if isSFSymbolsExpanded { isEmojiExpanded = false } } }) {
                         HStack {
                             Text("SF 符号")
                                 .font(.system(size: 13))
                                 .foregroundColor(.primary)
                             Spacer()
                             Image(systemName: isSFSymbolsExpanded ? "chevron.down" : "chevron.up")
                                 .font(.system(size: 14, weight: .medium))
                                 .foregroundColor(.primary)
                         }
                     }
                     .buttonStyle(.plain)
                     .padding(.top, 8)
 
                     if isSFSymbolsExpanded {
                         ScrollView(.horizontal, showsIndicators: false) {
                             HStack(spacing: 4) {
                                 ForEach(Array(sfSymbolCategories.enumerated()), id: \.offset) { idx, cat in
                                     Button(action: { selectedSFSymbolCategoryIndex = idx }) {
                                         Text(cat.title)
                                             .font(.system(size: 12))
                                             .foregroundColor(idx == selectedSFSymbolCategoryIndex ? Color("AccentColor") : .secondary)
                                             .padding(.horizontal, 4)
                                             .padding(.vertical, 4)
                                             .background(
                                                 RoundedRectangle(cornerRadius: 6)
                                                     .fill(Color.white.opacity(idx == selectedSFSymbolCategoryIndex ? 0.14 : 0.08))
                                             )
                                     }
                                     .buttonStyle(.plain)
                                 }
                             }
                        }
                        .padding(.vertical, 2)

                        let columns2 = Array(repeating: GridItem(.flexible(minimum: 40), spacing: 2, alignment: .center), count: 5)
                         ScrollView {
                             LazyVGrid(columns: columns2, spacing: 2) {
                                 let source = sfSymbolCategories.indices.contains(selectedSFSymbolCategoryIndex) ? sfSymbolCategories[selectedSFSymbolCategoryIndex].symbols : []
                                 ForEach(source, id: \.self) { name in
                                     ZStack {
                                         RoundedRectangle(cornerRadius: 6)
                                             .fill(Color.white.opacity(0.10))
                                         Image(systemName: name)
                                             .font(.system(size: 18, weight: .regular))
                                             .foregroundColor(.primary)
                                     }
                                     .frame(height: 34)
                                     .overlay(
                                         RoundedRectangle(cornerRadius: 6)
                                             .stroke(selectedSFSymbol == name ? Color("AccentColor") : Color.clear, lineWidth: 2)
                                     )
                                    .onTapGesture {
                                        selectedSFSymbol = name
                                        selectedEmoji = nil
                                        selectedLocalImageURL = nil
                                    }
                                }
                            }
                            .padding(.vertical, 1)
                        }
                        .frame(height: 4 * 34 + 3 * 2 + 2)
                    }
                    
                    // 本地上传（在 SF 符号之后）
                    Button(action: {
                        onPickLocalImage()
                        // 收起其他选项
                        isEmojiExpanded = false
                        isSFSymbolsExpanded = false
                    }) {
                        HStack {
                            Text(NSLocalizedString("本地上传", comment: "Local upload"))
                                .font(.system(size: 13))
                                .foregroundColor(.primary)
                            Spacer()
                        }
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 8)
                }
            }
            Spacer()
        }
         .onAppear {
             initialThemeColor = themeColor
             if allEmojis.isEmpty {
                 allEmojis = generateSystemEmojiList()
                 emojiCategories = generateEmojiCategories()
                 sfSymbolCategories = generateSFSymbolCategories()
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

// 分类生成（人物、动物与自然、食品与饮料、旅行与地点、活动、物品、符号、旗帜）
private func generateEmojiCategories() -> [(title: String, emojis: [String])] {
    struct Cat { let title: String; let ranges: [ClosedRange<Int>] }
    let cats: [Cat] = [
        Cat(title: NSLocalizedString("人物", comment: ""), ranges: [0x1F466...0x1F469, 0x1F9D0...0x1F9FF, 0x1F574...0x1F575, 0x1F476...0x1F478]),
        Cat(title: NSLocalizedString("动物与自然", comment: ""), ranges: [0x1F400...0x1F43E, 0x1F981...0x1F984, 0x1F98A...0x1F9A5, 0x1F331...0x1F33F, 0x1F340...0x1F34A, 0x1F30D...0x1F32D]),
        Cat(title: NSLocalizedString("食品与饮料", comment: ""), ranges: [0x1F34E...0x1F37F, 0x1F950...0x1F96F, 0x1F9C0...0x1F9CB]),
        Cat(title: NSLocalizedString("旅行与地点", comment: ""), ranges: [0x1F680...0x1F6FF, 0x1F3D4...0x1F3FF, 0x1F5FA...0x1F5FF]),
        Cat(title: NSLocalizedString("活动", comment: ""), ranges: [0x1F3A0...0x1F3FA, 0x26BD...0x26BE, 0x1F6F7...0x1F6FC]),
        Cat(title: NSLocalizedString("物品", comment: ""), ranges: [0x1F4A0...0x1F4FF, 0x1F9F0...0x1F9FF, 0x1F6E0...0x1F6E5, 0x231A...0x231B]),
        Cat(title: NSLocalizedString("符号", comment: ""), ranges: [0x2600...0x26FF, 0x2700...0x27BF, 0x2190...0x21FF, 0x25A0...0x25FF]),
        Cat(title: NSLocalizedString("旗帜", comment: ""), ranges: [0x1F1E6...0x1F1FF])
    ]//"人物" "动物与自然" "食品与饮料" "旅行与地点" "活动" "物品" "符号" "旗帜"

    func emojis(in ranges: [ClosedRange<Int>]) -> [String] {
        var list: [String] = []
        for r in ranges {
            for code in r {
                if let scalar = UnicodeScalar(code), scalar.properties.isEmoji {
                    let s = String(scalar)
                    if !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        list.append(s)
                    }
                }
            }
        }
        return Array(Set(list)).sorted()
    }

    return cats.map { (title: $0.title, emojis: emojis(in: $0.ranges)) }
}

// 生成 SF Symbols 简单分类（示例：几类常用符号）。可根据需要扩展或从外部配置。
private func generateSFSymbolCategories() -> [(title: String, symbols: [String])] {
    return [
        (title: NSLocalizedString("人物", comment: ""), symbols: [
            // 人物与群体
            "person", "person.fill", "person.circle", "person.circle.fill",
            "person.crop.circle", "person.crop.circle.fill",
            "person.2", "person.2.fill", "person.3", "person.3.fill",
            // 姿态/动作
            "figure.stand", "figure.walk", "figure.wave", "figure.run", "figure.roll",
            // 面部/五官/器官
            "face.smiling", "brain", "eye", "eye.fill", "eye.circle", "eye.circle.fill", "eye.slash",
            "eyes", "nose",
            // 手势
            "hand.raised", "hand.raised.fill", "hand.point.up.left",
            "hand.thumbsup", "hand.thumbsdown",
            "hand.tap", "hand.draw", "hand.wave",
            "hand.point.right", "hand.point.left"
        ]),
        (title: NSLocalizedString("动物与自然", comment: ""), symbols: [
            // 动物
            "hare", "tortoise", "dog", "cat", "lizard", "bird", "ant", "ladybug", "fish", "pawprint",
            // 植物/自然元素
            "leaf", "tree", "tulip", "flame",
            // 地球
            "globe", "globe.americas", "globe.europe.africa", "globe.asia.australia",
            // 太阳/月亮/星辰
            "sun.max", "sunrise", "sunset", "sun.dust", "moon", "sparkles",
            // 云与天气
            "cloud", "cloud.drizzle", "cloud.rain", "cloud.sleet", "cloud.snow", "cloud.hail",
            "cloud.bolt", "cloud.sun", "cloud.sun.rain",
            // 气象现象
            "wind", "snowflake", "tornado", "hurricane", "thermometer",
            // 其他自然
            "rainbow", "drop", "water.waves", "mountain.2", "atom"
        ]),
        (title: NSLocalizedString("食品与饮料", comment: ""), symbols: [
            // 餐具/饮品
            "fork.knife", "spoon", "cup.and.saucer", "mug", "wineglass",
            // 包装饮品
            "takeoutbag.and.cup.and.straw",
            // 食物
            "carrot", "popcorn", "frying.pan", "birthday.cake"
        ]),
        (title: NSLocalizedString("活动", comment: ""), symbols: [
            // 球类与场地
            "soccerball", "baseball", "basketball", "football", "rugbyball",
            "hockey.puck", "tennisball", "volleyball", "sportscourt", "stadium",
            // 装备
            "skateboard", "surfboard", "gamecontroller", "arcade.stick",
            // 基础动作
            "figure.walk", "figure.walk.motion", "figure.wave", "figure.run", "figure.skiing.crosscountry",
            // 轮椅/无障碍运动
            "figure.roll", "figure.roll.runningpace",
            // 对抗类
            "figure.boxing", "figure.fencing", "figure.kickboxing",
            // 球类动作
            "figure.soccer", "figure.basketball", "figure.handball",
            // 水上与冰雪
            "figure.swimming", "figure.surfing", "figure.skiing.downhill", "figure.snowboarding", "figure.skating",
            // 自行车与跑步
            "bicycle", "figure.outdoor.cycle", "figure.run.circle",
            // 体操与瑜伽
            "figure.gymnastics", "figure.yoga",
            // 其他
            "figure.archery", "figure.disc.sports", "figure.strengthtraining.traditional"
        ]),
        (title: NSLocalizedString("旅行与地点", comment: ""), symbols: [
            // 航空/出行
            "airplane", "airplane.departure", "airplane.arrival", "luggage.cart", "figure.walk",
            // 车辆与道路
            "car", "car.2", "car.ferry", "bolt.car", "steeringwheel", "wheel.circle", "road.lanes", "signpost.right",
            // 油站/充电/公交
            "fuelpump", "ev.charger", "car.rear.and.collision.and.forward", "bus", "bus.doubledecker", "tram", "ferry",
            // 船/水上
            "ferry.fill", "sailboat", "beach.umbrella",
            // 小交通工具
            "scooter", "bicycle", "moped", "motorcycle",
            // 其它出行/地点
            "airplane.circle", "rocket", "map", "mappin.and.ellipse", "house", "house.fill", "building.columns",
            // 商店/设施
            "storefront", "building.2"
        ]),
        (title: NSLocalizedString("物品", comment: ""), symbols: [
            // 书写与工具
            "pencil", "pencil.slash", "highlighter", "eraser", "scissors", "ruler",
            "pencil.and.scribble", "pencil.tip", "paintbrush", "paintpalette", "wand.and.stars",
            // 文档与附件
            "paperclip", "link", "trash", "bookmark", "pin",
            "doc", "doc.text", "doc.richtext", "doc.on.doc", "clipboard",
            // 安全与钥匙
            "lock", "key", "key.fill",
            // 搜索与音频
            "magnifyingglass", "mic", "speaker.wave.2",
            // 计算与手机
            "calculator", "barcode.viewfinder", "qrcode.viewfinder",
            // 卡片与礼物
            "creditcard", "giftcard", "gift",
            // 组装与修理
            "hammer", "screwdriver", "wrench.adjustable",
            // 玩具与积木
            "cube", "die.face.5", "teddybear",
            // 容器与包
            "shippingbox", "briefcase", "bag",
            // 医疗与健康
            "bandage", "pills", "cross.case",
            // 灯光与电源
            "lightbulb", "flashlight.on.fill", "lamp.table", "powerplug",
            // 家具与家居
            "sofa", "bed.double", "shower",
            // 电脑与外设
            "display", "laptopcomputer", "desktopcomputer", "server.rack", "keyboard",
            // 音频与穿戴
            "headphones", "headset", "watchface.applewatch.case",
            // 摄影
            "camera", "video",
            // 服饰与配件
            "tshirt", "coat", "shoe",
            // 其它
            "clock", "timer", "gauge"
        ]),
        (title: NSLocalizedString("符号", comment: ""), symbols: [
            // 基础形状与标志
            "heart", "star", "star.fill", "peace", "nosign", "globe", "info.circle",
            "recycle", "exclamationmark.triangle", "bolt", "sparkles", "plus", "asterisk", "arrowshape.turn.up.left",
            // 箭头
            "arrow.right", "arrow.up", "arrow.down", "arrow.left", "arrow.up.right", "arrow.turn.right.down", "arrowshape.bounce.right",
            // 音符
            "play.fill", "record.circle", "music.note", "music.note.list", "music.quarternote.3",
            // 选择/校验
            "checkmark", "checkmark.seal", "xmark", "xmark.circle", "questionmark.circle", "exclamationmark.bubble",
            // 提示与聊天
            "exclamationmark.circle", "bubble.left.and.bubble.right", "quote.bubble",
            // 网格与布局
            "square.grid.2x2", "square.grid.3x2", "square.grid.3x3",
            // 地图与节点
            "globe.europe.africa", "point.topleft.down.curvedto.point.bottomright.up",
            // 控件与滑杆
            "slider.horizontal.3", "dial.max", "gearshape",
            // 统计与图表
            "chart.bar", "chart.bar.xaxis", "chart.pie", "chart.line.uptrend.xyaxis",
            // 数学与符号
            "function", "x.squareroot", "percent", "plus", "minus", "lessthan", "greaterthan", "number",
            // 其它
            "waveform", "wifi"
        ]),
    ]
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
            Text("菜单名称 (双击名称进行编辑)")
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
    let isEditing: Bool
    let isDragging: Bool
    let onSelect: () -> Void
    let onNameEdit: (String) -> Void
    let onStartEdit: () -> Void
    let onCancelEdit: () -> Void
    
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
            
            // 图标列
            CustomIconsItemIcon(icon: item.icon)
                .frame(width: 60, alignment: .leading)
            
            // 尺寸列
            Text(item.size)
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

// MARK: - 项目图标
struct CustomIconsItemIcon: View {
    let icon: String
    
    var body: some View {
        Group {
            if FileManager.default.fileExists(atPath: icon), let iconImage = NSImage(contentsOfFile: icon) {
                Image(nsImage: iconImage)
                    .resizable()
                    .frame(width: 24, height: 24)
                    .foregroundColor(.primary)
            } else if let iconImage = NSImage(named: icon) {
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
//struct CustomIconsButtonStyle: ButtonStyle {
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
struct CustomIconsDropDelegate: DropDelegate {
    let item: CustomIconItem
    @Binding var items: [CustomIconItem]
    @Binding var draggingItem: CustomIconItem?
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
        ContexMenuItems.saveCustomIconItems(items)
        return true
    }
}

#Preview {
    SUICustomIconsModalView()
        .frame(width: 542, height: 604)
}
