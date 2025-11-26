//
//  DuplicateFileCleanupResultsView.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/09/15.
//

import SwiftUI
import AppKit
import QuickLookUI

// MARK: - Main View
struct DuplicateFileCleanupResultsView: View {
    let duplicateFiles: [String: [URL]]
    let stats: DuplicateFileScanner.DuplicateScanStats
    var precomputedGroups: [DuplicateResultsGroup] = []
    let onRescan: () -> Void
    let onCleanup: (Int) -> Void
    let onStartCleanup: ([URL]) -> Void
    
    // State
    @State private var selectedCategory: SidebarCategory = .all
    @State private var sortKey: SortKey = .size
    @State private var sortAscending: Bool = false
    @State private var selectionMode: SelectionMode = .auto
    @State private var checkedURLs: Set<URL> = []
    @State private var selectedFileURL: URL? = nil // For list selection highlight
    @State private var previewURL: URL? = nil      // For right pane preview
    
    // Data Processing
    @State private var computedGroups: [FileGroup] = []
    @State private var isComputing: Bool = false
    @State private var fileCache = FileAttributesCache(independent: true)
    
    var body: some View {
        HStack(spacing: 0) {
            // 1. Sidebar (Fixed Width)
            DuplicateFileSidebar(
                stats: stats,
                selectedCategory: $selectedCategory
            )
            .frame(width: 240)
            
            // Vertical Divider
            Rectangle()
                .fill(Color.primary.opacity(0.1))
                .frame(width: 1)
                .padding(.vertical, 16)
            
            // 2. Main Content
            VStack(spacing: 0) {
                if duplicateFiles.isEmpty {
                    EmptyStateView(onRescan: onRescan)
                } else {
                    // Header & Toolbar
                    VStack(spacing: 0) {
                        ResultsHeaderView(
                            duplicateFiles: duplicateFiles,
                            fileCache: fileCache
                        )
                        .padding(.top, 24)
                        .padding(.horizontal, 16)
                        
                        ResultsToolbarView(
                            sortKey: $sortKey,
                            sortAscending: $sortAscending
                        )
                        .padding(.top, 24)
                        .padding(.horizontal, 16)
                    }
                    
                    // Split View Content
                    DuplicateFileSplitView(
                        groups: computedGroups,
                        checkedURLs: $checkedURLs,
                        selectedFileURL: $selectedFileURL,
                        previewURL: $previewURL,
                        fileCache: fileCache
                    )
                    .padding(.top, 8)
                    .padding(.horizontal, 16)
                    
                    // Bottom Action Bar
                    ResultsBottomBar(
                        selectionMode: $selectionMode,
                        checkedCount: checkedURLs.count,
                        checkedSize: calculateCheckedSize(),
                        onCleanup: {
                            if FeatureGate.isTrialExpired() {
                                DispatchQueue.main.async { TrialReminderPanel.show {} }
                            } else {
                                onStartCleanup(Array(checkedURLs))
                            }
                        }
                    )
                }
            }
        }
        .onAppear {
            initializeView()
        }
        .onChange(of: selectedCategory) { _ in scheduleRecompute() }
        .onChange(of: sortKey) { _ in scheduleRecompute() }
        .onChange(of: sortAscending) { _ in scheduleRecompute() }
        .onChange(of: selectionMode) { newMode in applySelectionMode(newMode) }
    }
    
    // MARK: - Logic
    
    private func initializeView() {
        // Reset state
        checkedURLs = []
        selectedFileURL = nil
        previewURL = nil
        
        // Initial computation
        if !precomputedGroups.isEmpty {
            self.computedGroups = precomputedGroups.map { g in
                FileGroup(id: g.id, title: g.title, files: g.files, firstSize: g.firstSize, firstCreated: g.firstCreated)
            }
        }
        scheduleRecompute()
        applySelectionMode(.auto)
    }
    
    private func scheduleRecompute() {
        // Simple debounce could be added here if needed
        recomputeGroups()
    }
    
    private func recomputeGroups() {
        let currentFiles = duplicateFiles
        let category = selectedCategory
        let key = sortKey
        let ascending = sortAscending
        
        DispatchQueue.global(qos: .userInitiated).async {
            // 1. Filter by category
            let filtered = currentFiles.filter { (_, urls) in
                guard let first = urls.first else { return false }
                if category == .all { return true }
                return getFileCategory(first) == category
            }
            
            // 2. Map to FileGroup
            var groups = filtered.map { (hash, urls) -> FileGroup in
                let first = urls.first
                // Use synchronous fetching since we are on a background thread
                let size = first.map { fileCache.sizeSync(for: $0) } ?? 0
                let created = first.map { fileCache.creationDateSync(for: $0) } ?? .distantPast
                let title = first?.lastPathComponent ?? "Unknown"
                
                // Sort files within group
                let sortedFiles = sortFiles(urls, key: key, ascending: ascending, cache: fileCache)
                
                return FileGroup(id: hash, title: title, files: sortedFiles, firstSize: size, firstCreated: created)
            }
            
            // 3. Sort groups
            groups.sort { g1, g2 in
                switch key {
                case .size:
                    return ascending ? (g1.firstSize < g2.firstSize) : (g1.firstSize > g2.firstSize)
                case .name:
                    return ascending ? (g1.title.localizedCompare(g2.title) == .orderedAscending) : (g1.title.localizedCompare(g2.title) == .orderedDescending)
                case .created:
                    return ascending ? (g1.firstCreated < g2.firstCreated) : (g1.firstCreated > g2.firstCreated)
                }
            }
            
            DispatchQueue.main.async {
                self.computedGroups = groups
                // Auto-select first file for preview if needed
                if self.previewURL == nil, let first = groups.first?.files.first {
                    self.selectedFileURL = first
                    self.previewURL = first
                }
            }
        }
    }
    
    private func applySelectionMode(_ mode: SelectionMode) {
        checkedURLs.removeAll()
        switch mode {
        case .auto:
            for files in duplicateFiles.values where files.count > 1 {
                for url in files.dropFirst() { checkedURLs.insert(url) }
            }
        case .keepLatest:
            for files in duplicateFiles.values where files.count > 1 {
                let sorted = files.sorted {
                    (fileCache.creationDate(for: $0) ?? .distantPast) > (fileCache.creationDate(for: $1) ?? .distantPast)
                }
                for url in sorted.dropFirst() { checkedURLs.insert(url) }
            }
        case .keepOldest:
            for files in duplicateFiles.values where files.count > 1 {
                let sorted = files.sorted {
                    (fileCache.creationDate(for: $0) ?? .distantPast) < (fileCache.creationDate(for: $1) ?? .distantPast)
                }
                for url in sorted.dropFirst() { checkedURLs.insert(url) }
            }
        case .none:
            break
        }
    }
    
    private func calculateCheckedSize() -> Int64 {
        checkedURLs.reduce(0) { $0 + fileCache.sizeSync(for: $1) }
    }
}

// MARK: - Subcomponents

// 1. Sidebar
struct DuplicateFileSidebar: View {
    let stats: DuplicateFileScanner.DuplicateScanStats
    @Binding var selectedCategory: SidebarCategory
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            item(.all, "duplicateAllFiles", "所有文件", stats.allFilesBytes)
            
            Rectangle()
                .fill(Color.primary.opacity(0.1))
                .frame(width: 208, height: 1)
                .padding(.vertical, 2)
            
            item(.documents, "duplicateDocuments", "文稿", stats.documentsBytes)
            item(.photos, "duplicatePhotos", "照片", stats.photosBytes)
            item(.media, "duplicateMedias", "媒体", stats.mediaBytes)
            item(.archives, "duplicateArchives", "存档", stats.archivesBytes)
            item(.others, "duplicateOthers", "其他", stats.othersBytes)
            
            Spacer()
        }
        .padding(.vertical, 24)
        .padding(.top, 20)
        .padding(.bottom, 16)
    }
    
    private func item(_ cat: SidebarCategory, _ icon: String, _ title: String, _ bytes: Int64) -> some View {
        Button(action: { selectedCategory = cat }) {
            HStack(spacing: 0) {
                Image(icon).frame(width: 20, height: 20)
                Spacer().frame(width: 4)
                Text(NSLocalizedString(title, comment: ""))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                Spacer()
                Text(formatBytes(bytes))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 12)
        }
        .buttonStyle(PlainButtonStyle())
        .frame(width: 208, height: 40)
        .background(selectedCategory == cat ? Color.primary.opacity(0.08) : Color.clear)
        .cornerRadius(8)
    }
}

// 2. Split View (The Core Fix)
struct DuplicateFileSplitView: View {
    let groups: [FileGroup]
    @Binding var checkedURLs: Set<URL>
    @Binding var selectedFileURL: URL?
    @Binding var previewURL: URL?
    let fileCache: FileAttributesCache
    
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16).appFill()
            
            HSplitView {
                // Left Pane: File List
                // CRITICAL: No fixed width here. Let HSplitView handle it.
                DuplicateFileListView(
                    groups: groups,
                    checkedURLs: $checkedURLs,
                    selectedFileURL: $selectedFileURL,
                    onSelect: { url in
                        selectedFileURL = url
                        previewURL = url
                    },
                    fileCache: fileCache
                )
                .frame(minWidth: 250, maxWidth: .infinity, maxHeight: .infinity)
                
                // Right Pane: Preview (可调整宽度)
                DuplicateFilePreviewView(
                    url: previewURL,
                    fileCache: fileCache
                )
                .frame(minWidth: 190, idealWidth: 190, maxWidth: .infinity)
                .frame(maxHeight: .infinity)
            }
        }
    }
}

// 3. File List
struct DuplicateFileListView: View {
    let groups: [FileGroup]
    @Binding var checkedURLs: Set<URL>
    @Binding var selectedFileURL: URL?
    let onSelect: (URL) -> Void
    let fileCache: FileAttributesCache
    
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(groups, id: \.id) { group in
                    // Group Header
                    HStack {
                        Text(group.title)
                            .font(.system(size: 13, weight: .semibold))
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
                    
                    // Files
                    ForEach(group.files, id: \.self) { url in
                        FileRow(
                            url: url,
                            isChecked: Binding(
                                get: { checkedURLs.contains(url) },
                                set: { if $0 { checkedURLs.insert(url) } else { checkedURLs.remove(url) } }
                            ),
                            isSelected: selectedFileURL == url,
                            size: fileCache.sizeSync(for: url),
                            onSelect: { onSelect(url) }
                        )
                        
                        Rectangle()
                            .fill(Color.primary.opacity(0.08))
                            .frame(height: 1)
                            .padding(.leading, 12)
                    }
                }
            }
        }
    }
    
    struct FileRow: View {
        let url: URL
        @Binding var isChecked: Bool
        let isSelected: Bool
        let size: Int64
        let onSelect: () -> Void
        
        var body: some View {
            HStack(spacing: 0) {
                Toggle("", isOn: $isChecked)
                    .toggleStyle(.checkbox)
                    .labelsHidden()
                    .frame(width: 24)
                
                Text(url.path)
                    .font(.system(size: 12))
                    .truncationMode(.head)
                    .lineLimit(1)
                    .foregroundColor(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture { onSelect() }
                
                Spacer()
                
                Text(formatBytes(size))
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(isSelected ? Color.accentColor.opacity(0.1) : Color.clear)
        }
    }
}

// 4. Preview View
struct DuplicateFilePreviewView: View {
    let url: URL?
    let fileCache: FileAttributesCache
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let url = url {
                FilePreviewView(url: url)
                    .padding(12)
                    .frame(height: 294)
                    .clipped()
                
                VStack(alignment: .leading, spacing: 8) {
                    infoRow("大小:", formatBytes(fileCache.sizeSync(for: url)))
                    infoRow("最后修改时间:", formatDate(fileCache.modificationDate(for: url)))
                    infoRow("路径:", url.path, lineLimit: 5)
                    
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
                    }
                }
                Spacer()
            } else {
                Text("未选择文件")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
    
    private func infoRow(_ label: String, _ value: String, lineLimit: Int = 1) -> some View {
        HStack(alignment: .top) {
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .frame(width: 80, alignment: .trailing)
            Text(value)
                .font(.system(size: 11))
                .foregroundColor(.primary)
                .lineLimit(lineLimit)
                .truncationMode(.head)
        }
    }
    
    private func formatDate(_ date: Date?) -> String {
        guard let date = date else { return "--" }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - Helpers & Models

enum SidebarCategory { case all, documents, photos, media, archives, others }
enum SortKey { case size, name, created }
enum SelectionMode { case auto, keepLatest, keepOldest, none }

struct FileGroup {
    let id: String
    let title: String
    let files: [URL]
    let firstSize: Int64
    let firstCreated: Date
}

// Helper Views (Header, Toolbar, BottomBar) - Simplified for brevity but functional
struct ResultsHeaderView: View {
    let duplicateFiles: [String: [URL]]
    let fileCache: FileAttributesCache
    
    var body: some View {
        let totalBytes = duplicateFiles.values.reduce(0) { sum, urls in
            sum + urls.dropFirst().reduce(0) { $0 + fileCache.sizeSync(for: $1) }
        }
        
        // Use localized string with AttributedString
        let formatString = NSLocalizedString("找到%@的文件", comment: "Duplicate file scan results header showing storage space occupied by found files")
        let formattedString = String.localizedStringWithFormat(formatString, formatBytes(totalBytes))
        
        var attr = AttributedString(formattedString)
        let sizeString = formatBytes(totalBytes)
        
        if let sizeRange = attr.range(of: sizeString) {
            attr[sizeRange].foregroundColor = Color("AccentColor")
        }
        
        return Text(attr)
            .font(.system(size: 24, weight: .semibold))
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct ResultsToolbarView: View {
    @Binding var sortKey: SortKey
    @Binding var sortAscending: Bool
    
    var body: some View {
        HStack {
            Picker("排序方式", selection: $sortKey) {
                Text("大小").tag(SortKey.size)
                Text("文件名").tag(SortKey.name)
                Text("创建时间").tag(SortKey.created)
            }
            .frame(width: 200)
            
            Button(action: { sortAscending.toggle() }) {
                Image(systemName: sortAscending ? "arrow.up" : "arrow.down")
            }
            Spacer()
        }
    }
}

struct ResultsBottomBar: View {
    @Binding var selectionMode: SelectionMode
    let checkedCount: Int
    let checkedSize: Int64
    let onCleanup: () -> Void
    
    var body: some View {
        HStack(spacing: 0) {
            Picker("", selection: $selectionMode) {
                Text("自动选择").tag(SelectionMode.auto)
                Text("保留最新").tag(SelectionMode.keepLatest)
                Text("保留最旧").tag(SelectionMode.keepOldest)
                Text("取消选择").tag(SelectionMode.none)
            }
            .frame(width: 200)
            
            Spacer().frame(width: 24)  // 左侧两个控件之间的固定间距
            
            Text("已选择\(formatBytes(checkedSize))")
                .font(.system(size: 18, weight: .semibold))
            
            Spacer()  // 中间弹性空间，随窗口变化
            
            Button("一键清理") { onCleanup() }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(checkedCount == 0)
        }
        .padding(16)
    }
}

struct EmptyStateView: View {
    let onRescan: () -> Void
    var body: some View {
        VStack(spacing: 30) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 60))
                .foregroundColor(.green)
                .padding(.top, 100)
            Text("未发现重复文件").font(.title)
            Button("重新扫描", action: onRescan).buttonStyle(PrimaryButtonStyle())
            Spacer()
        }
    }
}

// MARK: - Utilities

private func formatBytes(_ bytes: Int64) -> String {
    if bytes == 0 { return "0" }
    let formatter = ByteCountFormatter()
    formatter.allowedUnits = [.useAll]
    formatter.countStyle = .file
    return formatter.string(fromByteCount: bytes)
}

private func getFileCategory(_ url: URL) -> SidebarCategory {
    let ext = url.pathExtension.lowercased()
    if DuplicateFileScanner.getFileExtensions(for: .documents).contains(ext) { return .documents }
    if DuplicateFileScanner.getFileExtensions(for: .images).contains(ext) { return .photos }
    if DuplicateFileScanner.getFileExtensions(for: .videos).contains(ext) { return .media }
    if DuplicateFileScanner.getFileExtensions(for: .archives).contains(ext) { return .archives }
    return .others
}

private func sortFiles(_ files: [URL], key: SortKey, ascending: Bool, cache: FileAttributesCache) -> [URL] {
    switch key {
    case .size:
        return files.sorted {
            let l = cache.sizeSync(for: $0)
            let r = cache.sizeSync(for: $1)
            return ascending ? (l < r) : (l > r)
        }
    case .name:
        return files.sorted {
            ascending ? ($0.lastPathComponent.localizedCompare($1.lastPathComponent) == .orderedAscending)
                      : ($0.lastPathComponent.localizedCompare($1.lastPathComponent) == .orderedDescending)
        }
    case .created:
        return files.sorted {
            let l = cache.creationDateSync(for: $0)
            let r = cache.creationDateSync(for: $1)
            return ascending ? (l < r) : (l > r)
        }
    }
}

// MARK: - File Preview View

struct FilePreviewView: NSViewRepresentable {
    let url: URL
    
    func makeNSView(context: Context) -> QLPreviewView {
        let preview = QLPreviewView()
        preview.autostarts = true
        return preview
    }
    
    func updateNSView(_ nsView: QLPreviewView, context: Context) {
        nsView.previewItem = url as QLPreviewItem
    }
}
