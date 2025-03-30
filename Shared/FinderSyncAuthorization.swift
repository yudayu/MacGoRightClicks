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
    
    func checkPermission(for url: URL) -> Bool {
        // 如果是文件，则获取其所在目录
        let manager = FileManager.default
        if manager.isWritableFile(atPath: url.path) && manager.isReadableFile(atPath: url.path) {
            return true
        }
        
        let folderURL = url.hasDirectoryPath ? url : url.deletingLastPathComponent()
        
        // 首先检查是否有保存的 bookmark
        let key = bookmarkKey(for: folderURL)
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
            
            // 更详细地记录书签状态
            NSLog("FinderSync: 书签解析成功，URL: \(resolvedURL.path), isStale: \(isStale)")
            
            if isStale {
                NSLog("FinderSync: 书签数据已过期，尝试重新创建")
                #if !FINDER_SYNC
                // 在主应用中可以尝试重新创建书签
                if recreateBookmark(for: folderURL) {
                    // 重新检查权限
                    return checkPermission(for: url)
                }
                #endif
                return false
            }
            
            // 尝试访问安全作用域
            guard resolvedURL.startAccessingSecurityScopedResource() else {
                return false
            }
            
            // 检查文件系统权限
            let hasPermission = manager.isWritableFile(atPath: url.path) && 
                               manager.isReadableFile(atPath: url.path)
            
            // 如果只是检查权限，可以立即停止访问
            resolvedURL.stopAccessingSecurityScopedResource()
            
            return hasPermission
            
        } catch let error as NSError {
            NSLog("FinderSync: 检查权限失败：\(error.domain), 错误码: \(error.code), 描述: \(error.localizedDescription)")
            
            // 记录更多错误信息
            if let underlyingError = error.userInfo[NSUnderlyingErrorKey] as? NSError {
                NSLog("FinderSync: 底层错误：\(underlyingError.domain), 错误码: \(underlyingError.code)")
            }
            
            // 检查是否是格式错误 (错误码 259)
            if error.domain == NSCocoaErrorDomain && error.code == 259 {
                NSLog("FinderSync: 检测到书签格式错误，尝试清除无效书签")
                
                // 清除无效书签
                removeAccess(for: folderURL)
                
                #if !FINDER_SYNC
                // 在主应用中可以尝试重新创建书签
                NSLog("FinderSync: 在主应用中尝试重新创建书签")
                if recreateBookmark(for: folderURL) {
                    // 重新检查权限
                    return checkPermission(for: url)
                }
                #endif
            }
            
            return false
        }
    }

    
    // 检查指定文件夹的权限并尝试恢复访问
    func checkAndRestoreAccess(for folderURL: URL) -> Bool {
        NSLog("FinderSync: 检查并尝试恢复对 \(folderURL.path) 的访问权限")
        
        let manager = FileManager.default
        
        // 检查完整磁盘访问权限
        if manager.isWritableFile(atPath: folderURL.path) && manager.isReadableFile(atPath: folderURL.path) {
            NSLog("FinderSync: 已有文件系统权限，无需恢复安全作用域访问")
            return true
        }
        
        NSLog("FinderSync: 没有直接文件系统权限，尝试通过书签恢复访问")
        
        let key = bookmarkKey(for: folderURL)
        NSLog("FinderSync: 查找书签键: \(key)")
        
        guard let bookmarkData = sharedDefaults.data(forKey: key) else {
            NSLog("FinderSync: 未找到书签数据")
            return false
        }
        
        NSLog("FinderSync: 找到书签数据，尝试解析")
        
        do {
            var isStale = false
            let url = try URL(
                resolvingBookmarkData: bookmarkData,
                options: .withSecurityScope,
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            
            // 更详细地记录书签状态
            NSLog("FinderSync: 书签解析成功，URL: \(url.path), isStale: \(isStale)")
            
            if isStale {
                NSLog("FinderSync: 书签数据已过期，尝试重新创建")
                #if !FINDER_SYNC
                // 在主应用中可以尝试重新创建书签
                if recreateBookmark(for: folderURL) {
                    // 重新尝试恢复访问
                    return checkAndRestoreAccess(for: folderURL)
                }
                #endif
                return false
            }
            
            NSLog("FinderSync: 书签数据有效，尝试开始访问安全作用域资源")
            
            // 开始访问安全作用域资源
            let success = url.startAccessingSecurityScopedResource()
            NSLog("FinderSync: 开始访问安全作用域资源: \(success ? "成功" : "失败")")
            return success
            
        } catch let error as NSError {
            NSLog("FinderSync: 恢复访问权限失败：\(error.domain), 错误码: \(error.code), 描述: \(error.localizedDescription)")
            
            // 记录更多错误信息
            if let underlyingError = error.userInfo[NSUnderlyingErrorKey] as? NSError {
                NSLog("FinderSync: 底层错误：\(underlyingError.domain), 错误码: \(underlyingError.code)")
            }
            
            // 检查是否是格式错误 (错误码 259)
            if error.domain == NSCocoaErrorDomain && error.code == 259 {
                NSLog("FinderSync: 检测到书签格式错误，尝试清除无效书签")
                
                // 清除无效书签
                removeAccess(for: folderURL)
                
                #if !FINDER_SYNC
                // 在主应用中可以尝试重新创建书签
                NSLog("FinderSync: 在主应用中尝试重新创建书签")
                if recreateBookmark(for: folderURL) {
                    // 重新尝试恢复访问
                    return checkAndRestoreAccess(for: folderURL)
                }
                #endif
            }
            
            return false
        }
    }
    
    // 请求主应用进行指定文件夹的授权
    #if FINDER_SYNC
    func requestAuthorizationFromMainApp(for folderURL: URL, completion: @escaping () -> Void = { }) {
        // 创建一个唯一的通知标识符 - 使用 UUID
        let notificationName = UUID().uuidString
        
        // 设置通知观察者
        let center = DistributedNotificationCenter.default()
        
        // 先创建观察者变量
        var observer: NSObjectProtocol?
        
        // 然后在闭包中使用它
        observer = center.addObserver(forName: NSNotification.Name(notificationName), 
                                     object: nil, 
                                     queue: .main) { notification in
            // 授权完成后的处理
            if let observer = observer {
                center.removeObserver(observer)
            }
            
            // 检查授权结果
            let success = true// notification.userInfo?["success"] as? Bool ?? false
            if success {
                print("授权成功：\(folderURL.path)")
                // 调用完成回调
                completion()
            } else {
                print("授权失败或被拒绝：\(folderURL.path)")
            }

        }
        
        // 启动主应用并请求授权
        FinderSync.ensureMainAppRunning(withCommand: .requestAuthorization, urls: [folderURL], notificationName: notificationName)
    }
    #else
    private func requestAuthorizationFromMainApp(for folderURL: URL, completion: @escaping (Bool) -> Void = { _ in }) {
        // 在主应用中不需要实现此方法
        completion(false)
    }
    #endif

    
    // 停止访问指定文件夹的资源
    func stopAccessing(for folderURL: URL) {
        NSLog("FinderSync: 尝试停止访问 \(folderURL.path) 的安全作用域资源")
        
        let key = bookmarkKey(for: folderURL)
        guard let bookmarkData = sharedDefaults.data(forKey: key) else {
            NSLog("FinderSync: 未找到书签数据，无法停止访问")
            return
        }
        
        do {
            var isStale = false
            let url = try URL(
                resolvingBookmarkData: bookmarkData,
                options: .withSecurityScope,
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            
            NSLog("FinderSync: 停止访问安全作用域资源")
            url.stopAccessingSecurityScopedResource()
        } catch {
            NSLog("FinderSync: 停止访问资源失败：\(error)")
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
    
#if FINDER_SYNC
    /// 封装文件系统授权和访问的方法（适用于 FinderSync 扩展）
    /// - Parameters:
    ///   - url: 需要访问的文件或文件夹URL
    ///   - operation: 在获得权限后执行的操作闭包
    ///   - completion: 完成回调，返回操作是否成功
    func performWithFileAccess<T>(for url: URL, 
                                operation: @escaping () throws -> T, 
                                completion: @escaping (Result<T, Error>) -> Void) {
        // 获取文件所在的文件夹URL
        let folderURL = url.hasDirectoryPath ? url : url.deletingLastPathComponent()
        
        NSLog("FinderSync: 尝试访问文件: \(url.path)")
        
        // 检查是否已有权限
        if checkPermission(for: url) {
            NSLog("FinderSync: 已有权限访问文件: \(url.path)")
            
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
            NSLog("FinderSync: 没有权限访问文件: \(url.path)，需要请求授权")
            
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
                        
                        // 用户已授权，尝试访问文件
                        NSLog("FinderSync: 用户已授权，尝试访问文件")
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
    
    // 重新创建指定URL的书签
    func recreateBookmark(for url: URL) -> Bool {
        NSLog("FinderSync: 尝试重新创建书签，URL: \(url.path)")
        
        let key = bookmarkKey(for: url)
        
        // 先删除旧的书签
        NSLog("FinderSync: 删除旧书签，键: \(key)")
        sharedDefaults.removeObject(forKey: key)
        
        // 创建新的书签
        do {
            NSLog("FinderSync: 创建新书签")
            let bookmarkData = try url.bookmarkData(
                options: .withSecurityScope,
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            
            // 保存新书签
            saveAccess(for: url, bookmarkData: bookmarkData)
            NSLog("FinderSync: 成功重新创建书签: \(key)")
            return true
        } catch {
            NSLog("FinderSync: 创建书签失败: \(error)")
            return false
        }
    }
    
}
