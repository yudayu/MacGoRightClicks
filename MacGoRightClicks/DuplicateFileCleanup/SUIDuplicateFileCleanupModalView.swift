//
//  SUIDuplicateFileCleanupModalView.swift
//  MacGoRightClicks
//
//   Created by Yu Dayu on 2025/8/22.
//

import SwiftUI

struct SUIDuplicateFileCleanupModalView: View {
    @State private var cleanupItems: [DuplicateFileCleanupItem] = []
    @State private var minFileSize: FileSizeValue = FileSizeValue(value: 578, unit: .kb)
    @State private var removalMethod: DuplicateFileRemovalMethod = .moveToTrash
    @State private var targetFolder: String = "~/Desktop"
    @State private var showFolderPicker = false
    @State private var showAuthorizationBanner = true
    @State private var hasFullDiskAccessPermission = false
    @State private var draggingItem: DuplicateFileCleanupItem?
    @State private var isDragging = false
    
    var body: some View {
        let threeStateToggleState = calculateThreeStateToggleState()
        let onThreeStateToggle: (Bool) -> Void = { newState in
            toggleAllItems(enabled: newState)
        }
        
        let contentView = VStack(spacing: 0) {
            // 授权提示横幅（只有在没有权限时才显示）
            if showAuthorizationBanner && !hasFullDiskAccessPermission {
                AuthorizationBanner(
                    onRequestPermission: {
                        requestFullDiskAccess()
                    }
                )
                .padding(.horizontal, 16)
                .padding(.top, 8)
            }
            
            // 表头
            FileTypeTableHeader()
                .padding(.top, 16)
            
            // 文件类型选择列表（圆角容器）
            FileTypeSelectionList(
                items: $cleanupItems,
                onItemChange: { index, item in
                    cleanupItems[index] = item
                    ContexMenuItems.saveDuplicateFileCleanupItems(cleanupItems)
                    // 更新启用状态
                    updateDuplicateFileCleanupEnableState()
                    // 发送通知更新 FinderSync 菜单
                    DistributedNotificationCenter.default().post(
                        name: .duplicateFileCleanupItemsUpdated,
                        object: nil
                    )
                },
                draggingItem: $draggingItem,
                isDragging: $isDragging
            )
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity)
            .frame(height: showAuthorizationBanner ? 216 : 216)
            .padding(.top, 8)
            
            // 扫描与移除设置（共用一个圆角容器）
            CombinedCleanupSettingsSection(
                minFileSize: $minFileSize,
                removalMethod: $removalMethod,
                targetFolder: $targetFolder,
                showFolderPicker: $showFolderPicker,
                onSizeChange: { newSize in
                    minFileSize = newSize
                    ContexMenuItems.saveDuplicateFileCleanupMinSize(newSize)
                },
                onMethodChange: { newMethod in
                    removalMethod = newMethod
                    ContexMenuItems.saveDuplicateFileCleanupRemovalMethod(newMethod)
                },
                onFolderChange: { newFolder in
                    targetFolder = newFolder
                    ContexMenuItems.saveDuplicateFileCleanupTargetFolder(newFolder)
                }
            )
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity)
            .frame(height: showAuthorizationBanner ? 216 : 216)
            .padding(.top, 16)
//            .padding(.bottom, 16)
        }
        
        return SUISecondaryPageContainer(
            title: "重复文件清理",
            description: "可扫描并清理操作位置的重复文件,通过删除重复文件,释放更多空间",
            icon: Image("cleanupRight"),
            threeStateToggleState: threeStateToggleState,
            onThreeStateToggle: onThreeStateToggle
        ) {
            contentView
            Spacer()
        }
        .onAppear {
            loadSettings()
            // 主动请求权限，让系统将应用添加到待授权列表
            requestFullDiskAccessPermission()
            updatePermissionStatus()
        }
        .fileImporter(
            isPresented: $showFolderPicker,
            allowedContentTypes: [.folder],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    targetFolder = url.path
                    ContexMenuItems.saveDuplicateFileCleanupTargetFolder(url.path)
                }
            case .failure(let error):
                print("选择文件夹失败: \(error)")
            }
        }
    }
    
    // MARK: - 数据加载和保存
    
    private func loadSettings() {
        cleanupItems = ContexMenuItems.loadDuplicateFileCleanupItems()
        minFileSize = ContexMenuItems.loadDuplicateFileCleanupMinSize()
        removalMethod = ContexMenuItems.loadDuplicateFileCleanupRemovalMethod()
        targetFolder = ContexMenuItems.loadDuplicateFileCleanupTargetFolder()
        // 初始化启用状态
        updateDuplicateFileCleanupEnableState()
    }
    
    private func toggleAllItems(enabled: Bool) {
        cleanupItems = cleanupItems.map { item in
            var newItem = item
            newItem.isEnabled = enabled
            return newItem
        }
        ContexMenuItems.saveDuplicateFileCleanupItems(cleanupItems)
        // 更新启用状态
        updateDuplicateFileCleanupEnableState()
        // 发送通知更新 FinderSync 菜单
        DistributedNotificationCenter.default().post(
            name: .duplicateFileCleanupItemsUpdated,
            object: nil
        )
    }
    
    private func calculateThreeStateToggleState() -> ThreeStateToggleState {
        if cleanupItems.isEmpty {
            return .off
        }
        let allEnabled = cleanupItems.allSatisfy { $0.isEnabled }
        let allDisabled = cleanupItems.allSatisfy { !$0.isEnabled }
        
        if allEnabled {
            return .on
        } else if allDisabled {
            return .off
        } else {
            return .mixed
        }
    }
    
    private func updateDuplicateFileCleanupEnableState() {
        // 检查是否有任何项目被启用
        let hasEnabledItems = cleanupItems.contains { $0.isEnabled }
        
        // 更新 UserDefaults 中的启用状态
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(hasEnabledItems, forKey: UserDefaultsKeys.duplicateFileCleanupEnable)
            sharedDefaults.synchronize()
        }
    }
    
    // MARK: - 权限管理
    
    private func openFullDiskAccessSettings() {
        // 打开系统偏好设置中的隐私与安全性页面
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
            NSWorkspace.shared.open(url)
        }
    }
    
    // 检查是否已获得完全磁盘访问权限
    private func hasFullDiskAccess() -> Bool {
        // 尝试访问受保护的目录来检测权限
        let protectedPaths = [
            "/Library/Application Support",
            "/System/Library",
            "/usr/bin"
        ]
        
        for path in protectedPaths {
            let fileManager = FileManager.default
            if !fileManager.isReadableFile(atPath: path) {
                return false
            }
        }
        return true
    }
    
    // 请求完全磁盘访问权限
    private func requestFullDiskAccess() {
        // 首先主动请求权限，让系统将应用添加到待授权列表
        requestFullDiskAccessPermission()
        
        // 显示权限请求对话框
        let alert = NSAlert()
        alert.messageText = "需要完全磁盘访问权限"
        alert.informativeText = "为了扫描更多重复文件，需要授予应用完全磁盘访问权限。\n\n1. 点击\"打开系统偏好设置\"\n2. 在\"隐私与安全性\"中找到\"完全磁盘访问权限\"\n3. 找到本应用并开启权限开关"
        alert.addButton(withTitle: "打开系统偏好设置")
        alert.addButton(withTitle: "取消")
        alert.alertStyle = .informational
        
        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            openFullDiskAccessSettings()
            // 延迟检查权限状态
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                updatePermissionStatus()
            }
        }
    }
    
    // 主动请求完全磁盘访问权限（让系统将应用添加到待授权列表）
    private func requestFullDiskAccessPermission() {
        // 尝试访问受保护的目录，这会触发系统权限请求
        let protectedPaths = [
            "/Library/Application Support",
            "/System/Library",
            "/usr/bin",
            "/var/db",
            "/private/var/db"
        ]
        
        for path in protectedPaths {
            let fileManager = FileManager.default
            _ = try? fileManager.contentsOfDirectory(atPath: path)
        }
        
        // 尝试访问用户目录下的受保护文件
        let homeDirectory = FileManager.default.homeDirectoryForCurrentUser
        let protectedUserPaths = [
            homeDirectory.appendingPathComponent("Library/Application Support"),
            homeDirectory.appendingPathComponent("Library/Preferences"),
            homeDirectory.appendingPathComponent("Library/Caches")
        ]
        
        for path in protectedUserPaths {
            let fileManager = FileManager.default
            _ = try? fileManager.contentsOfDirectory(atPath: path.path)
        }
        
        // 尝试访问一些需要完全磁盘访问权限的系统文件
        let systemPaths = [
            "/System/Library/LaunchDaemons",
            "/System/Library/LaunchAgents",
            "/usr/local/bin",
            "/opt"
        ]
        
        for path in systemPaths {
            let fileManager = FileManager.default
            _ = try? fileManager.contentsOfDirectory(atPath: path)
        }
    }
    
    // 更新权限状态
    private func updatePermissionStatus() {
        hasFullDiskAccessPermission = hasFullDiskAccess()
    }
}

// MARK: - 授权提示横幅
struct AuthorizationBanner: View {
    let onRequestPermission: (() -> Void)?
    
    init(onRequestPermission: (() -> Void)? = nil) {
        self.onRequestPermission = onRequestPermission
    }
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 12))
                .foregroundColor(.orange)
            
            Text("请授权提供完全磁盘访问权限，以便我们能够帮助您扫描更多重复的文件")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.leading)
            
            Spacer()
            
            Button("去授权 >") {
                onRequestPermission?()
            }
            .font(.system(size: 11))
            .foregroundColor(.accentColor)
            .buttonStyle(PlainButtonStyle())
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.orange.opacity(0.1))
        )
    }
}

// MARK: - 文件类型选择列表
struct FileTypeSelectionList: View {
    @Binding var items: [DuplicateFileCleanupItem]
    let onItemChange: (Int, DuplicateFileCleanupItem) -> Void
    @Binding var draggingItem: DuplicateFileCleanupItem?
    @Binding var isDragging: Bool
    
    var body: some View {
        // 项目列表（放在圆角矩形框中，带滚动）
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color("InnerFrame"))
            
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(items, id: \.id) { item in
                        FileTypeItemRow(
                            item: Binding(
                                get: { item },
                                set: { newValue in
                                    if let index = items.firstIndex(where: { $0.id == item.id }) {
                                        items[index] = newValue
                                    }
                                }
                            ),
                            isDragging: isDragging && draggingItem?.id == item.id,
                            onToggle: { enabled in
                                if let index = items.firstIndex(where: { $0.id == item.id }) {
                                    var newItem = items[index]
                                    newItem.isEnabled = enabled
                                    onItemChange(index, newItem)
                                }
                            },
                            onMainMenuToggle: { showInMainMenu in
                                if let index = items.firstIndex(where: { $0.id == item.id }) {
                                    var newItem = items[index]
                                    newItem.showInMainMenu = showInMainMenu
                                    onItemChange(index, newItem)
                                }
                            }
                        )
                        .onDrag {
                            draggingItem = item
                            isDragging = true
                            return NSItemProvider(object: item.id.uuidString as NSString)
                        }
                        .onDrop(of: [.text], delegate: DuplicateFileCleanupDropDelegate(
                            item: item,
                            items: $items,
                            draggingItem: $draggingItem,
                            isDragging: $isDragging,
                            onItemChange: onItemChange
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
        .padding(.top, 8)
    }
}

// MARK: - 文件类型表头
struct FileTypeTableHeader: View {
    var body: some View {
        HStack(spacing: 0) {
            // 启用列
            HStack(spacing: 0) {
                Text("启用")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                
                Spacer(minLength: 0)
            }
            .frame(width: 60, alignment: .leading)
            
            // 图标列
            Text("图标")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(width: 60, alignment: .leading)
            
            // 名称列 - 文字左对齐
            Text("名称")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            // 在主菜单显示列 - 与参考页相同列宽
            Text("在主菜单显示")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(width: 200, alignment: .leading)
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 0)
    }
}

// MARK: - 文件类型项目行
struct FileTypeItemRow: View {
    @Binding var item: DuplicateFileCleanupItem
    let isDragging: Bool
    let onToggle: (Bool) -> Void
    let onMainMenuToggle: (Bool) -> Void
    
    var body: some View {
        HStack(spacing: 0) {
            // 启用列
            Toggle("", isOn: Binding(
                get: { item.isEnabled },
                set: { newValue in
                    onToggle(newValue)
                }
            ))
            .toggleStyle(.checkbox)
            .labelsHidden()
            .frame(width: 60, alignment: .leading)
            
            // 图标列
            FileTypeItemIcon(iconName: item.icon)
                .frame(width: 60, alignment: .leading)
            
            // 菜单名称列
            Text(item.title)
                .font(.system(size: 12))
                .foregroundColor(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            // 在主菜单显示列
            Toggle("", isOn: Binding(
                get: { item.showInMainMenu },
                set: { newValue in
                    onMainMenuToggle(newValue)
                }
            ))
            .toggleStyle(.checkbox)
            .labelsHidden()
            .frame(width: 200, alignment: .leading)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .opacity(isDragging ? 0.0 : 1.0)
        .background(Color.clear)
    }
}

// MARK: - 文件类型项目图标
struct FileTypeItemIcon: View {
    let iconName: String
    
    var body: some View {
        Group {
            if let icon = NSImage(named: iconName) {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 24, height: 24)
                    .foregroundColor(.primary)
            } else {
                // 使用系统图标作为后备
                Image(systemName: getSystemIconName(for: iconName))
                    .font(.system(size: 16))
                    .foregroundColor(.primary)
            }
        }
    }
    
    private func getSystemIconName(for iconName: String) -> String {
        switch iconName {
        case "folder":
            return "folder"
        case "image":
            return "photo"
        case "video":
            return "video"
        case "document":
            return "doc.text"
        case "archive":
            return "archivebox"
        default:
            return "doc"
        }
    }
}

// 已移除 MinFileSizeSetting，改为在 CombinedCleanupSettingsSection 中扁平排布

// MARK: - 文件大小滑块
struct FileSizeSlider: View {
    @Binding var minFileSize: FileSizeValue
    let onSizeChange: (FileSizeValue) -> Void
    
    private let minBytes: Int64 = 0
    private let maxBytes: Int64 = 100 * 1024 * 1024 // 100MB
    
    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Text("0")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
                
                Spacer()
                
                Text("10MB")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
                
                Spacer()
                
                Text("50MB")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
                
                Spacer()
                
                Text("100MB")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
            
            Slider(
                value: Binding(
                    get: { Double(minFileSize.bytes) },
                    set: { newValue in
                        let newBytes = Int64(newValue)
                        let newSize = FileSizeValue.fromBytes(newBytes)
                        minFileSize = newSize
                        onSizeChange(newSize)
                    }
                ),
                in: Double(minBytes)...Double(maxBytes)
            )
            .accentColor(.accentColor)
        }
    }
}

// MARK: - 自定义离散滑块（0~1GB，10 个刻度）
struct DiscreteMinFileSizeSlider: View {
    @Binding var minFileSize: FileSizeValue
    let onSizeChange: (FileSizeValue) -> Void
    
    private let minBytes: Int64 = 0
    private let maxBytes: Int64 = 100 * 1024 * 1024 // 100MB
    private let steps: Int = 10
    
    @State private var showPopover: Bool = false
    @State private var anchorRect: CGRect = .zero
    
    var body: some View {
        let trackWidth: CGFloat = 368
        let progress = CGFloat(min(max(Double(minFileSize.bytes) / Double(maxBytes), 0.0), 1.0))
        let x = progress * trackWidth
        let sliderHeight: CGFloat = 10
        let bubbleWidth: CGFloat = 70
        let bubbleHeight: CGFloat = 24
        let triangleHeight: CGFloat = 9 // 1.5x 原来 6
        let triangleWidth: CGFloat = 15 // 1.5x 原来 10
        // 目标：气泡底部尖角尖端距离滑块上边沿 2px
        // 计算气泡中心的 y（ZStack 内以 12 为基线中心）
        let sliderTopY = 12 - sliderHeight / 2
        let bubbleCenterY = sliderTopY - 2 - triangleHeight - bubbleHeight / 2
        
        return VStack(spacing: 6) {
            ZStack(alignment: .leading) {
                // 基线（在容器中垂直居中）
                Rectangle()
                    .fill(Color.secondary.opacity(0.2))
                    .frame(width: trackWidth, height: 2)
                    .cornerRadius(1)
                    .position(x: trackWidth / 2, y: 12)
                
                // 刻度（竖线中心与基线相交）
                ForEach(0...steps, id: \.self) { idx in
                    let fraction = CGFloat(idx) / CGFloat(steps)
                    let posX = fraction * trackWidth
                    Rectangle()
                        .fill(Color.secondary.opacity(0.35))
                        .frame(width: 1, height: idx % 5 == 0 ? 8 : 6)
                        .position(x: posX, y: 12)
                }
                
                // 滑块（与基线正相交）
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color("AccentColor"))
                    .frame(width: 4, height: 10)
                    .position(x: x, y: 12)
                
                // 捕获拖拽的透明层，覆盖整个轨道区域
                Color.clear
                    .frame(width: trackWidth, height: 24)
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            showPopover = true
                            let localX = min(max(0, value.location.x), trackWidth)
                            let ratio = localX / trackWidth
                            let newBytes = Int64(ratio * CGFloat(maxBytes))
                            let newSize = FileSizeValue.fromBytes(newBytes)
                            minFileSize = newSize
                            onSizeChange(newSize)
                        }
                        .onEnded { _ in
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                                showPopover = false
                            }
                        }
                    )
                
                // 跟随滑块移动的数值气泡
                if showPopover {
                    VStack(spacing: 0) {
                        // 气泡主体
                        Text(minFileSize.displayString)
                            .font(.system(size: 12, weight: .medium))
                            .frame(width: bubbleWidth, height: bubbleHeight)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(Color(.windowBackgroundColor))
                                    .shadow(radius: 3, y: 1)
                            )
                        // 尖角
                        DownTriangle()
                            .fill(Color(.windowBackgroundColor))
                            .frame(width: triangleWidth, height: triangleHeight)
                            .offset(y: -2)
                    }
                    .position(x: x, y: bubbleCenterY)
                    .transition(.opacity)
                }
            }
            .frame(height: 36)
            .frame(width: trackWidth)
            
            // 刻度值（基线下方）
            HStack {
                Text("0")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
                Spacer()
                Text("20MB")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
                Spacer()
                Text("40MB")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
                Spacer()
                Text("60MB")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
                Spacer()
                Text("80MB")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
                Spacer()
                Text("100MB")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
            .frame(width: trackWidth)
        }
        .padding(.top, 16)
    }
}

// MARK: - 扫描与移除设置（合并容器）
struct CombinedCleanupSettingsSection: View {
    @Binding var minFileSize: FileSizeValue
    @Binding var removalMethod: DuplicateFileRemovalMethod
    @Binding var targetFolder: String
    @Binding var showFolderPicker: Bool
    let onSizeChange: (FileSizeValue) -> Void
    let onMethodChange: (DuplicateFileRemovalMethod) -> Void
    let onFolderChange: (String) -> Void
    
    var body: some View {
        VStack(spacing: 12) {
            // 顶部：最小文件大小设置（扁平结构）
            VStack(alignment: .leading, spacing: 12) {
                HStack() {
//                    Image("forward")
//                        .resizable()
//                        .frame(width: 20, height: 20)
                    Text("设置扫描文件的最小值")
                        .font(.system(size: 14).weight(.semibold))
                        .foregroundColor(.primary)
                    Spacer()
                }
                HStack {
                    DiscreteMinFileSizeSlider(
                        minFileSize: $minFileSize,
                        onSizeChange: onSizeChange
                    )
                    Spacer()
                }.padding(.top, 30)
            }
            .padding(.horizontal, 16)
            .padding(.top, 20)
            
            // 底部：移除方式设置（无外层圆角，使用父容器）
            VStack(alignment: .leading, spacing: 12) {
                HStack() {
                    Text("移除方式")
                        .font(.system(size: 14).weight(.semibold))
                        .foregroundColor(.primary)
                }
                
                HStack(spacing: 20) {
                    RemovalMethodOption(
                        method: .moveToTrash,
                        isSelected: removalMethod == .moveToTrash,
                        targetFolder: targetFolder,
                        showFolderPicker: $showFolderPicker,
                        onSelect: { onMethodChange(.moveToTrash) },
                        onFolderChange: onFolderChange
                    )
                    RemovalMethodOption(
                        method: .moveToFolder,
                        isSelected: removalMethod == .moveToFolder,
                        targetFolder: targetFolder,
                        showFolderPicker: $showFolderPicker,
                        onSelect: { onMethodChange(.moveToFolder) },
                        onFolderChange: onFolderChange
                    )
                    RemovalMethodOption(
                        method: .permanentlyDelete,
                        isSelected: removalMethod == .permanentlyDelete,
                        targetFolder: targetFolder,
                        showFolderPicker: $showFolderPicker,
                        onSelect: { onMethodChange(.permanentlyDelete) },
                        onFolderChange: onFolderChange
                    )
                    Spacer()
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color("InnerFrame"))
        )
    }
}

// MARK: - 移除方式选项
struct RemovalMethodOption: View {
    let method: DuplicateFileRemovalMethod
    let isSelected: Bool
    let targetFolder: String
    @Binding var showFolderPicker: Bool
    let onSelect: () -> Void
    let onFolderChange: (String) -> Void
    
    // 最近使用的文件夹（仅在 moveToFolder 时使用）
    @State private var recentFolders: [String] = []
    @State private var pickerSelection: Int = 0
    @State private var showDeleteWarningPopover = false
    private let recentKey = "com.macgo.rightclicks.duplicateFileCleanupRecentFolders"
    
    var body: some View {
        HStack(spacing: 4) {
            Toggle("", isOn: Binding(
                get: { isSelected },
                set: { _ in onSelect() }
            ))
            .toggleStyle(.checkbox)
            .labelsHidden()
            
            Spacer().frame(width: 2)
            
            Text(method.displayName)
                .font(.system(size: 12))
                .foregroundColor(.primary)
                //.frame(minWidth: 72, alignment: .leading)
                .layoutPriority(1)
            
            if method == .moveToFolder {
                // Picker：第一项为“选择...”，随后为最近使用的 3 个路径
                let options = [NSLocalizedString("选择...", comment: "")] + recentFolders
                Picker("", selection: Binding(get: {
                    indexForCurrentTarget(in: options)
                }, set: { newIndex in
                    handlePickerSelection(newIndex, options: options)
                })) {
                    ForEach(Array(options.enumerated()), id: \.offset) { idx, title in
                        Text(title).tag(idx)
                    }
                }
                .labelsHidden()
                .frame(width: 80)
                .onAppear {
                    recentFolders = loadRecentFolders()
                }
            }
            
            if method == .permanentlyDelete {
                
                Button(action: {
                    showDeleteWarningPopover.toggle()
                }) {
                    Image(systemName: "info.circle")
                        .font(.system(size: 13.5))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(PlainButtonStyle())
                .popover(isPresented: $showDeleteWarningPopover) {
                    Text("直接从电脑中删除，文件将不可恢复")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.leading)
                        .padding(12)
                        .frame(maxWidth: 200)
                }
            }
        }
    }
    
    // MARK: - Recent folders helpers
    private func loadRecentFolders() -> [String] {
        if let arr = UserDefaults.standard.stringArray(forKey: recentKey) {
            return Array(arr.prefix(3))
        }
        return []
    }
    
    private func saveRecentFolders(_ folders: [String]) {
        UserDefaults.standard.set(Array(folders.prefix(3)), forKey: recentKey)
    }
    
    private func indexForCurrentTarget(in options: [String]) -> Int {
        if let idx = options.firstIndex(of: targetFolder), idx > 0 { return idx }
        return 0
    }
    
    private func handlePickerSelection(_ newIndex: Int, options: [String]) {
        if newIndex == 0 {
            // 选择... -> 弹出选择文件夹
            if let picked = pickFolderWithPanel() {
                onFolderChange(picked)
                // 更新最近列表
                var updated = recentFolders.filter { $0 != picked }
                updated.insert(picked, at: 0)
                recentFolders = Array(updated.prefix(3))
                saveRecentFolders(recentFolders)
            }
        } else {
            let folder = options[newIndex]
            onFolderChange(folder)
            // 把该项置顶
            var updated = recentFolders.filter { $0 != folder }
            updated.insert(folder, at: 0)
            recentFolders = Array(updated.prefix(3))
            saveRecentFolders(recentFolders)
        }
    }
    
    private func pickFolderWithPanel() -> String? {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = false
        let response = panel.runModal()
        if response == .OK, let url = panel.url { return url.path }
        return nil
    }
}

// MARK: - 小三角形（向下）
struct DownTriangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}

// MARK: - 拖拽代理
struct DuplicateFileCleanupDropDelegate: DropDelegate {
    let item: DuplicateFileCleanupItem
    @Binding var items: [DuplicateFileCleanupItem]
    @Binding var draggingItem: DuplicateFileCleanupItem?
    @Binding var isDragging: Bool
    let onItemChange: (Int, DuplicateFileCleanupItem) -> Void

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
        ContexMenuItems.saveDuplicateFileCleanupItems(items)
        return true
    }
}

#Preview {
    SUIDuplicateFileCleanupModalView()
        .frame(width: 542, height: 604)
}
