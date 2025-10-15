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
    let onRescan: () -> Void
    let onCleanup: (Int) -> Void
    let onStartCleanup: ([URL]) -> Void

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
            initializePreview()
        }
        .onChange(of: selectionMode) { newMode in
            applySelectionMode(newMode)
        }
        .onChange(of: selectedCategory) { _ in
            // 当分类改变时，更新预览为第一个文件
            if let firstGroup = sortedGroups().first,
               let firstFile = firstGroup.files.first {
                selectedFileURL = firstFile
                previewURL = firstFile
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
        
        // 自动选择第一个文件进行预览
        if let firstGroup = sortedGroups().first,
           let firstFile = firstGroup.files.first {
            selectedFileURL = firstFile
            previewURL = firstFile
        }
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
            // 保留最新：保留每组中创建时间最新的文件
            for files in duplicateFiles.values {
                if files.count > 1 {
                    let sortedFiles = files.sorted { url1, url2 in
                        let date1 = (try? FileManager.default.attributesOfItem(atPath: url1.path)[.creationDate] as? Date) ?? .distantPast
                        let date2 = (try? FileManager.default.attributesOfItem(atPath: url2.path)[.creationDate] as? Date) ?? .distantPast
                        return date1 > date2
                    }
                    for url in sortedFiles.dropFirst() {
                        checkedURLs.insert(url)
                    }
                }
            }
        case .keepOldest:
            // 保留最旧：保留每组中创建时间最旧的文件
            for files in duplicateFiles.values {
                if files.count > 1 {
                    let sortedFiles = files.sorted { url1, url2 in
                        let date1 = (try? FileManager.default.attributesOfItem(atPath: url1.path)[.creationDate] as? Date) ?? .distantPast
                        let date2 = (try? FileManager.default.attributesOfItem(atPath: url2.path)[.creationDate] as? Date) ?? .distantPast
                        return date1 < date2
                    }
                    for url in sortedFiles.dropFirst() {
                        checkedURLs.insert(url)
                    }
                }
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
            sidebarItem(category: .all, icon: "duplicateAllFiles", title: "所有文件", value: formatBytes(stats.allFilesBytes))
            // 分割线
            Rectangle()
                .fill(Color.primary.opacity(0.1))
                .frame(width: 148, height: 1)
                .padding(.vertical, 2)
            sidebarItem(category: .documents, icon: "duplicateDocuments", title: "文稿", value: formatBytes(stats.documentsBytes))
            sidebarItem(category: .photos, icon: "duplicatePhotos", title: "照片", value: formatBytes(stats.photosBytes))
            sidebarItem(category: .media, icon: "duplicateMedias", title: "媒体", value: formatBytes(stats.mediaBytes))
            sidebarItem(category: .archives, icon: "duplicateArchives", title: "存档", value: formatBytes(stats.archivesBytes))
            sidebarItem(category: .others, icon: "duplicateOthers", title: "其他", value: formatBytes(stats.othersBytes))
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
        let removableCount = duplicatesRemovableCount()
        let removableBytes = duplicatesRemovableBytes()

        let template = NSLocalizedString("results.header",
                                         tableName: "Localizable",
                                         bundle: .main,
                                         value: "找到 {count} 个重复文件，占用 {size}",
                                         comment: "Duplicate results header with placeholders")
        var attr = AttributedString(template)
        var countAttr = AttributedString("\(removableCount)")
        countAttr.foregroundColor = Color("AccentColor")
        var sizeAttr = AttributedString(formatBytes(removableBytes))
        sizeAttr.foregroundColor = Color("AccentColor")
        if let r = attr.range(of: "{count}") { attr.replaceSubrange(r, with: countAttr) }
        if let r = attr.range(of: "{size}") { attr.replaceSubrange(r, with: sizeAttr) }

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
            // 排除一个保留项，其余计入体积
            for url in files.dropFirst() {
                let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? NSNumber)?.int64Value ?? 0
                total += size
            }
        }
        return total
    }
    
    private func selectedFilesSize() -> Int64 {
        var total: Int64 = 0
        for url in checkedURLs {
            let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? NSNumber)?.int64Value ?? 0
            total += size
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
                Text("已选择\(checkedURLs.count)项，可释放\(formatBytes(selectedFilesSize()))")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.primary)
            }
            .frame(maxWidth: .infinity)

            Spacer().frame(width: 24)
            
            // 右侧：删除按钮
            Button("一键清理") {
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
                .fill(.regularMaterial)
            
            HSplitView {
                // 左：列表
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(sortedGroups(), id: \.id) { group in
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
                                    }
                                )
                                Rectangle()
                                    .fill(Color(hex: "D9D9D914"))
                                    .frame(height: 1)
                                    .padding(.leading, 12)
                            }
                        }
                    }
                    .padding(.vertical, 8)
                }
                .padding(.vertical, 8)
                .frame(minWidth: 200, idealWidth: 360, maxWidth: 600)

                // 右：预览
                VStack(alignment: .leading, spacing: 12) {
                    if let url = previewURL {
                        // 预览区域
                        FilePreviewView(url: url)
                            .padding(12)
                            .frame(height: 294)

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
                                Text("在访达中查看:")
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                                    .frame(width: 80, alignment: .trailing)
                                Button("点击查看") {
                                    NSWorkspace.shared.activateFileViewerSelecting([url])
                                }
                                .buttonStyle(.borderless)
                                .font(.system(size: 11))
                                .foregroundColor(Color("AccentColor"))
                                //.underline()
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }

                        Spacer()
                    }
                }
                .frame(minWidth: 200, idealWidth: 290, maxWidth: 500)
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
        let groups: [FileGroup] = filteredFiles.map { (hash, files) in
            let name = files.first?.lastPathComponent ?? "未命名"
            let first = files.first
            let attrs = (try? first.flatMap { try FileManager.default.attributesOfItem(atPath: $0.path) }) ?? [:]
            let size = (attrs[.size] as? NSNumber)?.int64Value ?? 0
            let created = (attrs[.creationDate] as? Date) ?? .distantPast
            return FileGroup(id: hash, title: name, files: sortFiles(files), firstSize: size, firstCreated: created)
        }
        switch sortKey {
        case .size:
            return groups.sorted { sortAscending ? ($0.firstSize < $1.firstSize) : ($0.firstSize > $1.firstSize) }
        case .name:
            return groups.sorted { sortAscending ? ($0.title.localizedCompare($1.title) == .orderedAscending) : ($0.title.localizedCompare($1.title) == .orderedDescending) }
        case .created:
            return groups.sorted { sortAscending ? ($0.firstCreated < $1.firstCreated) : ($0.firstCreated > $1.firstCreated) }
        }
    }

    private func sortFiles(_ files: [URL]) -> [URL] {
        switch sortKey {
        case .size:
            return files.sorted { (lhs, rhs) in
                let l = (try? FileManager.default.attributesOfItem(atPath: lhs.path)[.size] as? NSNumber)?.int64Value ?? 0
                let r = (try? FileManager.default.attributesOfItem(atPath: rhs.path)[.size] as? NSNumber)?.int64Value ?? 0
                return sortAscending ? (l < r) : (l > r)
            }
        case .name:
            return files.sorted { sortAscending ? ($0.lastPathComponent.localizedCompare($1.lastPathComponent) == .orderedAscending) : ($0.lastPathComponent.localizedCompare($1.lastPathComponent) == .orderedDescending) }
        case .created:
            return files.sorted { (lhs, rhs) in
                let l = (try? FileManager.default.attributesOfItem(atPath: lhs.path)[.creationDate] as? Date) ?? .distantPast
                let r = (try? FileManager.default.attributesOfItem(atPath: rhs.path)[.creationDate] as? Date) ?? .distantPast
                return sortAscending ? (l < r) : (l > r)
            }
        }
    }

    private struct FileRowView: View {
        let url: URL
        @Binding var isChecked: Bool
        let isSelected: Bool
        let onSelectPreview: () -> Void
        @State private var sizeString: String = "-"
        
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
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isSelected ? Color.accentColor.opacity(0.2) : Color.clear)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
            )
            .contentShape(Rectangle())
            .onTapGesture {
                onSelectPreview()
            }
            .onAppear(perform: loadSize)
        }
        
        private func loadSize() {
            if sizeString != "-" { return }
            let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? NSNumber)?.int64Value ?? 0
            sizeString = formatBytesLocal(size)
        }
        
        private func formatBytesLocal(_ bytes: Int64) -> String {
            let kb = Double(bytes) / 1000.0
            if kb < 1000 { return String(format: "%.1fKB", kb) }
            let mb = kb / 1000.0
            if mb < 1000 { return String(format: "%.1fMB", mb) }
            let gb = mb / 1000.0
            return String(format: "%.1fGB", gb)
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
                    self.content = "无法读取文件内容"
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
            .scaledToFit()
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
        return previewView
    }
    
    func updateNSView(_ nsView: QLPreviewView, context: Context) {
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
