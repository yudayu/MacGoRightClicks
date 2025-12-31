import Cocoa
import Security

/// GUI 升级助手应用
/// 使用 Authorization Services API 请求管理员权限（支持 Touch ID）
/// 执行应用升级操作

class UpdateHelperGUIApp: NSObject, NSApplicationDelegate {
    
    var window: NSWindow?
    var authRef: AuthorizationRef?
    
    // 日志收集器
    private var logs: [String] = []
    private let logQueue = DispatchQueue(label: "com.macgo.updatehelpergui.logs")
    
    override init() {
        super.init()
        addLog("========== UpdateHelperGUIApp.init() 被调用 ==========")
    }
    
    private func addLog(_ message: String) {
        let timestamp = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        let logMessage = "[\(timestamp)] \(message)"
        print("UpdateHelperGUI: \(logMessage)")
        logQueue.async { [weak self] in
            self?.logs.append(logMessage)
        }
    }
    
    private func getAllLogs() -> String {
        return logQueue.sync {
            return logs.joined(separator: "\n")
        }
    }
    
    func applicationWillFinishLaunching(_ notification: Notification) {
        addLog("========== applicationWillFinishLaunching 被调用 ==========")
    }
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        addLog("========== applicationDidFinishLaunching 被调用 ==========")
        addLog("主线程: \(Thread.isMainThread)")
        addLog("NSApp.delegate: \(String(describing: NSApp.delegate))")
        addLog("Bundle: \(Bundle.main.bundlePath)")
        addLog("Process: \(ProcessInfo.processInfo.processName)")
        
        // 确保在主线程执行
        if !Thread.isMainThread {
            DispatchQueue.main.async { [weak self] in
                self?.applicationDidFinishLaunching(notification)
            }
            return
        }
        
        // 设置应用激活策略为常规应用（显示 Dock 图标和窗口）
        NSApp.setActivationPolicy(.regular)
        
        let args = CommandLine.arguments
        print("UpdateHelperGUI: 命令行参数数量: \(args.count)")
        
        guard args.count >= 4 else {
            showError("参数错误：需要 currentAppPath, newAppPath, tempDirectory")
            NSApp.terminate(nil)
            return
        }
        
        let currentAppPath = args[1]
        let newAppPath = args[2]
        let tempDirectory = args[3]
        
        print("UpdateHelperGUI: currentAppPath=\(currentAppPath)")
        print("UpdateHelperGUI: newAppPath=\(newAppPath)")
        print("UpdateHelperGUI: tempDirectory=\(tempDirectory)")
        
        // 创建窗口（在主线程）
        createWindow()
        
        // 请求授权并执行升级
        requestAuthorizationAndUpdate(
            currentAppPath: currentAppPath,
            newAppPath: newAppPath,
            tempDirectory: tempDirectory
        )
    }
    
    func createWindow() {
        // 确保在主线程执行
        if !Thread.isMainThread {
            DispatchQueue.main.async { [weak self] in
                self?.createWindow()
            }
            return
        }
        
        addLog("开始创建窗口（主线程: \(Thread.isMainThread)）")
        
        // 创建窗口
        let windowRect = NSRect(x: 0, y: 0, width: 400, height: 200)
        window = NSWindow(
            contentRect: windowRect,
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        
        guard let window = window else {
            addLog("错误 - 窗口创建失败")
            return
        }
        
        window.title = "RightFlow 升级"
        window.center()
        window.isReleasedWhenClosed = false
        window.level = .normal
        
        // 设置应用显示名称，这样系统对话框会显示 "RightFlow 升级" 而不是应用包名
        if let bundle = Bundle.main.bundleIdentifier {
            // 通过设置进程名称来影响系统对话框显示
            ProcessInfo.processInfo.processName = "RightFlow 升级"
        }
        
        // 创建内容视图
        let contentView = NSView(frame: windowRect)
        contentView.wantsLayer = true
        contentView.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
        
        // 添加图标
        let imageView = NSImageView(frame: NSRect(x: 150, y: 120, width: 100, height: 100))
        if let appIcon = NSImage(named: "AppIcon") ?? NSImage(named: NSImage.applicationIconName) {
            imageView.image = appIcon
        }
        imageView.imageScaling = .scaleProportionallyUpOrDown
        contentView.addSubview(imageView)
        
        // 添加标题
        let titleLabel = NSTextField(labelWithString: "RightFlow 升级")
        titleLabel.font = .systemFont(ofSize: 18, weight: .semibold)
        titleLabel.frame = NSRect(x: 0, y: 80, width: 400, height: 30)
        titleLabel.alignment = .center
        contentView.addSubview(titleLabel)
        
        // 添加状态标签
        let statusLabel = NSTextField(labelWithString: "正在请求管理员权限...")
        statusLabel.font = .systemFont(ofSize: 14)
        statusLabel.frame = NSRect(x: 0, y: 50, width: 400, height: 20)
        statusLabel.alignment = .center
        statusLabel.tag = 100 // 用于后续更新
        contentView.addSubview(statusLabel)
        
        window.contentView = contentView
        
        addLog("窗口内容已设置")
        
        // 延迟一点显示窗口，确保应用完全初始化
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            guard let self = self, let window = self.window else {
                self?.addLog("错误 - 窗口不存在")
                return
            }
            
            self.addLog("显示窗口")
            window.makeKeyAndOrderFront(nil)
            window.orderFrontRegardless()
            window.makeMain()
            
            // 确保应用激活
            NSApp.activate(ignoringOtherApps: true)
            NSApp.unhide(nil)
            
            self.addLog("窗口已显示，isVisible: \(window.isVisible)")
        }
    }
    
    func updateStatus(_ message: String) {
        DispatchQueue.main.async { [weak self] in
            if let statusLabel = self?.window?.contentView?.viewWithTag(100) as? NSTextField {
                statusLabel.stringValue = message
            }
        }
    }
    
    func requestAuthorizationAndUpdate(currentAppPath: String, newAppPath: String, tempDirectory: String) {
        // 等待应用退出（在后台线程）
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            
            self.updateStatus("等待应用退出...")
            Thread.sleep(forTimeInterval: 5)
            
            // 在主线程上请求授权（AuthorizationCopyRights 必须在主线程调用）
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                
                self.updateStatus("请求管理员权限...")
                self.requestAuthorization { [weak self] success in
                    guard let self = self else { return }
                    
                    if success {
                        // 授权成功，执行升级操作
                        self.updateStatus("正在升级应用...")
                        self.performUpdateWithOsascript(
                            currentAppPath: currentAppPath,
                            newAppPath: newAppPath,
                            tempDirectory: tempDirectory
                        )
                    } else {
                        // 授权失败，显示错误
                        self.showError("授权失败：无法获取管理员权限")
                        NSApp.terminate(nil)
                    }
                }
            }
        }
    }
    
    func requestAuthorization(completion: @escaping (Bool) -> Void) {
        addLog("开始请求授权（主线程: \(Thread.isMainThread)）")
        
        // 创建授权引用
        var authRef: AuthorizationRef?
        var status = AuthorizationCreate(nil, nil, [], &authRef)
        
        guard status == errAuthorizationSuccess, let auth = authRef else {
            let errorMsg = "无法创建授权引用，错误码: \(status) (0x\(String(status, radix: 16)))"
            addLog(errorMsg)
            showError("授权失败", details: errorMsg)
            completion(false)
            return
        }
        
        self.authRef = auth
        addLog("授权引用创建成功")
        
        // 设置授权项 - 使用 nil 来请求通用管理员权限
        // 或者使用 kAuthorizationRightExecute 来请求执行权限
        var authItem = AuthorizationItem(
            name: kAuthorizationRightExecute,
            valueLength: 0,
            value: nil,
            flags: 0
        )
        
        var authRights = AuthorizationRights(count: 1, items: &authItem)
        addLog("授权项设置: kAuthorizationRightExecute")
        
        // 创建自定义提示信息
        let promptText = "RightFlow 升级需要管理员权限来完成应用更新。"
        var promptCString = promptText.cString(using: .utf8)!
        var promptItem = AuthorizationItem(
            name: kAuthorizationEnvironmentPrompt,
            valueLength: promptCString.count,
            value: &promptCString,
            flags: 0
        )
        var authEnvironment = AuthorizationEnvironment(count: 1, items: &promptItem)
        addLog("提示信息设置: \(promptText)")
        
        // 请求权限（这会显示系统对话框，支持 Touch ID）
        addLog("调用 AuthorizationCopyRights...")
        status = AuthorizationCopyRights(
            auth,
            &authRights,
            &authEnvironment,
            [.interactionAllowed, .extendRights],
            nil
        )
        
        let statusHex = String(status, radix: 16)
        addLog("AuthorizationCopyRights 返回状态: \(status) (0x\(statusHex))")
        
        if status == errAuthorizationSuccess {
            addLog("授权成功")
            AuthorizationFree(auth, [])
            self.authRef = nil
            completion(true)
        } else if status == errAuthorizationCanceled {
            addLog("用户取消了授权")
            AuthorizationFree(auth, [])
            self.authRef = nil
            showError("用户取消了授权", details: "状态码: \(status) (0x\(statusHex))")
            completion(false)
        } else {
            let errorMsg = "授权失败，错误码: \(status) (0x\(statusHex))"
            addLog(errorMsg)
            AuthorizationFree(auth, [])
            self.authRef = nil
            showError("授权失败", details: errorMsg)
            completion(false)
        }
    }
    
    func performUpdateWithOsascript(currentAppPath: String, newAppPath: String, tempDirectory: String) {
        let fileManager = FileManager.default
        let scriptPath = (tempDirectory as NSString).appendingPathComponent("update_script.sh")
        let parentPath = (currentAppPath as NSString).deletingLastPathComponent
        
        // 转义路径
        var escapedCurrentAppPath = currentAppPath
        escapedCurrentAppPath = escapedCurrentAppPath.replacingOccurrences(of: "\\", with: "\\\\")
        escapedCurrentAppPath = escapedCurrentAppPath.replacingOccurrences(of: "\"", with: "\\\"")
        
        var escapedNewAppPath = newAppPath
        escapedNewAppPath = escapedNewAppPath.replacingOccurrences(of: "\\", with: "\\\\")
        escapedNewAppPath = escapedNewAppPath.replacingOccurrences(of: "\"", with: "\\\"")
        
        var escapedParentPath = parentPath
        escapedParentPath = escapedParentPath.replacingOccurrences(of: "\\", with: "\\\\")
        escapedParentPath = escapedParentPath.replacingOccurrences(of: "\"", with: "\\\"")
        
        let escapedTempDirectory = tempDirectory.replacingOccurrences(of: "\"", with: "\\\"")
        
        // 创建升级脚本
        let script = """
        #!/bin/bash
        set -e
        
        # 删除旧应用
        osascript -e 'do shell script "rm -rf \\"\(escapedCurrentAppPath)\\"" with administrator privileges'
        
        # 等待删除完成
        sleep 2
        
        # 复制新应用
        osascript -e 'do shell script "cp -R \\"\(escapedNewAppPath)\\" \\"\(escapedParentPath)\\"" with administrator privileges'
        
        # 清理临时文件
        rm -rf "\(escapedTempDirectory)"
        
        # 启动新应用
        open "\(currentAppPath)"
        """
        
        do {
            try script.write(toFile: scriptPath, atomically: true, encoding: .utf8)
            try fileManager.setAttributes([.posixPermissions: 0o755], ofItemAtPath: scriptPath)
            
            // 执行脚本
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/bin/env")
            task.arguments = ["bash", scriptPath]
            try task.run()
            
            DispatchQueue.main.async {
                self.updateStatus("升级完成！")
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                    NSApp.terminate(nil)
                }
            }
            
        } catch {
            DispatchQueue.main.async {
                self.showError("创建升级脚本失败: \(error.localizedDescription)")
                NSApp.terminate(nil)
            }
        }
    }
    
    func showError(_ message: String, details: String? = nil) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            let alert = NSAlert()
            alert.messageText = "升级失败"
            
            // 构建详细信息文本
            var informativeText = message
            if let details = details {
                informativeText += "\n\n详细信息:\n\(details)"
            }
            
            // 添加所有日志
            let allLogs = self.getAllLogs()
            if !allLogs.isEmpty {
                informativeText += "\n\n调试日志:\n\(allLogs)"
            }
            
            alert.informativeText = informativeText
            alert.alertStyle = .warning
            alert.addButton(withTitle: "确定")
            
            // 如果日志太长，使用滚动视图
            if informativeText.count > 500 {
                let scrollView = NSScrollView(frame: NSRect(x: 0, y: 0, width: 500, height: 300))
                let textView = NSTextView(frame: scrollView.bounds)
                textView.string = informativeText
                textView.isEditable = false
                textView.font = NSFont.monospacedSystemFont(ofSize: 11, weight: .regular)
                scrollView.documentView = textView
                scrollView.hasVerticalScroller = true
                scrollView.autohidesScrollers = false
                
                alert.accessoryView = scrollView
            }
            
            alert.runModal()
        }
    }
    
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }
    
    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        return true
    }
}

