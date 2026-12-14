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
import Darwin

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
        .screenshotSaveAs: { urls in
            screenshotSaveAs(forURLs: urls)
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
        .executeScript: { urls in
            executeScript(forURLs: urls)
        },
        .showTrialExpiredPanel: {_ in
            showTrialExpiredPanel()
        },
        .showPathNotFoundAlert: { urls in
            showPathNotFoundAlert(forURLs: urls)
        }
    ]
    
    static func md5(ofFile filePath: URL){
        print("🦜 md5 函数被调用，文件: \(filePath.path)")
        let fileURL = filePath
        guard let fileHandle = try? FileHandle(forReadingFrom: fileURL) else {
            print("🦜 无法读取文件: \(fileURL.path)")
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
        
        let hashString = hash.map { String(format: "%02x", $0) }.joined()
        print("🦜 MD5 计算完成: \(hashString)")
        showCopyableAlert(
            messageText: "MD5",
            informativeText: hashString
        )
        
        //return hash.map { String(format: "%02x", $0) }.joined()
    }
    
    static func sha1(ofFile fileURL: URL){
        print("🦜 sha1 函数被调用，文件: \(fileURL.path)")
        guard let fileHandle = try? FileHandle(forReadingFrom: fileURL) else {
            print("🦜 无法读取文件: \(fileURL.path)")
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
        let hashString = hash.map { String(format: "%02x", $0) }.joined()
        print("🦜 SHA1 计算完成: \(hashString)")
        showCopyableAlert(
            messageText: "SHA1",
            informativeText: hashString
        )
    }
    
    static func sha256(ofFile fileURL: URL) {
        print("🦜 sha256 函数被调用，文件: \(fileURL.path)")
        guard let fileHandle = try? FileHandle(forReadingFrom: fileURL) else {
            print("🦜 无法读取文件: \(fileURL.path)")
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
        let hashString = hash.map { String(format: "%02x", $0) }.joined()
        print("🦜 SHA256 计算完成: \(hashString)")
        showCopyableAlert(
            messageText: "SHA256",
            informativeText: hashString
        )
    }
    
    static func sha512(ofFile fileURL: URL) {
        print("🦜 sha512 函数被调用，文件: \(fileURL.path)")
        guard let fileHandle = try? FileHandle(forReadingFrom: fileURL) else {
            print("🦜 无法读取文件: \(fileURL.path)")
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
        let hashString = hash.map { String(format: "%02x", $0) }.joined()
        print("🦜 SHA512 计算完成: \(hashString)")
        showCopyableAlert(
            messageText: "SHA512",
            informativeText: hashString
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
        // 这些命令不需要权限检查，直接执行
        if command == .showTrialExpiredPanel || command == .showPathNotFoundAlert {
            if let handler = commandHandlers[command] {
                handler(urls)
            }
            return
        }
        
        // 其他命令需要权限检查
        // 使用 AuthorizationManager 而不是直接调用 FinderSyncAuthorization
        AuthorizationManager.shared.withSecureAccess(for: urls[0]) {
            // 这个闭包在获得权限后执行
            if let handler = commandHandlers[command] {
                handler(urls)
            }
            return true
        } completion: { _ in
        }
    }
    
    private static func airDrop(forURLs urls: [URL]) {
        DispatchQueue.main.async {
            // 获取 AirDrop 分享服务
            guard let airDropService = NSSharingService(named: .sendViaAirDrop) else {
                return
            }
            
            // 尝试使用 NSItemProvider 包装文件
            let itemProviders = urls.compactMap { url -> NSItemProvider? in
                guard FileManager.default.fileExists(atPath: url.path) else {
                    return nil
                }
                return NSItemProvider(contentsOf: url)
            }
            
            if itemProviders.isEmpty {
                // 执行分享
                airDropService.perform(withItems: urls)
            } else {
                // 执行分享
                airDropService.perform(withItems: itemProviders)
            }
        }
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
                                            userInfo: [NSLocalizedDescriptionKey: error])
                            }
                        }
                    }
                } catch {
                    NSLog("删除失败：\(error.localizedDescription)")
                    
                    showDeleteFailureAlert(detail: error.localizedDescription)
                }
            }
        }
    }

    private static func showDeleteFailureAlert(
        title: String = "删除失败",
        summary: String = "部分文件未能删除，详细错误如下：",
        detail: String
    ) {
        let maxDetailLength = 20_000
        let displayDetail = detail.count > maxDetailLength
            ? String(detail.prefix(maxDetailLength)) + "\n\n内容过长，已截断。"
            : detail

        let scrollView = NSScrollView(frame: NSRect(x: 0, y: 0, width: 560, height: 280))
        scrollView.hasVerticalScroller = true
        scrollView.borderType = .bezelBorder
        scrollView.autohidesScrollers = false

        let textView = NSTextView(frame: scrollView.bounds)
        textView.string = displayDetail
        textView.isEditable = false
        textView.isSelectable = true
        textView.isHorizontallyResizable = false
        textView.isVerticallyResizable = true
        textView.autoresizingMask = [.width]
        textView.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        textView.textContainerInset = NSSize(width: 8, height: 8)
        textView.textContainer?.widthTracksTextView = true
        scrollView.documentView = textView

        let errorAlert = NSAlert()
        errorAlert.messageText = title
        errorAlert.informativeText = summary
        errorAlert.alertStyle = .critical
        errorAlert.accessoryView = scrollView
        errorAlert.addButton(withTitle: "好")
        errorAlert.runModal()
    }
    
    static func showCopyableAlert(messageText: String, informativeText: String) {
        print("🦜 showCopyableAlert 被调用: \(messageText)")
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
                print("🦜 用户选择复制到剪贴板")
                let pasteboard = NSPasteboard.general
                pasteboard.clearContents()
                pasteboard.setString(informativeText, forType: .string)
            } else {
                print("🦜 用户取消")
            }
        }
    }
    
    static func showTrialExpiredPanel() {
        TrialReminderPanel.show {}
    }
    
    static func showPathNotFoundAlert(forURLs urls: [URL]) {
        // 从 urls 中获取路径信息
        // urls[0] 应该是目标路径
        guard let targetPath = urls.first?.path else { return }
        
        // 从 UserDefaults 中获取操作类型和原始路径（由调用方设置）
        let sharedDefaults = UserDefaults(suiteName: "group.32PM2B225A.MacGo.RightMenu")
        let actionType = sharedDefaults?.string(forKey: "PathNotFoundActionType") ?? "操作"
        let originalPath = sharedDefaults?.string(forKey: "PathNotFoundOriginalPath") ?? targetPath
        let absolutePath = absolutePathForTildePath(originalPath)
        
        DispatchQueue.main.async {
            if let trashedURL = resolvedTrashedURL(forOriginalPath: absolutePath, defaults: sharedDefaults) {
                showTrashedFolderAlert(
                    actionType: actionType,
                    originalPath: originalPath,
                    absolutePath: absolutePath,
                    trashedURL: trashedURL
                )
                sharedDefaults?.removeObject(forKey: "PathNotFoundActionType")
                sharedDefaults?.removeObject(forKey: "PathNotFoundOriginalPath")
                return
            }

            let alert = NSAlert()
            alert.messageText = NSLocalizedString("路径不存在", comment: "Path not found")
            
            let informativeText: String
            switch actionType {
            case "QuickAccess":
                informativeText = String(format: NSLocalizedString("快速访问的目标路径不存在：\n%@\n\n是否要从右键菜单中删除此项？", comment: "Quick Access target path not found, ask to delete"), targetPath)
            case "CopyTo":
                informativeText = String(format: NSLocalizedString("复制到的目标路径不存在：\n%@\n\n是否要从右键菜单中删除此项？", comment: "Copy to target path not found, ask to delete"), targetPath)
            case "MoveTo":
                informativeText = String(format: NSLocalizedString("移动到的目标路径不存在：\n%@\n\n是否要从右键菜单中删除此项？", comment: "Move to target path not found, ask to delete"), targetPath)
            default:
                informativeText = String(format: NSLocalizedString("目标路径不存在：\n%@\n\n是否要从右键菜单中删除此项？", comment: "Target path not found, ask to delete"), targetPath)
            }
            
            alert.informativeText = informativeText
            alert.alertStyle = .warning
            alert.addButton(withTitle: NSLocalizedString("删除", comment: "Delete"))
            alert.addButton(withTitle: NSLocalizedString("取消", comment: "Cancel"))
            
            NSApp.activate(ignoringOtherApps: true)
            let response = alert.runModal()
            
            if response == .alertFirstButtonReturn {
                // 用户点击了"删除"按钮
                deleteMenuItem(actionType: actionType, originalPath: originalPath, absolutePath: absolutePath)
            }
            
            // 清理临时数据
            sharedDefaults?.removeObject(forKey: "PathNotFoundActionType")
            sharedDefaults?.removeObject(forKey: "PathNotFoundOriginalPath")
        }
    }

    private static func showTrashedFolderAlert(actionType: String, originalPath: String, absolutePath: String, trashedURL: URL) {
        let alert = NSAlert()
        alert.messageText = NSLocalizedString("目录已移到废纸篓", comment: "Folder moved to Trash")
        alert.informativeText = String(format: NSLocalizedString("此目录已被移到废纸篓：\n%@\n\n是否恢复到原位置？", comment: "Bookmarked folder moved to Trash, ask to restore"), absolutePath)
        alert.alertStyle = .warning
        alert.addButton(withTitle: NSLocalizedString("恢复", comment: "Restore"))
        alert.addButton(withTitle: NSLocalizedString("移除菜单项", comment: "Remove menu item"))
        alert.addButton(withTitle: NSLocalizedString("取消", comment: "Cancel"))

        NSApp.activate(ignoringOtherApps: true)
        switch alert.runModal() {
        case .alertFirstButtonReturn:
            do {
                try restoreFolderFromTrash(trashedURL: trashedURL, originalPath: absolutePath)
            } catch {
                showDeleteFailureAlert(
                    title: NSLocalizedString("恢复失败", comment: "Restore failed"),
                    summary: NSLocalizedString("目录未能恢复，详细错误如下：", comment: "Folder restore failed detail summary"),
                    detail: error.localizedDescription
                )
            }
        case .alertSecondButtonReturn:
            deleteMenuItem(actionType: actionType, originalPath: originalPath, absolutePath: absolutePath)
        default:
            break
        }
    }

    private static func resolvedTrashedURL(forOriginalPath originalPath: String, defaults: UserDefaults?) -> URL? {
        let key = "MinimalBookmark_" + originalPath.replacingOccurrences(of: "/", with: "_")
        guard let bookmarkData = defaults?.data(forKey: key) else { return nil }

        do {
            var isStale = false
            let resolvedURL = try URL(
                resolvingBookmarkData: bookmarkData,
                options: .withoutUI,
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            guard !isStale,
                  resolvedURL.path != originalPath,
                  FileManager.default.fileExists(atPath: resolvedURL.path),
                  isTrashPath(resolvedURL.path) else {
                return nil
            }
            return resolvedURL
        } catch {
            return nil
        }
    }

    private static func restoreFolderFromTrash(trashedURL: URL, originalPath: String) throws {
        let originalURL = URL(fileURLWithPath: originalPath)
        let parentURL = originalURL.deletingLastPathComponent()
        let fileManager = FileManager.default

        guard fileManager.fileExists(atPath: parentURL.path) else {
            throw NSError(domain: "RestoreTrashError", code: 1, userInfo: [NSLocalizedDescriptionKey: "原目录的父目录不存在：\(parentURL.path)"])
        }
        guard !fileManager.fileExists(atPath: originalURL.path) else {
            throw NSError(domain: "RestoreTrashError", code: 2, userInfo: [NSLocalizedDescriptionKey: "原位置已存在同名项目：\(originalURL.path)"])
        }

        try fileManager.moveItem(at: trashedURL, to: originalURL)
        try? AuthorizationManager.shared.saveAccess(for: originalURL)
    }

    private static func isTrashPath(_ path: String) -> Bool {
        let homeTrash = NSHomeDirectory() + "/.Trash/"
        return path.hasPrefix(homeTrash) || path.contains("/.Trashes/")
    }
    
    private static func deleteMenuItem(actionType: String, originalPath: String, absolutePath: String) {
        switch actionType {
        case "QuickAccess":
            // 删除 QuickAccessItem
            var items = ContexMenuItems.loadQuickAccessItems()
            items.removeAll { item in
                // 比较路径，处理 ~/ 和绝对路径的转换
                let itemAbsolutePath = absolutePathForTildePath(item.path)
                return itemAbsolutePath == absolutePath || item.path == originalPath
            }
            ContexMenuItems.saveQuickAccessItems(items)
            print("🦜 已从快速访问中删除路径: \(originalPath)")
            
        case "CopyTo", "MoveTo":
            // 删除 CopyAndMoveItem（CopyTo 和 MoveTo 使用同一个列表）
            var items = ContexMenuItems.loadCopyAndMoveItems()
            items.removeAll { item in
                // 比较路径，处理 ~/ 和绝对路径的转换
                let itemAbsolutePath = absolutePathForTildePath(item.path)
                return itemAbsolutePath == absolutePath || item.path == originalPath
            }
            ContexMenuItems.saveCopyAndMoveItems(items)
            print("🦜 已从复制/移动列表中删除路径: \(originalPath)")
            
        default:
            print("🦜 未知的操作类型: \(actionType)")
        }
    }
    
    private static func absolutePathForTildePath(_ path: String) -> String {
        if path.hasPrefix("~/"), let pw = getpwuid(getuid()) {
            let homeDir = String(cString: pw.pointee.pw_dir)
            let relative = String(path.dropFirst(2))
            return (homeDir as NSString).appendingPathComponent(relative)
        }
        return path
    }
    
    // MARK: - 重复文件清理相关方法
    
    public static func duplicateFileCleanup(forURLs urls: [URL]) {
        // 通用重复文件清理入口，显示选择界面
        DispatchQueue.main.async {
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
    
    // MARK: - 截图保存到指定位置
    public static func screenshotSaveAs(forURLs urls: [URL]) {
        guard let tempFileURL = urls.first else { return }
        
        DispatchQueue.main.async {
            showScreenshotSavePanel(for: tempFileURL)
        }
    }
    
    private static func showScreenshotSavePanel(for tempFileURL: URL) {
        let savePanel = NSSavePanel()
        savePanel.title = "保存截图"
        savePanel.message = "选择截图保存位置"
        savePanel.allowedContentTypes = [.png]
        savePanel.nameFieldStringValue = tempFileURL.deletingPathExtension().lastPathComponent
        
        // 设置默认保存位置为桌面
        if let desktopURL = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first {
            savePanel.directoryURL = desktopURL
        }
        
        savePanel.begin { response in
            if response == .OK, let destinationURL = savePanel.url {
                do {
                    // 将临时文件移动到目标位置
                    try FileManager.default.moveItem(at: tempFileURL, to: destinationURL)
                    NSLog("截图已保存到: %@", destinationURL.path)
                    
                    // 显示成功通知
                    let notification = NSUserNotification()
                    notification.title = "截图保存成功"
                    notification.informativeText = "截图已保存到: \(destinationURL.lastPathComponent)"
                    notification.soundName = NSUserNotificationDefaultSoundName
                    NSUserNotificationCenter.default.deliver(notification)
                    
                } catch {
                    NSLog("保存截图失败: %@", error.localizedDescription)
                    
                    // 显示错误通知
                    let notification = NSUserNotification()
                    notification.title = "截图保存失败"
                    notification.informativeText = error.localizedDescription
                    notification.soundName = NSUserNotificationDefaultSoundName
                    NSUserNotificationCenter.default.deliver(notification)
                }
            } else {
                // 用户取消了保存，删除临时文件
                try? FileManager.default.removeItem(at: tempFileURL)
            }
        }
    }
    
    // MARK: - 脚本执行处理
    
    private static func executeScript(forURLs urls: [URL]) {
        print("🦜 executeScript 被调用，URLs: \(urls.map { $0.path })")
        
        guard urls.count >= 2 else {
            print("❌ URLs参数不足，至少需要目标目录和脚本索引")
            return
        }
        
            // 从URLs最后一个元素获取脚本索引
            let scriptIndexString = urls.last!.path
            print("🦜 脚本索引字符串: \(scriptIndexString)")

            // 解析脚本索引，现在格式统一为 /scriptIndex:数字
            let scriptIndex: Int
            if scriptIndexString.hasPrefix("/scriptIndex:") {
                guard let index = Int(String(scriptIndexString.dropFirst("/scriptIndex:".count))) else {
                    print("❌ 无法解析脚本索引: \(scriptIndexString)")
                    DispatchQueue.main.async {
                        let alert = NSAlert()
                        alert.messageText = "脚本执行失败"
                        alert.informativeText = "无法解析脚本索引: \(scriptIndexString)"
                        alert.alertStyle = .critical
                        alert.addButton(withTitle: "确定")
                        alert.runModal()
                    }
                    return
                }
                scriptIndex = index
            } else {
                print("❌ 无法解析脚本索引: \(scriptIndexString)")
                DispatchQueue.main.async {
                    let alert = NSAlert()
                    alert.messageText = "脚本执行失败"
                    alert.informativeText = "无法解析脚本索引: \(scriptIndexString)"
                    alert.alertStyle = .critical
                    alert.addButton(withTitle: "确定")
                    alert.runModal()
                }
                return
            }
        
        let targetURL = urls[0]  // URLs[0] 是目标目录
        let selectedURLs = Array(urls.dropFirst().dropLast())  // URLs[1:-1] 是选中的文件
        
        print("🦜 解析到脚本索引: \(scriptIndex)")
        print("🦜 目标目录: \(targetURL.path)")
        print("🦜 选中文件: \(selectedURLs.map { $0.path })")
        
        // 加载脚本列表
        let scriptItems = ContexMenuItems.loadExecuteScriptItems()
        print("🦜 加载到脚本数量: \(scriptItems.count)")
        
        // 检查脚本索引是否有效
        guard scriptIndex >= 0 && scriptIndex < scriptItems.count else {
            print("❌ 脚本索引超出范围: \(scriptIndex), 总脚本数: \(scriptItems.count)")
            DispatchQueue.main.async {
                let alert = NSAlert()
                alert.messageText = "脚本执行失败"
                alert.informativeText = "脚本索引超出范围: \(scriptIndex)"
                alert.alertStyle = .critical
                alert.addButton(withTitle: "确定")
                alert.runModal()
            }
            return
        }
        
        let scriptItem = scriptItems[scriptIndex]
        print("🦜 执行脚本: \(scriptItem.name)")
        print("🦜 脚本ID: \(scriptItem.id)")
        print("🦜 脚本类型: \(scriptItem.scriptType.displayName)")
        print("🦜 用户脚本路径: \(scriptItem.scriptPath)")
        print("🦜 沙盒脚本路径: \(scriptItem.sandboxScriptPath)")
        print("🦜 应用包脚本路径: \(scriptItem.bundledScriptPath ?? "nil")")
        print("🦜 脚本是否启用: \(scriptItem.isEnabled)")
        print("🦜 是否在主菜单显示: \(scriptItem.isShowInMainMenu)")
        
        // 检查脚本是否启用
        guard scriptItem.isEnabled else {
            print("⚠️ 脚本已禁用: \(scriptItem.name)")
            DispatchQueue.main.async {
                let alert = NSAlert()
                alert.messageText = "脚本执行失败"
                alert.informativeText = "脚本已禁用: \(scriptItem.name)"
                alert.alertStyle = .warning
                alert.addButton(withTitle: "确定")
                alert.runModal()
            }
            return
        }
        
        // 检查脚本文件是否存在
        let fileManager = FileManager.default
        let sandboxScriptExists = fileManager.fileExists(atPath: scriptItem.sandboxScriptPath)
        let userScriptExists = !scriptItem.scriptPath.isEmpty && fileManager.fileExists(atPath: scriptItem.scriptPath)
        let bundledScriptExists = scriptItem.bundledScriptPath != nil && fileManager.fileExists(atPath: scriptItem.bundledScriptPath!)
        
        print("🦜 沙盒脚本文件存在: \(sandboxScriptExists)")
        print("🦜 用户脚本文件存在: \(userScriptExists)")
        print("🦜 应用包脚本文件存在: \(bundledScriptExists)")
        
        if sandboxScriptExists {
            print("🦜 将使用沙盒脚本文件: \(scriptItem.sandboxScriptPath)")
        } else if userScriptExists {
            print("🦜 将使用用户脚本文件: \(scriptItem.scriptPath)")
        } else if bundledScriptExists {
            print("🦜 将使用应用包脚本文件: \(scriptItem.bundledScriptPath!)")
        } else {
            print("❌ 没有找到可用的脚本文件")
        }
        
        // 执行脚本
        executeSelectedScript(script: scriptItem, targetURL: targetURL, selectedURLs: selectedURLs)
    }
    
    
    private static func executeSelectedScript(script: ExecuteScriptItem, targetURL: URL, selectedURLs: [URL]) {
        // 用于存储脚本输出
        var scriptOutput = ""
        var scriptError = ""
        
        // 异步执行脚本
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try ScriptManager.shared.executeScript(script, targetURL: targetURL, selectedURLs: selectedURLs) { stdout, stderr in
                    if !stdout.isEmpty {
                        print("📤 脚本输出: \(stdout)")
                        scriptOutput += stdout
                    }
                    if !stderr.isEmpty {
                        print("📥 脚本错误: \(stderr)")
                        scriptError += stderr
                    }
                }
                
                // 在主线程中显示结果
                DispatchQueue.main.async {
                    // 显示结果对话框
                    let resultAlert = NSAlert()
                    resultAlert.messageText = "脚本执行成功"
                    
                    var informativeText = "脚本: \(script.name)\n\n"
                    if !scriptOutput.isEmpty {
                        informativeText += "脚本输出:\n\(scriptOutput)"
                    }
                    if !scriptError.isEmpty {
                        informativeText += "\n\n错误输出:\n\(scriptError)"
                    }
                    
                    resultAlert.informativeText = informativeText
                    resultAlert.alertStyle = .informational
                    resultAlert.addButton(withTitle: "复制")
                    resultAlert.addButton(withTitle: "确定")
                    
                    let response = resultAlert.runModal()
                    
                    // 如果用户点击了"复制"按钮
                    if response == .alertFirstButtonReturn {
                        let pasteboard = NSPasteboard.general
                        pasteboard.clearContents()
                        pasteboard.setString(informativeText, forType: .string)
                    }
                }
            } catch {
                // 在主线程中显示错误
                DispatchQueue.main.async {
                    let errorAlert = NSAlert()
                    errorAlert.messageText = "脚本执行失败"
                    errorAlert.informativeText = "脚本: \(script.name)\n错误: \(error.localizedDescription)"
                    errorAlert.alertStyle = .critical
                    errorAlert.addButton(withTitle: "确定")
                    errorAlert.runModal()
                }
            }
        }
    }
    
    
}
