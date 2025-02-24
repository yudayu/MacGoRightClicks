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
    private var deleteConfirmationListener: NSXPCListener?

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
        
        // 设置和启动 XPC 监听器
        //        deleteConfirmationListener = NSXPCListener(machServiceName: "dayu.MacGoRightClicks.DeleteConfirmationService")
        //        deleteConfirmationListener?.delegate = self
        //        deleteConfirmationListener?.resume()
        
//        do {
//            if #available(macOS 14.0, *) {
//                _ = try XPCSession(xpcService: "dayu.ConfirmationService")
//            }
//        } catch {
//            print("Failed to connect to listener, error: \(error)")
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
}

// 添加 XPC 监听器代理
//extension AppDelegate: NSXPCListenerDelegate {
//    func listener(_ listener: NSXPCListener, shouldAcceptNewConnection newConnection: NSXPCConnection) -> Bool {
//        // 配置连接
//        newConnection.exportedInterface = NSXPCInterface(with: ConfirmationProtocol.self)
//        print("!!!!! !!!!!!!!!!!!!!")
//        
//        // 创建并设置服务实例
//        let deleteService = ConfirmationService()
//        newConnection.exportedObject = deleteService
//        
//        // 启动连接
//        newConnection.resume()
//        
//        return true
//    }
//}
//
