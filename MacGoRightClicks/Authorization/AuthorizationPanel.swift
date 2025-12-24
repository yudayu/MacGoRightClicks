//
//  AuthorizationPanel.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/3/26.
//


import Cocoa
import OSLog

class AuthorizationPanel: NSOpenPanel {
    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.MacGo.RightClicks", category: "AuthorizationPanel")
    
    private var targetURL: URL?
    var notificationName: String?
    
    convenience init(for url: URL) {
        self.init(contentRect: .zero, styleMask: .titled, backing: .buffered, defer: false)
        
        self.targetURL = url
        
        // 基础配置
        self.canChooseFiles = false
        self.canChooseDirectories = true
        self.allowsMultipleSelection = false
        self.canCreateDirectories = false
        
        // 检查是否为外接文件系统
        let pathComponents = url.pathComponents
        if pathComponents.count > 2 && pathComponents[0] == "/" && pathComponents[1] == "Volumes" {
            Self.logger.error("🧩 💾 授权面板：检测到外接文件系统路径: \(url.path)")
        } else {
            Self.logger.error("🧩 💿 授权面板：内置文件系统路径: \(url.path)")
        }
        
        // 设置初始目录为目标URL
        // 注意：NSOpenPanel 默认能够显示所有挂载的卷，包括外接磁盘
        self.directoryURL = url
        
        // 自定义标题和按钮
        self.message = NSLocalizedString("请授权 MacGO 访问您的文件夹以获得更流畅的体验", comment: "Authorization message")
        self.prompt = NSLocalizedString("授权", comment: "Authorization button prompt")
        
        // 添加自定义视图
        setupCustomView()
        
        // 确保 accessoryView 默认展开
        self.isAccessoryViewDisclosed = true
    }
    
    convenience init() {
        // 使用 getpwuid 获取真实的用户主目录，而不是沙盒容器目录
        let homeDirectoryURL: URL
        if let pw = getpwuid(getuid()) {
            let homeDir = String(cString: pw.pointee.pw_dir)
            homeDirectoryURL = URL(fileURLWithPath: homeDir)
        } else {
            // 如果无法获取，回退到 FileManager 方法
            homeDirectoryURL = FileManager.default.homeDirectoryForCurrentUser
        }
        self.init(for: homeDirectoryURL)
    }
    
    func beginAuthorization(completion: @escaping () -> Void) {
        self.begin() { [weak self] response in
            guard let self = self,
                  response == .OK,
                  let selectedURL = self.url else { return }
            
            if self.handleFolderSelection(selectedURL) == true {
                completion()
            }
        }
    }
    
    /// 请求用户授权访问指定文件夹
    /// - Parameter completion: 授权结果回调，成功为 true，失败为 false
    func requestAccess(completion: @escaping (Bool) -> Void) {
        self.begin { [weak self] response in
            guard let self = self,
                  response == .OK,
                  let selectedURL = self.url else {
                completion(false)
                return
            }
            
            let success = self.handleFolderSelection(selectedURL)
            completion(success)
        }
    }
    
    private func setupCustomView() {
        let customView = NSView()//(frame: NSRect(x: 0, y: 0, width: 450, height: 80))
        customView.translatesAutoresizingMaskIntoConstraints = false
         customView.setContentHuggingPriority(.defaultHigh, for: .vertical)
        // customView.setContentHuggingPriority(.defaultHigh, for: .horizontal)

        // 提示信息
        var tipInfo = NSLocalizedString("MacGO 无法访问此文件夹，请点击\"授权\"。为避免重复提示，建议授权用户主目录。", comment: "Tip information")
        
        // 使用 getpwuid 获取真实的用户主目录
        let homeDirectoryURL: URL
        if let pw = getpwuid(getuid()) {
            let homeDir = String(cString: pw.pointee.pw_dir)
            homeDirectoryURL = URL(fileURLWithPath: homeDir)
        } else {
            homeDirectoryURL = FileManager.default.homeDirectoryForCurrentUser
        }
        
        if self.directoryURL == URL(fileURLWithPath: "/") {
            // 根目录时，提示授权用户主目录
            tipInfo = NSLocalizedString("请点击\"授权\"以允许 MacGO 访问您的用户主目录。如需访问整个文件系统，请在系统设置中启用完整磁盘访问权限。", comment: "Root directory tip information - suggest home directory")
        } else if self.directoryURL == homeDirectoryURL {
            tipInfo = NSLocalizedString("请点击\"授权\"以允许 MacGO 访问您的用户主目录。", comment: "Home directory tip information")
        }
        let label = NSTextField(wrappingLabelWithString: tipInfo)
        label.isSelectable = false
        label.translatesAutoresizingMaskIntoConstraints = false

        // 按钮
        let acceptButton = AccentColorButton()
        acceptButton.title = NSLocalizedString("同意", comment: "Accept button title")
        acceptButton.target = self
        acceptButton.action = #selector(handleacceptClick)
        acceptButton.padding = NSEdgeInsets(top: 2, left: 12, bottom: 2, right: 12)
        acceptButton.translatesAutoresizingMaskIntoConstraints = false

        let button2 = AccentColorButton()
        button2.title = NSLocalizedString("了解更多", comment: "Learn more button title")
        button2.translatesAutoresizingMaskIntoConstraints = false
        button2.isHidden = true

        // 如果是根目录，隐藏"同意"按钮（因为会跳转到用户主目录）
        // 如果是用户主目录，也隐藏"同意"按钮（已经是最终目标）
        // 注意：homeDirectoryURL 已在上面声明，这里直接使用
        if self.directoryURL == URL(fileURLWithPath: "/") || self.directoryURL == homeDirectoryURL {
            acceptButton.isHidden = true
        }

        // 按钮横向排列
        let buttonStack = NSStackView(views: [button2, acceptButton])
        buttonStack.orientation = .horizontal
        buttonStack.spacing = 12
        buttonStack.alignment = .centerY
        buttonStack.translatesAutoresizingMaskIntoConstraints = false

        // 添加到 customView
        customView.addSubview(label)
        customView.addSubview(buttonStack)


        
        NSLayoutConstraint.activate([
            customView.heightAnchor.constraint(equalToConstant: 80),
                    // label 垂直居中，左对齐
                    label.centerYAnchor.constraint(equalTo: customView.centerYAnchor),
                    label.leadingAnchor.constraint(equalTo: customView.leadingAnchor, constant: 16),
                    // label 右边到 buttonStack 左边，间距 20
                    label.trailingAnchor.constraint(equalTo: buttonStack.leadingAnchor, constant: -20),

                    // buttonStack 垂直居中，右对齐
                    buttonStack.centerYAnchor.constraint(equalTo: customView.centerYAnchor),
                    buttonStack.trailingAnchor.constraint(equalTo: customView.trailingAnchor, constant: -16)
                ])
        label.setContentHuggingPriority(.defaultLow, for: .horizontal)
        buttonStack.setContentHuggingPriority(.defaultHigh, for: .horizontal)

        // 设置为 accessory view
        self.accessoryView = customView
    }
    
    private func handleFolderSelection(_ url: URL) -> Bool {
        var success = false
        
        // 检查是否为外接文件系统
        let pathComponents = url.pathComponents
        if pathComponents.count > 2 && pathComponents[0] == "/" && pathComponents[1] == "Volumes" {
            Self.logger.error("🧩 💾 授权面板：用户选择了外接文件系统: \(url.path)")
        } else {
            Self.logger.error("🧩 💿 授权面板：用户选择了内置文件系统: \(url.path)")
        }
        
        do {
            Self.logger.error("🧩 📝 授权面板：开始保存访问权限: \(url.path)")
            try AuthorizationManager.shared.saveAccess(for: url)
            Self.logger.error("🧩 ✅ 授权面板：成功保存访问权限: \(url.path)")
            success = true
        } catch {
            Self.logger.error("🧩 ❌ 授权面板：保存访问权限失败: \(error.localizedDescription)")
            let alert = NSAlert()
            alert.messageText = NSLocalizedString("授权失败", comment: "Authorization failure alert title")
            alert.informativeText = String(format: NSLocalizedString("无法保存文件夹访问权限：%@", comment: "Authorization failure alert message"), error.localizedDescription)
            alert.alertStyle = .warning
            alert.addButton(withTitle: NSLocalizedString("确定", comment: "OK button title"))
            alert.runModal()
        }
        
        // 发送授权完成通知
        if let notificationName = self.notificationName {
            // 将授权结果和实际授权的路径保存到 AppGroup
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                // 保存授权结果
                sharedDefaults.set(success, forKey: "AuthResult_\(notificationName)")
                
                // 保存用户实际选择的路径
                sharedDefaults.set(url.path, forKey: "AuthPath_\(notificationName)")
                
                sharedDefaults.synchronize()
            }
            
            // 发送通知
            let center = DistributedNotificationCenter.default()
            center.postNotificationName(NSNotification.Name(notificationName),
                                       object: nil,
                                       userInfo: nil,
                                       deliverImmediately: true)
        }
        
        return success
    }
    
    @objc private func handleacceptClick() {
        guard let currentURL = self.directoryURL else { return }
        
        // 改为使用用户主目录而非根目录，避免 macOS 15.7 对根目录的严格限制
        // 使用 getpwuid 获取真实的用户主目录，而不是沙盒容器目录
        let homeDirectoryURL: URL
        if let pw = getpwuid(getuid()) {
            let homeDir = String(cString: pw.pointee.pw_dir)
            homeDirectoryURL = URL(fileURLWithPath: homeDir)
        } else {
            // 如果无法获取，回退到 FileManager 方法
            homeDirectoryURL = FileManager.default.homeDirectoryForCurrentUser
        }
        
        let rootURL = URL(fileURLWithPath: "/")
        
        // 如果当前已经是根目录，不再跳转
        if currentURL == rootURL {
            return
        }
        
        // 如果当前已经是用户主目录，不再跳转
        if currentURL == homeDirectoryURL {
            return
        }
        
        self.close()
        let panel = AuthorizationPanel(for: homeDirectoryURL)
        panel.notificationName = notificationName
        panel.beginAuthorization {}
    }
}
