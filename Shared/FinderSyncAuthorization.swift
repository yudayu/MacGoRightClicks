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
    
    // 检查并恢复访问权限
    func checkAndRestoreAccess(for folderURL: URL) -> Bool {
        NSLog("FinderSync: 检查并恢复访问权限: \(folderURL.path)")
        
        // 首先检查文件系统权限
        let manager = FileManager.default
        if manager.isWritableFile(atPath: folderURL.path) && manager.isReadableFile(atPath: folderURL.path) {
            NSLog("FinderSync: 已有文件系统权限，无需恢复")
            return true
        }
        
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
                        return checkAndRestoreAccess(for: folderURL)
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
                        return checkAndRestoreAccess(for: folderURL)
                    }
                }
                return false
            }
        } else {
            // 如果没有找到安全作用域书签，尝试从普通书签创建
            NSLog("FinderSync: 未找到安全作用域书签，尝试从普通书签创建")
            if createSecurityBookmarkFromMinimal(for: folderURL) {
                return checkAndRestoreAccess(for: folderURL)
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
    
    // 封装文件系统授权和访问的方法
    #if FINDER_SYNC
    func performWithFileAccess<T>(for url: URL, 
                                operation: @escaping () throws -> T, 
                                completion: @escaping (Result<T, Error>) -> Void) {
        NSLog("FinderSync: 尝试访问文件: \(url.path)")
        
        // 获取文件所在的文件夹URL
        let folderURL = url.hasDirectoryPath ? url : url.deletingLastPathComponent()
        
        // 检查是否已有权限
        if checkPermission(for: url) {
            NSLog("FinderSync: 已有权限访问文件")
            
            // 已有权限，确保开始访问安全作用域
            let accessGranted = checkAndRestoreAccess(for: folderURL)
            NSLog("FinderSync: 安全作用域访问状态: \(accessGranted ? "成功" : "失败")")
            
            do {
                // 执行操作
                NSLog("FinderSync: 开始执行文件操作")
                let result = try operation()
                NSLog("FinderSync: 文件操作执行成功")
                
                // 如果成功获取了安全作用域访问权限，则在操作完成后释放
                if accessGranted {
                    NSLog("FinderSync: 释放安全作用域资源")
                    stopAccessing(for: folderURL)
                }
                
                completion(.success(result))
            } catch {
                NSLog("FinderSync: 文件操作执行失败: \(error.localizedDescription)")
                
                // 如果成功获取了安全作用域访问权限，则在操作失败后也要释放
                if accessGranted {
                    NSLog("FinderSync: 释放安全作用域资源")
                    stopAccessing(for: folderURL)
                }
                
                completion(.failure(error))
            }
        } else {
            NSLog("FinderSync: 没有权限访问文件，需要请求授权")
            
            // 没有权限，需要通过主应用请求授权
            // 创建一个唯一的通知标识符
            let notificationName = UUID().uuidString
            NSLog("FinderSync: 创建授权通知名称: \(notificationName)")
            
            // 设置通知观察者
            let center = DistributedNotificationCenter.default()
            
            // 先创建观察者变量
            var observer: NSObjectProtocol?
            
            // 然后在闭包中使用它
            NSLog("FinderSync: 注册授权通知观察者")
            observer = center.addObserver(forName: NSNotification.Name(notificationName), 
                                         object: nil, 
                                         queue: .main) { [weak self] notification in
                // 授权完成后的处理
                NSLog("FinderSync: 收到授权完成通知: \(notificationName)")
                
                if let observer = observer {
                    NSLog("FinderSync: 移除通知观察者")
                    center.removeObserver(observer)
                }
                
                // 从 AppGroup 中读取授权结果
                NSLog("FinderSync: 尝试从 AppGroup 读取授权结果")
                if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                    NSLog("FinderSync: 成功访问 AppGroup UserDefaults")
                    
                    if let appGroupSuccess = sharedDefaults.object(forKey: "AuthResult_\(notificationName)") as? Bool {
                        NSLog("FinderSync: 从 AppGroup 读取到授权结果: \(appGroupSuccess)")
                        
                        // 清理临时数据
                        NSLog("FinderSync: 清理临时授权结果数据")
                        sharedDefaults.removeObject(forKey: "AuthResult_\(notificationName)")
                        
                        guard let self = self else {
                            NSLog("FinderSync: self 已被释放，无法继续操作")
                            completion(.failure(NSError(domain: "AuthorizationError", 
                                                      code: 2, 
                                                      userInfo: [NSLocalizedDescriptionKey: "内部错误：对象已被释放"])))
                            return
                        }
                        
                        if !appGroupSuccess {
                            NSLog("FinderSync: 用户拒绝授权")
                            completion(.failure(NSError(domain: "AuthorizationError", 
                                                      code: 1, 
                                                      userInfo: [NSLocalizedDescriptionKey: "用户拒绝授权"])))
                            return
                        }
                        
                        // 尝试从普通书签创建安全作用域书签
                        NSLog("FinderSync: 尝试从普通书签创建安全作用域书签")
                        if self.createSecurityBookmarkFromMinimal(for: folderURL) {
                            NSLog("FinderSync: 成功创建安全作用域书签，尝试访问文件")
                            
                            // 用户已授权，尝试访问文件
                            let accessGranted = self.checkAndRestoreAccess(for: folderURL)
                            NSLog("FinderSync: 安全作用域访问状态: \(accessGranted ? "成功" : "失败")")
                            
                            do {
                                // 执行操作
                                NSLog("FinderSync: 开始执行文件操作")
                                let result = try operation()
                                NSLog("FinderSync: 文件操作执行成功")
                                
                                // 操作完成后释放安全作用域资源
                                if accessGranted {
                                    NSLog("FinderSync: 释放安全作用域资源")
                                    self.stopAccessing(for: folderURL)
                                }
                                
                                completion(.success(result))
                            } catch {
                                NSLog("FinderSync: 文件操作执行失败: \(error.localizedDescription)")
                                
                                // 操作失败后也要释放安全作用域资源
                                if accessGranted {
                                    NSLog("FinderSync: 释放安全作用域资源")
                                    self.stopAccessing(for: folderURL)
                                }
                                
                                completion(.failure(error))
                            }
                        } else {
                            NSLog("FinderSync: 创建安全作用域书签失败")
                            completion(.failure(NSError(domain: "AuthorizationError",
                                                      code: 3, 
                                                      userInfo: [NSLocalizedDescriptionKey: "无法创建安全作用域书签"])))
                        }
                    } else {
                        NSLog("FinderSync: 无法从 AppGroup 获取授权结果")
                        completion(.failure(NSError(domain: "AuthorizationError",
                                                  code: 1, 
                                                  userInfo: [NSLocalizedDescriptionKey: "无法获取授权结果"])))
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
            FinderSync.ensureMainAppRunning(withCommand: .requestAuthorization, urls: [folderURL], notificationName: notificationName)
        }
    }
    #endif
    
    // 为了兼容旧代码，提供一个公共方法
    func bookmarkKey(for url: URL) -> String {
        return minimalBookmarkKey(for: url)
    }
}
