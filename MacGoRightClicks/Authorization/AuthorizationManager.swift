//
//  AuthorizationPanel.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/3/26.
//


import Cocoa
import Foundation

class AuthorizationManager {
    static let shared = AuthorizationManager()
    
    private let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup)!
    private let bookmarkKey = "FolderAccessBookmark"
    
    private init() {}
    
    // 检查指定URL的权限
    func checkPermission(for url: URL) -> Bool {
        return FinderSyncAuthorization.shared.checkPermission(for: url)
    }
    
    // 保存文件夹及其子目录的访问权限
    func saveAccessRecursively(for url: URL) throws {
        let fileManager = FileManager.default
        let folderURL = url.hasDirectoryPath ? url : url.deletingLastPathComponent()
        
        // 创建书签并保存
        try saveAccess(for: folderURL)
        
        // 递归处理子目录
        let directoryEnumerator = fileManager.enumerator(at: folderURL, includingPropertiesForKeys: nil)
        while let subURL = directoryEnumerator?.nextObject() as? URL {
            if subURL.hasDirectoryPath {
                try saveAccess(for: subURL)
            }
        }
    }
    
    // 保存单个文件夹的访问权限
    func saveAccess(for url: URL) throws {
        let folderURL = url.hasDirectoryPath ? url : url.deletingLastPathComponent()
        
        // 验证路径是否存在
        let fileManager = FileManager.default
        var isDirectory: ObjCBool = false
        let pathExists = fileManager.fileExists(atPath: folderURL.path, isDirectory: &isDirectory)
        
        if !pathExists {
            let error = NSError(domain: "AuthorizationError", 
                              code: 1001, 
                              userInfo: [NSLocalizedDescriptionKey: "路径不存在: \(folderURL.path)"])
            throw error
        }
        
        // 对于根目录，尝试实际访问以验证权限
        if folderURL.path == "/" {
            do {
                let _ = try fileManager.contentsOfDirectory(atPath: folderURL.path)
            } catch let accessError as NSError {
                // 如果是权限错误，提前给出提示
                if accessError.domain == NSCocoaErrorDomain && (accessError.code == 256 || accessError.code == 257) {
                    let error = NSError(domain: accessError.domain,
                                      code: accessError.code,
                                      userInfo: [
                                        NSLocalizedDescriptionKey: "无法访问根目录。可能需要完整磁盘访问权限。请在系统设置 > 隐私与安全性 > 完整磁盘访问中启用此应用。",
                                        NSUnderlyingErrorKey: accessError
                                      ])
                    throw error
                }
            }
        }
        
        // 创建安全作用域书签
        let bookmarkData: Data
        do {
            bookmarkData = try folderURL.bookmarkData(
                options: .withSecurityScope,
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
        } catch let error as NSError {
            // 提供更详细的错误信息
            var errorMessage = "无法创建安全作用域书签"
            if error.domain == NSCocoaErrorDomain {
                switch error.code {
                case 256:
                    errorMessage = "无法打开文件或文件夹。可能的原因：\n1. 文件权限不足，请确保已通过系统授权对话框授予访问权限\n2. 文件被其他程序占用\n3. 系统安全设置阻止访问\n4. 对于根目录，可能需要完整磁盘访问权限"
                case 257:
                    errorMessage = "没有读取权限，请确保已通过系统授权对话框授予访问权限"
                case 260:
                    errorMessage = "文件或文件夹不存在"
                default:
                    errorMessage = "系统错误 (错误码: \(error.code)): \(error.localizedDescription)"
                }
            } else if error.domain == NSPOSIXErrorDomain {
                switch error.code {
                case 1:
                    errorMessage = "操作不被允许。请检查系统权限设置"
                case 2:
                    errorMessage = "文件或目录不存在"
                case 13:
                    errorMessage = "权限被拒绝。请确保已授予必要的访问权限"
                default:
                    errorMessage = "系统错误 (POSIX 错误码: \(error.code)): \(error.localizedDescription)"
                }
            }
            
            let detailedError = NSError(domain: error.domain,
                                      code: error.code,
                                      userInfo: [
                                        NSLocalizedDescriptionKey: errorMessage,
                                        NSUnderlyingErrorKey: error
                                      ])
            throw detailedError
        }
        
        // 使用 FinderSyncAuthorization 保存权限
        do {
            try FinderSyncAuthorization.shared.saveAccess(for: folderURL, bookmarkData: bookmarkData)
        } catch {
            throw error
        }
    }
    
    // 开始访问安全作用域资源
    func startAccessingSecurityScopedResource(for url: URL) -> Bool {
        return FinderSyncAuthorization.shared.checkAndRestoreAccess(for: url)
    }
    
    // 停止访问安全作用域资源
    func stopAccessingSecurityScopedResource(for url: URL) {
        FinderSyncAuthorization.shared.stopAccessing(for: url)
    }
    
    // 恢复已保存的权限
    func restoreSavedAccess() -> URL? {
        guard let bookmarkData = sharedDefaults.data(forKey: bookmarkKey) else {
            return nil
        }
        
        do {
            var isStale = false
            let url = try URL(
                resolvingBookmarkData: bookmarkData,
                options: .withSecurityScope,
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            
            if isStale {
                return nil
            }
            
            return url
            
        } catch {
            print("恢复保存的访问权限失败：\(error)")
            return nil
        }
    }
    
    // 检查是否已有权限
    func hasStoredPermission() -> Bool {
        return sharedDefaults.data(forKey: bookmarkKey) != nil
    }
    
    /// 使用新的安全访问方法替代原有的 performWithFileAccess
    func withSecureAccess<T>(for url: URL, 
                            operation: @escaping () throws -> T, 
                            completion: @escaping (Result<T, Error>) -> Void) {
        // 获取文件所在的文件夹URL
        let folderURL = url.hasDirectoryPath ? url : url.deletingLastPathComponent()
        
        // 首先检查是否已有直接权限
        let manager = FileManager.default
        if manager.isWritableFile(atPath: url.path) && manager.isReadableFile(atPath: url.path) {
            do {
                let result = try operation()
                completion(.success(result))
            } catch {
                completion(.failure(error))
            }
            return
        }
        
        // 如果没有直接权限，尝试查找有权限的父目录
        if let accessibleParent = findAccessibleParentDirectory(for: folderURL) {
            // 使用父目录的权限
            if startAccessingSecurityScopedResource(for: accessibleParent) {
                do {
                    let result = try operation()
                    stopAccessingSecurityScopedResource(for: accessibleParent)
                    completion(.success(result))
                } catch {
                    stopAccessingSecurityScopedResource(for: accessibleParent)
                    completion(.failure(error))
                }
            } else {
                // 无法访问安全作用域资源，显示授权面板
                showAuthorizationPanel(for: folderURL, operation: operation, completion: completion)
            }
        } else {
            // 没有找到有权限的父目录，显示授权面板
            showAuthorizationPanel(for: folderURL, operation: operation, completion: completion)
        }
    }
    
    // 添加递归查找有权限的父目录的方法
    private func findAccessibleParentDirectory(for url: URL) -> URL? {
        if checkPermission(for: url) {
            return url
        }
        
        // 如果已经到达根目录，则返回 nil
        if url.path == "/" || url.pathComponents.count <= 1 {
            return nil
        }
        
        // 递归检查父目录
        let parentURL = url.deletingLastPathComponent()
        return findAccessibleParentDirectory(for: parentURL)
    }
    
    // 显示授权面板
    private func showAuthorizationPanel<T>(for url: URL, 
                                         operation: @escaping () throws -> T, 
                                         completion: @escaping (Result<T, Error>) -> Void) {
        DispatchQueue.main.async {
            let authPanel = AuthorizationPanel(for: url)
            authPanel.requestAccess { [weak self] success in
                guard let self = self, success else {
                    completion(.failure(NSError(domain: "AuthorizationError", 
                                             code: 1, 
                                             userInfo: [NSLocalizedDescriptionKey: "用户拒绝授权"])))
                    return
                }
                
                // 用户已授权，尝试保存访问权限并执行操作
                do {
                    try self.saveAccess(for: url)
                    self.withSecureAccess(for: url, operation: operation, completion: completion)
                } catch {
                    completion(.failure(error))
                }
            }
        }
    }
}
