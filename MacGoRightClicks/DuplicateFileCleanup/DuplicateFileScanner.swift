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
    
    /// 扫描重复文件
    /// - Parameters:
    ///   - urls: 要扫描的URL数组
    ///   - fileType: 文件类型过滤
    /// - Returns: 重复文件字典，key为哈希值，value为相同哈希的文件URL数组
    static func scanForDuplicateFiles(in urls: [URL], fileType: DuplicateFileCleanupActionType) -> [String: [URL]] {
        NSLog("👀 开始扫描重复文件，文件类型: \(getFileTypeDisplayName(fileType))")
        NSLog("👀 扫描目标数量: \(urls.count)")
        
        var fileHashes: [String: [URL]] = [:]
        let fileManager = FileManager.default
        
        // 获取文件扩展名过滤器
        let allowedExtensions = getFileExtensions(for: fileType)
        NSLog("👀 允许的文件扩展名: \(allowedExtensions.isEmpty ? "所有文件" : allowedExtensions.joined(separator: ", "))")
        
        for url in urls {
            if url.hasDirectoryPath {
                NSLog("👀 扫描目录: \(url.path)")
                // 递归扫描目录
                scanDirectory(url, fileManager: fileManager, allowedExtensions: allowedExtensions, fileHashes: &fileHashes)
            } else if isFileTypeAllowed(url, fileType: fileType, allowedExtensions: allowedExtensions) {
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
        NSLog("👀 扫描完成，发现 \(duplicateFiles.count) 组重复文件")
        
        for (hash, files) in duplicateFiles {
            NSLog("👀 重复文件组（\(files.count)个文件）: \(files.map { $0.lastPathComponent }.joined(separator: ", "))")
        }
        
        return duplicateFiles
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
    private static func scanDirectory(_ directory: URL, fileManager: FileManager, allowedExtensions: Set<String>, fileHashes: inout [String: [URL]]) {
        do {
            let contents = try fileManager.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.isDirectoryKey], options: [])
            NSLog("👀 目录内容数量: \(contents.count) - \(directory.lastPathComponent)")
            
            for url in contents {
                var isDirectory: ObjCBool = false
                if fileManager.fileExists(atPath: url.path, isDirectory: &isDirectory) {
                    if isDirectory.boolValue {
                        NSLog("👀 进入子目录: \(url.lastPathComponent)")
                        // 递归扫描子目录
                        scanDirectory(url, fileManager: fileManager, allowedExtensions: allowedExtensions, fileHashes: &fileHashes)
                    } else if isFileTypeAllowed(url, fileType: .allFiles, allowedExtensions: allowedExtensions) {
                        NSLog("👀 处理文件: \(url.lastPathComponent)")
                        // 扫描文件
                        if let hash = calculateFileHash(url) {
                            if fileHashes[hash] == nil {
                                fileHashes[hash] = []
                            }
                            fileHashes[hash]?.append(url)
                            NSLog("👀 文件哈希: \(hash.prefix(8))... - \(url.lastPathComponent)")
                        } else {
                            NSLog("👀 计算哈希失败: \(url.lastPathComponent)")
                        }
                    } else {
                        NSLog("👀 跳过文件（类型不匹配）: \(url.lastPathComponent)")
                    }
                }
            }
        } catch {
            NSLog("👀 扫描目录失败: \(error.localizedDescription) - \(directory.path)")
        }
    }
    
    /// 检查文件类型是否允许
    private static func isFileTypeAllowed(_ url: URL, fileType: DuplicateFileCleanupActionType, allowedExtensions: Set<String>) -> Bool {
        if fileType == .allFiles {
            return true
        }
        
        let fileExtension = url.pathExtension.lowercased()
        return allowedExtensions.contains(fileExtension)
    }
    
    /// 获取文件扩展名集合
    private static func getFileExtensions(for fileType: DuplicateFileCleanupActionType) -> Set<String> {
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

