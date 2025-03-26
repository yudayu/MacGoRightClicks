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
    
    // 检查指定URL的权限（包括安全作用域访问权限）
    func checkPermission(for url: URL) -> Bool {
        // 如果是文件，则获取其所在目录
        let folderURL = url.hasDirectoryPath ? url : url.deletingLastPathComponent()
        let manager = FileManager.default
        if manager.isWritableFile(atPath: url.path) && manager.isReadableFile(atPath: url.path) {
            return true
        }
        
        // 首先检查是否有保存的 bookmark
        let key = FinderSyncAuthorization.shared.bookmarkKey(for: folderURL)
        guard let bookmarkData = sharedDefaults.data(forKey: key) else {
            return false
        }
        
        do {
            var isStale = false
            let resolvedURL = try URL(
                resolvingBookmarkData: bookmarkData,
                options: .withSecurityScope,
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            
            if isStale {
                return false
            }
            
            // 尝试访问安全作用域
            guard resolvedURL.startAccessingSecurityScopedResource() else {
                return false
            }
//            resolvedURL.stopAccessingSecurityScopedResource()
            
            // 检查文件系统权限
            let manager = FileManager.default
            return manager.isWritableFile(atPath: url.path) && 
                   manager.isReadableFile(atPath: url.path)
            
        } catch {
            return false
        }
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
        
        let bookmarkData = try folderURL.bookmarkData(
            options: .withSecurityScope,
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
        
        // 使用 FinderSyncAuthorization 保存权限
        FinderSyncAuthorization.shared.saveAccess(for: folderURL, bookmarkData: bookmarkData)
        startAccessingSecurityScopedResource(for: folderURL)
    }
    
    // 开始访问安全作用域资源
    func startAccessingSecurityScopedResource(for url: URL) -> Bool {
        return url.startAccessingSecurityScopedResource()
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
}
