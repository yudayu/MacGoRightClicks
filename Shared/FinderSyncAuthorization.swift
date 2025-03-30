//
//  FinderSyncAuthorization.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/3/26.
//


import Cocoa

class FinderSyncAuthorization {
    static let shared = FinderSyncAuthorization()
    
    // 使用 App Group 共享的 UserDefaults 存储普通书签
    private let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup)!
    
    // 使用扩展自己的 UserDefaults 存储安全作用域书签
    #if FINDER_SYNC
    private let extensionDefaults = UserDefaults.standard
    #endif
    
    private let minimalBookmarkKeyPrefix = "MinimalBookmark_"
    private let securityBookmarkKeyPrefix = "SecurityBookmark_"
    
    // 生成普通书签的键
    private func minimalBookmarkKey(for url: URL) -> String {
        return minimalBookmarkKeyPrefix + url.path.replacingOccurrences(of: "/", with: "_")
    }
    
    // 生成安全作用域书签的键
    private func securityBookmarkKey(for url: URL) -> String {
        return securityBookmarkKeyPrefix + url.path.replacingOccurrences(of: "/", with: "_")
    }
    
    // 检查文件权限
    func checkPermission(for url: URL) -> Bool {
        NSLog("FinderSync: 检查权限: \(url.path)")
        
        // 首先检查文件系统权限
        let manager = FileManager.default
        if manager.isWritableFile(atPath: url.path) && manager.isReadableFile(atPath: url.path) {
            NSLog("FinderSync: 已有文件系统权限")
            return true
        }
        
        // 如果是文件，则获取其所在目录；如果是目录，则直接使用该目录
        let folderURL = url.hasDirectoryPath ? url : url.deletingLastPathComponent()
        
        #if FINDER_SYNC
        // 在 FinderSync 扩展中，首先尝试使用自己的安全作用域书签
        NSLog("FinderSync: 尝试使用扩展自己的安全作用域书签")
        let securityKey = securityBookmarkKey(for: folderURL)
        
        if let bookmarkData = extensionDefaults.data(forKey: securityKey) {
            NSLog("FinderSync: 找到扩展自己的安全作用域书签")
            do {
                var isStale = false
                let resolvedURL = try URL(
                    resolvingBookmarkData: bookmarkData,
                    options: .withSecurityScope,
                    relativeTo: nil,
                    bookmarkDataIsStale: &isStale
                )
                
                NSLog("FinderSync: 解析书签成功，URL: \(resolvedURL.path), isStale: \(isStale)")
                
                if isStale {
                    NSLog("FinderSync: 书签已过期，需要重新创建")
                    extensionDefaults.removeObject(forKey: securityKey)
                    return createSecurityBookmarkFromMinimal(for: folderURL)
                }
                
                // 尝试访问安全作用域
                if resolvedURL.startAccessingSecurityScopedResource() {
                    NSLog("FinderSync: 成功开始访问安全作用域资源")
                    
                    // 检查文件系统权限
                    let hasPermission = manager.isWritableFile(atPath: url.path) && 
                                       manager.isReadableFile(atPath: url.path)
                    
                    // 如果只是检查权限，可以立即停止访问
                    resolvedURL.stopAccessingSecurityScopedResource()
                    
                    NSLog("FinderSync: 文件系统权限检查结果: \(hasPermission)")
                    return hasPermission
                } else {
                    NSLog("FinderSync: 无法开始访问安全作用域资源")
                }
            } catch let error as NSError {
                NSLog("FinderSync: 解析书签失败: \(error.domain), 错误码: \(error.code)")
                
                // 如果是格式错误，尝试从普通书签创建安全作用域书签
                if error.domain == NSCocoaErrorDomain && error.code == 259 {
                    NSLog("FinderSync: 检测到书签格式错误，尝试从普通书签创建")
                    extensionDefaults.removeObject(forKey: securityKey)
                    return createSecurityBookmarkFromMinimal(for: folderURL)
                }
            }
        } else {
            // 如果没有找到安全作用域书签，尝试从普通书签创建
            NSLog("FinderSync: 未找到扩展自己的安全作用域书签，尝试从普通书签创建")
            return createSecurityBookmarkFromMinimal(for: folderURL)
        }
        #else
        // 在主应用中，使用常规方法检查权限
        let key = minimalBookmarkKey(for: folderURL)
        guard let bookmarkData = sharedDefaults.data(forKey: key) else {
            NSLog("主应用: 未找到书签数据")
            return false
        }
        
        do {
            var isStale = false
            let resolvedURL = try URL(
                resolvingBookmarkData: bookmarkData,
                options: [],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            
            if isStale {
                NSLog("主应用: 书签已过期")
                return false
            }
            
            // 检查文件系统权限
            return manager.isWritableFile(atPath: url.path) && 
                   manager.isReadableFile(atPath: url.path)
        } catch {
            NSLog("主应用: 解析书签失败: \(error)")
            return false
        }
        #endif
        
        return false
    }
    
    #if FINDER_SYNC
    // 从普通书签创建安全作用域书签
    private func createSecurityBookmarkFromMinimal(for folderURL: URL) -> Bool {
        NSLog("FinderSync: 尝试从普通书签创建安全作用域书签: \(folderURL.path)")
        
        // 查找普通书签
        let minimalKey = minimalBookmarkKey(for: folderURL)
        guard let minimalBookmarkData = sharedDefaults.data(forKey: minimalKey) else {
            NSLog("FinderSync: 未找到普通书签，无法创建安全作用域书签")
            return false
        }
        
        do {
            // 解析普通书签获取 URL
            var isStale = false
            let resolvedURL = try URL(
                resolvingBookmarkData: minimalBookmarkData,
                options: .withoutUI,
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            
            NSLog("FinderSync: 成功解析普通书签: \(resolvedURL.path)")
            
            // 创建安全作用域书签
            let securityBookmarkData = try resolvedURL.bookmarkData(
                options: .withSecurityScope,
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            
            NSLog("FinderSync: 成功创建安全作用域书签")
            
            // 保存到扩展自己的 UserDefaults
            let securityKey = securityBookmarkKey(for: folderURL)
            extensionDefaults.set(securityBookmarkData, forKey: securityKey)
            
            // 验证新创建的书签
            return verifySecurityBookmark(for: folderURL)
        } catch {
            NSLog("FinderSync: 创建安全作用域书签失败: \(error)")
            return false
        }
    }
    
    // 验证安全作用域书签
    private func verifySecurityBookmark(for folderURL: URL) -> Bool {
        NSLog("FinderSync: 验证安全作用域书签: \(folderURL.path)")
        
        let securityKey = securityBookmarkKey(for: folderURL)
        guard let bookmarkData = extensionDefaults.data(forKey: securityKey) else {
            NSLog("FinderSync: 未找到安全作用域书签")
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
            
            NSLog("FinderSync: 解析安全作用域书签成功: \(resolvedURL.path)")
            
            // 尝试访问安全作用域
            let success = resolvedURL.startAccessingSecurityScopedResource()
            
            if success {
                NSLog("FinderSync: 成功访问安全作用域资源")
                resolvedURL.stopAccessingSecurityScopedResource()
            } else {
                NSLog("FinderSync: 无法访问安全作用域资源")
            }
            
            return success
        } catch {
            NSLog("FinderSync: 验证安全作用域书签失败: \(error)")
            return false
        }
    }
    #endif
    
    // 检查并尝试恢复访问权限
    func checkAndRestoreAccess(for url: URL) -> Bool {
        NSLog("FinderSync: 检查并尝试恢复对 \(url.path) 的访问权限")
        
        let manager = FileManager.default
        
        // 检查完整磁盘访问权限
        if manager.isWritableFile(atPath: url.path) && manager.isReadableFile(atPath: url.path) {
            NSLog("FinderSync: 已有文件系统权限，无需恢复安全作用域访问")
            return true
        }
        
        // 如果是文件，则获取其所在目录；如果是目录，则直接使用该目录
        let folderURL = url.hasDirectoryPath ? url : url.deletingLastPathComponent()
        
        NSLog("FinderSync: 没有直接文件系统权限，尝试通过书签恢复访问")
        
        #if FINDER_SYNC
        // 在 FinderSync 扩展中，使用自己的安全作用域书签
        let securityKey = securityBookmarkKey(for: folderURL)
        
        if let bookmarkData = extensionDefaults.data(forKey: securityKey) {
            NSLog("FinderSync: 找到安全作用域书签")
            
            do {
                var isStale = false
                let resolvedURL = try URL(
                    resolvingBookmarkData: bookmarkData,
                    options: .withSecurityScope,
                    relativeTo: nil,
                    bookmarkDataIsStale: &isStale
                )
                
                NSLog("FinderSync: 解析书签成功: \(resolvedURL.path), isStale: \(isStale)")
                
                if isStale {
                    NSLog("FinderSync: 书签已过期，尝试重新创建")
                    extensionDefaults.removeObject(forKey: securityKey)
                    if createSecurityBookmarkFromMinimal(for: folderURL) {
                        return checkAndRestoreAccess(for: url)
                    }
                    return false
                }
                
                // 开始访问安全作用域资源
                let success = resolvedURL.startAccessingSecurityScopedResource()
                NSLog("FinderSync: 开始访问安全作用域资源: \(success ? "成功" : "失败")")
                return success
            } catch let error as NSError {
                NSLog("FinderSync: 解析书签失败: \(error.domain), 错误码: \(error.code)")
                
                // 如果是格式错误，尝试从普通书签创建安全作用域书签
                if error.domain == NSCocoaErrorDomain && error.code == 259 {
                    NSLog("FinderSync: 检测到书签格式错误，尝试从普通书签创建")
                    extensionDefaults.removeObject(forKey: securityKey)
                    if createSecurityBookmarkFromMinimal(for: folderURL) {
                        return checkAndRestoreAccess(for: url)
                    }
                }
                return false
            }
        } else {
            // 如果没有找到安全作用域书签，尝试从普通书签创建
            NSLog("FinderSync: 未找到安全作用域书签，尝试从普通书签创建")
            if createSecurityBookmarkFromMinimal(for: folderURL) {
                return checkAndRestoreAccess(for: url)
            }
            return false
        }
        #else
        // 在主应用中，使用常规方法恢复访问
        let key = minimalBookmarkKey(for: folderURL)
        guard let bookmarkData = sharedDefaults.data(forKey: key) else {
            NSLog("主应用: 未找到书签数据")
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
                NSLog("主应用: 书签已过期")
                return false
            }
            
            // 开始访问安全作用域资源
            return resolvedURL.startAccessingSecurityScopedResource()
        } catch {
            NSLog("主应用: 解析书签失败: \(error)")
            return false
        }
        #endif
    }
    
    // 停止访问资源
    func stopAccessing(for folderURL: URL) {
        NSLog("FinderSync: 停止访问资源: \(folderURL.path)")
        
        #if FINDER_SYNC
        // 在 FinderSync 扩展中，使用自己的安全作用域书签
        let securityKey = securityBookmarkKey(for: folderURL)
        
        guard let bookmarkData = extensionDefaults.data(forKey: securityKey) else {
            NSLog("FinderSync: 未找到安全作用域书签，无法停止访问")
            return
        }
        
        do {
            var isStale = false
            let resolvedURL = try URL(
                resolvingBookmarkData: bookmarkData,
                options: .withSecurityScope,
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            
            NSLog("FinderSync: 停止访问安全作用域资源")
            resolvedURL.stopAccessingSecurityScopedResource()
        } catch {
            NSLog("FinderSync: 停止访问资源失败: \(error)")
        }
        #else
        // 在主应用中，使用常规方法停止访问
        let key = minimalBookmarkKey(for: folderURL)
        guard let bookmarkData = sharedDefaults.data(forKey: key) else {
            return
        }
        
        do {
            var isStale = false
            let resolvedURL = try URL(
                resolvingBookmarkData: bookmarkData,
                options: .withSecurityScope,
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            
            resolvedURL.stopAccessingSecurityScopedResource()
        } catch {
            NSLog("主应用: 停止访问资源失败: \(error)")
        }
        #endif
    }
    
    // 保存文件夹的访问权限
    func saveAccess(for folderURL: URL, bookmarkData: Data) {
        NSLog("保存访问权限: \(folderURL.path)")
        
        #if FINDER_SYNC
        // 在 FinderSync 扩展中，不应该直接调用此方法
        NSLog("警告: FinderSync 扩展不应直接保存书签，应通过主应用创建")
        #else
        // 在主应用中，保存普通书签到 App Group
        do {
            // 创建普通书签（非安全作用域）
            let minimalBookmarkData = try folderURL.bookmarkData(
                options: .minimalBookmark,
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            
            // 保存到 App Group
            let key = minimalBookmarkKey(for: folderURL)
            sharedDefaults.set(minimalBookmarkData, forKey: key)
            NSLog("主应用: 成功保存普通书签: \(key)")
            
            // 同时保存安全作用域书签供主应用使用
            let securityKey = securityBookmarkKey(for: folderURL)
            UserDefaults.standard.set(bookmarkData, forKey: securityKey)
            NSLog("主应用: 成功保存安全作用域书签: \(securityKey)")
        } catch {
            NSLog("主应用: 创建普通书签失败: \(error)")
        }
        #endif
    }
    
    // 移除文件夹的访问权限
    func removeAccess(for folderURL: URL) {
        NSLog("移除访问权限: \(folderURL.path)")
        
        // 移除普通书签
        let minimalKey = minimalBookmarkKey(for: folderURL)
        sharedDefaults.removeObject(forKey: minimalKey)
        
        #if FINDER_SYNC
        // 在 FinderSync 扩展中，移除自己的安全作用域书签
        let securityKey = securityBookmarkKey(for: folderURL)
        extensionDefaults.removeObject(forKey: securityKey)
        #else
        // 在主应用中，移除自己的安全作用域书签
        let securityKey = securityBookmarkKey(for: folderURL)
        UserDefaults.standard.removeObject(forKey: securityKey)
        #endif
    }
    
#if FINDER_SYNC
    // 执行需要文件访问权限的操作
    func performWithFileAccess<T>(for url: URL, operation: @escaping () throws -> T, completion: @escaping (Result<T, Error>) -> Void) {
        // 检查是否已有权限
        if checkPermission(for: url) {
            do {
                let result = try operation()
                completion(.success(result))
            } catch {
                completion(.failure(error))
            }
            return
        }
        
        // 生成唯一的通知名称
        let notificationName = "com.macgo.rightclicks.authorization.\(UUID().uuidString)"
        
        // 设置通知观察者
        let center = DistributedNotificationCenter.default()
        
        // 先创建观察者变量
        var observer: NSObjectProtocol?
        observer = center.addObserver(forName: NSNotification.Name(notificationName),
            object: nil,
            queue: .main) { [weak self] _ in
            guard let self = self else { return }
            
            // 移除观察者
            center.removeObserver(observer)
            
            // 从 AppGroup 获取授权结果和实际授权的路径
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                let success = sharedDefaults.bool(forKey: "AuthResult_\(notificationName)")
                
                // 获取用户实际授权的路径
                if let actualAuthPath = sharedDefaults.string(forKey: "AuthPath_\(notificationName)") {
                    // 创建 URL 对象
                    let actualAuthURL: URL
                    if let fileURL = URL(string: "file://\(actualAuthPath)") {
                        actualAuthURL = fileURL
                    } else {
                        actualAuthURL = URL(fileURLWithPath: actualAuthPath)
                    }
                    
                    // 清理临时键
                    sharedDefaults.removeObject(forKey: "AuthResult_\(notificationName)")
                    sharedDefaults.removeObject(forKey: "AuthPath_\(notificationName)")
                    
                    if success {
                        // 检查实际授权的路径是否包含我们需要的路径
                        if self.isURL(actualAuthURL, containsURL: url) {
                            // 用户授权了包含我们需要路径的目录，可以执行操作
                            do {
                                let result = try operation()
                                completion(.success(result))
                            } catch {
                                completion(.failure(error))
                            }
                        } else {
                            // 用户授权了不相关的路径
                            NSLog("FinderSync: 用户授权了不相关的路径: \(actualAuthURL.path)，需要: \(url.path)")
                            completion(.failure(NSError(domain: "AuthorizationError",
                                                      code: 2,
                                                      userInfo: [NSLocalizedDescriptionKey: "授权的路径与请求的路径不匹配"])))
                        }
                    } else {
                        // 授权失败
                        completion(.failure(NSError(domain: "AuthorizationError",
                                                  code: 1,
                                                  userInfo: [NSLocalizedDescriptionKey: "用户取消了授权"])))
                    }
                } else {
                    // 无法获取实际授权路径
                    completion(.failure(NSError(domain: "AuthorizationError",
                                              code: 3,
                                              userInfo: [NSLocalizedDescriptionKey: "无法获取授权路径"])))
                }
            } else {
                NSLog("FinderSync: 无法访问 AppGroup UserDefaults")
                completion(.failure(NSError(domain: "AuthorizationError",
                                          code: 1, 
                                          userInfo: [NSLocalizedDescriptionKey: "无法访问共享用户默认值"])))
            }
        }
        
        // 启动主应用并请求授权
        NSLog("FinderSync: 启动主应用并请求授权，通知名称: \(notificationName)")
        FinderSync.ensureMainAppRunning(withCommand: .requestAuthorization, urls: [url], notificationName: notificationName)
    }
    
    // 判断一个URL是否包含另一个URL（即一个路径是否是另一个路径的父目录）
    private func isURL(_ parentURL: URL, containsURL childURL: URL) -> Bool {
        // 确保两个URL都是文件URL
        guard parentURL.isFileURL && childURL.isFileURL else {
            return false
        }
        
        // 获取标准化的路径
        let parentPath = parentURL.standardized.path
        let childPath = childURL.standardized.path
        
        // 检查子路径是否以父路径开头
        // 如果父路径是 "/Users/username"，子路径是 "/Users/username/Documents"，则返回 true
        // 如果父路径是 "/"，则它包含所有路径
        if parentPath == "/" {
            return true
        }
        
        // 确保子路径以父路径开头，并且在父路径后面是路径分隔符或者子路径结束
        return childPath.hasPrefix(parentPath) && 
               (childPath.count == parentPath.count || childPath[childPath.index(childPath.startIndex, offsetBy: parentPath.count)] == "/")
    }
#endif
    // 为了兼容旧代码，提供一个公共方法
    func bookmarkKey(for url: URL) -> String {
        return minimalBookmarkKey(for: url)
    }
}
