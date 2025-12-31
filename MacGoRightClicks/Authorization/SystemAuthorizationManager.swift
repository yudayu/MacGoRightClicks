//
//  SystemAuthorizationManager.swift
//  MacGoRightClicks
//
//  使用 Authorization Services API 显示系统权限对话框（支持 Touch ID 和密码）
//

import Cocoa
import Security
import OSLog

class SystemAuthorizationManager {
    static let shared = SystemAuthorizationManager()
    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.MacGo.RightClicks", category: "SystemAuthorizationManager")
    
    private init() {}
    
    /// 请求管理员权限（显示系统对话框，支持 Touch ID）
    /// - Parameters:
    ///   - reason: 权限请求的原因说明（会显示在对话框中）
    ///   - completion: 授权结果回调，true 表示成功，false 表示失败或取消
    func requestAdministratorAuthorization(
        reason: String = "需要管理员权限来完成此操作",
        completion: @escaping (Bool, AuthorizationRef?) -> Void
    ) {
        Self.logger.info("🔐 开始请求管理员权限")
        Self.logger.info("🔐 原因: \(reason)")
        Self.logger.info("🔐 主线程: \(Thread.isMainThread)")
        
        // AuthorizationCopyRights 必须在主线程调用
        if !Thread.isMainThread {
            DispatchQueue.main.async { [weak self] in
                self?.requestAdministratorAuthorization(reason: reason, completion: completion)
            }
            return
        }
        
        // 创建授权引用
        var authRef: AuthorizationRef?
        var status = AuthorizationCreate(nil, nil, [], &authRef)
        
        guard status == errAuthorizationSuccess, let auth = authRef else {
            let errorMsg = "无法创建授权引用，错误码: \(status) (0x\(String(status, radix: 16)))"
            Self.logger.error("❌ \(errorMsg)")
            completion(false, nil)
            return
        }
        
        Self.logger.info("✅ 授权引用创建成功")
        
        // 设置授权项 - 请求执行权限（管理员权限）
        var authItem = AuthorizationItem(
            name: kAuthorizationRightExecute,
            valueLength: 0,
            value: nil,
            flags: 0
        )
        
        var authRights = AuthorizationRights(count: 1, items: &authItem)
        
        // 创建自定义提示信息
        var promptCString = reason.cString(using: .utf8)!
        var promptItem = AuthorizationItem(
            name: kAuthorizationEnvironmentPrompt,
            valueLength: promptCString.count,
            value: &promptCString,
            flags: 0
        )
        var authEnvironment = AuthorizationEnvironment(count: 1, items: &promptItem)
        
        Self.logger.info("🔐 调用 AuthorizationCopyRights（将显示系统对话框）...")
        
        // 请求权限（这会显示系统对话框，支持 Touch ID）
        // .interactionAllowed: 允许用户交互（显示对话框）
        // .extendRights: 扩展权限（获取管理员权限）
        status = AuthorizationCopyRights(
            auth,
            &authRights,
            &authEnvironment,
            [.interactionAllowed, .extendRights],
            nil
        )
        
        let statusHex = String(status, radix: 16)
        Self.logger.info("🔐 AuthorizationCopyRights 返回状态: \(status) (0x\(statusHex))")
        
        if status == errAuthorizationSuccess {
            Self.logger.info("✅ 授权成功")
            // 注意：不要在这里释放 authRef，让调用者决定何时释放
            completion(true, auth)
        } else if status == errAuthorizationCanceled {
            Self.logger.info("⚠️ 用户取消了授权")
            AuthorizationFree(auth, [])
            completion(false, nil)
        } else {
            let errorMsg = "授权失败，错误码: \(status) (0x\(statusHex))"
            Self.logger.error("❌ \(errorMsg)")
            AuthorizationFree(auth, [])
            completion(false, nil)
        }
    }
    
    /// 释放授权引用
    /// - Parameter authRef: 要释放的授权引用
    func freeAuthorization(_ authRef: AuthorizationRef?) {
        if let auth = authRef {
            AuthorizationFree(auth, [])
            Self.logger.info("🔐 授权引用已释放")
        }
    }
    
    /// 使用授权执行需要管理员权限的 shell 命令（通过 osascript）
    /// 注意：AuthorizationExecuteWithPrivileges 已弃用，这里使用 osascript 作为替代方案
    /// - Parameters:
    ///   - shellCommand: 要执行的 shell 命令
    ///   - reason: 权限请求的原因说明
    ///   - completion: 执行结果回调
    func executeShellCommandWithAuthorization(
        shellCommand: String,
        reason: String = "需要管理员权限来执行此操作",
        completion: @escaping (Bool, String?) -> Void
    ) {
        requestAdministratorAuthorization(reason: reason) { [weak self] success, authRef in
            guard let self = self else {
                completion(false, "授权管理器已释放")
                return
            }
            
            guard success, let auth = authRef else {
                completion(false, "授权失败或用户取消")
                return
            }
            
            // 使用 osascript 执行需要管理员权限的命令
            let escapedCommand = shellCommand.replacingOccurrences(of: "\"", with: "\\\"")
            let appleScript = """
            do shell script "\(escapedCommand)" with administrator privileges
            """
            
            var error: NSDictionary?
            if let script = NSAppleScript(source: appleScript) {
                let result = script.executeAndReturnError(&error)
                
                // 释放授权引用
                self.freeAuthorization(auth)
                
                if let error = error {
                    let errorMsg = error.description
                    Self.logger.error("❌ 命令执行失败: \(errorMsg)")
                    completion(false, errorMsg)
                } else {
                    let output = result.stringValue ?? ""
                    Self.logger.info("✅ 命令执行成功")
                    completion(true, output)
                }
            } else {
                self.freeAuthorization(auth)
                completion(false, "无法创建 AppleScript")
            }
        }
    }
}

