//
//  AuthorizationPanel.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/3/26.
//


import Cocoa
import Foundation
import OSLog

class AuthorizationManager {
    static let shared = AuthorizationManager()
    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.MacGo.RightClicks", category: "AuthorizationManager")
    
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
        
        // 尝试创建安全作用域书签
        var bookmarkData: Data?
        var securityScopeError: Error?
        
        do {
            bookmarkData = try folderURL.bookmarkData(
                options: .withSecurityScope,
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            Self.logger.error("🧩 ✅ 成功创建安全作用域书签: \(folderURL.path)")
        } catch let error as NSError {
            securityScopeError = error
            Self.logger.error("🧩 ⚠️ 创建安全作用域书签失败: \(folderURL.path), 错误码: \(error.code)")
            
            // 尝试创建普通书签作为备选方案
            do {
                let minimalBookmarkData = try folderURL.bookmarkData(
                    options: .minimalBookmark,
                    includingResourceValuesForKeys: nil,
                    relativeTo: nil
                )
                // 使用普通书签数据作为安全作用域书签的替代
                bookmarkData = minimalBookmarkData
                Self.logger.error("🧩 ✅ 成功创建普通书签作为替代: \(folderURL.path)")
            } catch {
                // 如果普通书签也创建失败，记录错误但继续尝试保存
                Self.logger.error("🧩 ⚠️ 创建普通书签也失败: \(folderURL.path), 错误: \(error.localizedDescription)")
            }
        }
        
        // 如果有书签数据（无论是安全作用域还是普通书签），尝试保存
        if let bookmarkData = bookmarkData {
            // 使用 FinderSyncAuthorization 保存权限
            do {
                try FinderSyncAuthorization.shared.saveAccess(for: folderURL, bookmarkData: bookmarkData)
                Self.logger.error("🧩 ✅ 成功保存访问书签: \(folderURL.path)")
                
                // 如果之前创建安全作用域书签失败，但普通书签保存成功，记录警告但不抛出错误
                if securityScopeError != nil {
                    Self.logger.error("🧩 ⚠️ 注意: 使用普通书签保存权限（安全作用域书签创建失败，但普通书签已成功保存）")
                }
            } catch {
                // 保存失败，抛出错误
                Self.logger.error("🧩 ❌ 保存访问书签失败: \(folderURL.path), 错误: \(error.localizedDescription)")
                throw error
            }
        } else {
            // 如果两种书签都创建失败，抛出错误
            let errorMessage = securityScopeError != nil ? 
                "无法创建安全作用域书签和普通书签" : 
                "无法创建书签"
            
            let error = NSError(domain: "AuthorizationError",
                              code: 2005,
                              userInfo: [
                                NSLocalizedDescriptionKey: errorMessage,
                                NSUnderlyingErrorKey: securityScopeError as Any
                              ])
            Self.logger.error("🧩 ❌ 无法创建任何类型的书签: \(folderURL.path)")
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
    // 注意：这个方法只检查已有的权限，不会触发权限申请
    private func findAccessibleParentDirectory(for url: URL) -> URL? {
        Self.logger.error("🧩 🔍 findAccessibleParentDirectory 开始，检查路径: \(url.path)")
        
        // 只检查是否已有书签，不触发权限申请
        let folderURL = url.hasDirectoryPath ? url : url.deletingLastPathComponent()
        let manager = FileManager.default
        
        // 首先检查文件系统权限
        if manager.isWritableFile(atPath: url.path) && manager.isReadableFile(atPath: url.path) {
            Self.logger.error("🧩 ✅ 找到有文件系统权限的目录: \(folderURL.path)")
            return folderURL
        }
        
        // 检查是否有书签（不触发权限申请）
        let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup)!
        let minimalKey = "MinimalBookmark_" + folderURL.path.replacingOccurrences(of: "/", with: "_")
        
        if let bookmarkData = sharedDefaults.data(forKey: minimalKey) {
            Self.logger.error("🧩 📖 找到书签: \(folderURL.path)")
            // 有书签，尝试解析并检查权限（不触发权限申请）
            // 在主应用中，checkPermission 不会触发权限申请，只是检查书签
            if checkPermission(for: url) {
                Self.logger.error("🧩 ✅ 找到有权限的目录: \(folderURL.path)")
                return folderURL
            } else {
                Self.logger.error("🧩 ❌ 有书签但权限检查失败: \(folderURL.path)")
            }
        } else {
            Self.logger.error("🧩 📭 未找到书签: \(folderURL.path)")
        }
        
        // 如果已经到达根目录，则返回 nil
        if folderURL.path == "/" || folderURL.pathComponents.count <= 1 {
            Self.logger.error("🧩 ❌ 已到达根目录，未找到有权限的父目录")
            return nil
        }
        
        // 递归检查父目录
        let parentURL = folderURL.deletingLastPathComponent()
        Self.logger.error("🧩 👆 向上检查父目录: \(parentURL.path)")
        return findAccessibleParentDirectory(for: parentURL)
    }
    
    // 显示授权面板
    private func showAuthorizationPanel<T>(for url: URL, 
                                         operation: @escaping () throws -> T, 
                                         completion: @escaping (Result<T, Error>) -> Void) {
        Self.logger.error("🧩 🔔 showAuthorizationPanel 开始，路径: \(url.path)")
        DispatchQueue.main.async {
            let authPanel = AuthorizationPanel(for: url)
            authPanel.requestAccess { [weak self] success in
                guard let self = self, success else {
                    Self.logger.error("🧩 ❌ 用户拒绝授权")
                    completion(.failure(NSError(domain: "AuthorizationError", 
                                             code: 1, 
                                             userInfo: [NSLocalizedDescriptionKey: "用户拒绝授权"])))
                    return
                }
                
                Self.logger.error("🧩 ✅ 用户已授权，保存权限并执行操作")
                
                // 用户已授权，尝试保存访问权限并执行操作
                do {
                    try self.saveAccess(for: url)
                    Self.logger.error("🧩 ✅ 权限已保存: \(url.path)")
                    
                    // 权限已保存，直接执行操作（不再调用 withSecureAccess，避免重复检查和反复弹出弹窗）
                    let folderURL = url.hasDirectoryPath ? url : url.deletingLastPathComponent()
                    
                    // 尝试开始访问安全作用域资源
                    if self.startAccessingSecurityScopedResource(for: folderURL) {
                        Self.logger.error("🧩 ✅ 成功开始访问安全作用域资源: \(folderURL.path)")
                        do {
                            let result = try operation()
                            self.stopAccessingSecurityScopedResource(for: folderURL)
                            Self.logger.error("🧩 ✅ 操作执行成功")
                            completion(.success(result))
                        } catch {
                            self.stopAccessingSecurityScopedResource(for: folderURL)
                            Self.logger.error("🧩 ❌ 操作执行失败: \(error.localizedDescription)")
                            completion(.failure(error))
                        }
                    } else {
                        Self.logger.error("🧩 ⚠️ 无法访问安全作用域资源，尝试直接执行操作")
                        // 无法访问安全作用域资源，直接执行操作（可能权限已足够）
                        do {
                            let result = try operation()
                            Self.logger.error("🧩 ✅ 操作执行成功（无安全作用域）")
                            completion(.success(result))
                        } catch {
                            Self.logger.error("🧩 ❌ 操作执行失败: \(error.localizedDescription)")
                            completion(.failure(error))
                        }
                    }
                } catch {
                    Self.logger.error("🧩 ❌ 保存权限失败: \(error.localizedDescription)")
                    completion(.failure(error))
                }
            }
        }
    }
}
