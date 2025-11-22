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
    //#if FINDER_SYNC
    private let extensionDefaults = UserDefaults.standard
    //#endif
    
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
    
    // 重构后的权限检查方法，增加 keepAccess 参数
    func checkPermission(for url: URL, keepAccess: Bool = false, recursiveCheck: Bool = false) -> Bool {
        NSLog("🔍 检查权限: \(url.path)")
        NSLog("参数: keepAccess = \(keepAccess), recursiveCheck = \(recursiveCheck)")
        
        // 首先检查文件系统权限
        let manager = FileManager.default
        let hasFileSystemPermission = manager.isWritableFile(atPath: url.path) && manager.isReadableFile(atPath: url.path)
        NSLog("文件系统权限检查结果: \(hasFileSystemPermission)")
        
        if hasFileSystemPermission {
            NSLog("✅ 已有文件系统权限")
            return true
        }
        
        // 如果是文件，则获取其所在目录；如果是目录，则直接使用该目录
        let folderURL = url.hasDirectoryPath ? url : url.deletingLastPathComponent()
        NSLog("检查目录权限: \(folderURL.path)")
        
        #if FINDER_SYNC
        // 在 FinderSync 扩展中，首先尝试使用自己的安全作用域书签
        NSLog("在 FinderSync 扩展中检查权限")
        let securityKey = securityBookmarkKey(for: folderURL)
        
        if let bookmarkData = extensionDefaults.data(forKey: securityKey) {
            NSLog("找到安全作用域书签")
            do {
                var isStale = false
                let resolvedURL = try URL(
                    resolvingBookmarkData: bookmarkData,
                    options: .withSecurityScope,
                    relativeTo: nil,
                    bookmarkDataIsStale: &isStale
                )
                
                NSLog("解析书签成功，URL: \(resolvedURL.path), isStale: \(isStale)")
                
                if isStale {
                    NSLog("书签已过期，需要重新创建")
                    extensionDefaults.removeObject(forKey: securityKey)
                    return createSecurityBookmarkFromMinimal(for: folderURL) && 
                           checkPermission(for: url, keepAccess: keepAccess, recursiveCheck: recursiveCheck)
                }
                
                // 尝试访问安全作用域
                if resolvedURL.startAccessingSecurityScopedResource() {
                    NSLog("成功开始访问安全作用域资源")
                    
                    // 检查文件系统权限
                    let hasPermission = manager.isWritableFile(atPath: url.path) && 
                                       manager.isReadableFile(atPath: url.path)
                    
                    // 根据 keepAccess 参数决定是否保持访问状态
                    if !keepAccess {
                        NSLog("仅检查权限，停止访问安全作用域资源")
                        resolvedURL.stopAccessingSecurityScopedResource()
                    } else {
                        NSLog("保持安全作用域资源访问状态")
                    }
                    
                    NSLog("文件系统权限检查结果: \(hasPermission)")
                    return hasPermission
                } else {
                    NSLog("无法开始访问安全作用域资源")
                }
            } catch let error as NSError {
                NSLog("解析书签失败: \(error.domain), 错误码: \(error.code)")
                
                // 如果是格式错误，尝试从普通书签创建安全作用域书签
                if error.domain == NSCocoaErrorDomain && error.code == 259 {
                    NSLog("检测到书签格式错误，尝试从普通书签创建")
                    extensionDefaults.removeObject(forKey: securityKey)
                    return createSecurityBookmarkFromMinimal(for: folderURL) && 
                           checkPermission(for: url, keepAccess: keepAccess, recursiveCheck: recursiveCheck)
                }
            }
        } else {
            // 如果没有找到安全作用域书签，尝试从普通书签创建
            NSLog("未找到扩展自己的安全作用域书签，尝试从普通书签创建")
            return createSecurityBookmarkFromMinimal(for: folderURL) && 
                   checkPermission(for: url, keepAccess: keepAccess, recursiveCheck: recursiveCheck)
        }
        #else
        // 在主应用中，使用常规方法检查权限
        let key = minimalBookmarkKey(for: folderURL)
        if let bookmarkData = sharedDefaults.data(forKey: key) {
            NSLog("找到普通书签")
            do {
                var isStale = false
                let resolvedURL = try URL(
                    resolvingBookmarkData: bookmarkData,
                    options: keepAccess ? .withSecurityScope : [],
                    relativeTo: nil,
                    bookmarkDataIsStale: &isStale
                )
                
                if isStale {
                    NSLog("主应用: 书签已过期")
                    return false
                }
                
                // 如果需要保持访问状态，尝试开始访问安全作用域资源
                if keepAccess {
                    let success = resolvedURL.startAccessingSecurityScopedResource()
                    if !success {
                        NSLog("主应用: 无法开始访问安全作用域资源")
                        return false
                    }
                }
                
                
                // 检查文件系统权限
                return manager.isWritableFile(atPath: url.path) && 
                       manager.isReadableFile(atPath: url.path)
            } catch {
                NSLog("主应用: 解析书签失败: \(error)")
                return false
            }
        } else {
            NSLog("主应用: 未找到书签数据")
            return false
        }
        #endif
        
        // 如果当前目录没有权限，且允许递归检查，则尝试检查父目录
        if !recursiveCheck && folderURL.path != "/" && folderURL.pathComponents.count > 1 {
            NSLog("🔄 开始递归检查父目录")
            let parentURL = folderURL.deletingLastPathComponent()
            NSLog("检查父目录: \(parentURL.path)")
            
            if checkPermission(for: parentURL, keepAccess: keepAccess, recursiveCheck: true) {
                NSLog("父目录有权限，重新检查当前目录")
                // 如果父目录有权限，再次检查当前目录
                let hasPermission = manager.isWritableFile(atPath: url.path) && manager.isReadableFile(atPath: url.path)
                NSLog("当前目录权限重新检查结果: \(hasPermission)")
                return hasPermission
            }
        }
        
        NSLog("❌ 权限检查失败")
        return false
    }
    
//    #if FINDER_SYNC
    // 从普通书签创建安全作用域书签
    private func createSecurityBookmarkFromMinimal(for folderURL: URL) -> Bool {
        NSLog("尝试从普通书签创建安全作用域书签: \(folderURL.path)")
        
        // 查找普通书签
        let minimalKey = minimalBookmarkKey(for: folderURL)
        guard let minimalBookmarkData = sharedDefaults.data(forKey: minimalKey) else {
            NSLog("未找到普通书签，无法创建安全作用域书签")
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
            
            NSLog("成功解析普通书签: \(resolvedURL.path)")
            
            // 创建安全作用域书签
            let securityBookmarkData = try resolvedURL.bookmarkData(
                options: .withSecurityScope,
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            
            NSLog("成功创建安全作用域书签")
            
            // 保存到扩展自己的 UserDefaults
            let securityKey = securityBookmarkKey(for: folderURL)
            extensionDefaults.set(securityBookmarkData, forKey: securityKey)
            
            // 验证新创建的书签
            return verifySecurityBookmark(for: folderURL)
        } catch {
            NSLog("创建安全作用域书签失败: \(error)")
            return false
        }
    }
    
    // 验证安全作用域书签
    private func verifySecurityBookmark(for folderURL: URL) -> Bool {
        NSLog("验证安全作用域书签: \(folderURL.path)")
        
        let securityKey = securityBookmarkKey(for: folderURL)
        guard let bookmarkData = extensionDefaults.data(forKey: securityKey) else {
            NSLog("未找到安全作用域书签")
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
            
            NSLog("解析安全作用域书签成功: \(resolvedURL.path)")
            
            // 尝试访问安全作用域
            let success = resolvedURL.startAccessingSecurityScopedResource()
            
            if success {
                NSLog("成功访问安全作用域资源")
                resolvedURL.stopAccessingSecurityScopedResource()
            } else {
                NSLog("无法访问安全作用域资源")
            }
            
            return success
        } catch {
            NSLog("验证安全作用域书签失败: \(error)")
            return false
        }
    }
//    #endif
    
    // 使用重构后的 checkPermission 方法实现 checkAndRestoreAccess
    func checkAndRestoreAccess(for url: URL) -> Bool {
        NSLog("检查并尝试恢复对 \(url.path) 的访问权限")
        return checkPermission(for: url, keepAccess: true)
    }
    
    // 停止访问资源
    func stopAccessing(for folderURL: URL) {
        NSLog("停止访问资源: \(folderURL.path)")
        
        #if FINDER_SYNC
        // 在 FinderSync 扩展中，使用自己的安全作用域书签
        let securityKey = securityBookmarkKey(for: folderURL)
        
        guard let bookmarkData = extensionDefaults.data(forKey: securityKey) else {
            NSLog("未找到安全作用域书签，无法停止访问")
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
            
            NSLog("停止访问安全作用域资源")
            resolvedURL.stopAccessingSecurityScopedResource()
        } catch {
            NSLog("停止访问资源失败: \(error)")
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
    func saveAccess(for folderURL: URL, bookmarkData: Data) throws {
        #if FINDER_SYNC
        // 在 FinderSync 扩展中，不应该直接调用此方法
        let error = NSError(domain: "AuthorizationError",
                          code: 2001,
                          userInfo: [NSLocalizedDescriptionKey: "FinderSync 扩展不应直接保存书签"])
        throw error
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
            sharedDefaults.synchronize()
            
            // 验证保存是否成功
            Thread.sleep(forTimeInterval: 0.01)
            
            if let savedData = sharedDefaults.data(forKey: key) {
                if savedData.count != minimalBookmarkData.count {
                    NSLog("警告: 保存的数据大小不匹配")
                }
            } else {
                // 如果验证失败，再尝试一次同步
                sharedDefaults.synchronize()
                
                // 再次验证
                if let retryData = sharedDefaults.data(forKey: key) {
                    // 重试成功
                } else {
                    let error = NSError(domain: "AuthorizationError",
                                      code: 2002,
                                      userInfo: [NSLocalizedDescriptionKey: "无法保存普通书签到 App Group，验证失败"])
                    throw error
                }
            }
            
            // 同时保存安全作用域书签供主应用使用
            let securityKey = securityBookmarkKey(for: folderURL)
            UserDefaults.standard.set(bookmarkData, forKey: securityKey)
            UserDefaults.standard.synchronize()
            
            // 验证保存是否成功
            Thread.sleep(forTimeInterval: 0.01)
            
            if let savedSecurityData = UserDefaults.standard.data(forKey: securityKey) {
                if savedSecurityData.count != bookmarkData.count {
                    NSLog("警告: 保存的数据大小不匹配")
                }
            } else {
                // 如果验证失败，再尝试一次同步
                UserDefaults.standard.synchronize()
                
                // 再次验证
                if let retryData = UserDefaults.standard.data(forKey: securityKey) {
                    // 重试成功
                } else {
                    let error = NSError(domain: "AuthorizationError",
                                      code: 2003,
                                      userInfo: [NSLocalizedDescriptionKey: "无法保存安全作用域书签到 UserDefaults，验证失败"])
                    throw error
                }
            }
        } catch let error as NSError {
            throw error
        } catch {
            let nsError = NSError(domain: "AuthorizationError",
                                code: 2004,
                                userInfo: [NSLocalizedDescriptionKey: "保存书签时发生未知错误: \(error.localizedDescription)"])
            throw nsError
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
    
//#if FINDER_SYNC
    // 安全地执行需要文件访问权限的操作
    func withSecureAccess<T>(for url: URL, operation: @escaping () throws -> T, completion: @escaping (Result<T, Error>) -> Void) {
        
        #if STANDALONE
        do {
            let result = try operation()
            completion(.success(result))
        } catch {
            completion(.failure(error))
        }
        return
        #endif
        
        // 如果是文件，则获取其所在目录；如果是目录，则直接使用该目录
        let folderURL = url.hasDirectoryPath ? url : url.deletingLastPathComponent()
        
        // 如果已有直接权限，直接执行操作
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
        
        // 在 FinderSync 扩展中处理
        let securityKey = securityBookmarkKey(for: folderURL)
        
        // 尝试使用现有书签
        if let bookmarkData = extensionDefaults.data(forKey: securityKey) {
            do {
                var isStale = false
                let resolvedURL = try URL(
                    resolvingBookmarkData: bookmarkData,
                    options: .withSecurityScope,
                    relativeTo: nil,
                    bookmarkDataIsStale: &isStale
                )
                
                if isStale {
                    // 书签过期，尝试重新创建
                    extensionDefaults.removeObject(forKey: securityKey)
                    if createSecurityBookmarkFromMinimal(for: folderURL) {
                        // 递归调用自身，使用新创建的书签
                        withSecureAccess(for: url, operation: operation, completion: completion)
                    } else {
                        // 无法创建新书签，请求用户授权
                        requestUserAuthorization(for: url, operation: operation, completion: completion)
                    }
                    return
                }
                
                // 尝试开始访问安全作用域资源
                if resolvedURL.startAccessingSecurityScopedResource() {
                    do {
                        // 执行操作
                        let result = try operation()
                        // 操作完成后停止访问
                        resolvedURL.stopAccessingSecurityScopedResource()
                        // 返回结果
                        completion(.success(result))
                    } catch {
                        // 确保在出错时也停止访问
                        resolvedURL.stopAccessingSecurityScopedResource()
                        completion(.failure(error))
                    }
                } else {
                    // 无法开始访问，尝试重新创建书签
                    extensionDefaults.removeObject(forKey: securityKey)
                    if createSecurityBookmarkFromMinimal(for: folderURL) {
                        // 递归调用自身，使用新创建的书签
                        withSecureAccess(for: url, operation: operation, completion: completion)
                    } else {
                        // 无法创建新书签，请求用户授权
                        requestUserAuthorization(for: url, operation: operation, completion: completion)
                    }
                }
            } catch {
                // 解析书签失败，尝试重新创建
                extensionDefaults.removeObject(forKey: securityKey)
                if createSecurityBookmarkFromMinimal(for: folderURL) {
                    // 递归调用自身，使用新创建的书签
                    withSecureAccess(for: url, operation: operation, completion: completion)
                } else {
                    // 无法创建新书签，请求用户授权
                    requestUserAuthorization(for: url, operation: operation, completion: completion)
                }
            }
        } else {
            // 如果当前目录没有书签，尝试查找有权限的父目录
            if let accessibleParent = findAccessibleParentDirectory(for: folderURL) {
                NSLog("找到有权限的父目录: \(accessibleParent.path)")
                
                // 使用父目录的权限执行操作
                let parentSecurityKey = securityBookmarkKey(for: accessibleParent)
                
                if let parentBookmarkData = extensionDefaults.data(forKey: parentSecurityKey) {
                    do {
                        var isStale = false
                        let resolvedURL = try URL(
                            resolvingBookmarkData: parentBookmarkData,
                            options: .withSecurityScope,
                            relativeTo: nil,
                            bookmarkDataIsStale: &isStale
                        )
                        
                        if isStale {
                            // 书签过期，尝试重新创建
                            extensionDefaults.removeObject(forKey: parentSecurityKey)
                            if createSecurityBookmarkFromMinimal(for: accessibleParent) {
                                // 递归调用自身，使用新创建的书签
                                withSecureAccess(for: url, operation: operation, completion: completion)
                            } else {
                                // 无法创建新书签，请求用户授权
                                requestUserAuthorization(for: url, operation: operation, completion: completion)
                            }
                            return
                        }
                        
                        // 尝试开始访问安全作用域资源
                        if resolvedURL.startAccessingSecurityScopedResource() {
                            do {
                                // 执行操作
                                let result = try operation()
                                // 操作完成后停止访问
                                resolvedURL.stopAccessingSecurityScopedResource()
                                // 返回结果
                                completion(.success(result))
                            } catch {
                                // 确保在出错时也停止访问
                                resolvedURL.stopAccessingSecurityScopedResource()
                                completion(.failure(error))
                            }
                        } else {
                            // 无法开始访问，尝试重新创建书签
                            extensionDefaults.removeObject(forKey: parentSecurityKey)
                            if createSecurityBookmarkFromMinimal(for: accessibleParent) {
                                // 递归调用自身，使用新创建的书签
                                withSecureAccess(for: url, operation: operation, completion: completion)
                            } else {
                                // 无法创建新书签，请求用户授权
                                requestUserAuthorization(for: url, operation: operation, completion: completion)
                            }
                        }
                    } catch {
                        // 解析书签失败，尝试重新创建
                        extensionDefaults.removeObject(forKey: parentSecurityKey)
                        if createSecurityBookmarkFromMinimal(for: accessibleParent) {
                            // 递归调用自身，使用新创建的书签
                            withSecureAccess(for: url, operation: operation, completion: completion)
                        } else {
                            // 无法创建新书签，请求用户授权
                            requestUserAuthorization(for: url, operation: operation, completion: completion)
                        }
                    }
                } else {
                    // 没有找到父目录的书签，尝试创建
                    if createSecurityBookmarkFromMinimal(for: accessibleParent) {
                        // 递归调用自身，使用新创建的书签
                        withSecureAccess(for: url, operation: operation, completion: completion)
                    } else {
                        // 无法创建书签，请求用户授权
                        requestUserAuthorization(for: url, operation: operation, completion: completion)
                    }
                }
            } else {
                // 没有找到有权限的父目录，尝试创建当前目录的书签
                if createSecurityBookmarkFromMinimal(for: folderURL) {
                    // 递归调用自身，使用新创建的书签
                    withSecureAccess(for: url, operation: operation, completion: completion)
                } else {
                    // 无法创建书签，请求用户授权
                    requestUserAuthorization(for: url, operation: operation, completion: completion)
                }
            }
        }
    }
    
    // 请求用户授权（仅在 FinderSync 扩展中使用）
    private func requestUserAuthorization<T>(for url: URL, operation: @escaping () throws -> T, completion: @escaping (Result<T, Error>) -> Void) {
        // 生成唯一的通知名称
        let notificationName = "com.macgo.rightclicks.authorization.\(UUID().uuidString)"
        NSLog("🔔 开始请求用户授权")
        NSLog("📝 请求路径: \(url.path)")
        NSLog("🏷 通知名称: \(notificationName)")
        
        // 设置通知观察者
        let center = DistributedNotificationCenter.default()
        NSLog("⚡️ 设置分布式通知观察者")
        
        // 创建观察者变量
        var observer: NSObjectProtocol?
        observer = center.addObserver(forName: NSNotification.Name(notificationName),
            object: nil,
            queue: .main) { [weak self] notification in
            guard let self = self else {
                NSLog("❌ self 已被释放")
                return
            }
            
            NSLog("📨 收到授权响应通知")
            NSLog("📦 通知详情: \(notification)")
            
            // 移除观察者
            if let observer = observer {
                center.removeObserver(observer)
                NSLog("🗑 已移除通知观察者")
            }
            
            // 从 AppGroup 获取授权结果和实际授权的路径
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                NSLog("📱 成功访问 AppGroup UserDefaults")
                
                let success = sharedDefaults.bool(forKey: "AuthResult_\(notificationName)")
                NSLog("🎯 授权结果: \(success)")
                
                // 获取用户实际授权的路径
                if let actualAuthPath = sharedDefaults.string(forKey: "AuthPath_\(notificationName)") {
                    NSLog("📍 获取到授权路径: \(actualAuthPath)")
                    
                    // 创建 URL 对象
                    let actualAuthURL: URL
                    if actualAuthPath.hasPrefix("file://") {
                        actualAuthURL = URL(string: actualAuthPath)!
                        NSLog("🔗 使用 URL(string:) 创建 URL: \(actualAuthURL.path)")
                    } else if actualAuthPath.hasPrefix("/") {
                        actualAuthURL = URL(fileURLWithPath: actualAuthPath)
                        NSLog("🔗 使用绝对路径创建 URL: \(actualAuthURL.path)")
                    } else {
                        actualAuthURL = URL(fileURLWithPath: "/\(actualAuthPath)")
                        NSLog("🔗 使用添加根路径创建 URL: \(actualAuthURL.path)")
                    }
                    
                    // 清理临时键
                    sharedDefaults.removeObject(forKey: "AuthResult_\(notificationName)")
                    sharedDefaults.removeObject(forKey: "AuthPath_\(notificationName)")
                    NSLog("🧹 清理临时存储的授权信息")
                    
                    if success {
                        NSLog("✅ 用户授权成功")
                        NSLog("📂 授权路径: \(actualAuthURL.path)")
                        
                        // 检查实际授权的路径是否包含我们需要的路径
                        let containsPath = self.isURL(actualAuthURL, containsURL: url)
                        NSLog("🔍 检查路径包含关系: \(containsPath)")
                        NSLog("父路径: \(actualAuthURL.path)")
                        NSLog("子路径: \(url.path)")
                        
                        if containsPath {
                            NSLog("✅ 授权路径包含请求路径")
                            
                            // 确保为授权的目录创建安全作用域书签
                            let folderURL = actualAuthURL.hasDirectoryPath ? actualAuthURL : actualAuthURL.deletingLastPathComponent()
                            NSLog("📁 准备创建书签的目录: \(folderURL.path)")
                            
                            // 尝试从共享的普通书签创建安全作用域书签
                            if self.createSecurityBookmarkFromMinimal(for: folderURL) {
                                NSLog("✅ 成功创建安全作用域书签")
                                
                                // 等待一小段时间，确保书签生效
                                NSLog("⏳ 等待 0.5 秒确保书签生效")
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                    NSLog("🔄 重新尝试访问操作")
                                    self.withSecureAccess(for: url, operation: operation, completion: completion)
                                }
                            } else {
                                NSLog("❌ 无法创建安全作用域书签")
                                completion(.failure(NSError(domain: "AuthorizationError",
                                                          code: 5,
                                                          userInfo: [NSLocalizedDescriptionKey: "无法创建安全作用域书签"])))
                            }
                        } else {
                            NSLog("❌ 授权路径不包含请求路径")
                            completion(.failure(NSError(domain: "AuthorizationError",
                                                      code: 2,
                                                      userInfo: [NSLocalizedDescriptionKey: "授权的路径与请求的路径不匹配"])))
                        }
                    } else {
                        NSLog("❌ 用户取消了授权")
                        completion(.failure(NSError(domain: "AuthorizationError",
                                                  code: 1,
                                                  userInfo: [NSLocalizedDescriptionKey: "用户取消了授权"])))
                    }
                } else {
                    NSLog("❌ 无法获取授权路径")
                    completion(.failure(NSError(domain: "AuthorizationError",
                                              code: 3,
                                              userInfo: [NSLocalizedDescriptionKey: "无法获取授权路径"])))
                }
            } else {
                NSLog("❌ 无法访问 AppGroup UserDefaults")
                completion(.failure(NSError(domain: "AuthorizationError",
                                          code: 1, 
                                          userInfo: [NSLocalizedDescriptionKey: "无法访问共享用户默认值"])))
            }
        }
        
        // 启动主应用并请求授权
        NSLog("🚀 启动主应用并请求授权")
        NSLog("📝 请求路径: \(url.path)")
        NSLog("🏷 通知名称: \(notificationName)")
        // 通过共享的 ensureMainAppRunning 触发主应用显示授权面板（FinderSync 环境使用 URL Scheme）
        SharedMenuBuilder.ensureMainAppRunning(withCommand: .requestAuthorization, urls: [url], notificationName: notificationName)
    }
    
    // 改进的 isURL 方法，更可靠地检查路径包含关系
    private func isURL(_ parentURL: URL, containsURL childURL: URL) -> Bool {
        // 确保两个URL都是文件URL
        guard parentURL.isFileURL && childURL.isFileURL else {
            return false
        }
        
        // 获取标准化的路径
        let parentPath = parentURL.standardized.path
        let childPath = childURL.standardized.path
        
        // 如果父路径是根目录，它包含所有路径
        if parentPath == "/" {
            return true
        }
        
        // 确保父路径以斜杠结尾，以避免部分匹配
        // 例如：/Users/name 不应该匹配 /Users/name2
        let normalizedParentPath = parentPath.hasSuffix("/") ? parentPath : parentPath + "/"
        let normalizedChildPath = childPath.hasSuffix("/") ? childPath : childPath + "/"
        
        // 检查子路径是否以父路径开头，或者两个路径完全相同
        return normalizedChildPath.hasPrefix(normalizedParentPath) || normalizedChildPath == parentPath
    }
//#endif
    
    // 添加一个递归检查父目录权限的方法
    private func findAccessibleParentDirectory(for url: URL) -> URL? {
        NSLog("=== 开始递归检查目录权限 ===")
        NSLog("检查目录: \(url.path)")
        
        // 检查当前目录是否有权限
        let hasPermission = checkPermission(for: url)
        NSLog("当前目录权限检查结果: \(hasPermission)")
        
        if hasPermission {
            NSLog("✅ 找到有权限的目录: \(url.path)")
            return url
        }
        
        // 如果已经到达根目录，则返回 nil
        if url.path == "/" || url.pathComponents.count <= 1 {
            NSLog("❌ 已到达根目录，未找到有权限的父目录")
            return nil
        }
        
        // 递归检查父目录
        let parentURL = url.deletingLastPathComponent()
        NSLog("👆 向上检查父目录: \(parentURL.path)")
        
        // 打印目录层级结构
        let level = url.pathComponents.count
        let indent = String(repeating: "  ", count: level)
        NSLog("\(indent)当前层级: \(level), 路径: \(url.path)")
        
        let result = findAccessibleParentDirectory(for: parentURL)
        
        if let foundURL = result {
            NSLog("⭐️ 在父目录中找到有权限的目录: \(foundURL.path)")
        } else {
            NSLog("❌ 在父目录中未找到有权限的目录")
        }
        
        return result
    }
}
