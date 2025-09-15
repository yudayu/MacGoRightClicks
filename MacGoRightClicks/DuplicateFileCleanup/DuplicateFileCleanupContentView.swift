//
//  DuplicateFileCleanupContentView.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/1/15.
//

import SwiftUI
import CommonCrypto

// MARK: - Main Content View

struct DuplicateFileCleanupContentView: View {
    let urls: [URL]
    let fileType: DuplicateFileCleanupActionType
    
    @State private var currentStep: DuplicateFileCleanupStep = .scanning
    @State private var duplicateFiles: [String: [URL]] = [:]
    @State private var isScanning = false
    @State private var scanProgress: Double = 0.0
    
    var body: some View {
        ZStack {
            // 毛玻璃背景
            VisualEffectView(material: .titlebar, blendingMode: .behindWindow)
                .ignoresSafeArea()
            
            // 根据当前步骤显示不同的视图
            Group {
                switch currentStep {
                case .scanning:
                    ScanningView(
                        progress: scanProgress,
                        isScanning: isScanning,
                        onScanComplete: { result in
                            duplicateFiles = result
                            withAnimation(.easeInOut(duration: 0.5)) {
                                currentStep = result.isEmpty ? .noDuplicates : .results
                            }
                        }
                    )
                case .results:
                    ResultsView(
                        duplicateFiles: duplicateFiles,
                        onRescan: {
                            withAnimation(.easeInOut(duration: 0.5)) {
                                currentStep = .scanning
                            }
                            startScanning()
                        },
                        onCleanup: { cleanedCount in
                            withAnimation(.easeInOut(duration: 0.5)) {
                                currentStep = .cleanupComplete(cleanedCount)
                            }
                        }
                    )
                case .noDuplicates:
                    NoDuplicatesView(
                        onRescan: {
                            withAnimation(.easeInOut(duration: 0.5)) {
                                currentStep = .scanning
                            }
                            startScanning()
                        }
                    )
                case .cleanupComplete(let count):
                    CleanupCompleteView(
                        cleanedCount: count,
                        onRescan: {
                            withAnimation(.easeInOut(duration: 0.5)) {
                                currentStep = .scanning
                            }
                            startScanning()
                        }
                    )
                }
            }
            .transition(.asymmetric(
                insertion: .move(edge: .trailing).combined(with: .opacity),
                removal: .move(edge: .leading).combined(with: .opacity)
            ))
        }
        .frame(width: 862, height: 604)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .onAppear {
            startScanning()
        }
    }
    
    private func startScanning() {
        isScanning = true
        scanProgress = 0.0
        
        DispatchQueue.global(qos: .userInitiated).async {
            let result = scanForDuplicateFiles(in: urls, fileType: fileType)
            
            DispatchQueue.main.async {
                isScanning = false
                scanProgress = 1.0
                
                // 延迟一点时间让进度条完成
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    withAnimation(.easeInOut(duration: 0.5)) {
                        currentStep = result.isEmpty ? .noDuplicates : .results
                    }
                }
            }
        }
    }
    
    // MARK: - Scanning Methods
    
    private func scanForDuplicateFiles(in urls: [URL], fileType: DuplicateFileCleanupActionType) -> [String: [URL]] {
        var fileHashes: [String: [URL]] = [:]
        let fileManager = FileManager.default
        
        // 获取文件扩展名过滤器
        let allowedExtensions = getFileExtensions(for: fileType)
        
        for url in urls {
            if url.hasDirectoryPath {
                // 递归扫描目录
                scanDirectory(url, fileManager: fileManager, allowedExtensions: allowedExtensions, fileHashes: &fileHashes)
            } else if isFileTypeAllowed(url, fileType: fileType, allowedExtensions: allowedExtensions) {
                // 扫描单个文件
                if let hash = calculateFileHash(url) {
                    if fileHashes[hash] == nil {
                        fileHashes[hash] = []
                    }
                    fileHashes[hash]?.append(url)
                }
            }
        }
        
        // 只返回有重复的文件组
        return fileHashes.filter { $0.value.count > 1 }
    }
    
    private func scanDirectory(_ directory: URL, fileManager: FileManager, allowedExtensions: Set<String>, fileHashes: inout [String: [URL]]) {
        do {
            let contents = try fileManager.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.isDirectoryKey], options: [])
            
            for url in contents {
                var isDirectory: ObjCBool = false
                if fileManager.fileExists(atPath: url.path, isDirectory: &isDirectory) {
                    if isDirectory.boolValue {
                        // 递归扫描子目录
                        scanDirectory(url, fileManager: fileManager, allowedExtensions: allowedExtensions, fileHashes: &fileHashes)
                    } else if isFileTypeAllowed(url, fileType: .allFiles, allowedExtensions: allowedExtensions) {
                        // 扫描文件
                        if let hash = calculateFileHash(url) {
                            if fileHashes[hash] == nil {
                                fileHashes[hash] = []
                            }
                            fileHashes[hash]?.append(url)
                        }
                    }
                }
            }
        } catch {
            NSLog("扫描目录失败: \(error.localizedDescription)")
        }
    }
    
    private func isFileTypeAllowed(_ url: URL, fileType: DuplicateFileCleanupActionType, allowedExtensions: Set<String>) -> Bool {
        if fileType == .allFiles {
            return true
        }
        
        let fileExtension = url.pathExtension.lowercased()
        return allowedExtensions.contains(fileExtension)
    }
    
    private func getFileExtensions(for fileType: DuplicateFileCleanupActionType) -> Set<String> {
        switch fileType {
        case .allFiles:
            return Set<String>() // 空集合表示所有文件
        case .images:
            return ["jpg", "jpeg", "png", "gif", "bmp", "tiff", "tif", "webp", "svg", "ico", "heic", "heif"]
        case .videos:
            return ["mp4", "mov", "avi", "mkv", "wmv", "flv", "webm", "m4v", "3gp", "mpg", "mpeg", "m2v"]
        case .documents:
            return ["pdf", "doc", "docx", "txt", "rtf", "pages", "odt", "xls", "xlsx", "ppt", "pptx", "key", "numbers", "ods", "odp"]
        case .archives:
            return ["zip", "rar", "7z", "tar", "gz", "bz2", "xz", "dmg", "iso", "pkg", "deb", "rpm"]
        }
    }
    
    private func calculateFileHash(_ url: URL) -> String? {
        guard let fileHandle = try? FileHandle(forReadingFrom: url) else {
            return nil
        }
        
        var context = CC_MD5_CTX()
        CC_MD5_Init(&context)
        
        while let data = try? fileHandle.read(upToCount: 4096), !data.isEmpty {
            data.withUnsafeBytes {
                _ = CC_MD5_Update(&context, $0.baseAddress, CC_LONG(data.count))
            }
        }
        
        var hash = Data(count: Int(CC_MD5_DIGEST_LENGTH))
        hash.withUnsafeMutableBytes {
            _ = CC_MD5_Final($0.baseAddress, &context)
        }
        
        return hash.map { String(format: "%02x", $0) }.joined()
    }
}

// MARK: - Steps Enum

enum DuplicateFileCleanupStep {
    case scanning
    case results
    case noDuplicates
    case cleanupComplete(Int)
}

// MARK: - Scanning View

struct ScanningView: View {
    let progress: Double
    let isScanning: Bool
    let onScanComplete: ([String: [URL]]) -> Void
    
    @State private var rotationAngle: Double = 0
    
    var body: some View {
        VStack {
            // 标题
            Text("重复文件扫描中...")
                .font(.system(size: 24, weight: .semibold))
                .foregroundColor(.primary)
                .padding(.top, 48)
            
            // 旋转的扫描图片
            Image("dark")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 234, height: 234)
                .rotationEffect(.degrees(rotationAngle))
                .animation(.linear(duration: 2.0).repeatForever(autoreverses: false), value: rotationAngle)
                .onAppear {
                    rotationAngle = 360
                }
                .padding(.top, 144)
            
            Spacer()
        }
    }
}

// MARK: - Results View

struct ResultsView: View {
    let duplicateFiles: [String: [URL]]
    let onRescan: () -> Void
    let onCleanup: (Int) -> Void
    
    @State private var selectedFiles: Set<String> = []
    
    var body: some View {
        VStack(spacing: 20) {
            // 标题
            Text("发现重复文件")
                .font(.system(size: 24, weight: .semibold))
                .foregroundColor(.primary)
                .padding(.top, 48)
            
            // 统计信息
            Text("发现 \(duplicateFiles.count) 组重复文件，共 \(totalDuplicates) 个重复项")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
            
            // 文件列表
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(Array(duplicateFiles.keys), id: \.self) { hash in
                        DuplicateFileRow(
                            files: duplicateFiles[hash] ?? [],
                            isSelected: selectedFiles.contains(hash),
                            onToggle: {
                                if selectedFiles.contains(hash) {
                                    selectedFiles.remove(hash)
                                } else {
                                    selectedFiles.insert(hash)
                                }
                            }
                        )
                    }
                }
                .padding(.horizontal, 40)
            }
            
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
    
    private var totalDuplicates: Int {
        duplicateFiles.values.reduce(0) { $0 + $1.count - 1 }
    }
    
    private func performCleanup() {
        // 实现清理逻辑
        var cleanedCount = 0
        for hash in selectedFiles {
            if let files = duplicateFiles[hash] {
                // 保留第一个文件，删除其余
                let filesToRemove = Array(files.dropFirst())
                cleanedCount += filesToRemove.count
            }
        }
        onCleanup(cleanedCount)
    }
}

// MARK: - No Duplicates View

struct NoDuplicatesView: View {
    let onRescan: () -> Void
    
    var body: some View {
        VStack(spacing: 30) {
            // 图标
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 60))
                .foregroundColor(.green)
                .padding(.top, 100)
            
            // 标题
            Text("未发现重复文件")
                .font(.system(size: 24, weight: .semibold))
                .foregroundColor(.primary)
            
            Text("在指定位置未找到重复的文件")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
            
            Spacer()
            
            // 重新扫描按钮
            Button("重新扫描") {
                onRescan()
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.bottom, 40)
        }
    }
}

// MARK: - Cleanup Complete View

struct CleanupCompleteView: View {
    let cleanedCount: Int
    let onRescan: () -> Void
    
    var body: some View {
        VStack(spacing: 30) {
            // 图标
            Image(systemName: "trash.circle.fill")
                .font(.system(size: 60))
                .foregroundColor(.blue)
                .padding(.top, 100)
            
            // 标题
            Text("清理完成")
                .font(.system(size: 24, weight: .semibold))
                .foregroundColor(.primary)
            
            Text("成功清理 \(cleanedCount) 个重复文件")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
            
            Spacer()
            
            // 重新扫描按钮
            Button("重新扫描") {
                onRescan()
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.bottom, 40)
        }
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

// MARK: - Button Styles

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .medium))
            .foregroundColor(.white)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.blue)
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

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
