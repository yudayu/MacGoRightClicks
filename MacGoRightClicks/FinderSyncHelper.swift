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
        .duplicateFileCleanup: { urls in
            duplicateFileCleanup(forURLs: urls)
        },
        .duplicateFileCleanupAll: { urls in
            duplicateFileCleanupAll(forURLs: urls)
        },
        .duplicateFileCleanupImages: { urls in
            duplicateFileCleanupImages(forURLs: urls)
        },
        .duplicateFileCleanupVideos: { urls in
            duplicateFileCleanupVideos(forURLs: urls)
        },
        .duplicateFileCleanupDocuments: { urls in
            duplicateFileCleanupDocuments(forURLs: urls)
        },
        .duplicateFileCleanupArchives: { urls in
            duplicateFileCleanupArchives(forURLs: urls)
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
                // 直接打开 Screenshot.app
                let screenshotAppURL = URL(fileURLWithPath: "/System/Applications/Utilities/Screenshot.app")
                let fileManager = FileManager.default
                if !fileManager.fileExists(atPath: screenshotAppURL.path) {
                    NSLog("找不到Screenshot.app应用")
                    return
                }
                NSWorkspace.shared.open(screenshotAppURL)
                
                // 显示通知告知用户如何使用 Screenshot.app
                DispatchQueue.main.async {
                    let notification = NSUserNotification()
                    notification.title = NSLocalizedString("屏幕录制已启动", comment: "Screen recording started")
                    notification.informativeText = NSLocalizedString("请在Screenshot.app中选择录制选项，录制完成后文件将保存到您选择的位置", comment: "Screen recording instruction")
                    notification.soundName = NSUserNotificationDefaultSoundName
                    NSUserNotificationCenter.default.deliver(notification)
                }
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
        print("🦜 FinderSyncHelper.handleCommand: \(command.rawValue), 文件: \(urls.map { $0.path })")
        
        if command != .showTrialExpiredPanel {
            // 使用 AuthorizationManager 而不是直接调用 FinderSyncAuthorization
            print("🦜 开始请求文件访问权限，文件: \(urls[0].path)")
            AuthorizationManager.shared.withSecureAccess(for: urls[0]) {
                // 这个闭包在获得权限后执行
                print("🦜 获得权限，执行命令: \(command.rawValue)")
                if let handler = commandHandlers[command] {
                    print("🦜 找到命令处理器，执行: \(command.rawValue)")
                    handler(urls)
                } else {
                    print("🦜 未找到命令处理器: \(command.rawValue)")
                }
                return true
            } completion: { result in
                switch result {
                case .failure(let error):
                    print("🦜 授权失败: \(error.localizedDescription)")
                default:
                    print("🦜 授权完成")
                    break
                }
            }
            return
        }
        
        // 如果是显示试用过期面板，直接执行命令
        print("🦜 直接执行命令: \(command.rawValue)")
        if let handler = commandHandlers[command] {
            print("🦜 找到命令处理器，执行: \(command.rawValue)")
            handler(urls)
        } else {
            print("🦜 未找到命令处理器: \(command.rawValue)")
        }
    }
    
    private static func airDrop(forURLs urls: [URL]) {
        print("🦜 airDrop 函数被调用，文件: \(urls.map { $0.path })")
        
        // 检查文件是否存在和可访问
        for url in urls {
            let fileExists = FileManager.default.fileExists(atPath: url.path)
            let isReadable = FileManager.default.isReadableFile(atPath: url.path)
            let fileSize = try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int64 ?? 0
            print("🦜 文件 \(url.path)")
            print("🦜 - 存在: \(fileExists)")
            print("🦜 - 可读: \(isReadable)")
            print("🦜 - 大小: \(fileSize) bytes")
            
            // 检查文件扩展名
            let fileExtension = url.pathExtension
            print("🦜 - 扩展名: \(fileExtension)")
        }
        
        DispatchQueue.main.async {
            // 获取 AirDrop 分享服务
            guard let airDropService = NSSharingService(named: .sendViaAirDrop) else {
                print("🦜 AirDrop 服务不可用")
                return
            }
            
            print("🦜 开始执行 AirDrop，文件数量: \(urls.count)")
            print("🦜 AirDrop 服务: \(airDropService)")
            
            // 尝试使用 NSItemProvider 包装文件
            let itemProviders = urls.compactMap { url -> NSItemProvider? in
                guard FileManager.default.fileExists(atPath: url.path) else {
                    print("🦜 文件不存在，跳过: \(url.path)")
                    return nil
                }
                return NSItemProvider(contentsOf: url)
            }
            
            print("🦜 创建了 \(itemProviders.count) 个 ItemProvider")
            
            if itemProviders.isEmpty {
                print("🦜 没有有效的 ItemProvider，使用原始 URLs")
                // 执行分享
                airDropService.perform(withItems: urls)
            } else {
                print("🦜 使用 ItemProvider 执行分享")
                // 执行分享
                airDropService.perform(withItems: itemProviders)
            }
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
    
    static func showTrialExpiredPanel() {
        TrialExpiredPanel.show()
    }
    
    // MARK: - 重复文件清理相关方法
    
    public static func duplicateFileCleanup(forURLs urls: [URL]) {
        print("🦜 duplicateFileCleanup 函数被调用，文件: \(urls.map { $0.path })")
        // 通用重复文件清理入口，显示选择界面
        DispatchQueue.main.async {
            print("🦜 显示重复文件清理选择界面")
            let alert = NSAlert()
            alert.messageText = "重复文件清理"
            alert.informativeText = "请选择要清理的文件类型"
            alert.alertStyle = .informational
            alert.addButton(withTitle: "所有文件")
            alert.addButton(withTitle: "图片文件")
            alert.addButton(withTitle: "视频文件")
            alert.addButton(withTitle: "文档文件")
            alert.addButton(withTitle: "压缩包文件")
            alert.addButton(withTitle: "取消")
            
            NSApp.activate(ignoringOtherApps: true)
            let response = alert.runModal()
            
            switch response {
            case .alertFirstButtonReturn:
                duplicateFileCleanupAll(forURLs: urls)
            case .alertSecondButtonReturn:
                duplicateFileCleanupImages(forURLs: urls)
            case .alertThirdButtonReturn:
                duplicateFileCleanupVideos(forURLs: urls)
//            case .alertFourthButtonReturn:
//                duplicateFileCleanupDocuments(forURLs: urls)
//            case .alertFifthButtonReturn:
//                duplicateFileCleanupArchives(forURLs: urls)
            default:
                break
            }
        }
    }
    
    public static func duplicateFileCleanupAll(forURLs urls: [URL]) {
        performDuplicateFileCleanup(forURLs: urls, fileType: .allFiles)
    }
    
    public static func duplicateFileCleanupImages(forURLs urls: [URL]) {
        performDuplicateFileCleanup(forURLs: urls, fileType: .images)
    }
    
    public static func duplicateFileCleanupVideos(forURLs urls: [URL]) {
        performDuplicateFileCleanup(forURLs: urls, fileType: .videos)
    }
    
    public static func duplicateFileCleanupDocuments(forURLs urls: [URL]) {
        performDuplicateFileCleanup(forURLs: urls, fileType: .documents)
    }
    
    public static func duplicateFileCleanupArchives(forURLs urls: [URL]) {
        performDuplicateFileCleanup(forURLs: urls, fileType: .archives)
    }
    
    private static func performDuplicateFileCleanup(forURLs urls: [URL], fileType: DuplicateFileCleanupActionType) {
        DispatchQueue.main.async {
            // 显示重复文件清理窗口
            DuplicateFileCleanupWindow.show(forURLs: urls, fileType: fileType)
        }
    }
    
}
