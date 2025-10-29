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
        
        var fileHashes: [String: [URL]] = [:]
        let fileManager = FileManager.default
        
        // 获取文件扩展名过滤器
        let allowedExtensions = getFileExtensions(for: fileType)
        NSLog("👀 允许的文件扩展名: \(allowedExtensions.isEmpty ? "所有文件" : allowedExtensions.joined(separator: ", "))")
        
        // 最小扫描文件大小（字节）
        let minScanBytes = ContexMenuItems.loadDuplicateFileCleanupMinSize().bytes
        NSLog("👀 最小扫描文件大小(字节): \(minScanBytes)")
        
        for url in accessedURLs {
            if url.hasDirectoryPath {
                NSLog("👀 扫描目录: \(url.path)")
                // 递归扫描目录（带最小体积过滤）
                scanDirectory(url, fileManager: fileManager, allowedExtensions: allowedExtensions, minScanBytes: minScanBytes, fileHashes: &fileHashes, fileType: fileType)
            } else if isFileTypeAllowed(url, fileType: fileType, allowedExtensions: allowedExtensions) {
                // 小于阈值则跳过
                let sz = fileSize(url)
                if sz < minScanBytes {
                    NSLog("👀 跳过文件（小于最小扫描值）: \(url.lastPathComponent) - \(sz) B < \(minScanBytes) B")
                    continue
                }
                NSLog("👀 扫描文件: \(url.lastPathComponent)")
                // 扫描单个文件
                if let hash = calculateFileHash(url) {
                    if fileHashes[hash] == nil {
                        fileHashes[hash] = []
                    }
                    fileHashes[hash]?.append(url)
                }
            } else {
                NSLog("👀 跳过文件（类型不匹配）: \(url.lastPathComponent)")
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

        var fileHashes: [String: [URL]] = [:]
        let fileManager = FileManager.default
        let allowedExtensions = getFileExtensions(for: fileType)
        let minScanBytes = ContexMenuItems.loadDuplicateFileCleanupMinSize().bytes
        
        // 先统计总文件数用于进度计算
        var totalFiles = 0
        var processedFiles = 0
        
        // 统计阶段
        func countFiles(_ dir: URL) {
            do {
                let contents = try fileManager.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey, .isHiddenKey], options: [.skipsHiddenFiles])
                for url in contents {
                    if isHidden(url) { continue }
                    var isDirectory: ObjCBool = false
                    if fileManager.fileExists(atPath: url.path, isDirectory: &isDirectory) {
                        if isDirectory.boolValue {
                            countFiles(url)
                        } else {
                            let isTypeAllowed = fileType == .allFiles || isFileTypeAllowed(url, fileType: fileType, allowedExtensions: allowedExtensions)
                            if isTypeAllowed {
                                let size = fileSize(url)
                                if size >= minScanBytes {
                                    totalFiles += 1
                                }
                            }
                        }
                    }
                }
            } catch {
                NSLog("👀 统计文件数失败: \(error.localizedDescription) - \(dir.path)")
            }
        }
        
        // 先统计所有符合条件的文件数
        for url in accessedURLs {
            if isHidden(url) { continue }
            var isDirectory: ObjCBool = false
            if fileManager.fileExists(atPath: url.path, isDirectory: &isDirectory) {
                if isDirectory.boolValue {
                    countFiles(url)
                } else {
                    let isTypeAllowed = fileType == .allFiles || isFileTypeAllowed(url, fileType: fileType, allowedExtensions: allowedExtensions)
                    if isTypeAllowed {
                        let size = fileSize(url)
                        if size >= minScanBytes {
                            totalFiles += 1
                        }
                    }
                }
            }
        }
        
        NSLog("👀 预计扫描文件总数: \(totalFiles)")

        func walk(_ dir: URL) {
            NSLog("👀 开始遍历目录: \(dir.path)")
            do {
                let contents = try fileManager.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey, .isHiddenKey], options: [.skipsHiddenFiles])
                NSLog("👀 目录内容数量: \(contents.count) - \(dir.lastPathComponent)")
                for url in contents {
                    NSLog("👀 检查项目: \(url.lastPathComponent)")
                    if isHidden(url) { 
                        NSLog("👀 跳过隐藏文件: \(url.lastPathComponent)")
                        continue 
                    }
                    var isDirectory: ObjCBool = false
                    if fileManager.fileExists(atPath: url.path, isDirectory: &isDirectory) {
                        if isDirectory.boolValue {
                            NSLog("👀 进入子目录: \(url.lastPathComponent)")
                            walk(url)
                        } else {
                            NSLog("👀 处理文件: \(url.lastPathComponent)")
                            // 重复检测：遵循筛选类型 + 最小体积
                            let isTypeAllowed = fileType == .allFiles || isFileTypeAllowed(url, fileType: fileType, allowedExtensions: allowedExtensions)
                            NSLog("👀 文件类型检查: \(url.lastPathComponent) - 扩展名: \(url.pathExtension.lowercased()) - 允许: \(isTypeAllowed)")
                            
                            if isTypeAllowed {
                                let size = fileSize(url)
                                NSLog("👀 文件大小: \(url.lastPathComponent) - \(size) 字节 (最小: \(minScanBytes))")
                                if size < minScanBytes { 
                                    NSLog("👀 跳过文件（小于最小扫描值）: \(url.lastPathComponent)")
                                    continue 
                                }
                                
                                // 更新进度回调
                                processedFiles += 1
                                let progress = totalFiles > 0 ? Double(processedFiles) / Double(totalFiles) : 0.0
                                onProgress(url.path, progress)
                                
                                NSLog("👀 开始计算哈希: \(url.lastPathComponent)")
                                if let hash = calculateFileHash(url) {
                                    NSLog("👀 哈希计算成功: \(url.lastPathComponent) - 哈希: \(hash.prefix(8))...")
                                    if fileHashes[hash] == nil { 
                                        fileHashes[hash] = []
                                        NSLog("👀 创建新的哈希组: \(hash.prefix(8))...")
                                    }
                                    fileHashes[hash]?.append(url)
                                    NSLog("👀 添加到哈希组: \(url.lastPathComponent) - 当前组内文件数: \(fileHashes[hash]?.count ?? 0)")
                                } else {
                                    NSLog("👀 哈希计算失败: \(url.lastPathComponent)")
                                }
                            } else {
                                NSLog("👀 跳过文件（类型不匹配）: \(url.lastPathComponent)")
                            }
                        }
                    } else {
                        NSLog("👀 文件不存在: \(url.path)")
                    }
                }
            } catch {
                NSLog("👀 遍历失败: \(error.localizedDescription) - \(dir.path)")
            }
        }

        for url in accessedURLs {
            NSLog("👀 处理URL: \(url.path)")
            if isHidden(url) { 
                NSLog("👀 跳过隐藏URL: \(url.path)")
                continue 
            }
            var isDirectory: ObjCBool = false
            if fileManager.fileExists(atPath: url.path, isDirectory: &isDirectory) {
                if isDirectory.boolValue {
                    NSLog("👀 是目录，开始walk: \(url.path)")
                    walk(url)
                } else {
                    NSLog("👀 是文件，直接处理: \(url.path)")
                    let isTypeAllowed = fileType == .allFiles || isFileTypeAllowed(url, fileType: fileType, allowedExtensions: allowedExtensions)
                    NSLog("👀 文件类型检查: \(url.lastPathComponent) - 扩展名: \(url.pathExtension.lowercased()) - 允许: \(isTypeAllowed)")
                    
                    if isTypeAllowed {
                        let size = fileSize(url)
                        NSLog("👀 文件大小: \(url.lastPathComponent) - \(size) 字节 (最小: \(minScanBytes))")
                        if size < minScanBytes { 
                            NSLog("👀 跳过文件（小于最小扫描值）: \(url.lastPathComponent)")
                            continue 
                        }
                        
                        // 更新进度回调
                        processedFiles += 1
                        let progress = totalFiles > 0 ? Double(processedFiles) / Double(totalFiles) : 0.0
                        onProgress(url.path, progress)
                        
                        NSLog("👀 开始计算哈希: \(url.lastPathComponent)")
                        if let hash = calculateFileHash(url) {
                            NSLog("👀 哈希计算成功: \(url.lastPathComponent) - 哈希: \(hash.prefix(8))...")
                            if fileHashes[hash] == nil { 
                                fileHashes[hash] = []
                                NSLog("👀 创建新的哈希组: \(hash.prefix(8))...")
                            }
                            fileHashes[hash]?.append(url)
                            NSLog("👀 添加到哈希组: \(url.lastPathComponent) - 当前组内文件数: \(fileHashes[hash]?.count ?? 0)")
                        } else {
                            NSLog("👀 哈希计算失败: \(url.lastPathComponent)")
                        }
                    } else {
                        NSLog("👀 跳过文件（类型不匹配）: \(url.lastPathComponent)")
                    }
                }
            } else {
                NSLog("👀 URL不存在: \(url.path)")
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
    
    /// 递归扫描目录
    private static func scanDirectory(_ directory: URL, fileManager: FileManager, allowedExtensions: Set<String>, minScanBytes: Int64, fileHashes: inout [String: [URL]], fileType: DuplicateFileCleanupActionType = .allFiles) {
        do {
            let contents = try fileManager.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.isDirectoryKey, .isHiddenKey], options: [.skipsHiddenFiles])
            NSLog("👀 目录内容数量: \(contents.count) - \(directory.lastPathComponent)")
            NSLog("👀 当前扫描文件类型: \(getFileTypeDisplayName(fileType))")
            NSLog("👀 允许的扩展名: \(allowedExtensions.isEmpty ? "所有文件" : allowedExtensions.joined(separator: ", "))")
            
            for url in contents {
                NSLog("👀 检查文件: \(url.lastPathComponent)")
                if isHidden(url) { 
                    NSLog("👀 跳过隐藏文件: \(url.lastPathComponent)")
                    continue 
                }
                var isDirectory: ObjCBool = false
                if fileManager.fileExists(atPath: url.path, isDirectory: &isDirectory) {
                    if isDirectory.boolValue {
                        NSLog("👀 进入子目录: \(url.lastPathComponent)")
                        // 递归扫描子目录
                        scanDirectory(url, fileManager: fileManager, allowedExtensions: allowedExtensions, minScanBytes: minScanBytes, fileHashes: &fileHashes, fileType: fileType)
                    } else {
                        // 检查文件类型是否允许
                        let isTypeAllowed = isFileTypeAllowed(url, fileType: fileType, allowedExtensions: allowedExtensions)
                        NSLog("👀 文件类型检查: \(url.lastPathComponent) - 扩展名: \(url.pathExtension.lowercased()) - 允许: \(isTypeAllowed)")
                        
                        if isTypeAllowed {
                            // 小于阈值则跳过
                            let sz = fileSize(url)
                            NSLog("👀 文件大小: \(url.lastPathComponent) - \(sz) 字节 (最小: \(minScanBytes))")
                            if sz < minScanBytes {
                                NSLog("👀 跳过文件（小于最小扫描值）: \(url.lastPathComponent) - \(sz) B < \(minScanBytes) B")
                                continue
                            }
                            NSLog("👀 开始处理文件: \(url.lastPathComponent)")
                            // 扫描文件
                            if let hash = calculateFileHash(url) {
                                NSLog("👀 计算哈希成功: \(url.lastPathComponent) - 哈希: \(hash.prefix(8))...")
                                if fileHashes[hash] == nil {
                                    fileHashes[hash] = []
                                    NSLog("👀 创建新的哈希组: \(hash.prefix(8))...")
                                }
                                fileHashes[hash]?.append(url)
                                NSLog("👀 添加到哈希组: \(url.lastPathComponent) - 当前组内文件数: \(fileHashes[hash]?.count ?? 0)")
                            } else {
                                NSLog("👀 计算哈希失败: \(url.lastPathComponent)")
                            }
                        } else {
                            NSLog("👀 跳过文件（类型不匹配）: \(url.lastPathComponent) - 扩展名: \(url.pathExtension.lowercased())")
                        }
                    }
                }
            }
        } catch {
            NSLog("👀 扫描目录失败: \(error.localizedDescription) - \(directory.path)")
        }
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
    
    /// 计算文件SHA256哈希值
    private static func calculateFileHash(_ url: URL) -> String? {
        guard let fileHandle = try? FileHandle(forReadingFrom: url) else {
            NSLog("👀 无法打开文件: \(url.lastPathComponent)")
            return nil
        }
        
        var context = CC_SHA256_CTX()
        CC_SHA256_Init(&context)
        
        var bytesRead = 0
        while let data = try? fileHandle.read(upToCount: 4096), !data.isEmpty {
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
}

