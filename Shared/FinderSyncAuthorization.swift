//
//  FinderSyncAuthorization.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/3/26.
//


import Cocoa
import OSLog

class FinderSyncAuthorization {
    static let shared = FinderSyncAuthorization()
    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.MacGo.RightClicks", category: "FinderSyncAuthorization")
    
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
        Self.logger.error("🧩 参数: keepAccess = \(keepAccess), recursiveCheck = \(recursiveCheck)")
        
        // 首先检查文件系统权限
        let manager = FileManager.default
        let hasFileSystemPermission = manager.isWritableFile(atPath: url.path) && manager.isReadableFile(atPath: url.path)
        Self.logger.error("🧩 文件系统权限检查结果: \(hasFileSystemPermission), 路径: \(url.path)")
        
        if hasFileSystemPermission {
            Self.logger.error("🧩 ✅ 已有文件系统权限")
            return true
        }
        
        // 如果是文件，则获取其所在目录；如果是目录，则直接使用该目录
        let folderURL = url.hasDirectoryPath ? url : url.deletingLastPathComponent()
        Self.logger.error("🧩 检查目录权限: \(folderURL.path)")
        
        #if FINDER_SYNC
        // 在 FinderSync 扩展中，首先尝试使用自己的安全作用域书签
        Self.logger.error("🧩 在 FinderSync 扩展中检查权限")
        let securityKey = securityBookmarkKey(for: folderURL)
        
        if let bookmarkData = extensionDefaults.data(forKey: securityKey) {
            Self.logger.error("🧩 找到安全作用域书签")
            do {
                var isStale = false
                let resolvedURL = try URL(
                    resolvingBookmarkData: bookmarkData,
                    options: .withSecurityScope,
                    relativeTo: nil,
                    bookmarkDataIsStale: &isStale
                )
                
                Self.logger.error("🧩 解析书签成功，URL: \(resolvedURL.path), isStale: \(isStale)")
                
                if isStale {
                    Self.logger.error("🧩 书签已过期，需要重新创建")
                    extensionDefaults.removeObject(forKey: securityKey)
                    return createSecurityBookmarkFromMinimal(for: folderURL) && 
                           checkPermission(for: url, keepAccess: keepAccess, recursiveCheck: recursiveCheck)
                }
                
                // 尝试访问安全作用域
                if resolvedURL.startAccessingSecurityScopedResource() {
                    Self.logger.error("🧩 成功开始访问安全作用域资源")
                    
                    // 检查文件系统权限
                    let hasPermission = manager.isWritableFile(atPath: url.path) && 
                                       manager.isReadableFile(atPath: url.path)
                    
                    // 根据 keepAccess 参数决定是否保持访问状态
                    if !keepAccess {
                        Self.logger.error("🧩 仅检查权限，停止访问安全作用域资源")
                        resolvedURL.stopAccessingSecurityScopedResource()
                    } else {
                        Self.logger.error("🧩 保持安全作用域资源访问状态")
                    }
                    
                    Self.logger.error("🧩 文件系统权限检查结果: \(hasPermission)")
                    return hasPermission
                } else {
                    Self.logger.error("🧩 无法开始访问安全作用域资源")
                }
            } catch let error as NSError {
                Self.logger.error("🧩 解析书签失败: \(error.domain), 错误码: \(error.code)")
                
                // 如果是格式错误，尝试从普通书签创建安全作用域书签
                if error.domain == NSCocoaErrorDomain && error.code == 259 {
                    Self.logger.error("🧩 检测到书签格式错误，尝试从普通书签创建")
                    extensionDefaults.removeObject(forKey: securityKey)
                    return createSecurityBookmarkFromMinimal(for: folderURL) && 
                           checkPermission(for: url, keepAccess: keepAccess, recursiveCheck: recursiveCheck)
                }
            }
        } else {
            // 如果没有找到安全作用域书签，尝试从普通书签创建
            Self.logger.error("🧩 未找到扩展自己的安全作用域书签，尝试从普通书签创建")
            return createSecurityBookmarkFromMinimal(for: folderURL) && 
                   checkPermission(for: url, keepAccess: keepAccess, recursiveCheck: recursiveCheck)
        }
        #else
        // 在主应用中，使用常规方法检查权限
        let key = minimalBookmarkKey(for: folderURL)
        if let bookmarkData = sharedDefaults.data(forKey: key) {
            Self.logger.error("🧩 找到普通书签")
            do {
                var isStale = false
                let resolvedURL = try URL(
                    resolvingBookmarkData: bookmarkData,
                    options: keepAccess ? .withSecurityScope : [],
                    relativeTo: nil,
                    bookmarkDataIsStale: &isStale
                )
                
                if isStale {
                    Self.logger.error("🧩 主应用: 书签已过期")
                    return false
                }
                
                // 如果需要保持访问状态，尝试开始访问安全作用域资源
                if keepAccess {
                    let success = resolvedURL.startAccessingSecurityScopedResource()
                    if !success {
                        Self.logger.error("🧩 主应用: 无法开始访问安全作用域资源")
                        return false
                    }
                }
                
                
                // 检查文件系统权限
                return manager.isWritableFile(atPath: url.path) && 
                       manager.isReadableFile(atPath: url.path)
            } catch {
                Self.logger.error("🧩 主应用: 解析书签失败: \(error.localizedDescription)")
                return false
            }
        } else {
            Self.logger.error("🧩 主应用: 未找到书签数据")
            return false
        }
        #endif
        
        // 如果当前目录没有权限，且允许递归检查，则尝试检查父目录
        if !recursiveCheck && folderURL.path != "/" && folderURL.pathComponents.count > 1 {
            let parentURL = folderURL.deletingLastPathComponent()
            Self.logger.error("🧩 检查父目录: \(parentURL.path)")
            
            if checkPermission(for: parentURL, keepAccess: keepAccess, recursiveCheck: true) {
                Self.logger.error("🧩 父目录有权限，重新检查当前目录")
                // 如果父目录有权限，再次检查当前目录
                let hasPermission = manager.isWritableFile(atPath: url.path) && manager.isReadableFile(atPath: url.path)
                Self.logger.error("🧩 当前目录权限重新检查结果: \(hasPermission)")
                return hasPermission
            }
        }
        
        Self.logger.error("🧩 ❌ 权限检查失败")
        return false
    }
    
//    #if FINDER_SYNC
    // 从普通书签创建安全作用域书签
    private func createSecurityBookmarkFromMinimal(for folderURL: URL) -> Bool {
        Self.logger.error("🧩 尝试从普通书签创建安全作用域书签: \(folderURL.path)")
        
        // 查找普通书签
        let minimalKey = minimalBookmarkKey(for: folderURL)
        guard let minimalBookmarkData = sharedDefaults.data(forKey: minimalKey) else {
            Self.logger.error("🧩 未找到普通书签，无法创建安全作用域书签")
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
            
            Self.logger.error("🧩 成功解析普通书签: \(resolvedURL.path)")
            
            // 创建安全作用域书签
            let securityBookmarkData = try resolvedURL.bookmarkData(
                options: .withSecurityScope,
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            
            Self.logger.error("🧩 成功创建安全作用域书签")
            
            // 保存到扩展自己的 UserDefaults
            let securityKey = securityBookmarkKey(for: folderURL)
            extensionDefaults.set(securityBookmarkData, forKey: securityKey)
            
            // 验证新创建的书签
            return verifySecurityBookmark(for: folderURL)
        } catch {
            Self.logger.error("🧩 创建安全作用域书签失败: \(error.localizedDescription)")
            return false
        }
    }
    
    // 验证安全作用域书签
    private func verifySecurityBookmark(for folderURL: URL) -> Bool {
        Self.logger.error("🧩 验证安全作用域书签: \(folderURL.path)")
        
        let securityKey = securityBookmarkKey(for: folderURL)
        guard let bookmarkData = extensionDefaults.data(forKey: securityKey) else {
            Self.logger.error("🧩 未找到安全作用域书签")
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
            
            Self.logger.error("🧩 解析安全作用域书签成功: \(resolvedURL.path)")
            
            // 尝试访问安全作用域
            let success = resolvedURL.startAccessingSecurityScopedResource()
            
            if success {
                Self.logger.error("🧩 成功访问安全作用域资源")
                resolvedURL.stopAccessingSecurityScopedResource()
            } else {
                Self.logger.error("🧩 无法访问安全作用域资源")
            }
            
            return success
        } catch {
            Self.logger.error("🧩 验证安全作用域书签失败: \(error.localizedDescription)")
            return false
        }
    }
//    #endif
    
    // 使用重构后的 checkPermission 方法实现 checkAndRestoreAccess
    func checkAndRestoreAccess(for url: URL) -> Bool {
        Self.logger.error("🧩 检查并尝试恢复对 \(url.path) 的访问权限")
        return checkPermission(for: url, keepAccess: true)
    }
    
    // 停止访问资源
    func stopAccessing(for folderURL: URL) {
        Self.logger.error("🧩 停止访问资源: \(folderURL.path)")
        
        #if FINDER_SYNC
        // 在 FinderSync 扩展中，使用自己的安全作用域书签
        let securityKey = securityBookmarkKey(for: folderURL)
        
        guard let bookmarkData = extensionDefaults.data(forKey: securityKey) else {
            Self.logger.error("🧩 未找到安全作用域书签，无法停止访问")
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
            
            Self.logger.error("🧩 停止访问安全作用域资源")
            resolvedURL.stopAccessingSecurityScopedResource()
        } catch {
            Self.logger.error("🧩 停止访问资源失败: \(error.localizedDescription)")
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
            Self.logger.error("🧩 主应用: 停止访问资源失败: \(error.localizedDescription)")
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
                    Self.logger.error("🧩 警告: 保存的数据大小不匹配")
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
                    Self.logger.error("🧩 警告: 保存的数据大小不匹配")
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
        Self.logger.error("🧩 移除访问权限: \(folderURL.path)")
        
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
                Self.logger.error("🧩 找到有权限的父目录: \(accessibleParent.path)")
                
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
        Self.logger.error("🧩 🔔 开始请求用户授权")
        Self.logger.error("🧩 📝 请求路径: \(url.path)")
        Self.logger.error("🧩 🏷 通知名称: \(notificationName)")
        
        // 设置通知观察者
        let center = DistributedNotificationCenter.default()
        Self.logger.error("🧩 ⚡️ 设置分布式通知观察者")
        
        // 创建观察者变量
        var observer: NSObjectProtocol?
        observer = center.addObserver(forName: NSNotification.Name(notificationName),
            object: nil,
            queue: .main) { [weak self] notification in
            guard let self = self else {
                Self.logger.error("🧩 ❌ self 已被释放")
                return
            }
            
            Self.logger.error("🧩 📨 收到授权响应通知")
            Self.logger.error("🧩 📦 通知详情: \(notification.description)")
            
            // 移除观察者
            if let observer = observer {
                center.removeObserver(observer)
                Self.logger.error("🧩 🗑 已移除通知观察者")
            }
            
            // 从 AppGroup 获取授权结果和实际授权的路径
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                Self.logger.error("🧩 📱 成功访问 AppGroup UserDefaults")
                
                let success = sharedDefaults.bool(forKey: "AuthResult_\(notificationName)")
                Self.logger.error("🧩 🎯 授权结果: \(success)")
                
                // 获取用户实际授权的路径
                if let actualAuthPath = sharedDefaults.string(forKey: "AuthPath_\(notificationName)") {
                    Self.logger.error("🧩 📍 获取到授权路径: \(actualAuthPath)")
                    
                    // 创建 URL 对象
                    let actualAuthURL: URL
                    if actualAuthPath.hasPrefix("file://") {
                        actualAuthURL = URL(string: actualAuthPath)!
                        Self.logger.error("🧩 🔗 使用 URL(string:) 创建 URL: \(actualAuthURL.path)")
                    } else if actualAuthPath.hasPrefix("/") {
                        actualAuthURL = URL(fileURLWithPath: actualAuthPath)
                        Self.logger.error("🧩 🔗 使用绝对路径创建 URL: \(actualAuthURL.path)")
                    } else {
                        actualAuthURL = URL(fileURLWithPath: "/\(actualAuthPath)")
                        Self.logger.error("🧩 🔗 使用添加根路径创建 URL: \(actualAuthURL.path)")
                    }
                    
                    // 清理临时键
                    sharedDefaults.removeObject(forKey: "AuthResult_\(notificationName)")
                    sharedDefaults.removeObject(forKey: "AuthPath_\(notificationName)")
                    Self.logger.error("🧩 🧹 清理临时存储的授权信息")
                    
                    if success {
                        Self.logger.error("🧩 ✅ 用户授权成功")
                        Self.logger.error("🧩 📂 授权路径: \(actualAuthURL.path)")
                        
                        // 检查实际授权的路径是否包含我们需要的路径
                        let containsPath = self.isURL(actualAuthURL, containsURL: url)
                        Self.logger.error("🧩 父路径: \(actualAuthURL.path)")
                        Self.logger.error("🧩 子路径: \(url.path)")
                        
                        if containsPath {
                            Self.logger.error("🧩 ✅ 授权路径包含请求路径")
                            
                            // 确保为授权的目录创建安全作用域书签
                            let folderURL = actualAuthURL.hasDirectoryPath ? actualAuthURL : actualAuthURL.deletingLastPathComponent()
                            Self.logger.error("🧩 📁 准备创建书签的目录: \(folderURL.path)")
                            
                            // 尝试从共享的普通书签创建安全作用域书签
                            if self.createSecurityBookmarkFromMinimal(for: folderURL) {
                                Self.logger.error("🧩 ✅ 成功创建安全作用域书签")
                                
                                // 等待一小段时间，确保书签生效
                                Self.logger.error("🧩 ⏳ 等待 0.5 秒确保书签生效")
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                    self.withSecureAccess(for: url, operation: operation, completion: completion)
                                }
                            } else {
                                Self.logger.error("🧩 ❌ 无法创建安全作用域书签")
                                completion(.failure(NSError(domain: "AuthorizationError",
                                                          code: 5,
                                                          userInfo: [NSLocalizedDescriptionKey: "无法创建安全作用域书签"])))
                            }
                        } else {
                            Self.logger.error("🧩 ❌ 授权路径不包含请求路径")
                            completion(.failure(NSError(domain: "AuthorizationError",
                                                      code: 2,
                                                      userInfo: [NSLocalizedDescriptionKey: "授权的路径与请求的路径不匹配"])))
                        }
                    } else {
                        Self.logger.error("🧩 ❌ 用户取消了授权")
                        completion(.failure(NSError(domain: "AuthorizationError",
                                                  code: 1,
                                                  userInfo: [NSLocalizedDescriptionKey: "用户取消了授权"])))
                    }
                } else {
                    Self.logger.error("🧩 ❌ 无法获取授权路径")
                    completion(.failure(NSError(domain: "AuthorizationError",
                                              code: 3,
                                              userInfo: [NSLocalizedDescriptionKey: "无法获取授权路径"])))
                }
            } else {
                Self.logger.error("🧩 ❌ 无法访问 AppGroup UserDefaults")
                completion(.failure(NSError(domain: "AuthorizationError",
                                          code: 1, 
                                          userInfo: [NSLocalizedDescriptionKey: "无法访问共享用户默认值"])))
            }
        }
        
        // 启动主应用并请求授权
        Self.logger.error("🧩 🚀 启动主应用并请求授权")
        Self.logger.error("🧩 📝 请求路径: \(url.path)")
        Self.logger.error("🧩 🏷 通知名称: \(notificationName)")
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
        Self.logger.error("🧩 === 开始递归检查目录权限 ===")
        Self.logger.error("🧩 检查目录: \(url.path)")
        
        // 检查当前目录是否有权限
        let hasPermission = checkPermission(for: url)
        Self.logger.error("🧩 当前目录权限检查结果: \(hasPermission)")
        
        if hasPermission {
            Self.logger.error("🧩 ✅ 找到有权限的目录: \(url.path)")
            return url
        }
        
        // 如果已经到达根目录，则返回 nil
        if url.path == "/" || url.pathComponents.count <= 1 {
            Self.logger.error("🧩 ❌ 已到达根目录，未找到有权限的父目录")
            return nil
        }
        
        // 递归检查父目录
        let parentURL = url.deletingLastPathComponent()
        Self.logger.error("🧩 👆 向上检查父目录: \(parentURL.path)")
        
        // 打印目录层级结构
        let level = url.pathComponents.count
        Self.logger.error("🧩 当前层级: \(level), 路径: \(url.path)")
        
        let result = findAccessibleParentDirectory(for: parentURL)
        
        if let foundURL = result {
            Self.logger.error("🧩 ⭐️ 在父目录中找到有权限的目录: \(foundURL.path)")
        } else {
            Self.logger.error("🧩 ❌ 在父目录中未找到有权限的目录")
        }
        
        return result
    }
}
