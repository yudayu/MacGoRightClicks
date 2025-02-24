//
//  ActionManager.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/2/20.
//

import Cocoa
import FinderSync


class ActionManager {
    static let shared = ActionManager()
    
    private var actionHandlers: [MenuItemActionType: ActionHandler] = [:]
    
    private init() {
        registerDefaultHandlers()
    }
    
    private func registerDefaultHandlers() {
        // 注册所有处理器
        actionHandlers[.sendToDesktop] = { _, urls in
            let fileManager = FileManager.default
            guard let desktopURL = fileManager.urls(for: .desktopDirectory, in: .userDomainMask).first else {
                NSLog("无法获取桌面路径")
                //self.showNotification(title: "错误", message: "无法获取桌面路径")
                return
            }
            
            // 检查桌面目录的写入权限
            if !fileManager.isWritableFile(atPath: desktopURL.path) {
                NSLog("没有桌面目录的写入权限")
                //showNotification(title: "需要权限", message: "请授予桌面文件夹的写入权限")
                
                // 尝试请求访问权限
                do {
                    // 创建一个临时文件来测试写入权限
                    let testURL = desktopURL.appendingPathComponent(".test_write_permission")
                    try "test".write(to: testURL, atomically: true, encoding: .utf8)
                    try fileManager.removeItem(at: testURL)
                } catch {
                    NSLog("请求写入权限失败: \(error.localizedDescription)")
                }
                return
            }
            
            for url in urls {
                do {
                    let destinationURL = desktopURL.appendingPathComponent(url.lastPathComponent)
                    
                    // 如果目标位置已存在同名文件，生成新的文件名
                    var finalDestinationURL = destinationURL
                    var counter = 1
                    while fileManager.fileExists(atPath: finalDestinationURL.path) {
                        let newName = "\(url.deletingPathExtension().lastPathComponent) (\(counter))\(url.pathExtension.isEmpty ? "" : ".\(url.pathExtension)")"
                        finalDestinationURL = desktopURL.appendingPathComponent(newName)
                        counter += 1
                    }
                    
                    // 直接使用 FileManager 创建符号链接
                    try fileManager.createSymbolicLink(at: finalDestinationURL, withDestinationURL: url)
                    NSLog("成功创建快捷方式：\(finalDestinationURL.path)")
                    
                } catch {
                    NSLog("使用 FileManager 创建快捷方式失败，尝试使用命令行方式")
                    
                    do {
                        let destinationURL = desktopURL.appendingPathComponent(url.lastPathComponent)
                        var finalDestinationURL = destinationURL
                        // 尝试使用命令行方式创建符号链接
                        let task = Process()
                        task.launchPath = "/bin/ln"
                        task.arguments = ["-s", url.path, finalDestinationURL.path]
                        
                        let pipe = Pipe()
                        task.standardError = pipe
                        
                        try task.run()
                        task.waitUntilExit()
                        
                        if task.terminationStatus == 0 {
                            NSLog("成功创建快捷方式（使用命令行）：\(finalDestinationURL.path)")
                        } else {
                            let data = pipe.fileHandleForReading.readDataToEndOfFile()
                            let error = String(data: data, encoding: .utf8) ?? "未知错误"
                            throw NSError(domain: "com.macgo.rightclicks",
                                        code: Int(task.terminationStatus),
                                        userInfo: [NSLocalizedDescriptionKey: error])
                        }
                    } catch {
                        NSLog("创建快捷方式失败：\(error.localizedDescription)")
                        
                        // 显示错误提示
                        DispatchQueue.main.async {
                            let alert = NSAlert()
                            alert.messageText = "创建快捷方式失败"
                            alert.informativeText = error.localizedDescription
                            alert.alertStyle = .warning
                            alert.addButton(withTitle: "确定")
                            alert.runModal()
                        }
                    }
                }
            }
        }
        
        actionHandlers[.airdrop] = { _, urls in
            // 确保我们有有效的文件 URL
            let fileURLs = urls.compactMap { url -> URL? in
                if url.isFileURL {
                    // 如果是符号链接，解析实际文件路径
                    if let path = try? FileManager.default.destinationOfSymbolicLink(atPath: url.path) {
                        return URL(fileURLWithPath: path)
                    }
                    return url
                }
                return nil
            }
            
            NSLog("准备发送文件：\(fileURLs)")
            
            if let airdropService = NSSharingService(named: .sendViaAirDrop) {
                // 直接使用 URL 数组作为共享项
                if airdropService.canPerform(withItems: fileURLs) {
                    NSLog("开始执行 AirDrop")
                    airdropService.perform(withItems: fileURLs)
                } else {
                    NSLog("尝试使用 NSFilePromiseProvider")
                    
                    // 创建 NSFilePromiseProvider 数组
                    let providers = fileURLs.compactMap { url -> NSFilePromiseProvider? in
                        guard let fileType = try? url.resourceValues(forKeys: [.typeIdentifierKey]).typeIdentifier else {
                            return nil
                        }
                        
                        let provider = NSFilePromiseProvider(fileType: fileType, delegate: FilePromiseProvider(url: url))
                        provider.userInfo = ["url": url]
                        return provider
                    }
                    
                    if airdropService.canPerform(withItems: providers) {
                        NSLog("使用 NSFilePromiseProvider 执行 AirDrop")
                        airdropService.perform(withItems: providers)
                    } else {
                        NSLog("AirDrop 服务不可用，尝试打开 AirDrop 窗口")
                        // 打开 AirDrop 窗口
                        if let url = URL(string: "airdrop:") {
                            NSWorkspace.shared.open(url)
                            
                            // 等待窗口打开后复制文件
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                                let pasteboard = NSPasteboard.general
                                pasteboard.clearContents()
                                let success = pasteboard.writeObjects(fileURLs as [NSURL])
                                
                                if success {
                                    NSLog("文件已复制到剪贴板")
                                } else {
                                    NSLog("复制文件到剪贴板失败")
                                }
                            }
                        }
                    }
                }
            } else {
                NSLog("无法创建 AirDrop 服务")
                //showNotification(title: "错误", message: "AirDrop 服务不可用")
            }
        }
        
        actionHandlers[.fileInfo] = { _, urls in
            // 实现显示文件信息的逻辑
        }
        
        actionHandlers[.copyName] = { _, urls in
            // 实现复制文件名的逻辑
            let names = urls.map { $0.lastPathComponent }
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(names.joined(separator: "\n"), forType: .string)
        }
        
        actionHandlers[.cut] = { [weak self] _, urls in
            guard let self = self else { return }
            // 根据下拉选项决定是否隐藏文件
            let shouldHide = self.getDropdownSelection(for: .cut) == 1
            // 实现剪切逻辑
        }
        
        actionHandlers[.openTerminal] = { target, urls in
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/bin/open")
            task.arguments = ["-a", "terminal", "\(target)"]
            
            do {
                try task.run()
            } catch let error as NSError {
                NSLog("Failed to open Terminal.app: %@", error.description as NSString)
            }
        }
        
        actionHandlers[.createFolder] = { _, urls in
            guard let sourceURL = urls.first else { return }
            
            let fileManager = FileManager.default
            
            // 获取源文件所在的目录路径和文件名（不含扩展名）
            let parentDirectory = sourceURL.deletingLastPathComponent()
            let fileName = sourceURL.deletingPathExtension().lastPathComponent
            
            // 创建新文件夹的完整路径
            let newFolderURL = parentDirectory.appendingPathComponent(fileName)
            
            do {
                // 检查目标文件夹是否已存在
                var finalFolderURL = newFolderURL
                var counter = 1
                
                while fileManager.fileExists(atPath: finalFolderURL.path) {
                    // 如果文件夹已存在，添加数字后缀
                    finalFolderURL = parentDirectory.appendingPathComponent("\(fileName) (\(counter))")
                    counter += 1
                }
                
                // 创建文件夹
                try fileManager.createDirectory(at: finalFolderURL, 
                                             withIntermediateDirectories: true, 
                                             attributes: nil)
                
                NSLog("成功创建文件夹：\(finalFolderURL.path)")
                //showNotification(title: "成功", message: "已创建文件夹：\(fileName)")
                
            } catch {
                NSLog("创建文件夹失败：\(error.localizedDescription)")
                //showNotification(title: "错误", message: "创建文件夹失败：\(error.localizedDescription)")
            }
        }
        
        actionHandlers[.compressToZip] = { _, urls in
            guard !urls.isEmpty else { return }
            
            let fileManager = FileManager.default
            
            // 获取第一个文件的父目录作为压缩文件的存放位置
            let parentDirectory = urls[0].deletingLastPathComponent()
            
            // 如果只有一个文件，使用其文件名；如果有多个文件，使用 "Archive"
            let archiveName = urls.count == 1 ? 
                urls[0].deletingPathExtension().lastPathComponent : 
                "Archive"
            
            // 创建目标zip文件的URL
            var zipFileURL = parentDirectory.appendingPathComponent(archiveName).appendingPathExtension("zip")
            
            // 处理文件名冲突
            var counter = 1
            while fileManager.fileExists(atPath: zipFileURL.path) {
                zipFileURL = parentDirectory.appendingPathComponent("\(archiveName) (\(counter))").appendingPathExtension("zip")
                counter += 1
            }
            
            // 使用 ditto 命令进行压缩（macOS 自带的压缩工具）
            let task = Process()
            task.launchPath = "/usr/bin/ditto"
            task.arguments = ["-c", "-k", "--sequesterRsrc", "--keepParent"] + urls.map { $0.path } + [zipFileURL.path]
            
            let pipe = Pipe()
            task.standardError = pipe
            
            do {
                try task.run()
                task.waitUntilExit()
                
                if task.terminationStatus == 0 {
                    NSLog("成功创建压缩文件：\(zipFileURL.path)")
                    //showNotification(title: "压缩完成", message: "已创建：\(zipFileURL.lastPathComponent)")
                } else {
                    let data = pipe.fileHandleForReading.readDataToEndOfFile()
                    let error = String(data: data, encoding: .utf8) ?? "未知错误"
                    throw NSError(domain: "com.macgo.rightclicks",
                                 code: Int(task.terminationStatus),
                                 userInfo: [NSLocalizedDescriptionKey: error])
                }
            } catch {
                NSLog("压缩失败：\(error.localizedDescription)")
                //showNotification(title: "压缩失败", message: error.localizedDescription)
            }
        }
        
        actionHandlers[.delete] = { _, urls in
            NSLog("FinderSync: 开始删除操作")
            
            let connection = NSXPCConnection(serviceName: "dayu.MacGoRightClicks.ConfirmationService")
            
            // 添加错误处理
            connection.invalidationHandler = {
                NSLog("FinderSync: XPC 连接已失效")
            }
            
            connection.interruptionHandler = {
                NSLog("FinderSync: XPC 连接被中断")
            }
            
            NSLog("FinderSync: 设置接口")
            connection.remoteObjectInterface = NSXPCInterface(with: ConfirmationProtocol.self)
            
            NSLog("FinderSync: 恢复连接")
            connection.resume()
            
            guard let service = connection.remoteObjectProxy as? ConfirmationProtocol else {
                NSLog("FinderSync: ❌ 无法获取服务代理")
                return
            }
            
            NSLog("FinderSync: 请求用户确认")
            service.confirmDeletion(urls: urls) { confirmed in
                NSLog("FinderSync: 收到用户确认结果: \(confirmed)")
                
                if confirmed {
                    for url in urls {
                        let task = Process()
                        task.executableURL = URL(fileURLWithPath: "/bin/rm")
                        task.arguments = ["-rf", url.path]
                        
                        let pipe = Pipe()
                        task.standardError = pipe
                        
                        do {
                            try task.run()
                            task.waitUntilExit()
                            
                            if task.terminationStatus == 0 {
                                NSLog("FinderSync: 成功删除文件：\(url.path)")
                            } else {
                                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                                if let error = String(data: data, encoding: .utf8) {
                                    NSLog("FinderSync: 删除失败：\(error)")
                                }
                            }
                        } catch {
                            NSLog("FinderSync: 删除操作失败：\(error.localizedDescription)")
                        }
                    }
                }
                
                // 关闭连接
                connection.invalidate()
            }
        }
    }
    
    func handle(actionType: MenuItemActionType, target:URL, urls: [URL]) {
        if let handler = actionHandlers[actionType] {
            handler(target, urls)
        }
    }
    
    private func getDropdownSelection(for actionType: MenuItemActionType) -> Int {
        // 从 UserDefaults 获取下拉选项的选择
        return 0
    }
    
    // 添加显示通知的辅助方法
    private func showNotification(title: String, message: String) {
        let notification = NSUserNotification()
        notification.title = title
        notification.informativeText = message
        notification.soundName = NSUserNotificationDefaultSoundName
        
        NSUserNotificationCenter.default.deliver(notification)
    }
}

// 添加 FilePromiseProvider 类
class FilePromiseProvider: NSObject, NSFilePromiseProviderDelegate {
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

