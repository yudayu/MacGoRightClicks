//
//  AppDelegate.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//

import Cocoa

class AppDelegate: NSObject, NSApplicationDelegate {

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
    }
    
    @objc private func openPreferences() {
        // 实现打开偏好设置窗口的逻辑
    }
    
    func applicationWillTerminate(_ aNotification: Notification) {
        // Insert code here to tear down your application
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        return true
    }


}

