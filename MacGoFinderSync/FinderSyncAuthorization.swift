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
    private let bookmarkKey = "FolderAccessBookmark"
    
    // 检查权限并尝试恢复访问
    func checkAndRestoreAccess() -> Bool {
        guard let bookmarkData = sharedDefaults.data(forKey: bookmarkKey) else {
            requestAuthorizationFromMainApp()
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
                requestAuthorizationFromMainApp()
                return false
            }
            
            return url.startAccessingSecurityScopedResource()
            
        } catch {
            print("恢复访问权限失败：\(error)")
            requestAuthorizationFromMainApp()
            return false
        }
    }
    
    // 请求主应用进行授权
    private func requestAuthorizationFromMainApp() {
//        guard let url = URL(string: "macgo://requestAuthorization") else { return }
//        NSWorkspace.shared.open(url)
        FinderSync.ensureMainAppRunning(withCommand: .requestAuthorization, urls: [])
        
    }
    
    // 停止访问资源
    func stopAccessing() {
        guard let bookmarkData = sharedDefaults.data(forKey: bookmarkKey) else { return }
        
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
}
