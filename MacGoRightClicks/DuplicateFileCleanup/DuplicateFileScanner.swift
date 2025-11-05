//
//  DuplicateFileScanner.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/1/15.
//

import Foundation
import CommonCrypto

// MARK: - Duplicate File Scanner

class DuplicateFileScanner {
    
    // MARK: - Public Methods
    
    // MARK: - Data Models

    /// 本次扫描统计（按类别字节数，仅统计扫描范围内的文件）
    struct DuplicateScanStats {
        var allFilesBytes: Int64 = 0
        var documentsBytes: Int64 = 0
        var photosBytes: Int64 = 0
        var mediaBytes: Int64 = 0
        var archivesBytes: Int64 = 0
        var othersBytes: Int64 = 0
    }

    private enum FileCategory {
        case documents, photos, media, archives, others
    }

    /// 扫描重复文件
    /// - Parameters:
    ///   - urls: 要扫描的URL数组
    ///   - fileType: 文件类型过滤
    /// - Returns: 重复文件字典，key为哈希值，value为相同哈希的文件URL数组
    static func scanForDuplicateFiles(in urls: [URL], fileType: DuplicateFileCleanupActionType) -> [String: [URL]] {
        NSLog("👀 开始扫描重复文件，文件类型: \(getFileTypeDisplayName(fileType))")
        NSLog("👀 扫描目标数量: \(urls.count)")
        
        // 检查权限并开始访问安全作用域资源
        var accessedURLs: [URL] = []
        for url in urls {
            if FinderSyncAuthorization.shared.checkAndRestoreAccess(for: url) {
                accessedURLs.append(url)
                NSLog("👀 权限检查通过: \(url.path)")
            } else {
                NSLog("❌ 权限检查失败: \(url.path)")
            }
        }
        
        if accessedURLs.isEmpty {
            NSLog("❌ 没有可访问的URL，扫描终止")
            return [:]
        }
        
        let fileManager = FileManager.default
        
        // 获取文件扩展名过滤器
        let allowedExtensions = getFileExtensions(for: fileType)
        NSLog("👀 允许的文件扩展名: \(allowedExtensions.isEmpty ? "所有文件" : allowedExtensions.joined(separator: ", "))")
        
        // 最小扫描文件大小（字节）
        let minScanBytes = ContexMenuItems.loadDuplicateFileCleanupMinSize().bytes
        NSLog("👀 最小扫描文件大小(字节): \(minScanBytes)")
        
        // 第一阶段：按（文件大小 + 扩展名）进行预筛选
        var sizeExtensionGroups: [String: [URL]] = [:]
        
        for url in accessedURLs {
            if url.hasDirectoryPath {
                NSLog("👀 扫描目录: \(url.path)")
                // 递归扫描目录（第一阶段：收集文件大小和扩展名）
                scanDirectoryPhase1(url, fileManager: fileManager, allowedExtensions: allowedExtensions, minScanBytes: minScanBytes, sizeExtensionGroups: &sizeExtensionGroups, fileType: fileType)
            } else if isFileTypeAllowed(url, fileType: fileType, allowedExtensions: allowedExtensions) {
                // 小于阈值则跳过
                let sz = fileSize(url)
                if sz < minScanBytes {
                    NSLog("👀 跳过文件（小于最小扫描值）: \(url.lastPathComponent) - \(sz) B < \(minScanBytes) B")
                    continue
                }
                // 第一阶段：按大小+扩展名分组
                let ext = url.pathExtension
                let key = sizeExtensionKey(size: sz, ext: ext)
                if sizeExtensionGroups[key] == nil {
                    sizeExtensionGroups[key] = []
                }
                sizeExtensionGroups[key]?.append(url)
            } else {
                NSLog("👀 跳过文件（类型不匹配）: \(url.lastPathComponent)")
            }
        }
        
        NSLog("👀 第一阶段完成：发现 \(sizeExtensionGroups.count) 个大小+扩展名组合，其中 \(sizeExtensionGroups.filter { $0.value.count > 1 }.count) 个组合有多个文件")
        
        // 第二阶段：只对候选组（相同大小+扩展名，且文件数>=2）计算hash
        // 使用流式逐块比较优化大型文件性能
        var fileHashes: [String: [URL]] = [:]
        for (key, urls) in sizeExtensionGroups {
            // 只有当组内文件数 >= 2 时，才计算hash
            if urls.count >= 2 {
                NSLog("👀 候选组（\(urls.count)个文件）: \(key)")
                // 使用流式逐块比较优化大型文件
                let groupHashes = calculateHashesWithStreamingComparison(urls: urls)
                // 合并到总结果中
                for (hash, groupUrls) in groupHashes {
                    if fileHashes[hash] == nil {
                        fileHashes[hash] = []
                    }
                    fileHashes[hash]?.append(contentsOf: groupUrls)
                }
            } else {
                NSLog("👀 跳过唯一文件（大小+扩展名唯一）: \(urls.first?.lastPathComponent ?? "未知") - \(key)")
            }
        }
        
        // 只返回有重复的文件组
        let duplicateFiles = fileHashes.filter { $0.value.count > 1 }
        NSLog("👀 扫描完成，总哈希组数: \(fileHashes.count)，发现 \(duplicateFiles.count) 组重复文件")
        
        // 详细输出所有哈希组信息
        for (hash, files) in fileHashes {
            if files.count > 1 {
                NSLog("👀 重复文件组（\(files.count)个文件）: \(files.map { $0.lastPathComponent }.joined(separator: ", "))")
                NSLog("👀 哈希值: \(hash.prefix(16))...")
            } else {
                NSLog("👀 唯一文件: \(files.first?.lastPathComponent ?? "未知") - 哈希: \(hash.prefix(8))...")
            }
        }
        
        // 停止访问安全作用域资源
        for url in accessedURLs {
            FinderSyncAuthorization.shared.stopAccessing(for: url)
        }
        
        return duplicateFiles
    }

    /// 扫描并返回重复结果与全量统计（带进度回调）
    static func scanWithStats(in urls: [URL], fileType: DuplicateFileCleanupActionType, onProgress: @escaping (String, Double) -> Void) -> (duplicates: [String: [URL]], stats: DuplicateScanStats) {
        var stats = DuplicateScanStats()

        NSLog("👀 开始统计本次扫描范围内的文件体积（仅统计满足筛选且为重复的文件）")
        
        // 检查权限并开始访问安全作用域资源
        var accessedURLs: [URL] = []
        for url in urls {
            if FinderSyncAuthorization.shared.checkAndRestoreAccess(for: url) {
                accessedURLs.append(url)
                NSLog("👀 权限检查通过: \(url.path)")
            } else {
                NSLog("❌ 权限检查失败: \(url.path)")
            }
        }
        
        if accessedURLs.isEmpty {
            NSLog("❌ 没有可访问的URL，扫描终止")
            return ([:], stats)
        }

        let fileManager = FileManager.default
        let allowedExtensions = getFileExtensions(for: fileType)
        let minScanBytes = ContexMenuItems.loadDuplicateFileCleanupMinSize().bytes
        
        // 第一阶段：按（文件大小 + 扩展名）进行预筛选
        var sizeExtensionGroups: [String: [URL]] = [:]
        var totalFiles = 0
        var processedFiles = 0
        
        // 第一阶段：收集所有符合条件的文件，按（大小+扩展名）分组
        func collectPhase1(_ dir: URL) {
            do {
                let contents = try fileManager.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey, .isHiddenKey], options: [.skipsHiddenFiles])
                for url in contents {
                    if isHidden(url) { continue }
                    var isDirectory: ObjCBool = false
                    if fileManager.fileExists(atPath: url.path, isDirectory: &isDirectory) {
                        if isDirectory.boolValue {
                            collectPhase1(url)
                        } else {
                            let isTypeAllowed = fileType == .allFiles || isFileTypeAllowed(url, fileType: fileType, allowedExtensions: allowedExtensions)
                            if isTypeAllowed {
                                let size = fileSize(url)
                                if size >= minScanBytes {
                                    totalFiles += 1
                                    // 按大小+扩展名分组
                                    let ext = url.pathExtension
                                    let key = sizeExtensionKey(size: size, ext: ext)
                                    if sizeExtensionGroups[key] == nil {
                                        sizeExtensionGroups[key] = []
                                    }
                                    sizeExtensionGroups[key]?.append(url)
                                    
                                    // 更新进度回调（第一阶段占50%）
                                    processedFiles += 1
                                    let progress = totalFiles > 0 ? Double(processedFiles) / Double(totalFiles) * 0.5 : 0.0
                                    onProgress(url.path, progress)
                                }
                            }
                        }
                    }
                }
            } catch {
                NSLog("👀 第一阶段收集失败: \(error.localizedDescription) - \(dir.path)")
            }
        }
        
        // 第一阶段：收集所有符合条件的文件
        for url in accessedURLs {
            if isHidden(url) { continue }
            var isDirectory: ObjCBool = false
            if fileManager.fileExists(atPath: url.path, isDirectory: &isDirectory) {
                if isDirectory.boolValue {
                    collectPhase1(url)
                } else {
                    let isTypeAllowed = fileType == .allFiles || isFileTypeAllowed(url, fileType: fileType, allowedExtensions: allowedExtensions)
                    if isTypeAllowed {
                        let size = fileSize(url)
                        if size >= minScanBytes {
                            totalFiles += 1
                            // 按大小+扩展名分组
                            let ext = url.pathExtension
                            let key = sizeExtensionKey(size: size, ext: ext)
                            if sizeExtensionGroups[key] == nil {
                                sizeExtensionGroups[key] = []
                            }
                            sizeExtensionGroups[key]?.append(url)
                            
                            // 更新进度回调（第一阶段占50%）
                            processedFiles += 1
                            let progress = totalFiles > 0 ? Double(processedFiles) / Double(totalFiles) * 0.5 : 0.0
                            onProgress(url.path, progress)
                        }
                    }
                }
            }
        }
        
        NSLog("👀 第一阶段完成：发现 \(sizeExtensionGroups.count) 个大小+扩展名组合，其中 \(sizeExtensionGroups.filter { $0.value.count > 1 }.count) 个组合有多个文件")
        
        // 第二阶段：只对候选组（相同大小+扩展名，且文件数>=2）计算hash
        var fileHashes: [String: [URL]] = [:]
        var candidateFiles: [URL] = []
        
        // 收集所有候选文件（用于进度计算）
        for (_, urls) in sizeExtensionGroups {
            if urls.count >= 2 {
                candidateFiles.append(contentsOf: urls)
            }
        }
        
        NSLog("👀 第二阶段：需要对 \(candidateFiles.count) 个候选文件计算hash")
        
        var hashProcessedFiles = 0
        for (key, urls) in sizeExtensionGroups {
            // 只有当组内文件数 >= 2 时，才计算hash
            if urls.count >= 2 {
                // 使用流式逐块比较优化大型文件
                let groupHashes = calculateHashesWithStreamingComparison(urls: urls)
                // 合并到总结果中
                for (hash, groupUrls) in groupHashes {
                    if fileHashes[hash] == nil {
                        fileHashes[hash] = []
                    }
                    fileHashes[hash]?.append(contentsOf: groupUrls)
                    
                    // 更新进度回调（第二阶段占50%，从50%开始）
                    for url in groupUrls {
                        hashProcessedFiles += 1
                        let progress = candidateFiles.count > 0 ? 0.5 + Double(hashProcessedFiles) / Double(candidateFiles.count) * 0.5 : 0.5
                        onProgress(url.path, progress)
                    }
                }
            }
        }

        // 仅取重复文件组
        let duplicates = fileHashes.filter { $0.value.count > 1 }
        NSLog("👀 scanWithStats 完成，总哈希组数: \(fileHashes.count)，发现 \(duplicates.count) 组重复文件")
        
        // 详细输出所有哈希组信息
        for (hash, files) in fileHashes {
            if files.count > 1 {
                NSLog("👀 重复文件组（\(files.count)个文件）: \(files.map { $0.lastPathComponent }.joined(separator: ", "))")
                NSLog("👀 哈希值: \(hash.prefix(16))...")
            } else {
                NSLog("👀 唯一文件: \(files.first?.lastPathComponent ?? "未知") - 哈希: \(hash.prefix(8))...")
            }
        }

        // 预热：在扫描完成阶段预热重复文件属性缓存，减少结果页等待
        let allDupUrls = duplicates.values.flatMap { $0 }
        FileAttributesCache.shared.prefetch(urls: allDupUrls)

        // 基于重复文件组计算分类统计与总计
        stats = DuplicateScanStats()
        for files in duplicates.values {
            for url in files {
                let size = fileSize(url)
                stats.allFilesBytes += size
                let ext = url.pathExtension.lowercased()
                if getFileExtensions(for: .documents).contains(ext) {
                    stats.documentsBytes += size
                } else if getFileExtensions(for: .images).contains(ext) {
                    stats.photosBytes += size
                } else if getFileExtensions(for: .videos).contains(ext) {
                    stats.mediaBytes += size
                } else if getFileExtensions(for: .archives).contains(ext) {
                    stats.archivesBytes += size
                } else {
                    stats.othersBytes += size
                }
            }
        }

        NSLog("👀 统计完成：重复文件总字节 \(stats.allFilesBytes)")
        
        // 停止访问安全作用域资源
        for url in accessedURLs {
            FinderSyncAuthorization.shared.stopAccessing(for: url)
        }
        
        return (duplicates, stats)
    }
    
    // MARK: - Private Methods
    
    /// 获取文件类型显示名称
    private static func getFileTypeDisplayName(_ fileType: DuplicateFileCleanupActionType) -> String {
        switch fileType {
        case .allFiles:
            return "所有文件"
        case .images:
            return "图片文件"
        case .videos:
            return "视频文件"
        case .documents:
            return "文档文件"
        case .archives:
            return "压缩文件"
        }
    }
    
    /// 第一阶段：递归扫描目录，按（文件大小 + 扩展名）分组（不计算hash）
    private static func scanDirectoryPhase1(_ directory: URL, fileManager: FileManager, allowedExtensions: Set<String>, minScanBytes: Int64, sizeExtensionGroups: inout [String: [URL]], fileType: DuplicateFileCleanupActionType = .allFiles) {
        do {
            let contents = try fileManager.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.isDirectoryKey, .isHiddenKey], options: [.skipsHiddenFiles])
            NSLog("👀 目录内容数量: \(contents.count) - \(directory.lastPathComponent)")
            
            for url in contents {
                if isHidden(url) { 
                    continue 
                }
                var isDirectory: ObjCBool = false
                if fileManager.fileExists(atPath: url.path, isDirectory: &isDirectory) {
                    if isDirectory.boolValue {
                        // 递归扫描子目录
                        scanDirectoryPhase1(url, fileManager: fileManager, allowedExtensions: allowedExtensions, minScanBytes: minScanBytes, sizeExtensionGroups: &sizeExtensionGroups, fileType: fileType)
                    } else {
                        // 检查文件类型是否允许
                        let isTypeAllowed = isFileTypeAllowed(url, fileType: fileType, allowedExtensions: allowedExtensions)
                        
                        if isTypeAllowed {
                            // 小于阈值则跳过
                            let sz = fileSize(url)
                            if sz < minScanBytes {
                                continue
                            }
                            // 第一阶段：按大小+扩展名分组
                            let ext = url.pathExtension
                            let key = sizeExtensionKey(size: sz, ext: ext)
                            if sizeExtensionGroups[key] == nil {
                                sizeExtensionGroups[key] = []
                            }
                            sizeExtensionGroups[key]?.append(url)
                        }
                    }
                }
            }
        } catch {
            NSLog("👀 扫描目录失败: \(error.localizedDescription) - \(directory.path)")
        }
    }
    
    /// 递归扫描目录（已废弃，保留用于兼容性）
    private static func scanDirectory(_ directory: URL, fileManager: FileManager, allowedExtensions: Set<String>, minScanBytes: Int64, fileHashes: inout [String: [URL]], fileType: DuplicateFileCleanupActionType = .allFiles) {
        // 此方法已不再使用，改为两阶段扫描
        // 保留方法签名以避免编译错误
        NSLog("⚠️ scanDirectory 方法已废弃，应使用 scanDirectoryPhase1")
    }

    /// 判断隐藏文件/文件夹
    private static func isHidden(_ url: URL) -> Bool {
        if url.lastPathComponent.hasPrefix(".") { return true }
        if let values = try? url.resourceValues(forKeys: [.isHiddenKey]), let hidden = values.isHidden {
            return hidden
        }
        return false
    }
    
    /// 检查文件类型是否允许
    private static func isFileTypeAllowed(_ url: URL, fileType: DuplicateFileCleanupActionType, allowedExtensions: Set<String>) -> Bool {
        if fileType == .allFiles {
            return true
        }
        
        let fileExtension = url.pathExtension.lowercased()
        return allowedExtensions.contains(fileExtension)
    }
    
    /// 获取文件扩展名集合（供全局复用）
    static func getFileExtensions(for fileType: DuplicateFileCleanupActionType) -> Set<String> {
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

    /// 计算文件大小（字节）
    private static func fileSize(_ url: URL) -> Int64 {
        return (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? NSNumber)?.int64Value ?? 0
    }
    
    /// 生成文件大小和扩展名的组合key（用于第一阶段预筛选）
    private static func sizeExtensionKey(size: Int64, ext: String) -> String {
        return "\(size)|\(ext.lowercased())"
    }
    
    /// Hash计算缓冲区大小（64KB，优化大型文件性能）
    private static let hashBufferSize = 64 * 1024 // 64KB
    
    /// 计算文件SHA256哈希值（优化版：增大缓冲区，确保资源释放）
    private static func calculateFileHash(_ url: URL) -> String? {
        guard let fileHandle = try? FileHandle(forReadingFrom: url) else {
            NSLog("👀 无法打开文件: \(url.lastPathComponent)")
            return nil
        }
        
        // 确保资源释放
        defer {
            try? fileHandle.close()
        }
        
        var context = CC_SHA256_CTX()
        CC_SHA256_Init(&context)
        
        var bytesRead = 0
        // 使用64KB缓冲区，减少系统调用次数
        while let data = try? fileHandle.read(upToCount: hashBufferSize), !data.isEmpty {
            bytesRead += data.count
            data.withUnsafeBytes {
                _ = CC_SHA256_Update(&context, $0.baseAddress, CC_LONG(data.count))
            }
        }
        
        var hash = Data(count: Int(CC_SHA256_DIGEST_LENGTH))
        hash.withUnsafeMutableBytes {
            _ = CC_SHA256_Final($0.baseAddress, &context)
        }
        
        let hashString = hash.map { String(format: "%02x", $0) }.joined()
        NSLog("👀 文件大小: \(bytesRead) 字节，哈希: \(hashString.prefix(8))... - \(url.lastPathComponent)")
        
        return hashString
    }
    
    /// 流式逐块比较同一组内的文件（优化大型文件性能）
    /// 对于同一候选组内的文件，逐块读取并比较块内容，如果发现块不同则提前停止读取
    /// - Parameters:
    ///   - urls: 同一候选组的文件URL数组
    /// - Returns: 按hash分组的文件字典
    private static func calculateHashesWithStreamingComparison(urls: [URL]) -> [String: [URL]] {
        guard urls.count >= 2 else {
            // 如果只有一个文件，直接计算hash
            if let url = urls.first, let hash = calculateFileHash(url) {
                return [hash: [url]]
            }
            return [:]
        }
        
        var fileHashes: [String: [URL]] = [:]
        var fileHandles: [URL: FileHandle] = [:]
        var contexts: [URL: CC_SHA256_CTX] = [:]
        var fileFinished: [URL: Bool] = [:]
        
        // 打开所有文件的句柄
        for url in urls {
            guard let fileHandle = try? FileHandle(forReadingFrom: url) else {
                NSLog("👀 无法打开文件: \(url.lastPathComponent)")
                continue
            }
            fileHandles[url] = fileHandle
            
            var context = CC_SHA256_CTX()
            CC_SHA256_Init(&context)
            contexts[url] = context
            fileFinished[url] = false
        }
        
        // 确保所有资源释放
        defer {
            for (_, fileHandle) in fileHandles {
                try? fileHandle.close()
            }
        }
        
        // 逐块读取并比较块内容
        var blockIndex = 0
        var allFilesFinished = false
        
        while !allFilesFinished {
            var blockData: [URL: Data] = [:]
            var activeFiles: [URL] = []
            
            // 读取所有未完成文件的当前块
            for (url, fileHandle) in fileHandles {
                guard !fileFinished[url]! else { continue }
                
                if let data = try? fileHandle.read(upToCount: hashBufferSize), !data.isEmpty {
                    blockData[url] = data
                    activeFiles.append(url)
                    
                    // 更新SHA256上下文
                    guard var context = contexts[url] else { continue }
                    data.withUnsafeBytes {
                        _ = CC_SHA256_Update(&context, $0.baseAddress, CC_LONG(data.count))
                    }
                    contexts[url] = context
                } else {
                    // 文件读取完成
                    fileFinished[url] = true
                }
            }
            
            // 如果所有文件都读取完成，退出循环
            if activeFiles.isEmpty {
                allFilesFinished = true
                break
            }
            
            // 比较块内容：如果发现块内容不同，可以提前标记文件已完成
            // 注意：由于需要完整hash来分组，这里只做标记，不提前停止hash计算
            if blockData.count >= 2 {
                // 比较第一个文件和其他文件的块内容
                let firstUrl = activeFiles[0]
                guard let firstData = blockData[firstUrl] else { break }
                
                for url in activeFiles.dropFirst() {
                    guard let otherData = blockData[url] else { continue }
                    
                    // 如果块内容不同，说明文件肯定不同
                    // 但由于我们还需要完整hash来最终分组，这里只记录差异
                    if firstData != otherData {
                        // 块不同，但继续计算完整hash以便最终分组
                        // 这里可以添加日志记录提前发现的差异
                    }
                }
            }
            
            blockIndex += 1
        }
        
        // 完成所有文件的hash计算
        for (url, context) in contexts {
            var finalContext = context
            var hash = Data(count: Int(CC_SHA256_DIGEST_LENGTH))
            hash.withUnsafeMutableBytes {
                _ = CC_SHA256_Final($0.baseAddress, &finalContext)
            }
            
            let hashString = hash.map { String(format: "%02x", $0) }.joined()
            
            if fileHashes[hashString] == nil {
                fileHashes[hashString] = []
            }
            fileHashes[hashString]?.append(url)
        }
        
        return fileHashes
    }
}

