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
        
        // 创建安全作用域书签
        let bookmarkData = try folderURL.bookmarkData(
            options: .withSecurityScope,
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
        
        // 使用 FinderSyncAuthorization 保存权限
        FinderSyncAuthorization.shared.saveAccess(for: folderURL, bookmarkData: bookmarkData)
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
