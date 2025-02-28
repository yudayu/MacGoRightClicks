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
        
        // 确保应用程序激活并成为前台应用
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        
        // 如果有主窗口，确保它成为 key window
//        if let window = NSApp.windows.first {
//            window.makeKeyAndOrderFront(nil)
//        }
        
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
        guard let url = urls.first,
              url.scheme == "macgorightclicks",
              let host = url.host,
              let command = MainAppCommand(rawValue: host) else {
            return
        }
        
        // 从 URL 的查询参数中获取所有文件路径
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        if let queryItems = components?.queryItems {
            // 收集所有 path 开头的参数值
            let fileURLs = queryItems.compactMap { item -> URL? in
                guard item.name.hasPrefix("path"),
                      let path = item.value else {
                    return nil
                }
                return URL(fileURLWithPath: path)
            }
            
            if !fileURLs.isEmpty {
                FinderSyncHelper.handleCommand(command, forURLs: fileURLs)
            }
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        // 如果窗口存在但被隐藏了，就重新显示
        mainWindow.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        return true
    }
}
