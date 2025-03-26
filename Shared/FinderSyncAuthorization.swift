//
//  FinderSyncAuthorization.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/3/26.
//


import Cocoa

class FinderSyncAuthorization {
    static let shared = FinderSyncAuthorization()
    
    private let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup)!
    private let bookmarkKeyPrefix = "FolderAccessBookmark_"
    
    // 根据文件夹路径生成唯一的 key
    func bookmarkKey(for url: URL) -> String {
        return bookmarkKeyPrefix + url.path.replacingOccurrences(of: "/", with: "_")
    }
    
    // 检查指定文件夹的权限并尝试恢复访问
    func checkAndRestoreAccess(for folderURL: URL) -> Bool {
        let key = bookmarkKey(for: folderURL)
        guard let bookmarkData = sharedDefaults.data(forKey: key) else {
            requestAuthorizationFromMainApp(for: folderURL)
            return false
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
                requestAuthorizationFromMainApp(for: folderURL)
                return false
            }
            
            return url.startAccessingSecurityScopedResource()
            
        } catch {
            print("恢复访问权限失败：\(error)")
            requestAuthorizationFromMainApp(for: folderURL)
            return false
        }
    }
    
    // 请求主应用进行指定文件夹的授权
    #if FINDER_SYNC
    private func requestAuthorizationFromMainApp(for folderURL: URL) {
        FinderSync.ensureMainAppRunning(withCommand: .requestAuthorization, urls: [folderURL])
    }
    #else
    private func requestAuthorizationFromMainApp(for folderURL: URL) {
        // 在主应用中不需要实现此方法
    }
    #endif

    
    // 停止访问指定文件夹的资源
    func stopAccessing(for folderURL: URL) {
        let key = bookmarkKey(for: folderURL)
        guard let bookmarkData = sharedDefaults.data(forKey: key) else { return }
        
        do {
            var isStale = false
            let url = try URL(
                resolvingBookmarkData: bookmarkData,
                options: .withSecurityScope,
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            
            url.stopAccessingSecurityScopedResource()
        } catch {
            print("停止访问资源失败：\(error)")
        }
    }
    
    // 保存文件夹的访问权限
    func saveAccess(for folderURL: URL, bookmarkData: Data) {
        let key = bookmarkKey(for: folderURL)
        sharedDefaults.set(bookmarkData, forKey: key)
    }
    
    // 移除文件夹的访问权限
    func removeAccess(for folderURL: URL) {
        let key = bookmarkKey(for: folderURL)
        sharedDefaults.removeObject(forKey: key)
    }
    
    // 获取所有已授权的文件夹 URL
    func getAllAuthorizedFolders() -> [URL] {
        let allKeys = sharedDefaults.dictionaryRepresentation().keys
        return allKeys.filter { $0.hasPrefix(bookmarkKeyPrefix) }.compactMap { key in
            guard let bookmarkData = sharedDefaults.data(forKey: key) else { return nil }
            do {
                var isStale = false
                let url = try URL(
                    resolvingBookmarkData: bookmarkData,
                    options: .withSecurityScope,
                    relativeTo: nil,
                    bookmarkDataIsStale: &isStale
                )
                return isStale ? nil : url
            } catch {
                return nil
            }
        }
    }
}
