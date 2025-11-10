//
//  DuplicateFileCleanupResultsView.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/09/15.
//

import SwiftUI
import AppKit
import QuickLookUI

struct DuplicateFileCleanupResultsView: View {
    let duplicateFiles: [String: [URL]]
    let stats: DuplicateFileScanner.DuplicateScanStats
    var precomputedGroups: [DuplicateResultsGroup] = []
    let onRescan: () -> Void
    let onCleanup: (Int) -> Void
    let onStartCleanup: ([URL]) -> Void
    
    // 为每个窗口创建独立的缓存实例，避免多窗口间的缓存竞争
    @State private var fileCache = FileAttributesCache(independent: true)

    @State private var selectedFiles: Set<String> = []
    @State private var selectedCategory: SidebarCategory = .all
    @State private var previousCategory: SidebarCategory = .all
    // 排序
    @State private var sortKey: SortKey = .size
    @State private var sortAscending: Bool = false // 默认按大小降序
    // 选择模式
    @State private var selectionMode: SelectionMode = .auto
    // 勾选（要删除）的文件 URL 集合
    @State private var checkedURLs: Set<URL> = []
    // 右侧预览（仅支持单选）
    @State private var previewURL: URL? = nil
    @State private var hasInitializedPreview: Bool = false
    @State private var selectedFileURL: URL? = nil
    // 缓存刷新触发器：当后台预取完成时递增以触发视图刷新
    @State private var cacheRefreshToken: Int = 0
    // 预计算的分组与排序结果，避免在主线程上实时大量计算
    @State private var computedGroups: [FileGroup] = []
    @State private var isComputingGroups: Bool = false
    @State private var recomputeWork: DispatchWorkItem? = nil
    // macOS 15 兼容：延迟 HSplitView 的创建，避免在布局周期内创建
    @State private var isHSplitViewReady: Bool = false

    var body: some View {
        HStack(spacing: 0) {
            // 左侧侧边栏
            sidebar
                .frame(width: 180)
//                .background(Color.primary.opacity(0.06))
            // 中间分割线
            Rectangle()
                .fill(Color.primary.opacity(0.1))
                .frame(width: 1)
                .padding(.vertical, 16)
            
            // 右侧内容
            VStack(spacing: 0) {
                if duplicateFiles.isEmpty {
                    VStack(spacing: 30) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.green)
                            .padding(.top, 100)

                        Text("未发现重复文件")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundColor(.primary)

                        Text("在指定位置未找到重复的文件")
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)

                        Spacer()

                        Button("重新扫描") {
                            onRescan()
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .padding(.bottom, 40)
                    }
                } else {
                    // 顶部统计标题
                    headerTitle
                        .padding(.top, 24)
                        .padding(.horizontal, 16)
                    
                    // 工具条：排序 + 字段标题
                    toolbar
                        .padding(.horizontal, 16)
                        .padding(.top, 24)
                    
                    // 文件列表
                    listWithPreview
                        .padding(.horizontal, 16)
                        .padding(.top, 8)

                    // 底部操作栏
                    bottomActionBar
                        // .padding(.bottom, 17)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onAppear {
            // 清理之前的状态，避免数据污染
            selectedFiles = []
            selectedCategory = .all
            previousCategory = .all
            sortKey = .size
            sortAscending = false
            selectionMode = .auto
            checkedURLs = []
            previewURL = nil
            hasInitializedPreview = false
            selectedFileURL = nil
            cacheRefreshToken = 0
            computedGroups = []
            isComputingGroups = false
            recomputeWork?.cancel()
            recomputeWork = nil
            // macOS 15 兼容：重置 HSplitView 状态
            isHSplitViewReady = false
            
            // 延迟初始化，避免在视图构建时立即执行
            DispatchQueue.main.async {
                initializePreview()
                // 首屏使用扫描阶段的预计算
                if !precomputedGroups.isEmpty {
                    self.computedGroups = precomputedGroups.map { g in
                        FileGroup(id: g.id, title: g.title, files: g.files, firstSize: g.firstSize, firstCreated: g.firstCreated)
                    }
                }
                scheduleRecompute()
                // 初始化时应用自动选择模式
                applySelectionMode(.auto)
                
                // macOS 15 兼容：如果数据已经准备好，延迟创建 HSplitView
                if !computedGroups.isEmpty {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        isHSplitViewReady = true
                    }
                }
            }
        }
        .onDisappear {
            // 清理资源，避免内存泄漏和渲染冲突
            recomputeWork?.cancel()
            recomputeWork = nil
            isComputingGroups = false
            // 清理文件属性缓存
            fileCache.clearCache()
        }
        .onChange(of: selectionMode) { newMode in
            DispatchQueue.main.async {
                applySelectionMode(newMode)
            }
        }
        .onChange(of: selectedCategory) { _ in
            DispatchQueue.main.async {
                scheduleRecompute()
            }
        }
        .onChange(of: sortKey) { _ in
            DispatchQueue.main.async {
                scheduleRecompute()
            }
        }
        .onChange(of: sortAscending) { _ in
            DispatchQueue.main.async {
                scheduleRecompute()
            }
        }
        .onChange(of: cacheRefreshToken) { _ in
            // 缓存就绪后重新排一次序，填充更真实的 size/日期
            DispatchQueue.main.async {
                scheduleRecompute()
            }
        }
        .onChange(of: computedGroups.count) { _ in
            // 首次列表可用时，自动选择第一项，避免预览为空导致的初始布局异常
            guard previewURL == nil,
                  let first = computedGroups.first?.files.first else { return }
            DispatchQueue.main.async {
                selectedFileURL = first
                previewURL = first
                
                // macOS 15 兼容：数据准备好后，延迟创建 HSplitView，避免在布局周期内创建
                if !isHSplitViewReady && !computedGroups.isEmpty {
                    // 延迟一个运行循环，确保不在布局周期内
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        isHSplitViewReady = true
                    }
                }
            }
        }
        .onChange(of: duplicateFiles) { _ in
            // 扫描结果注入后，后台计算
            DispatchQueue.main.async {
                // macOS 15 兼容：数据变化时重置 HSplitView 状态
                isHSplitViewReady = false
                computedGroups = []
                scheduleRecompute()
            }
        }
    }

    private var totalDuplicates: Int {
        duplicateFiles.values.reduce(0) { $0 + $1.count - 1 }
    }

    private func performCleanup() {
        var cleanedCount = 0
        for hash in selectedFiles {
            if let files = duplicateFiles[hash] {
                let filesToRemove = Array(files.dropFirst())
                cleanedCount += filesToRemove.count
            }
        }
        onCleanup(cleanedCount)
    }
    
    private func initializePreview() {
        guard !hasInitializedPreview && !duplicateFiles.isEmpty else { return }
        // 为避免首屏卡顿，首次不自动加载 QuickLook 预览，待用户点击再加载
        selectedFileURL = nil
        previewURL = nil
        hasInitializedPreview = true
    }
    
    private func applySelectionMode(_ mode: SelectionMode) {
        checkedURLs.removeAll()
        
        switch mode {
        case .auto:
            // 自动选择：保留每组中的第一个文件，其余标记为删除
            for files in duplicateFiles.values {
                if files.count > 1 {
                    for url in files.dropFirst() {
                        checkedURLs.insert(url)
                    }
                }
            }
        case .keepLatest:
            // 保留最新：保留每组中创建时间最新的文件（使用缓存）
            for files in duplicateFiles.values where files.count > 1 {
                let sortedFiles = files.sorted { url1, url2 in
                    cachedCreationDate(url1) > cachedCreationDate(url2)
                }
                for url in sortedFiles.dropFirst() { checkedURLs.insert(url) }
            }
        case .keepOldest:
            // 保留最旧：保留每组中创建时间最旧的文件（使用缓存）
            for files in duplicateFiles.values where files.count > 1 {
                let sortedFiles = files.sorted { url1, url2 in
                    cachedCreationDate(url1) < cachedCreationDate(url2)
                }
                for url in sortedFiles.dropFirst() { checkedURLs.insert(url) }
            }
        case .none:
            // 取消选择：清空所有选择
            checkedURLs.removeAll()
        }
    }
}

// MARK: - Sidebar

extension DuplicateFileCleanupResultsView {
    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 8) {
            sidebarItem(category: .all, icon: "duplicateAllFiles", title: NSLocalizedString("所有文件", comment: "Duplicate file category: All files"), value: formatBytes(stats.allFilesBytes))
            // 分割线
            Rectangle()
                .fill(Color.primary.opacity(0.1))
                .frame(width: 148, height: 1)
                .padding(.vertical, 2)
            sidebarItem(category: .documents, icon: "duplicateDocuments", title: NSLocalizedString("文稿", comment: "Duplicate file category: Documents"), value: formatBytes(stats.documentsBytes))
            sidebarItem(category: .photos, icon: "duplicatePhotos", title: NSLocalizedString("照片", comment: "Duplicate file category: Photos"), value: formatBytes(stats.photosBytes))
            sidebarItem(category: .media, icon: "duplicateMedias", title: NSLocalizedString("媒体", comment: "Duplicate file category: Media files"), value: formatBytes(stats.mediaBytes))
            sidebarItem(category: .archives, icon: "duplicateArchives", title: NSLocalizedString("存档", comment: "Duplicate file category: Archive files"), value: formatBytes(stats.archivesBytes))
            sidebarItem(category: .others, icon: "duplicateOthers", title: NSLocalizedString("其他", comment: "Duplicate file category: Other files"), value: formatBytes(stats.othersBytes))
            Spacer()
        }
        .padding(.vertical, 24)
        .padding(.top, 20)
        .padding(.bottom, 16)
    }

    private func sidebarItem(category: SidebarCategory, icon: String, title: String, value: String) -> some View {
        let isSelected = selectedCategory == category
        
        return Button(action: { handleCategorySelection(category) }) {
            HStack(spacing: 0) {
                Image(icon)
                    .frame(width: 20, height: 20)
                Spacer().frame(width: 4)
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .layoutPriority(2)
                Spacer(minLength: 0)
                Text(value)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .layoutPriority(2)
            }
            .padding(.horizontal, 12)
        }
        .buttonStyle(PlainButtonStyle())
        .frame(width: 148, height: 40, alignment: .leading)
        .background(
            Group {
                if isSelected {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.primary.opacity(0.08))
                } else { Color.clear }
            }
        )
    }

    private enum SidebarCategory { case all, documents, photos, media, archives, others }

    // MARK: - Header title
    private var headerTitle: some View {
        let removableBytes = duplicatesRemovableBytes()

        // 使用简化的格式化字符串
        let formatString = NSLocalizedString("找到%@的文件", comment: "Duplicate file scan results header showing storage space occupied by found files")
        let formattedString = String.localizedStringWithFormat(formatString, formatBytes(removableBytes))
        
        // 创建 AttributedString 并设置颜色
        var attr = AttributedString(formattedString)
        let sizeString = formatBytes(removableBytes)
        
        if let sizeRange = attr.range(of: sizeString) {
            attr[sizeRange].foregroundColor = Color("AccentColor")
        }

        return Text(attr)
            .font(.system(size: 24, weight: .semibold))
            .foregroundColor(.primary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func duplicatesRemovableCount() -> Int {
        duplicateFiles.values.reduce(0) { $0 + max($1.count - 1, 0) }
    }

    private func duplicatesRemovableBytes() -> Int64 {
        var total: Int64 = 0
        for files in duplicateFiles.values {
            if files.count <= 1 { continue }
            for url in files.dropFirst() {
                total += cachedSize(url)
            }
        }
        return total
    }
    
    private func selectedFilesSize() -> Int64 {
        var total: Int64 = 0
        for url in checkedURLs {
            total += cachedSize(url)
        }
        return total
    }
    
    private func filterFilesByCategory(_ files: [String: [URL]], category: SidebarCategory? = nil) -> [String: [URL]] {
        let targetCategory = category ?? selectedCategory
        guard targetCategory != .all else { return files }
        
        return files.filter { (hash, fileList) in
            guard let firstFile = fileList.first else { return false }
            return getFileCategory(firstFile) == targetCategory
        }
    }
    
    private func getFileCategory(_ url: URL) -> SidebarCategory {
        let ext = url.pathExtension.lowercased()
        if DuplicateFileScanner.getFileExtensions(for: .documents).contains(ext) { return .documents }
        if DuplicateFileScanner.getFileExtensions(for: .images).contains(ext) { return .photos }
        if DuplicateFileScanner.getFileExtensions(for: .videos).contains(ext) { return .media }
        if DuplicateFileScanner.getFileExtensions(for: .archives).contains(ext) { return .archives }
        return .others
    }
    
    private func hasFilesInCategory(_ category: SidebarCategory) -> Bool {
        guard category != .all else { return true }
        
        let filteredFiles = filterFilesByCategory(duplicateFiles, category: category)
        return !filteredFiles.isEmpty
    }
    
    private func handleCategorySelection(_ category: SidebarCategory) {
        if hasFilesInCategory(category) {
            // 如果该分类有文件，更新选择
            previousCategory = selectedCategory
            selectedCategory = category
        } else {
            // 如果该分类没有文件，回弹到之前的选择
            selectedCategory = previousCategory
        }
    }

    // MARK: - Sorting & Toolbar
    private enum SortKey { case size, name, created }

    private var toolbar: some View {
        HStack {
            Picker("排序方式", selection: $sortKey) {
                Text("大小").tag(SortKey.size)
                Text("文件名").tag(SortKey.name)
                Text("创建时间").tag(SortKey.created)
            }
            .frame(width: 200)
            .pickerStyle(.menu)
            
            Button(action: { sortAscending.toggle() }) {
                Image(systemName: sortAscending ? "arrow.up" : "arrow.down")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.borderless)
            
            Spacer()
        }
    }

    private func sortKeyTitle() -> String {
        switch sortKey {
        case .size: return "大小"
        case .name: return "文件名"
        case .created: return "创建时间"
        }
    }

    // MARK: - Bottom Action Bar
    private var bottomActionBar: some View {
        HStack {
            // 左侧：选择辅助 picker
            Picker("", selection: $selectionMode) {
                Text("自动选择").tag(SelectionMode.auto)
                Text("保留最新").tag(SelectionMode.keepLatest)
                Text("保留最旧").tag(SelectionMode.keepOldest)
                Text("取消选择").tag(SelectionMode.none)
            }
            .pickerStyle(.menu)
            .frame(width: 200)

            Spacer()
            
            // 中间：说明文字
            HStack {
                Spacer()
                Text("已选择\(formatBytes(selectedFilesSize()))")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.primary)
            }
            .frame(maxWidth: .infinity)

            Spacer().frame(width: 24)
            
            // 右侧：删除按钮
            Button("一键清理") {
                // 首先检查试用期是否已过
                if FeatureGate.isTrialExpired() {
                    // 如果试用期已过，异步显示试用提醒面板，避免阻塞界面
                    DispatchQueue.main.async {
                        TrialReminderPanel.show {}
                    }
                    return
                }
                
                onStartCleanup(Array(checkedURLs))
            }
            .buttonStyle(PrimaryButtonStyle())
            .frame(height: 30)
            .disabled(checkedURLs.isEmpty)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 16)
    }

    // MARK: - List + Preview layout
    private var listWithPreview: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .appFill()
            
            // macOS 15 兼容：延迟创建 HSplitView，避免在布局周期内创建导致约束循环
            if isHSplitViewReady {
                HSplitView {
                // 左：列表
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(groupsForDisplay(), id: \.id) { group in
                            // 组标题
                            HStack {
                                Text(group.title)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(.primary)
                                Spacer()
                                Text("\(group.files.count)")
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.08)))
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)

                            // 组内文件项
                            ForEach(group.files, id: \.self) { url in
                                FileRowView(
                                    url: url,
                                    isChecked: Binding(
                                        get: { checkedURLs.contains(url) },
                                        set: { isOn in
                                            if isOn { checkedURLs.insert(url) } else { checkedURLs.remove(url) }
                                        }
                                    ),
                                    isSelected: selectedFileURL == url,
                                    onSelectPreview: {
                                        selectedFileURL = url
                                        previewURL = url
                                    },
                                    sizeString: formatBytes(cachedSize(url))
                                )
                                Rectangle()
                                    .fill(Color.primary.opacity(0.08))
                                    .frame(height: 1)
                                    .padding(.leading, 12)
                            }
                        }
                    }
                }
                .transaction { t in t.disablesAnimations = true }
                .padding(.vertical, 0)
                .frame(minWidth: 200, maxWidth: 600, maxHeight: .infinity)
                .clipped()

                // 右：预览
                VStack(alignment: .leading, spacing: 12) {
                    if let url = previewURL {
                        // 预览区域
                        FilePreviewView(url: url)
                            .padding(12)
                            .frame(height: 294)
                            .clipped()

                        // 文件信息
                        VStack(alignment: .leading, spacing: 8) {
                            // 大小
                            HStack(alignment: .top) {
                                Text("大小:")
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                                    .frame(width: 80, alignment: .trailing)
                                Text(previewSizeString())
                                    .font(.system(size: 12))
                                    .foregroundColor(.primary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            
                            // 最后修改时间
                            HStack(alignment: .top) {
                                Text("最后修改时间:")
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                                    .frame(width: 80, alignment: .trailing)
                                Text(previewModificationDateString())
                                    .font(.system(size: 11))
                                    .foregroundColor(.primary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            
                            // 路径
                            HStack(alignment: .top) {
                                Text("路径:")
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                                    .frame(width: 80, alignment: .trailing)
                                Text(url.path)
                                    .font(.system(size: 11))
                                    .foregroundColor(.primary)
                                    .textSelection(.enabled)
                                    .lineLimit(5)
                                    .truncationMode(.head)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            
                            // 在访达中查看
                            HStack(alignment: .top) {
                                Text("在访达中查看")
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                                    .frame(width: 80, alignment: .trailing)
                                Button("点击查看") {
                                    NSWorkspace.shared.activateFileViewerSelecting([url])
                                }
                                .buttonStyle(.borderless)
                                .font(.system(size: 11))
                                .foregroundColor(Color("AccentColor"))
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }

                        Spacer()
                    } else {
                        // 占位
                        VStack {
                            Text("未选择文件")
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Spacer()
                        }
                        .padding(12)
                        .frame(height: 294)
                    }
                }
                .frame(minWidth: 200, maxWidth: 500, maxHeight: .infinity)
                .clipped()
                .layoutPriority(1)
            }
            .id("hsplitview-\(computedGroups.count)") // 添加稳定的ID防止重新创建
            } else {
                // macOS 15 兼容：数据未准备好时显示占位视图
                HStack(spacing: 0) {
                    // 左：列表占位
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(groupsForDisplay(), id: \.id) { group in
                                HStack {
                                    Text(group.title)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(.primary)
                                    Spacer()
                                    Text("\(group.files.count)")
                                        .font(.system(size: 11))
                                        .foregroundColor(.secondary)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.08)))
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                
                                ForEach(group.files, id: \.self) { url in
                                    FileRowView(
                                        url: url,
                                        isChecked: Binding(
                                            get: { checkedURLs.contains(url) },
                                            set: { isOn in
                                                if isOn { checkedURLs.insert(url) } else { checkedURLs.remove(url) }
                                            }
                                        ),
                                        isSelected: selectedFileURL == url,
                                        onSelectPreview: {
                                            selectedFileURL = url
                                            previewURL = url
                                        },
                                        sizeString: formatBytes(cachedSize(url))
                                    )
                                    Rectangle()
                                        .fill(Color.primary.opacity(0.08))
                                        .frame(height: 1)
                                        .padding(.leading, 12)
                                }
                            }
                        }
                    }
                    .frame(width: 360)
                    .clipped()
                    
                    Rectangle()
                        .fill(Color.primary.opacity(0.1))
                        .frame(width: 1)
                        .padding(.vertical, 16)
                    
                    VStack(alignment: .leading, spacing: 12) {
                        if let url = previewURL {
                            FilePreviewView(url: url)
                                .padding(12)
                                .frame(height: 294)
                                .clipped()
                            
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(alignment: .top) {
                                    Text("大小:")
                                        .font(.system(size: 11))
                                        .foregroundColor(.secondary)
                                        .frame(width: 80, alignment: .trailing)
                                    Text(previewSizeString())
                                        .font(.system(size: 12))
                                        .foregroundColor(.primary)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                
                                HStack(alignment: .top) {
                                    Text("最后修改时间:")
                                        .font(.system(size: 11))
                                        .foregroundColor(.secondary)
                                        .frame(width: 80, alignment: .trailing)
                                    Text(previewModificationDateString())
                                        .font(.system(size: 11))
                                        .foregroundColor(.primary)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                
                                HStack(alignment: .top) {
                                    Text("路径:")
                                        .font(.system(size: 11))
                                        .foregroundColor(.secondary)
                                        .frame(width: 80, alignment: .trailing)
                                    Text(url.path)
                                        .font(.system(size: 11))
                                        .foregroundColor(.primary)
                                        .textSelection(.enabled)
                                        .lineLimit(5)
                                        .truncationMode(.head)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                
                                HStack(alignment: .top) {
                                    Text("在访达中查看")
                                        .font(.system(size: 11))
                                        .foregroundColor(.secondary)
                                        .frame(width: 80, alignment: .trailing)
                                    Button("点击查看") {
                                        NSWorkspace.shared.activateFileViewerSelecting([url])
                                    }
                                    .buttonStyle(.borderless)
                                    .font(.system(size: 11))
                                    .foregroundColor(Color("AccentColor"))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                }
                            }
                            
                            Spacer()
                        } else {
                            VStack {
                                Text("未选择文件")
                                    .font(.system(size: 13))
                                    .foregroundColor(.secondary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                Spacer()
                            }
                            .padding(12)
                            .frame(height: 294)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .clipped()
                }
            }
        }
        .frame(height: 436)
    }

    private struct FileGroup {
        let id: String
        let title: String
        let files: [URL]
        let firstSize: Int64
        let firstCreated: Date
    }

    private func sortedGroups() -> [FileGroup] {
        let filteredFiles = filterFilesByCategory(duplicateFiles)
        // 限流：只计算前 N 组以首帧展示，其余在后台完成
        let limit = 500
        var groups: [FileGroup] = []
        groups.reserveCapacity(min(filteredFiles.count, limit))
        for (idx, entry) in filteredFiles.enumerated() {
            if idx >= limit { break }
            let (hash, files) = entry
            let name = files.first?.lastPathComponent ?? "未命名"
            let first = files.first
            let size = first.map { cachedSize($0) } ?? 0
            let created = first.map { cachedCreationDate($0) } ?? .distantPast
            groups.append(FileGroup(id: hash, title: name, files: sortFiles(files), firstSize: size, firstCreated: created))
        }
        let ret: [FileGroup]
        switch sortKey {
        case .size:
            ret = groups.sorted { sortAscending ? ($0.firstSize < $1.firstSize) : ($0.firstSize > $1.firstSize) }
        case .name:
            ret = groups.sorted { sortAscending ? ($0.title.localizedCompare($1.title) == .orderedAscending) : ($0.title.localizedCompare($1.title) == .orderedDescending) }
        case .created:
            ret = groups.sorted { sortAscending ? ($0.firstCreated < $1.firstCreated) : ($0.firstCreated > $1.firstCreated) }
        }
        return ret
    }

    // 后台重算分组与排序，完成后发布到主线程
    private func recomputeGroupsAsync() {
        if isComputingGroups { return }
        isComputingGroups = true
        let t0 = CFAbsoluteTimeGetCurrent()
        let currentFiles = duplicateFiles
        let currentSortKey = sortKey
        let currentAscending = sortAscending
        let currentCategory = selectedCategory
        DispatchQueue.global(qos: .userInitiated).async {
            // 使用现有的逻辑在后台计算
            let filtered = filterFilesByCategory(currentFiles, category: currentCategory)
            let groups: [FileGroup] = filtered.map { (hash, files) in
                let name = files.first?.lastPathComponent ?? "未命名"
                let first = files.first
                let size = first.map { fileCache.size(for: $0) ?? 0 } ?? 0
                let created = first.map { fileCache.creationDate(for: $0) ?? .distantPast } ?? .distantPast
                let sortedFiles: [URL]
                switch currentSortKey {
                case .size:
                    sortedFiles = files.sorted { (lhs, rhs) in
                        let l = fileCache.size(for: lhs) ?? 0
                        let r = fileCache.size(for: rhs) ?? 0
                        return currentAscending ? (l < r) : (l > r)
                    }
                case .name:
                    sortedFiles = files.sorted { currentAscending ? ($0.lastPathComponent.localizedCompare($1.lastPathComponent) == .orderedAscending) : ($0.lastPathComponent.localizedCompare($1.lastPathComponent) == .orderedDescending) }
                case .created:
                    sortedFiles = files.sorted { (lhs, rhs) in
                        let l = fileCache.creationDate(for: lhs) ?? .distantPast
                        let r = fileCache.creationDate(for: rhs) ?? .distantPast
                        return currentAscending ? (l < r) : (l > r)
                    }
                }
                return FileGroup(id: hash, title: name, files: sortedFiles, firstSize: size, firstCreated: created)
            }
            let finalGroups: [FileGroup]
            switch currentSortKey {
            case .size:
                finalGroups = groups.sorted { currentAscending ? ($0.firstSize < $1.firstSize) : ($0.firstSize > $1.firstSize) }
            case .name:
                finalGroups = groups.sorted { currentAscending ? ($0.title.localizedCompare($1.title) == .orderedAscending) : ($0.title.localizedCompare($1.title) == .orderedDescending) }
            case .created:
                finalGroups = groups.sorted { currentAscending ? ($0.firstCreated < $1.firstCreated) : ($0.firstCreated > $1.firstCreated) }
            }
            DispatchQueue.main.async {
                self.computedGroups = finalGroups
                self.isComputingGroups = false
            }
        }
    }

    private func scheduleRecompute(delayMs: Int = 50) {
        recomputeWork?.cancel()
        let work = DispatchWorkItem { self.recomputeGroupsAsync() }
        recomputeWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(delayMs), execute: work)
    }

    private func sortFiles(_ files: [URL]) -> [URL] {
        switch sortKey {
        case .size:
            return files.sorted { (lhs, rhs) in
                let l = cachedSize(lhs)
                let r = cachedSize(rhs)
                return sortAscending ? (l < r) : (l > r)
            }
        case .name:
            return files.sorted { sortAscending ? ($0.lastPathComponent.localizedCompare($1.lastPathComponent) == .orderedAscending) : ($0.lastPathComponent.localizedCompare($1.lastPathComponent) == .orderedDescending) }
        case .created:
            return files.sorted { (lhs, rhs) in
                let l = cachedCreationDate(lhs)
                let r = cachedCreationDate(rhs)
                return sortAscending ? (l < r) : (l > r)
            }
        }
    }

    private struct FileRowView: View {
        let url: URL
        @Binding var isChecked: Bool
        let isSelected: Bool
        let onSelectPreview: () -> Void
        let sizeString: String

        var body: some View {
            HStack(spacing: 0) {
                Toggle("", isOn: $isChecked)
                    .toggleStyle(.checkbox)
                    .labelsHidden()
                    .frame(width: 24, alignment: .leading)
                
                Text(url.path)
                    .font(.system(size: 12))
                    .foregroundColor(.primary)
                    .truncationMode(.head)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .onTapGesture { onSelectPreview() }
                    .help(url.path)
                
                Spacer()
                
                Text(sizeString)
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .frame(alignment: .trailing)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isSelected ? Color.accentColor.opacity(0.12) : Color.clear)
            )
            .contentShape(Rectangle())
            .onTapGesture {
                onSelectPreview()
            }
        }
    }

    private func previewSizeString() -> String {
        guard let url = previewURL else { return "-" }
        let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? NSNumber)?.int64Value ?? 0
        return formatBytes(size)
    }
    
    private func previewModificationDateString() -> String {
        guard let url = previewURL else { return "-" }
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
              let modificationDate = attributes[.modificationDate] as? Date else { return "-" }
        
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return formatter.string(from: modificationDate)
    }

    private func formatBytes(_ bytes: Int64) -> String {
        let kb = Double(bytes) / 1000.0
        if kb < 1000 { return String(format: "%.1fKB", kb) }
        let mb = kb / 1000.0
        if mb < 1000 { return String(format: "%.1fMB", mb) }
        let gb = mb / 1000.0
        return String(format: "%.1fGB", gb)
    }

    // MARK: - Cache helpers
    private func cachedSize(_ url: URL) -> Int64 {
        if let s = fileCache.size(for: url) { return s }
        fileCache.ensureAttributesAsync(for: url)
        return 0
    }

    private func cachedCreationDate(_ url: URL) -> Date {
        if let d = fileCache.creationDate(for: url) { return d }
        fileCache.ensureAttributesAsync(for: url)
        return .distantPast
    }

    private func prefetchAllAttributes() {
        let all = duplicateFiles.values.flatMap { $0 }
        fileCache.prefetch(urls: all) {
            // 预热完成后触发一次刷新
            cacheRefreshToken &+= 1
        }
    }

    private func groupsForDisplay() -> [FileGroup] { computedGroups }
}

// MARK: - File Preview View
struct FilePreviewView: View {
    let url: URL?
    
    var body: some View {
        Group {
            if let url = url {
                switch getFileType(url) {
                case .image:
                    ImagePreviewView(url: url)
                case .pdf:
                    PDFPreviewView(url: url)
                case .text:
                    TextPreviewView(url: url)
                case .office:
                    OfficePreviewView(url: url)
                case .iWorks:
                    IWorksPreviewView(url: url)
                case .unsupported:
                    UnsupportedPreviewView(url: url)
                }
            } else {
                Text("未选择文件")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
            }
        }
    }
    
    private enum FileType {
        case image, pdf, text, office, iWorks, unsupported
    }
    
    private func getFileType(_ url: URL) -> FileType {
        let pathExtension = url.pathExtension.lowercased()
        
        // 图片格式
        if ["jpg", "jpeg", "png", "gif", "bmp", "tiff", "tif", "webp", "heic", "heif"].contains(pathExtension) {
            return .image
        }
        
        // PDF
        if pathExtension == "pdf" {
            return .pdf
        }
        
        // 文本格式
        if ["txt", "md", "rtf", "html", "htm", "css", "js", "json", "xml", "yaml", "yml", "csv", "log", "swift", "py", "java", "cpp", "c", "h", "m", "mm", "plist", "strings"].contains(pathExtension) {
            return .text
        }
        
        // Microsoft Office
        if ["doc", "docx", "xls", "xlsx", "ppt", "pptx"].contains(pathExtension) {
            return .office
        }
        
        // iWorks
        if ["pages", "numbers", "key"].contains(pathExtension) {
            return .iWorks
        }
        
        return .unsupported
    }
}

// MARK: - Preview Components
struct ImagePreviewView: View {
    let url: URL
    
    var body: some View {
        AsyncImage(url: url) { image in
            image
                .resizable()
                .aspectRatio(contentMode: .fit)
        } placeholder: {
            VStack {
                Image(systemName: "photo")
                    .font(.system(size: 40))
                    .foregroundColor(.secondary)
                Text("加载中...")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
    }
}

struct PDFPreviewView: View {
    let url: URL
    
    var body: some View {
        QuickLookPreview(url: url)
    }
}

struct TextPreviewView: View {
    let url: URL
    @State private var content: String = ""
    @State private var isLoading: Bool = true
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if isLoading {
                ProgressView()
                    .scaleEffect(0.8)
            } else {
                ScrollView {
                    Text(content)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(.primary)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .onAppear {
            loadTextContent()
        }
    }
    
    private func loadTextContent() {
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                let text = try String(contentsOf: url, encoding: .utf8)
                DispatchQueue.main.async {
                    self.content = String(text.prefix(2000)) // 限制预览长度
                    self.isLoading = false
                }
            } catch {
                DispatchQueue.main.async {
                    self.content = NSLocalizedString("无法读取文件内容", comment: "")
                    self.isLoading = false
                }
            }
        }
    }
}

struct OfficePreviewView: View {
    let url: URL
    
    var body: some View {
        QuickLookPreview(url: url)
    }
    
    private func getOfficeIcon() -> String {
        switch url.pathExtension.lowercased() {
        case "doc", "docx": return "doc.text.fill"
        case "xls", "xlsx": return "tablecells.fill"
        case "ppt", "pptx": return "rectangle.stack.fill"
        default: return "doc.fill"
        }
    }
    
    private func getOfficeColor() -> Color {
        switch url.pathExtension.lowercased() {
        case "doc", "docx": return .blue
        case "xls", "xlsx": return .green
        case "ppt", "pptx": return .orange
        default: return .gray
        }
    }
    
    private func getOfficeType() -> String {
        switch url.pathExtension.lowercased() {
        case "doc", "docx": return "Word 文档"
        case "xls", "xlsx": return "Excel 表格"
        case "ppt", "pptx": return "PowerPoint 演示"
        default: return "Office 文档"
        }
    }
}

struct IWorksPreviewView: View {
    let url: URL
    
    var body: some View {
        QuickLookPreview(url: url)
    }
    
    private func getIWorksIcon() -> String {
        switch url.pathExtension.lowercased() {
        case "pages": return "doc.text.fill"
        case "numbers": return "tablecells.fill"
        case "key": return "rectangle.stack.fill"
        default: return "doc.fill"
        }
    }
    
    private func getIWorksType() -> String {
        switch url.pathExtension.lowercased() {
        case "pages": return "Pages 文档"
        case "numbers": return "Numbers 表格"
        case "key": return "Keynote 演示"
        default: return "iWorks 文档"
        }
    }
}

struct UnsupportedPreviewView: View {
    let url: URL
    
    var body: some View {
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        Image(nsImage: icon)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
    }
}

// MARK: - QuickLook Preview
struct QuickLookPreview: NSViewRepresentable {
    let url: URL
    
    func makeNSView(context: Context) -> QLPreviewView {
        let previewView = QLPreviewView()
        previewView.autostarts = true
        previewView.previewItem = url as QLPreviewItem
        
        // 设置约束优先级，避免多个 QLPreviewView 之间的冲突
        previewView.translatesAutoresizingMaskIntoConstraints = false
        previewView.setContentHuggingPriority(.defaultLow, for: .horizontal)
        previewView.setContentHuggingPriority(.defaultLow, for: .vertical)
        previewView.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        previewView.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        
        return previewView
    }
    
    func updateNSView(_ nsView: QLPreviewView, context: Context) {
        // 避免频繁更新，只在 URL 真正改变时更新
        guard nsView.previewItem as? URL != url else { return }
        nsView.previewItem = url as QLPreviewItem
    }
}

// MARK: - Selection Mode
private enum SelectionMode: CaseIterable {
    case auto
    case keepLatest
    case keepOldest
    case none
}
