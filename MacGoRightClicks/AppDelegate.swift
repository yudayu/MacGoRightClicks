//
//  AppDelegate.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//

import Cocoa

class AppDelegate: NSObject, NSApplicationDelegate {

    var mainWindow: NSWindow! // 声明 mainWindow 属性

    func applicationDidFinishLaunching(_ aNotification: Notification) {
        // 创建窗口
        let windowSize = NSSize(width: 172, height: 548) // 窗口大小与左视图一致
        let windowRect = NSRect(origin: .zero, size: windowSize)
        mainWindow = NSWindow(contentRect: windowRect, styleMask: [.titled, .closable, .resizable, .fullSizeContentView], backing: .buffered, defer: false) // 初始化 mainWindow
        
        // 设置窗口背景为透明
        mainWindow.isOpaque = false
        mainWindow.backgroundColor = NSColor.clear
        
        // 设置窗口标题栏透明
        mainWindow.titlebarAppearsTransparent = true
        mainWindow.titleVisibility = .hidden
        
        // 设置窗口居中并显示
        mainWindow.center()
        mainWindow.makeKeyAndOrderFront(nil)
        
        // 添加自定义内容视图
        let contentView = CustomContentView(frame: windowRect)
        mainWindow.contentView = contentView
    
    }
    
    func applicationWillTerminate(_ aNotification: Notification) {
        // Insert code here to tear down your application
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        return true
    }


}

