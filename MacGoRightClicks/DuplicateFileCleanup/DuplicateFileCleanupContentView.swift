//
//  DuplicateFileCleanupContentView.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/1/15.
//

import SwiftUI
import AppKit
import Foundation

// MARK: - Main Content View

struct DuplicateFileCleanupContentView: View {
    let urls: [URL]
    let fileType: DuplicateFileCleanupActionType
    
    @State private var currentStep: DuplicateFileCleanupStep = .scanning
    @State private var duplicateFiles: [String: [URL]] = [:]
    @State private var scanStats: DuplicateFileScanner.DuplicateScanStats = .init()
    @State private var isScanning = false
    @State private var scanProgress: Double = 0.0
    @State private var precomputedGroups: [DuplicateResultsGroup] = []
    // 为每个窗口创建独立的缓存实例，避免多窗口间的缓存竞争
    @State private var fileCache = FileAttributesCache(independent: true)
    @State private var currentScanningFilePath: String = ""
    
    var body: some View {
        ZStack {
            // AppFill 背景
            RoundedRectangle(cornerRadius: 20)
                .appFill()
                .ignoresSafeArea()
            
            // macOS 红绿灯按钮 - 始终显示在左上角
            VStack {
                HStack {
                    // 红色关闭按钮
                    Button(action: {
                        closeWindow()
                    }) {
                        Circle()
                            .fill(Color.red)
                            .frame(width: 12, height: 12)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .padding(.top, 16)
                    .padding(.leading, 16)
                    
                    Spacer()
                }
                Spacer()
            }
            .zIndex(1) // 确保红绿灯按钮在最上层
            
            // 根据当前步骤显示不同的视图
            Group {
                switch currentStep {
                case .scanning:
                    ScanningView(
                        progress: scanProgress,
                        isScanning: isScanning,
                        currentFilePath: currentScanningFilePath,
                        onClose: { closeWindow() }
                    )
                case .results:
                    DuplicateFileCleanupResultsView(
                        duplicateFiles: duplicateFiles,
                        stats: scanStats,
                        precomputedGroups: precomputedGroups,
                        onRescan: {
                            // 清理之前的状态数据，避免数据污染
                            duplicateFiles = [:]
                            scanStats = .init()
                            precomputedGroups = []
                            withAnimation(.easeInOut(duration: 0.5)) {
                                currentStep = .scanning
                            }
                            startScanning()
                        },
                        onCleanup: { cleanedCount in
                            withAnimation(.easeInOut(duration: 0.5)) {
                                currentStep = .cleanupComplete(cleanedCount, 0)
                            }
                        },
                        onStartCleanup: { urls in
                            withAnimation(.easeInOut(duration: 0.5)) {
                                currentStep = .cleaning
                            }
                            startCleaning(urls: urls)
                        }
                    )
                case .noDuplicates:
                    NoDuplicatesView(
                        onRescan: {
                            // 清理之前的状态数据，避免数据污染
                            duplicateFiles = [:]
                            scanStats = .init()
                            precomputedGroups = []
                            withAnimation(.easeInOut(duration: 0.5)) {
                                currentStep = .scanning
                            }
                            startScanning()
                        }
                    )
                case .cleanupComplete(let count, let freedBytes):
                    CleanupCompleteView(
                        cleanedCount: count,
                        freedBytes: freedBytes,
                        onClose: {
                            closeWindow()
                        }
                    )
                case .cleaning:
                    CleaningInProgressView(onCancel: {
                        withAnimation(.easeInOut(duration: 0.5)) {
                            currentStep = .results
                        }
                    })
                }
            }
            .transition(.asymmetric(
                insertion: .move(edge: .trailing).combined(with: .opacity),
                removal: .move(edge: .leading).combined(with: .opacity)
            ))
        }
        .frame(minWidth: 862, minHeight: 604)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .onAppear {
            startScanning()
        }
        .onDisappear {
            // 清理文件属性缓存，释放内存
            fileCache.clearCache()
        }
    }
    
    private func startScanning() {
        // 清理之前的状态，确保每次扫描都是全新的
        duplicateFiles = [:]
        scanStats = .init()
        precomputedGroups = []
        isScanning = true
        scanProgress = 0.0
        currentScanningFilePath = ""
        
        DispatchQueue.global(qos: .userInitiated).async {
            let resultWithStats = DuplicateFileScanner.scanWithStats(in: urls, fileType: fileType) { currentFilePath, progress in
                DispatchQueue.main.async {
                    currentScanningFilePath = currentFilePath
                    scanProgress = progress
                }
            }
            // 扫描线程上直接做分组与初始排序的预计算（只做部分，避免阻塞 UI）
            enum InitialSortKey { case size, name, created }
            let initialSortKey: InitialSortKey = .size
            let initialAscending = false
            let filtered = resultWithStats.duplicates
            var groups: [DuplicateResultsGroup] = []
            groups.reserveCapacity(min(filtered.count, 1000))
            for (hash, files) in filtered {
                guard let first = files.first else { continue }
                let name = first.lastPathComponent
                let size = fileCache.size(for: first) ?? 0
                let created = fileCache.creationDate(for: first) ?? .distantPast
                // 按初始排序规则对组内排序
                let sortedFiles: [URL]
                switch initialSortKey {
                case .size:
                    sortedFiles = files.sorted { (lhs, rhs) in
                        let l = fileCache.size(for: lhs) ?? 0
                        let r = fileCache.size(for: rhs) ?? 0
                        return initialAscending ? (l < r) : (l > r)
                    }
                case .name:
                    sortedFiles = files.sorted { (lhs, rhs) in
                        let cmp = lhs.lastPathComponent.localizedCompare(rhs.lastPathComponent)
                        return initialAscending ? (cmp == .orderedAscending) : (cmp == .orderedDescending)
                    }
                case .created:
                    sortedFiles = files.sorted { (lhs, rhs) in
                        let l = fileCache.creationDate(for: lhs) ?? .distantPast
                        let r = fileCache.creationDate(for: rhs) ?? .distantPast
                        return initialAscending ? (l < r) : (l > r)
                    }
                }
                groups.append(DuplicateResultsGroup(id: hash, title: name, files: sortedFiles, firstSize: size, firstCreated: created))
                if groups.count >= 1000 { break }
            }
            // 顶层排序
            groups.sort { (g1, g2) in
                switch initialSortKey {
                case .size: return initialAscending ? (g1.firstSize < g2.firstSize) : (g1.firstSize > g2.firstSize)
                case .name: return initialAscending ? (g1.title.localizedCompare(g2.title) == .orderedAscending) : (g1.title.localizedCompare(g2.title) == .orderedDescending)
                case .created: return initialAscending ? (g1.firstCreated < g2.firstCreated) : (g1.firstCreated > g2.firstCreated)
                }
            }
            
            DispatchQueue.main.async {
                isScanning = false
                scanProgress = 1.0
                
                // 延迟一点时间让进度条完成
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    withAnimation(.easeInOut(duration: 0.5)) {
                        duplicateFiles = resultWithStats.duplicates
                        scanStats = resultWithStats.stats
                        precomputedGroups = groups
                        // 根据是否有重复文件决定显示哪个视图
                        currentStep = resultWithStats.duplicates.isEmpty ? .noDuplicates : .results
                    }
                }
            }
        }
    }

    
    private func startCleaning(urls: [URL]) {
        DispatchQueue.global(qos: .userInitiated).async {
            let method = ContexMenuItems.loadDuplicateFileCleanupRemovalMethod()
            let targetFolder = ContexMenuItems.loadDuplicateFileCleanupTargetFolder()
            let result = performRemoval(urls: urls, method: method, targetFolder: targetFolder)
            DispatchQueue.main.async {
                withAnimation(.easeInOut(duration: 0.5)) {
                    currentStep = .cleanupComplete(result.cleanedCount, result.freedBytes)
                }
            }
        }
    }

    private func closeWindow() {
        // 关闭当前 keyWindow（本清理面板为独立窗口/面板）
        NSApp.keyWindow?.close()
    }

    // MARK: - Removal Backend
    private struct RemovalResult {
        let cleanedCount: Int
        let freedBytes: Int64
    }

    private func performRemoval(urls: [URL], method: DuplicateFileRemovalMethod, targetFolder: String) -> RemovalResult {
        var cleanedCount = 0
        var freedBytes: Int64 = 0
        let fm = FileManager.default

        // 预解析目标文件夹
        let resolvedFolder: URL? = {
            guard method == .moveToFolder else { return nil }
            let path = expandTilde(in: targetFolder)
            let url = URL(fileURLWithPath: path)
            // 确保文件夹存在
            if !fm.fileExists(atPath: url.path) {
                try? fm.createDirectory(at: url, withIntermediateDirectories: true)
            }
            return url
        }()

        for url in urls {
            // 获取大小（失败时按0，不计入体积）
            let size = (try? fm.attributesOfItem(atPath: url.path)[.size] as? NSNumber)?.int64Value ?? 0

            var success = false
            switch method {
            case .moveToTrash:
                success = moveToTrash(url)
            case .moveToFolder:
                if let folder = resolvedFolder {
                    success = move(url: url, toFolder: folder)
                } else {
                    success = false
                }
            case .permanentlyDelete:
                success = removePermanently(url)
            }

            if success {
                cleanedCount += 1
                freedBytes += size
            }
        }

        return RemovalResult(cleanedCount: cleanedCount, freedBytes: freedBytes)
    }

    private func moveToTrash(_ url: URL) -> Bool {
        var resultingURL: NSURL? = nil
        do {
            try FileManager.default.trashItem(at: url, resultingItemURL: &resultingURL)
            return true
        } catch {
            NSLog("❌ 移至废纸篓失败: \(error.localizedDescription) - \(url.path)")
            return false
        }
    }

    private func move(url: URL, toFolder folder: URL) -> Bool {
        let fm = FileManager.default
        // 目标文件名冲突处理：追加数字后缀
        let targetURL = uniqueDestination(for: url, in: folder)
        do {
            try fm.moveItem(at: url, to: targetURL)
            return true
        } catch {
            NSLog("❌ 移动到文件夹失败: \(error.localizedDescription) - \(url.path) -> \(targetURL.path)")
            return false
        }
    }

    private func removePermanently(_ url: URL) -> Bool {
        do {
            try FileManager.default.removeItem(at: url)
            return true
        } catch {
            NSLog("❌ 彻底删除失败: \(error.localizedDescription) - \(url.path)")
            return false
        }
    }

    private func uniqueDestination(for sourceURL: URL, in folder: URL) -> URL {
        let fm = FileManager.default
        let baseName = sourceURL.deletingPathExtension().lastPathComponent
        let ext = sourceURL.pathExtension
        var candidate = folder.appendingPathComponent(sourceURL.lastPathComponent)
        var index = 1
        while fm.fileExists(atPath: candidate.path) {
            let newName = ext.isEmpty ? "\(baseName) \(index)" : "\(baseName) \(index).\(ext)"
            candidate = folder.appendingPathComponent(newName)
            index += 1
        }
        return candidate
    }

    private func expandTilde(in path: String) -> String {
        if path.hasPrefix("~/") {
            if let pw = getpwuid(getuid()) {
                let homeDir = String(cString: pw.pointee.pw_dir)
                let rel = String(path.dropFirst(2))
                return (homeDir as NSString).appendingPathComponent(rel)
            }
        }
        return path
    }

}

// MARK: - Steps Enum

enum DuplicateFileCleanupStep {
    case scanning
    case results
    case noDuplicates
    case cleanupComplete(Int, Int64)
    case cleaning
}

// MARK: - Scanning View

struct ScanningView: View {
    let progress: Double
    let isScanning: Bool
    let currentFilePath: String
    let onClose: () -> Void
    
    @State private var rotationAngle: Double = 0
    
    private var percentText: String {
        let clamped = max(0, min(100, Int((progress * 100).rounded())))
        return "\(clamped)%"
    }
    
    var body: some View {
        VStack {
            // 标题
            Text("正在扫描重复文件…")
                .font(.system(size: 24, weight: .semibold))
                .foregroundColor(.primary)
                .padding(.top, 48)
            
            // 旋转的扫描图片 + 中心百分比
            ZStack {
                Image("dark")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 234, height: 234)
                    .rotationEffect(.degrees(rotationAngle))
                    .animation(.linear(duration: 2.0).repeatForever(autoreverses: false), value: rotationAngle)
                
                Text(percentText)
                    .font(.system(size: 36, weight: .semibold))
                    .foregroundColor(.primary)
            }
            .onAppear {
                rotationAngle = 360
            }
            .onDisappear {
            }
            .padding(.top, 78)
            
            // 动态完整路径
            Text(currentFilePath)
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .padding(.top, 20)
                .padding(.horizontal, 32)
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(maxWidth: .infinity, alignment: .center)
            
            Spacer()
            
            // 关闭按钮
            Button("关闭") {
                onClose()
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.bottom, 40)
        }
    }
}

// MARK: - Results View moved to DuplicateFileCleanupResultsView.swift

// MARK: - No Duplicates View

struct NoDuplicatesView: View {
    let onRescan: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            // 图标
            Image("NoDuplicateFile")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 124, height: 124)
                .padding(.top, 118)
            
            // 标题
            Text("未发现重复文件")
                .font(.system(size: 24, weight: .semibold))
                .foregroundColor(.primary)
                .padding(.top, 30)
            
            Text("在指定位置未找到重复的文件")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .padding(.top, 12)
            
            Spacer()
            
            // 重新扫描按钮
            Button("重新扫描") {
                onRescan()
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.bottom, 64)
        }
    }
}

// MARK: - Cleanup Complete View (new design)

struct CleanupCompleteView: View {
    let cleanedCount: Int
    let freedBytes: Int64
    let onClose: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            // 标题
            Text("重复文件清理完成！")
                .font(.system(size: 24, weight: .semibold))
                .foregroundColor(.primary)
                .padding(.top, 48)
            
            // 中间静态图片（不旋转）
            Image("duplicateDone")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 318, height: 242)
                .padding(.top, 38)
            
            // 描述文字
            Text(summaryAttributedString())
                .font(.system(size: 16, weight: .semibold))
                .padding(.top, 24)
            
            Spacer()
            
            // 关闭按钮
            Button("关闭") {
                onClose()
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.bottom, 40)
        }
    }
    
    private func formatBytes(_ bytes: Int64) -> String {
        let kb = Double(bytes) / 1000.0
        if kb < 1000 { return String(format: "%.0fKB", kb) }
        let mb = kb / 1000.0
        if mb < 1000 { return String(format: "%.0fMB", mb) }
        let gb = mb / 1000.0
        return String(format: "%.0fGB", gb)
    }

    private func summaryAttributedString() -> AttributedString {
        // 使用标准的格式化字符串，支持 %d 和 %@ 参数
        let formatString = NSLocalizedString("本次一共清理 %d 个文件，共释放 %@", comment: "Cleanup completion summary showing number of files cleaned and storage space freed")
        
        // 使用 String.localizedStringWithFormat 进行格式化
        let formattedString = String.localizedStringWithFormat(formatString, cleanedCount, formatBytes(freedBytes))
        
        // 创建 AttributedString 并设置颜色
        var attr = AttributedString(formattedString)
        
        // 为数字部分设置颜色
        let countString = "\(cleanedCount)"
        let sizeString = formatBytes(freedBytes)
        
        if let countRange = attr.range(of: countString) {
            attr[countRange].foregroundColor = Color("AccentColor")
        }
        
        if let sizeRange = attr.range(of: sizeString) {
            attr[sizeRange].foregroundColor = Color("AccentColor")
        }
        
        return attr
    }
}

// MARK: - Duplicate File Row

struct DuplicateFileRow: View {
    let files: [URL]
    let isSelected: Bool
    let onToggle: () -> Void
    
    var body: some View {
        HStack {
            Button(action: onToggle) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? .blue : .gray)
            }
            .buttonStyle(PlainButtonStyle())
            
            VStack(alignment: .leading, spacing: 4) {
                Text(files.first?.lastPathComponent ?? "未知文件")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.primary)
                
                Text("\(files.count) 个重复文件")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.primary.opacity(0.05))
        )
    }
}

// MARK: - Button Styles (moved to Shared/ButtonStyles.swift)

//struct SecondaryButtonStyle: ButtonStyle {
//    func makeBody(configuration: Configuration) -> some View {
//        configuration.label
//            .font(.system(size: 14, weight: .medium))
//            .foregroundColor(.primary)
//            .padding(.horizontal, 24)
//            .padding(.vertical, 12)
//            .background(
//                RoundedRectangle(cornerRadius: 8)
//                    .fill(Color.primary.opacity(0.1))
//            )
//            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
//            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
//    }
//}

// MARK: - Visual Effect View for SwiftUI

struct VisualEffectView: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    let blendingMode: NSVisualEffectView.BlendingMode
    
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .followsWindowActiveState
        return view
    }
    
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}

// MARK: - Cleanup In Progress View
struct CleaningInProgressView: View {
    let onCancel: () -> Void
    @State private var rotationAngle: Double = 0
    
    var body: some View {
        VStack {
            // 标题
            Text("正在清理重复文件…")
                .font(.system(size: 24, weight: .semibold))
                .foregroundColor(.primary)
                .padding(.top, 48)
            
            // 与 ScanningView 相同的圆球动画
            Image("dark")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 234, height: 234)
                .rotationEffect(.degrees(rotationAngle))
                .animation(.linear(duration: 2.0).repeatForever(autoreverses: false), value: rotationAngle)
                .onAppear { rotationAngle = 360 }
                .padding(.top, 78)
            
            Spacer()
            
            // 取消按钮
            Button("取消") {
                onCancel()
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.bottom, 40)
        }
    }
}
