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

    @State private var selectedFiles: Set<String> = []
    @State private var selectedCategory: SidebarCategory = .all
    // 排序
    @State private var sortKey: SortKey = .size
    @State private var sortAscending: Bool = false // 默认按大小降序
    // 勾选（要删除）的文件 URL 集合
    @State private var checkedURLs: Set<URL> = []
    // 右侧预览（仅支持单选）
    @State private var previewURL: URL? = nil
    @State private var hasInitializedPreview: Bool = false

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
            VStack(spacing: 20) {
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
                        .padding(.leading, 16)

                    // 工具条：排序 + 字段标题
                    toolbar
                        .padding(.horizontal, 16)

                    // 文件列表
                    listWithPreview
                        .padding(.horizontal, 16)

                    // 操作按钮
                    HStack(spacing: 16) {
                        Button("重新扫描") {
                            onRescan()
                        }
                        .buttonStyle(SecondaryButtonStyle())

                        Button("清理选中文件") {
                            performCleanup()
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .disabled(selectedFiles.isEmpty)
                    }
                    .padding(.bottom, 40)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onAppear {
            initializePreview()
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
            previewURL = firstFile
        }
        hasInitializedPreview = true
    }
}

// MARK: - Sidebar

extension DuplicateFileCleanupResultsView {
    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 8) {
            sidebarItem(category: .all, icon: "folder", title: "所有文件", value: formatBytes(stats.allFilesBytes))
            // 分割线
            Rectangle()
                .fill(Color.primary.opacity(0.1))
                .frame(width: 148, height: 1)
                .padding(.vertical, 2)
            sidebarItem(category: .documents, icon: "doc.text", title: "文稿", value: formatBytes(stats.documentsBytes))
            sidebarItem(category: .photos, icon: "photo", title: "照片", value: formatBytes(stats.photosBytes))
            sidebarItem(category: .media, icon: "film", title: "媒体", value: formatBytes(stats.mediaBytes))
            sidebarItem(category: .archives, icon: "archivebox", title: "存档", value: formatBytes(stats.archivesBytes))
            sidebarItem(category: .others, icon: "ellipsis", title: "其他", value: formatBytes(stats.othersBytes))
            Spacer()
        }
        .padding(.vertical, 24)
        .padding(.horizontal, 16)
    }

    private func sidebarItem(category: SidebarCategory, icon: String, title: String, value: String) -> some View {
        let isSelected = selectedCategory == category
        return Button(action: { selectedCategory = category }) {
            HStack(spacing: 0) {
                Image(systemName: icon)
                    .foregroundColor(.primary)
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

    // MARK: - Sorting & Toolbar
    private enum SortKey { case size, name, created }

    private var toolbar: some View {
        HStack {
            Menu {
                Picker("", selection: $sortKey) {
                    Text("按 大小 排序").tag(SortKey.size)
                    Text("按 文件名 排序").tag(SortKey.name)
                    Text("按 创建时间 排序").tag(SortKey.created)
                }
            } label: {
                HStack(spacing: 4) {
                    Text(sortKeyTitle())
                        .font(.system(size: 12))
                    Image(systemName: sortAscending ? "arrow.up" : "arrow.down")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
            }
            .menuStyle(.borderlessButton)
            .onTapGesture { sortAscending.toggle() }

            Spacer()
            Text("大小")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
            Spacer().frame(width: 24)
            Text("视图")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
        }
    }

    private func sortKeyTitle() -> String {
        switch sortKey {
        case .size: return "按 大小 排序"
        case .name: return "按 文件名 排序"
        case .created: return "按 创建时间 排序"
        }
    }

    // MARK: - List + Preview layout
    private var listWithPreview: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(.regularMaterial)
            HStack(spacing: 0) {
                // 左：列表
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(sortedGroups(), id: \.title) { group in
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
                                fileRow(url: url)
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
                .frame(width: 360)

                // 中间分割线
                Rectangle()
                    .fill(Color.primary.opacity(0.1))
                    .frame(width: 1)
                    .padding(.vertical, 16)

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
                                    .lineLimit(3)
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
                .frame(width: 290)
//                .padding(.horizontal, 12)
            }
//            .padding(12)
        }
    }

    private struct FileGroup { let title: String; let files: [URL] }

    private func sortedGroups() -> [FileGroup] {
        let groups: [FileGroup] = duplicateFiles.map { (hash, files) in
            let name = files.first?.lastPathComponent ?? "未命名"
            return FileGroup(title: name, files: sortFiles(files))
        }
        switch sortKey {
        case .size:
            return groups.sorted { lhs, rhs in
                let l = (try? lhs.files.first.flatMap { try FileManager.default.attributesOfItem(atPath: $0.path)[.size] as? NSNumber }?.int64Value) ?? 0
                let r = (try? rhs.files.first.flatMap { try FileManager.default.attributesOfItem(atPath: $0.path)[.size] as? NSNumber }?.int64Value) ?? 0
                return sortAscending ? (l < r) : (l > r)
            }
        case .name:
            return groups.sorted { sortAscending ? ($0.title.localizedCompare($1.title) == .orderedAscending) : ($0.title.localizedCompare($1.title) == .orderedDescending) }
        case .created:
            return groups.sorted { lhs, rhs in
                let l = (try? lhs.files.first.flatMap { try FileManager.default.attributesOfItem(atPath: $0.path)[.creationDate] as? Date }) ?? .distantPast
                let r = (try? rhs.files.first.flatMap { try FileManager.default.attributesOfItem(atPath: $0.path)[.creationDate] as? Date }) ?? .distantPast
                return sortAscending ? (l < r) : (l > r)
            }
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

    @ViewBuilder
    private func fileRow(url: URL) -> some View {
        HStack(spacing: 0) {
            // 复选框：默认不勾选
            Toggle("", isOn: Binding(
                get: { checkedURLs.contains(url) },
                set: { isOn in
                    if isOn { checkedURLs.insert(url) } else { checkedURLs.remove(url) }
                }
            ))
            .toggleStyle(.checkbox)
            .labelsHidden()
            .frame(width: 24, alignment: .leading)
            
            // Spacer().frame(width: 1)

            // 路径（中部截断）
            Text(url.path)
                .font(.system(size: 12))
                .foregroundColor(.primary)
                .truncationMode(.middle)
                .lineLimit(1)
                .frame(width: 212, alignment: .leading)
                .onTapGesture { previewURL = url }
            
            Spacer()

            // 大小
            let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? NSNumber)?.int64Value ?? 0
            Text(formatBytes(size))
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(alignment: .trailing)
                //.padding(.leading, 8)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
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
            .overlay(
                VStack {
                    Spacer()
                    HStack {
                        Image(systemName: "doc.text.fill")
                            .font(.system(size: 16))
                            .foregroundColor(.red)
                        Text("PDF 文档")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.primary)
                        Spacer()
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.black.opacity(0.6))
                    .cornerRadius(4)
                }
                .padding(8)
            )
    }
}

struct TextPreviewView: View {
    let url: URL
    @State private var content: String = ""
    @State private var isLoading: Bool = true
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "doc.text")
                    .font(.system(size: 16))
                    .foregroundColor(.blue)
                Text("文本文件")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.primary)
                Spacer()
            }
            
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
            .overlay(
                VStack {
                    Spacer()
                    HStack {
                        Image(systemName: getOfficeIcon())
                            .font(.system(size: 16))
                            .foregroundColor(getOfficeColor())
                        Text(getOfficeType())
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.primary)
                        Spacer()
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.black.opacity(0.6))
                    .cornerRadius(4)
                }
                .padding(8)
            )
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
            .overlay(
                VStack {
                    Spacer()
                    HStack {
                        Image(systemName: getIWorksIcon())
                            .font(.system(size: 16))
                            .foregroundColor(.orange)
                        Text(getIWorksType())
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.primary)
                        Spacer()
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.black.opacity(0.6))
                    .cornerRadius(4)
                }
                .padding(8)
            )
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
        VStack {
            Image(systemName: "doc")
                .font(.system(size: 50))
                .foregroundColor(.gray)
            Text("不支持预览")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.primary)
            Text(url.lastPathComponent)
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .lineLimit(2)
                .multilineTextAlignment(.center)
        }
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




