//
//  AppDelegate.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//

import Cocoa
import Foundation

class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {

    var mainWindow: NSWindow! // 声明 mainWindow 属性
    private var contentViewController: CustomContentViewController! // 添加这行

    // 添加全局访问 CustomContentView 的方法
    static func getCustomContentView() -> CustomContentView? {
        return NSApp.mainWindow?.contentViewController?.view as? CustomContentView
    }
    
    static func getContentViewController() -> NSViewController? {
        return NSApp.mainWindow?.contentViewController as? NSViewController
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 确保 StatusBarManager 被初始化
        _ = StatusBarManager.shared
        
        // 监听打开偏好设置的通知
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(openPreferences),
                                               name: Notification.Name("OpenPreferences"),
                                               object: nil)
        
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(openContexMenuSetting),
                                               name: Notification.Name("OpenContexMenuSetting"),
                                               object: nil)
        
        // 创建窗口
        let windowSize = NSSize(width: 206.0, height: 660.0) // 窗口大小与左视图一致
        let windowRect = NSRect(origin: .zero, size: windowSize)
        mainWindow = NSWindow(contentRect: windowRect, styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false) // 初始化 mainWindow
        
        // 设置窗口背景为透明
        mainWindow.isOpaque = false
        mainWindow.backgroundColor = NSColor.clear
        
        // 设置窗口标题栏透明
        mainWindow.titlebarAppearsTransparent = true
        mainWindow.titleVisibility = .hidden
        
        // 初始化并设置内容视图控制器
        contentViewController = CustomContentViewController()
        mainWindow.contentViewController = contentViewController
        
        // 设置窗口居中并显示
        mainWindow.center()
        mainWindow.makeKeyAndOrderFront(nil)
        
        mainWindow.delegate = self
        
        // 检查是否通过 FinderSync 启动
//        if ProcessInfo.processInfo.environment["LAUNCHED_FROM_FINDER_SYNC"] == "1" {
//            // 获取启动参数
//            let arguments = CommandLine.arguments
//            if arguments.count >= 3 {  // 第一个参数是应用路径
//                let command = arguments[1]
//                let path = arguments[2]
//                
//                // 处理命令
//                switch command {
//                case "confirm":
//                    showConfirmDialog(forPath: path)
//                case "md5":
//                    // 处理 MD5 计算
//                    break
//                default:
//                    showConfirmDialog(forPath: path)
//                    //NSLog("未知命令: \(command)")
//                }
//            }
//        }
    }
    
    @objc private func openContexMenuSetting() {
        mainWindow.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        
        NotificationCenter.default.post(name: .showRightClickSettingView, object: nil)
    }
    
    @objc private func openPreferences() {
        mainWindow.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        
        NotificationCenter.default.post(name: .showPreferencesView, object: nil)
    }
    
    func applicationWillTerminate(_ aNotification: Notification) {
        // Insert code here to tear down your application
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        return true
    }
    
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        guard sender == mainWindow else {return true}
        sender.orderOut(nil) // 隐藏窗口
        return false // 阻止实际关闭
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        // ... 现有的 URL Scheme 处理代码 ...
        //NSLog("URL Scheme...")
        showConfirmDialog(forPath: "123123")
    }
    
    private func showConfirmDialog(forPath path: String) {
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.messageText = "确认删除"
            
            // 获取文件名
            let fileName = (path as NSString).lastPathComponent
            
            // 根据是否是文件夹显示不同的提示
            let isDirectory = (try? FileManager.default.attributesOfItem(atPath: path)[.type] as? FileAttributeType) == .typeDirectory
            alert.informativeText = "确定要删除"
            //isDirectory ?
                //"确定要删除文件夹"\(fileName)"及其所有内容吗？" :
                //"确定要删除"\(fileName)"吗？"
            
            alert.alertStyle = .warning
            
            // 自定义按钮文本
            alert.addButton(withTitle: "删除")  // 第一个按钮
            alert.addButton(withTitle: "取消")  // 第二个按钮
            
            // 激活应用并显示对话框
            NSApp.activate(ignoringOtherApps: true)
            
            let response = alert.runModal()
            
            // 处理用户选择
            if response == .alertFirstButtonReturn {
                // 用户点击了"删除"
                NSLog("用户确认删除：\(path)")
                
                // 保存"不再提示"的选择
                if let suppressionButton = alert.suppressionButton, suppressionButton.state == .on {
                    UserDefaults.standard.set(true, forKey: "DoNotShowDeleteConfirmation")
                }
                
                // 执行删除操作
                do {
                    try FileManager.default.removeItem(atPath: path)
                    NSLog("成功删除：\(path)")
                } catch {
                    // 删除失败时显示错误提示
                    let errorAlert = NSAlert()
                    errorAlert.messageText = "删除失败"
                    errorAlert.informativeText = error.localizedDescription
                    errorAlert.alertStyle = .critical
                    errorAlert.addButton(withTitle: "确定")
                    errorAlert.runModal()
                }
            } else {
                // 用户点击了"取消"
                NSLog("用户取消删除：\(path)")
            }
        }
    }
}
