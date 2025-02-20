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
        actionHandlers[.sendToDesktop] = { urls in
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
        
        actionHandlers[.airdrop] = { urls in
            // 使用 NSWorkspace 打开 AirDrop 并选择文件
            let workspace = NSWorkspace.shared
            let airdropURL = URL(string: "airdrop:")!
            
            // 首先打开 AirDrop
            workspace.open(airdropURL)
            
            // 等待一小段时间确保 AirDrop 窗口打开
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                // 然后使用 NSPasteboard 将文件拖放到 AirDrop
                let pasteboard = NSPasteboard.general
                pasteboard.clearContents()
                
                // 将文件URL添加到粘贴板
                let success = pasteboard.writeObjects(urls as [NSURL])
                
                if success {
                    // 模拟键盘快捷键 Command + V 来粘贴
                    let source = CGEventSource(stateID: .hidSystemState)
                    
                    // 创建按键事件
                    let cmdDown = CGEvent(keyboardEventSource: source, virtualKey: 0x37, keyDown: true)
                    let vDown = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: true)
                    let vUp = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: false)
                    let cmdUp = CGEvent(keyboardEventSource: source, virtualKey: 0x37, keyDown: false)
                    
                    // 设置 Command 修饰键
                    vDown?.flags = .maskCommand
                    vUp?.flags = .maskCommand
                    
                    // 发送按键事件
                    cmdDown?.post(tap: .cghidEventTap)
                    vDown?.post(tap: .cghidEventTap)
                    vUp?.post(tap: .cghidEventTap)
                    cmdUp?.post(tap: .cghidEventTap)
                    
                    NSLog("已将文件发送到 AirDrop")
                } else {
                    NSLog("准备 AirDrop 传输失败")
                }
            }
        }
        
        actionHandlers[.fileInfo] = { urls in
            // 实现显示文件信息的逻辑
        }
        
        actionHandlers[.copyName] = { urls in
            // 实现复制文件名的逻辑
            let names = urls.map { $0.lastPathComponent }
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(names.joined(separator: "\n"), forType: .string)
        }
        
        actionHandlers[.cut] = { [weak self] urls in
            guard let self = self else { return }
            // 根据下拉选项决定是否隐藏文件
            let shouldHide = self.getDropdownSelection(for: .cut) == 1
            // 实现剪切逻辑
        }
        
        // 注册更多处理器...
    }
    
    func handle(actionType: MenuItemActionType, urls: [URL]) {
        if let handler = actionHandlers[actionType] {
            handler(urls)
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
