//
//  FinderSyncHelper.swift
//  MacGo右键
//
//  Created by Yu Dayu on 2025/2/25.
//

import Foundation
import Cocoa
import CommonCrypto
import UniformTypeIdentifiers
import CoreServices

class FinderSyncHelper {
    
    // 添加一个静态变量来保存当前的录屏进程
    private static var currentScreenCaptureTask: Process?
    
    // 添加一个静态变量来保存当前显示的面板
    private static var currentTrialPanel: NSPanel?
    
    private static let commandHandlers: [MainAppCommand: ([URL]) -> Void] = [
        .confirmDelete: { urls in
            confirmDelete(forURLs: urls)
        },
        .MD5: { urls in
            md5(ofFile: urls.first!)
        },
        .SHA1: {  urls in
            sha1(ofFile: urls.first!)
        },
        .SHA256: {  urls in
            sha256(ofFile: urls.first!)
        },
        .SHA512: {  urls in
            sha512(ofFile: urls.first!)
        },
        .openWith: {  urls in
            openWith(ofFile: urls.first!)
        },
        .airDrop: { urls in
            airDrop(forURLs: urls)
        },
        .newFile: { urls in
            newFile(inFolder: urls.first)
        },
        .video2folder: {urls in
            video2folder(inFolder: urls.first)
        },
        .stopScreenRecording: { _ in
            stopScreenRecording()
        },
        .showTrialExpiredPanel: {_ in
            showTrialExpiredPanel()
        }
    ]
    
    static func md5(ofFile filePath: URL){
        let fileURL = filePath
        
        guard let fileHandle = try? FileHandle(forReadingFrom: fileURL) else {
            print("无法读取文件")
            return
        }
        
        var context = CC_MD5_CTX()
        CC_MD5_Init(&context)
        
        while let data = try? fileHandle.read(upToCount: 4096), !data.isEmpty {
            data.withUnsafeBytes {
                _ = CC_MD5_Update(&context, $0.baseAddress, CC_LONG(data.count))
            }
        }
        
        var hash = Data(count: Int(CC_MD5_DIGEST_LENGTH))
        hash.withUnsafeMutableBytes {
            _ = CC_MD5_Final($0.baseAddress, &context)
        }
        
        showCopyableAlert(
            messageText: "MD5",
            informativeText: hash.map { String(format: "%02x", $0) }.joined()
        )
        
        //return hash.map { String(format: "%02x", $0) }.joined()
    }
    
    static func sha1(ofFile fileURL: URL){
        guard let fileHandle = try? FileHandle(forReadingFrom: fileURL) else {
            print("无法读取文件")
            return
        }
        
        var context = CC_SHA1_CTX()
        CC_SHA1_Init(&context)
        
        // 逐块读取文件并更新哈希上下文
        while let data = try? fileHandle.read(upToCount: 4096), !data.isEmpty {
            data.withUnsafeBytes {
                _ = CC_SHA1_Update(&context, $0.baseAddress, CC_LONG(data.count))
            }
        }
        
        // 获取最终的哈希值
        var hash = Data(count: Int(CC_SHA1_DIGEST_LENGTH))
        hash.withUnsafeMutableBytes {
            _ = CC_SHA1_Final($0.baseAddress, &context)
        }
        
        // 将哈希值转换为十六进制字符串
        //return hash.map { String(format: "%02x", $0) }.joined()
        showCopyableAlert(
            messageText: "SHA1",
            informativeText: hash.map { String(format: "%02x", $0) }.joined()
        )
    }
    
    static func sha256(ofFile fileURL: URL) {
        guard let fileHandle = try? FileHandle(forReadingFrom: fileURL) else {
            print("无法读取文件")
            return
        }
        
        var context = CC_SHA256_CTX()
        CC_SHA256_Init(&context)
        
        // 逐块读取文件并更新哈希上下文
        while let data = try? fileHandle.read(upToCount: 4096), !data.isEmpty {
            data.withUnsafeBytes {
                _ = CC_SHA256_Update(&context, $0.baseAddress, CC_LONG(data.count))
            }
        }
        
        // 获取最终的哈希值
        var hash = Data(count: Int(CC_SHA256_DIGEST_LENGTH))
        hash.withUnsafeMutableBytes {
            _ = CC_SHA256_Final($0.baseAddress, &context)
        }
        
        // 将哈希值转换为十六进制字符串
        //return hash.map { String(format: "%02x", $0) }.joined()
        showCopyableAlert(
            messageText: "SHA256",
            informativeText: hash.map { String(format: "%02x", $0) }.joined()
        )
    }
    
    static func sha512(ofFile fileURL: URL) {
        guard let fileHandle = try? FileHandle(forReadingFrom: fileURL) else {
            print("无法读取文件")
            return
        }
        
        var context = CC_SHA512_CTX()
        CC_SHA512_Init(&context)
        
        // 逐块读取文件并更新哈希上下文
        while let data = try? fileHandle.read(upToCount: 4096), !data.isEmpty {
            data.withUnsafeBytes {
                _ = CC_SHA512_Update(&context, $0.baseAddress, CC_LONG(data.count))
            }
        }
        
        // 获取最终的哈希值
        var hash = Data(count: Int(CC_SHA512_DIGEST_LENGTH))
        hash.withUnsafeMutableBytes {
            _ = CC_SHA512_Final($0.baseAddress, &context)
        }
        
        // 将哈希值转换为十六进制字符串
        //return hash.map { String(format: "%02x", $0) }.joined()
        showCopyableAlert(
            messageText: "SHA512",
            informativeText: hash.map { String(format: "%02x", $0) }.joined()
        )
    }
    
    static func openWith(ofFile fileURL: URL) {
        DispatchQueue.main.async {
            // 获取文件的UTI类型
            guard let uti = try? fileURL.resourceValues(forKeys: [.typeIdentifierKey]).typeIdentifier else {
                print("无法获取文件类型")
                return
            }
            
            // 获取可以处理该文件类型的应用程序列表
            guard let applications = LSCopyApplicationURLsForURL(fileURL as CFURL, .all)?.takeRetainedValue() as? [URL] else {
                return
            }
            
            // 创建并显示应用程序选择面板
            let panel = AppSelectionPanel(file: fileURL, applications: applications, fileUTI: uti)
            panel.center()
            panel.begin { selectedAppURL in
                if let selectedAppURL = selectedAppURL,
                   let bundle = Bundle(url: selectedAppURL),
                   let bundleIdentifier = bundle.bundleIdentifier {
                    
                    // 使用 NSWorkspace API 设置默认应用程序
                    do {
                        /*
                        if #available(macOS 12.0, *) {
                            NSWorkspace.shared.setDefaultApplication(at: selectedAppURL, toOpen: UTType(uti)!)
                        } else {
                            // Fallback on earlier versions
                        }
                         */
                        
                        if let utType = UTType(uti) {
                            let bundleID = Bundle(url: selectedAppURL)?.bundleIdentifier
                            if let bundleID = bundleID {
                                let status = LSSetDefaultRoleHandlerForContentType(utType.identifier as CFString, LSRolesMask.all, bundleID as CFString)
                                if status == noErr {
                                    print("成功设置默认应用程序")
                                } else {
                                    print("设置默认应用程序失败，错误码：\(status)")
                                }
                            } else {
                                print("无法获取应用的 bundle identifier")
                            }
                        }
                        
                        
                        // 显示成功提示
//                        let alert = NSAlert()
//                        alert.messageText = "设置成功"
//                        alert.informativeText = "已将 \(selectedAppURL.lastPathComponent) 设置为默认打开程序"
//                        alert.alertStyle = .informational
//                        alert.runModal()
                    } catch {
                        print("设置默认应用程序失败: \(error)")
                        
                        // 显示错误提示
                        let alert = NSAlert()
                        alert.messageText = "设置失败"
                        alert.informativeText = "无法设置默认打开程序：\(error.localizedDescription)"
                        alert.alertStyle = .critical
                        alert.runModal()
                    }
                }
            }
        }
    }
    
    //video2folder
    static func video2folder(inFolder url: URL?) {
        guard let url = url else { return }
        
        // 检查屏幕录制权限
        checkScreenCapturePermission { permissionGranted in
            if permissionGranted {
                startScreenRecording(url: url)
            } else {
                NSLog("屏幕录制权限未授予")
                DispatchQueue.main.async {
                    let alert = NSAlert()
                    alert.messageText = NSLocalizedString("需要屏幕录制权限", comment: "Screen recording permission required")
                    alert.informativeText = NSLocalizedString("请在系统偏好设置 > 安全性与隐私 > 隐私 > 屏幕录制中授予权限", comment: "Screen recording permission instruction")
                    alert.alertStyle = .warning
                    alert.addButton(withTitle: NSLocalizedString("打开系统偏好设置", comment: "Open system preferences button"))
                    alert.addButton(withTitle: NSLocalizedString("取消", comment: "Cancel button"))
                    
                    NSApp.activate(ignoringOtherApps: true)
                    
                    let response = alert.runModal()
                    if response == .alertFirstButtonReturn {
                        // 打开系统偏好设置
                        let prefURL = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!
                        NSWorkspace.shared.open(prefURL)
                    }
                }
            }
        }
    }
    
    private static func checkScreenCapturePermission(completion: @escaping (Bool) -> Void) {
        // 在 macOS 中，我们可以尝试创建一个 CGWindowListCreateImage 来检查权限
        let windowList = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]
        
        if windowList != nil {
            completion(true)
        } else {
            // 如果无法获取窗口列表，可能是因为没有权限
            completion(false)
        }
    }
    
    private static func startScreenRecording(url: URL) {
        // 如果已经有录制进程在运行，先停止它
        if let existingTask = currentScreenCaptureTask, existingTask.isRunning {
            existingTask.terminate()
            currentScreenCaptureTask = nil
        }
        
        // 获取保存目录路径
        var saveDirectory = url.originalPath
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            saveDirectory = sharedDefaults.string(forKey: UserDefaultsKeys.screencapturePath) ?? url.originalPath
        }

        let fileManager = FileManager.default
        let shouldShowPreview = saveDirectory.isEmpty || !fileManager.fileExists(atPath: saveDirectory)

        if shouldShowPreview {
            NSLog("目标目录无效，无法录制视频")
            return
        }

        // 确保目标文件夹存在
        do {
            try fileManager.createDirectory(atPath: saveDirectory, withIntermediateDirectories: true, attributes: nil)
        } catch {
            NSLog("无法创建目标目录: %@", error.localizedDescription)
            return
        }
        
        // 使用NSWorkspace打开macOS自带的Screenshot.app
        let screenshotAppURL = URL(fileURLWithPath: "/System/Applications/Utilities/Screenshot.app")
        
        if !fileManager.fileExists(atPath: screenshotAppURL.path) {
            NSLog("找不到Screenshot.app应用")
            return
        }
        
        // 打开Screenshot.app
        NSWorkspace.shared.open(screenshotAppURL)
        
        // 显示通知告知用户如何使用Screenshot.app
        DispatchQueue.main.async {
            let notification = NSUserNotification()
            notification.title = NSLocalizedString("屏幕录制已启动", comment: "Screen recording started")
            notification.informativeText = NSLocalizedString("请在Screenshot.app中选择录制选项，录制完成后文件将保存到您选择的位置", comment: "Screen recording instruction")
            notification.soundName = NSUserNotificationDefaultSoundName
            NSUserNotificationCenter.default.deliver(notification)
        }
        
        // 由于Screenshot.app是用户交互式的，我们不再需要保存进程引用
        currentScreenCaptureTask = nil
    }
    
    // 添加停止录屏的方法
    static func stopScreenRecording() {
        // 由于我们使用的是Screenshot.app，用户会在应用中自行停止录制
        // 我们只需要显示一个通知提醒用户
        NSLog("Screenshot.app录制功能由用户在应用中控制")
        
        // 显示通知告知用户如何停止录制
        DispatchQueue.main.async {
            let notification = NSUserNotification()
            notification.title = NSLocalizedString("屏幕录制提示", comment: "Screen recording tip")
            notification.informativeText = NSLocalizedString("请在Screenshot.app中点击停止按钮结束录制", comment: "Stop screen recording instruction")
            notification.soundName = NSUserNotificationDefaultSoundName
            NSUserNotificationCenter.default.deliver(notification)
        }
    }
    
    static func handleCommand(_ command: MainAppCommand, forURLs urls: [URL]) {
        commandHandlers[command]?(urls)
    }
    
    private static func airDrop(forURLs urls: [URL]) {
        DispatchQueue.main.async {
            // 获取 AirDrop 分享服务
            guard let airDropService = NSSharingService(named: .sendViaAirDrop) else {
                print("AirDrop 服务不可用")
                return
            }
            
            // 设置委托（可选，用于处理回调）
            //airDropService.delegate = self
            
            // 执行分享
            airDropService.perform(withItems: urls)
        }
        return
    }
    
    // 添加 FilePromiseProvider 类
    private class FilePromiseProvider: NSObject, NSFilePromiseProviderDelegate {
        let url: URL
        
        init(url: URL) {
            self.url = url
            super.init()
        }
        
        func filePromiseProvider(_ filePromiseProvider: NSFilePromiseProvider, fileNameForType fileType: String) -> String {
            return url.lastPathComponent
        }
        
        func filePromiseProvider(_ filePromiseProvider: NSFilePromiseProvider, writePromiseTo url: URL, completionHandler: @escaping (Error?) -> Void) {
            do {
                try FileManager.default.copyItem(at: self.url, to: url)
                completionHandler(nil)
            } catch {
                completionHandler(error)
            }
        }
    }
    
    private static func newFile(inFolder url: URL?) {
        guard let url = url else { return }
        
        DispatchQueue.main.async {
            let savePanel = NSSavePanel()
            savePanel.directoryURL = url
            savePanel.nameFieldStringValue = "无标题.txt"
            savePanel.allowedContentTypes = [UTType.plainText]
            savePanel.canCreateDirectories = true
            savePanel.isExtensionHidden = false
            savePanel.title = NSLocalizedString("新建文档", comment: "New document title")
            
            NSApp.activate(ignoringOtherApps: true)
            
            savePanel.begin { response in
                if response == .OK, let fileURL = savePanel.url {
                    do {
                        // 创建一个空的文本文件
                        try "".write(to: fileURL, atomically: true, encoding: .utf8)
                    } catch {
                        let alert = NSAlert()
                        alert.messageText = NSLocalizedString("创建文件失败", comment: "Create file failed")
                        alert.informativeText = error.localizedDescription
                        alert.alertStyle = .critical
                        alert.runModal()
                    }
                }
            }
        }
    }
    
    private static func confirmDelete(forURLs urls: [URL]) {
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.messageText = NSLocalizedString("确认删除", comment: "Confirm deletion")
            
            // 根据文件数量显示不同的提示
            let fileCount = urls.count
            alert.informativeText = fileCount > 1 ? 
                NSLocalizedString("确定要删除这 %d 个项目吗？", comment: "Confirm delete multiple items").replacingOccurrences(of: "%d", with: "\(fileCount)") :
                NSLocalizedString("确定要删除%@吗？", comment: "Confirm delete single item").replacingOccurrences(of: "%@", with: urls[0].lastPathComponent)
            
            alert.alertStyle = .warning
            alert.addButton(withTitle: NSLocalizedString("删除", comment: "Delete button"))
            alert.addButton(withTitle: NSLocalizedString("取消", comment: "Cancel button"))
            
            NSApp.activate(ignoringOtherApps: true)
            
            let response = alert.runModal()
            
            if response == .alertFirstButtonReturn {
                do {
                    // 遍历所有文件进行删除
                    for url in urls {
                        let task = Process()
                        task.executableURL = URL(fileURLWithPath: "/bin/rm")
                        task.arguments = ["-rf", url.path]
                        
                        let pipe = Pipe()
                        task.standardError = pipe
                        
                        try task.run()
                        task.waitUntilExit()
                        
                        if task.terminationStatus != 0 {
                            let data = pipe.fileHandleForReading.readDataToEndOfFile()
                            if let error = String(data: data, encoding: .utf8) {
                                throw NSError(domain: "DeleteError",
                                            code: 1,
                                            userInfo: [NSLocalizedDescriptionKey: "删除失败：\(error)"])
                            }
                        }
                    }
                } catch {
                    NSLog("删除失败：\(error.localizedDescription)")
                    
                    // 显示错误提示
                    let errorAlert = NSAlert()
                    errorAlert.messageText = "删除失败"
                    errorAlert.informativeText = error.localizedDescription
                    errorAlert.alertStyle = .critical
                    errorAlert.runModal()
                }
            }
        }
    }
    
    static func showCopyableAlert(messageText: String, informativeText: String) {
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.messageText = messageText
            alert.informativeText = informativeText
            alert.alertStyle = .informational
            alert.addButton(withTitle: "复制")
            alert.addButton(withTitle: "取消")
        
            NSApp.activate(ignoringOtherApps: true)
            let response = alert.runModal()
            if response == .alertFirstButtonReturn {  // 点击"复制"按钮
                let pasteboard = NSPasteboard.general
                pasteboard.clearContents()
                pasteboard.setString(informativeText, forType: .string)
            }
        }
    }
    
    // ... existing code ...

    static func showTrialExpiredPanel() {
        DispatchQueue.main.async {
            let panel = NSPanel(
                contentRect: NSRect(x: 0, y: 0, width: 400, height: 200),
                styleMask: [.nonactivatingPanel, .fullSizeContentView],
                backing: .buffered,
                defer: false
            )
            
            // 保存panel引用
            currentTrialPanel = panel
            
            // 创建渐变背景视图
            let backgroundView = NSVisualEffectView(frame: NSRect(x: 0, y: 0, width: 400, height: 200))
            backgroundView.wantsLayer = true
            let gradient = CAGradientLayer()
            gradient.frame = backgroundView.bounds
            gradient.colors = [
                NSColor(red: 0.95, green: 0.95, blue: 0.95, alpha: 1.0).cgColor,
                NSColor(red: 1.0, green: 0.95, blue: 0.95, alpha: 1.0).cgColor
            ]
            gradient.cornerRadius = 10
            gradient.startPoint = CGPoint(x: 0, y: 0)
            gradient.endPoint = CGPoint(x: 1, y: 1)
            backgroundView.layer?.addSublayer(gradient)
            backgroundView.layer?.cornerRadius = 10
            backgroundView.layer?.masksToBounds = true
            
            panel.isMovableByWindowBackground = true
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = true
            panel.level = .floating
            panel.contentView?.wantsLayer = true
            panel.contentView?.layer?.cornerRadius = 10
            panel.contentView?.layer?.masksToBounds = true
            
            
            // 调整图标位置到左上角，与标签水平对齐
            let imageView = NSImageView(frame: NSRect(x: 20, y: 110, width: 73, height: 73))
            imageView.image = NSImage(named: "AppIcon")
            imageView.imageScaling = .scaleProportionallyUpOrDown
            
            // 调整标签位置，使其在图标右侧
            let label = NSTextField(frame: NSRect(x: 110, y: 120, width: 260, height: 60))
            label.stringValue = NSLocalizedString("软件试用期已过或未正确激活\n请激活后继续使用", comment: "")
            label.alignment = .left  // 改为左对齐，因为现在在图标右侧
            label.backgroundColor = .clear
            label.isBezeled = false
            label.isEditable = false
            label.textColor = .black
            label.font = .systemFont(ofSize: 16)
            
            // 创建按钮
            let closeButton = NSButton(frame: NSRect(x: 20, y: 20, width: 103, height: 16))
            closeButton.title = NSLocalizedString("关闭", comment: "")
            closeButton.bezelStyle = .regularSquare
            closeButton.isBordered = false
            closeButton.contentTintColor = .white
            closeButton.font = .systemFont(ofSize: 10)
            closeButton.wantsLayer = true
            closeButton.layer?.cornerRadius = 3
            closeButton.layer?.backgroundColor = NSColor(red: 0.463, green: 0.463, blue: 0.463, alpha: 1.0).cgColor
            closeButton.target = panel
            closeButton.action = #selector(handleCloseButton)
            
            let activateButton = NSButton(frame: NSRect(x: 150, y: 20, width: 103, height: 16))
            activateButton.title = NSLocalizedString("激活软件", comment: "Activate Software")
            activateButton.bezelStyle = .regularSquare
            activateButton.isBordered = false
            activateButton.contentTintColor = .white
            activateButton.font = .systemFont(ofSize: 10)
            activateButton.wantsLayer = true
            activateButton.layer?.cornerRadius = 3
            activateButton.layer?.backgroundColor = NSColor(red: 0.008, green: 0.337, blue: 1, alpha: 1.0).cgColor
            activateButton.target = FinderSyncHelper.self
            activateButton.action = #selector(handleActivateButton)
            
            let purchaseButton = NSButton(frame: NSRect(x: 280, y: 20, width: 103, height: 16))
            purchaseButton.title = NSLocalizedString("前往购买", comment: "Go to Purchase")
            purchaseButton.bezelStyle = .regularSquare
            purchaseButton.isBordered = false
            purchaseButton.contentTintColor = .white
            purchaseButton.font = .systemFont(ofSize: 10)
            purchaseButton.wantsLayer = true
            purchaseButton.layer?.cornerRadius = 3
            purchaseButton.layer?.backgroundColor = NSColor(red: 0.463, green: 0.463, blue: 0.463, alpha: 1.0).cgColor
            purchaseButton.target = FinderSyncHelper.self
            purchaseButton.action = #selector(handlePurchaseButton)
            
            // 添加所有视图
            backgroundView.addSubview(imageView)
            backgroundView.addSubview(label)
            backgroundView.addSubview(closeButton)
            backgroundView.addSubview(activateButton)
            backgroundView.addSubview(purchaseButton)
            panel.contentView = backgroundView
            
            // 设置面板属性
            panel.isFloatingPanel = true
            panel.titlebarAppearsTransparent = true
            panel.titleVisibility = .hidden
            panel.center()
            
            // 显示面板
            NSApp.activate(ignoringOtherApps: true)
            panel.makeKeyAndOrderFront(nil)
        }
    }

    @objc private static func handleCloseButton() {
        NSApp.stopModal()
        NSApp.terminate(nil)
    }
    
    @objc private static func handleActivateButton() {
#if APP_STOR
        NotificationCenter.default.post(name: Notification.Name("OpenActiveView"), object: nil)
#else
        NotificationCenter.default.post(name: Notification.Name("OpenActiveView"), object: nil)
#endif
        NSApp.stopModal()
        currentTrialPanel?.close()
    }
    
    @objc private static func handlePurchaseButton() {
#if APP_STOR
        NotificationCenter.default.post(name: Notification.Name("OpenActiveView"), object: nil)
#else
        if let url = URL(string: "http://www.macgo.cn/rightmenu/buy") {
            NSWorkspace.shared.open(url)
        }
#endif
        NSApp.stopModal()
        currentTrialPanel?.close()
    }
}
