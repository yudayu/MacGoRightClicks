//
//  AppDelegate.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//

import Cocoa
import OSLog
import Foundation
import StoreKit
import FinderSync
import ServiceManagement
import Security
import Darwin

@main
class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {

    var mainWindow: NSWindow! // 声明 mainWindow 属性
    private var contentViewController: CustomContentViewController! // 添加这行
    
    //判断是否由 url scheme 调起进程
    var isLaunchedByURLScheme = false
    var pendingURL: URL?
    
    // 缓存启动方式判断结果（必须在 applicationDidFinishLaunching 中尽早设置）
    private var isLaunchedAtLogin = false

    // 添加全局访问 CustomContentView 的方法
    static func getCustomContentView() -> CustomContentView? {
        return NSApp.mainWindow?.contentViewController?.view as? CustomContentView
    }
    
    static func getContentViewController() -> NSViewController? {
        return NSApp.mainWindow?.contentViewController as? NSViewController
    }

    // 添加属性来保存延时执行的工作项
    private var unresponsiveAlertWorkItem: DispatchWorkItem?
    
    // 弹窗队列管理器
    private var startupDialogQueue: [() -> Bool] = [] // 返回 true 表示需要显示，false 表示跳过
    private var isProcessingDialogQueue = false
    private var isWaitingForIAPWindow = false // 是否正在等待 IAP Window 关闭

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 初始化 LogManager
        LogManager.shared.initialize()
        
        // 尽早检测启动方式（Apple Event 只在启动早期可用）
        self.isLaunchedAtLogin = NSWorkspace.shared.launchedAsLogInItem
        NSLog("AppDelegate: isLaunchedAtLogin = \(self.isLaunchedAtLogin)")
        
        // 注意：URL Scheme 启动会在 application(_:open:) 方法中设置 isLaunchedByURLScheme
        
        // 安装器场景：用于 PKG postinstall 静默安装 Helper（以 root 运行时）
//        if CommandLine.arguments.contains("--install-helper") {
//#if STANDALONE
//            do {
//                let isRoot = geteuid() == 0
//                if isRoot {
//                    _ = try installPrivilegedHelper()
//                    exit(0)
//                } else {
//                    // 非 root 环境不执行静默安装
//                    exit(2)
//                }
//            } catch {
//                fputs("SMJobBless 静默安装失败: \(error)\n", stderr)
//                exit(1)
//            }
//#else
//            exit(0)
//#endif
//        }
        // 初始化 LocalizationManager（必须在其他组件之前初始化）
        _ = LocalizationManager.shared
        
        // 延迟初始化 StatusBarManager，避免在初始化时访问 LaunchAtStartupManager.shared 导致递归锁定
        // StatusBarManager 的 setupMenu() 会访问 LaunchAtStartupManager.shared.isContexMenuEnabled
        DispatchQueue.main.async {
            // 先获取实例
            let manager = StatusBarManager.shared
            // 再配置菜单（此时访问其他单例是安全的，因为 init 已经完成）
            manager.configure()
        }
        
        // 初始化语言设置
        initializeLanguageSettings()
        
        // 初始化云存储热键检测器
        CloudHotkeyDetector.shared.startMonitoring()
        
        // 延迟检查版本更新并自动启用右键菜单功能，避免在视图加载时触发递归初始化
        // 检查并初始化菜单（包括版本升级处理）
        self.checkAndInitializeMenus()
        
//        let defaults = UserDefaults.standard
//        let appDomain = Bundle.main.bundleIdentifier!
//        defaults.removePersistentDomain(forName: appDomain)
//        defaults.synchronize()
        
        // 初始化购买状态管理（集中监听与广播）
        // 注意：PurchaseManager.shared.initialize() 内部已经包含了 checkActivation() 调用
        // 必须等待初始化完成后再显示窗口，确保状态检查完成
        print("AppDelegate: 开始初始化 PurchaseManager")
        Task {
            await PurchaseManager.shared.initialize()
            print("AppDelegate: PurchaseManager 初始化完成，开始设置窗口")
            
            // 初始化完成后，再设置窗口和显示 TrialReminderPanel
            await MainActor.run {
                //处理试用期时间：
                ActivationManager.shared.recordFirstLaunch()
                
                setupNotificationObserver()
                setupMainWindow()
            }
        }
        
        //如果是试用期/订阅过期 直接禁用右键功能（延迟到窗口创建后，避免递归初始化）
        Task { @MainActor in
            if PurchaseManager.shared.canUseApp == false {
                //            LaunchAtStartupManager.shared.setAppEnable(false)
            }
        }
        
        // 延迟设置菜单，确保应用完全启动
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.setupMainMenu()
        }
        
        // 脚本初始化已移至版本升级逻辑中
        
#if STANDALONE
        // STANDALONE版本：checkActivation() 已在 PurchaseManager.shared.initialize() 中调用
        // 触发主应用加入 FDA 候选列表（静默触碰受保护路径）
        Task { @MainActor in
            FDAHelper.triggerCandidate()
        }
        
        // 每次启动App时都执行 pluginkit 命令确保扩展被启用
        let command = "pluginkit -e 'use' -i com.MacGo.RightClicks.FinderSyncExt"
        let task = Process()
        task.launchPath = "/bin/sh"
        task.arguments = ["-c", command]
        try? task.run()
#endif
        
        // 保存当前版本号到 SharedDefaults，用于首次安装检测和版本升级逻辑
        saveCurrentVersionToSharedDefaults()
        
        // 初始化弹窗队列（但不立即启动，等待 TrialReminderPanel 关闭后）
        setupStartupDialogQueue()
    }
    
    // 判断是否应该在启动时显示主窗口
    private func shouldShowMainWindowOnLaunch() -> Bool {
        // 如果是通过 URL Scheme 启动的，不显示主窗口
        if isLaunchedByURLScheme {
            NSLog("AppDelegate: 不显示主窗口 - URL Scheme 启动")
            return false
        }
        
        // 使用缓存的启动方式判断结果
        if isLaunchedAtLogin {
            NSLog("AppDelegate: 不显示主窗口 - Launch at Login")
            return false
        }
        
        NSLog("AppDelegate: 显示主窗口 - 用户手动启动")
        return true
    }
    
    // MARK: - 弹窗队列管理
    private func setupStartupDialogQueue() {
        startupDialogQueue = [
            // 1. Finder 扩展引导
            { [weak self] in
                guard let self = self else { return false }
                // 如果 Finder 扩展已激活，不需要显示
                guard !RightClickMenuKit.checkExtensionEnabled() else {
                    return false
                }
                // 如果是通过登录项启动的，不显示引导面板（用户可能不在）
                if NSWorkspace.shared.launchedAsLogInItem {
                    return false
                }
                return true
            },
            // 2. 开机自启动提示
            { [weak self] in
                guard let self = self else { return false }
                // 如果是通过登录项启动的，不显示提示（用户可能不在）
                if NSWorkspace.shared.launchedAsLogInItem {
                    return false
                }
                // 如果是通过 URL Scheme 启动的，不显示提示
                if self.isLaunchedByURLScheme {
                    return false
                }
                // 检查是否已经询问过
                guard let sharedDefaults = UserDefaults(suiteName: "group.32PM2B225A.MacGo.RightMenu") else {
                    return false
                }
                let hasAskedForLaunchAtStartup = sharedDefaults.bool(forKey: "HasAskedForLaunchAtStartup")
                let isCurrentlyEnabled = LaunchAtStartupManager.shared.isEnabled
                // 只有在之前没有询问过，且当前没有启用时，才显示询问
                return !hasAskedForLaunchAtStartup && !isCurrentlyEnabled
            },
            // 3. 更新检查（这个不会立即显示弹窗，只是触发检查）
            { [weak self] in
                guard let self = self else { return false }
                // 检查是否有待安装的更新包（非 APP_STORE 版本）
                #if !APP_STORE
                if let pendingUpdateURL = UpdateManager.shared.checkPendingUpdate() {
                    // 有待安装的更新包，自动安装（用户之前选择了"稍后安装"）
                    print("发现待安装的更新包，自动安装")
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                        UpdateManager.shared.installUpdate(from: pendingUpdateURL)
                    }
                    return false // 这个不会显示弹窗，只是触发安装
                }
                #endif
                // 检查是否启用了自动升级模式
                let updateMode = UserDefaults.standard.integer(forKey: "updateMode")
                if updateMode == 0 { // 自动升级模式
                    // 启动时强制检查更新（不判断时间间隔）
                    UpdateManager.shared.checkForUpdatesSilentlyForced()
                }
                return false // 更新检查不会立即显示弹窗，只是触发检查
            }
        ]
    }
    
    private func processNextStartupDialog() {
        // 如果正在处理队列，直接返回
        guard !isProcessingDialogQueue else { return }
        
        // 如果队列为空，结束处理
        guard !startupDialogQueue.isEmpty else { return }
        
        // 检查 IAP Window 是否打开，如果打开则等待关闭
        if iapPurchaseWindowController != nil && iapPurchaseWindowController?.window?.isVisible == true {
            // IAP Window 正在显示，等待关闭后再继续
            if !isWaitingForIAPWindow {
                isWaitingForIAPWindow = true
                // 监听 IAP Window 关闭事件
                setupIAPWindowCloseObserver()
            }
            return
        }
        
        // 如果之前正在等待 IAP Window，现在可以继续了
        isWaitingForIAPWindow = false
        
        // 标记为正在处理
        isProcessingDialogQueue = true
        
        // 获取第一个任务
        let shouldShow = startupDialogQueue.removeFirst()
        
        // 检查是否需要显示
        guard shouldShow() else {
            // 不需要显示，等待3秒后处理下一个
            isProcessingDialogQueue = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                self.processNextStartupDialog()
            }
            return
        }
        
        // 根据队列位置确定显示哪个弹窗
        let dialogIndex = 3 - startupDialogQueue.count - 1
        
        switch dialogIndex {
        case 0:
            // Finder 扩展引导
            // EnableFinderSyncGuidePanel.show() 是同步的 modal，会阻塞直到窗口关闭
            EnableFinderSyncGuidePanel.show()
            // show() 返回时，窗口已经关闭，等待3秒后处理下一个
            onDialogClosed()
        case 1:
            // 开机自启动提示
            showLaunchAtStartupPromptWithCallback()
            // runModal() 返回时，窗口已经关闭，等待3秒后处理下一个
            onDialogClosed()
        case 2:
            // 更新检查（这个不会显示弹窗，直接完成）
            onDialogClosed()
        default:
            onDialogClosed()
        }
    }
    
    private var iapWindowCloseObserver: NSObjectProtocol?
    
    /// 在 TrialReminderPanel 关闭后启动弹窗队列
    /// 如果显示了 IAP Window，则等待 IAP Window 关闭后再启动
    private func startStartupDialogQueueAfterTrialReminder() {
        print("AppDelegate: TrialReminderPanel 已关闭，检查是否需要等待 IAP Window")
        
        // 检查 IAP Window 是否打开
        if let iapWindow = iapPurchaseWindowController?.window,
           iapWindow.isVisible {
            print("AppDelegate: IAP Window 正在显示，等待关闭后再启动弹窗队列")
            // IAP Window 正在显示，设置观察者等待关闭
            setupIAPWindowCloseObserverForStartupQueue()
        } else {
            print("AppDelegate: 没有 IAP Window，延迟启动弹窗队列")
            // 没有 IAP Window，延迟启动弹窗队列（给应用一些时间完成初始化）
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self.processNextStartupDialog()
            }
        }
    }
    
    private func setupIAPWindowCloseObserverForStartupQueue() {
        // 移除之前的观察者
        if let observer = iapWindowCloseObserver {
            NotificationCenter.default.removeObserver(observer)
            iapWindowCloseObserver = nil
        }
        
        // 如果 IAP Window 不存在或不可见，直接启动队列
        guard let iapWindow = iapPurchaseWindowController?.window,
              iapWindow.isVisible else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self.processNextStartupDialog()
            }
            return
        }
        
        // 监听 IAP Window 关闭事件
        iapWindowCloseObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: iapWindow,
            queue: .main
        ) { [weak self] notification in
            guard let self = self else { return }
            // 检查是否是 IAP Window 关闭
            if let window = notification.object as? NSWindow,
               window == self.iapPurchaseWindowController?.window {
                print("AppDelegate: IAP Window 已关闭，启动弹窗队列")
                // IAP Window 已关闭，移除观察者
                if let observer = self.iapWindowCloseObserver {
                    NotificationCenter.default.removeObserver(observer)
                    self.iapWindowCloseObserver = nil
                }
                // 等待3秒后启动弹窗队列
                DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                    self.processNextStartupDialog()
                }
            }
        }
    }
    
    private func setupIAPWindowCloseObserver() {
        // 移除之前的观察者
        if let observer = iapWindowCloseObserver {
            NotificationCenter.default.removeObserver(observer)
            iapWindowCloseObserver = nil
        }
        
        // 如果 IAP Window 不存在或不可见，不需要设置观察者
        guard let iapWindow = iapPurchaseWindowController?.window,
              iapWindow.isVisible else {
            return
        }
        
        // 监听 IAP Window 关闭事件
        iapWindowCloseObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: iapWindow,
            queue: .main
        ) { [weak self] notification in
            guard let self = self else { return }
            // 检查是否是 IAP Window 关闭
            if let window = notification.object as? NSWindow,
               window == self.iapPurchaseWindowController?.window {
                // IAP Window 已关闭，移除观察者
                if let observer = self.iapWindowCloseObserver {
                    NotificationCenter.default.removeObserver(observer)
                    self.iapWindowCloseObserver = nil
                }
                // 等待3秒后继续处理弹窗队列
                self.isWaitingForIAPWindow = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                    self.processNextStartupDialog()
                }
            }
        }
    }
    
    private func onDialogClosed() {
        // 标记为处理完成
        isProcessingDialogQueue = false
        
        // 等待3秒后处理下一个
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            self.processNextStartupDialog()
        }
    }
    
    private func showLaunchAtStartupPromptWithCallback() {
        // 显示开机自启动提示
        let alert = NSAlert()
        alert.messageText = NSLocalizedString("是否设置为开机自动启动？", comment: "Ask user to enable launch at startup")
        alert.informativeText = NSLocalizedString("您可以在设置中随时更改此选项。", comment: "You can change this option in settings at any time.")
        alert.addButton(withTitle: NSLocalizedString("是", comment: "Yes"))
        alert.addButton(withTitle: NSLocalizedString("否", comment: "No"))
        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            // 设置开机自启动
            LaunchAtStartupManager.shared.setLaunchAtStartup(enabled: true)
        }
        // 无论用户选择什么，都标记为已询问过（保存到 SharedDefaults）
        if let sharedDefaults = UserDefaults(suiteName: "group.32PM2B225A.MacGo.RightMenu") {
            sharedDefaults.set(true, forKey: "HasAskedForLaunchAtStartup")
            sharedDefaults.synchronize()
        }
    }
    
    // 检查 Finder 扩展是否已激活，如果未激活则显示引导面板
    private func checkAndShowFinderSyncGuideIfNeeded() {
        // 如果 Finder 扩展已激活，不需要显示
        guard !RightClickMenuKit.checkExtensionEnabled() else {
            return
        }
        
        // 如果是通过登录项启动的，不显示引导面板（用户可能不在）
        if NSWorkspace.shared.launchedAsLogInItem {
            return
        }
        
        // 显示引导面板（每次启动都检查，不记录标志）
        // 设置逻辑已封装在 EnableFinderSyncGuidePanel 内部
        EnableFinderSyncGuidePanel.show()
    }
    
    // 检查并显示开机自动运行提示（首次运行时）
    private func checkAndShowLaunchAtStartupPrompt() {
        // 如果是通过登录项启动的，不显示提示（用户可能不在）
        if NSWorkspace.shared.launchedAsLogInItem {
            return
        }
        
        // 如果是通过 URL Scheme 启动的，不显示提示
        if isLaunchedByURLScheme {
            return
        }
        
        // 调用已有的方法显示提示
        showSetLauchAtStartup()
    }
    
    public func echoFinderSync(){
        DistributedNotificationCenter.default().postNotificationName(
            .macGOEcho,
            object: nil,
            userInfo: nil,
            deliverImmediately: true
        )
        
        let workItem = DispatchWorkItem { [weak self] in
            // 不再通过echo 显示 提示
//            self?.showFinderSyncUnresponsiveAlert()
        }
        self.unresponsiveAlertWorkItem = workItem
        
        // 延时执行工作项
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0, execute: workItem)
    }
    
    
    @MainActor
    @objc private func openContexMenuSetting() {
        // 显示主窗口并激活应用
        showMainWindowWithDockIcon()
        
        // 发送通知显示右键操作功能页面（SUIRightClickOperationsModalView）
        NotificationCenter.default.post(name: .rightClickOperationsClicked, object: nil)
    }
    
    @MainActor
    @objc private func openPreferences() {
        // 显示主窗口并激活应用
        showMainWindowWithDockIcon()
        
        // 发送通知显示偏好设置页面
        NotificationCenter.default.post(name: .preferencesClicked, object: nil)
    }
    
    // 添加属性来保持窗口控制器的引用
    private var activationWindowController: ActivationCodeWindowController?
    private var updateWindowController: UpdateWindowController?
    private var iapPurchaseWindowController: IAPPurchaseWindowController?
    
    @MainActor
    @objc private func openActivationView() {
        // 显示主窗口并激活应用
        showMainWindowWithDockIcon()
        
        // 如果已有激活码窗口打开，先关闭
        if let existingController = activationWindowController {
            existingController.close()
        }
        
        // 创建激活码窗口控制器
        activationWindowController = ActivationCodeWindowController { email, activationCode in
            // 处理激活码提交的回调
            print("激活码提交: 邮箱=\(email), 激活码=\(activationCode)")
        }
        
        // 显示激活码窗口
        activationWindowController?.showWindow()
    }
    
    @MainActor
    @objc private func openIAPPurchaseView() {
        // 显示主窗口并激活应用
        showMainWindowWithDockIcon()
        
        // 如果已有IAP购买窗口打开，先关闭
        if let existingIAPController = iapPurchaseWindowController {
            existingIAPController.close()
        }
        
        // 创建IAP购买窗口控制器
        iapPurchaseWindowController = IAPPurchaseWindowController { [weak self] success in
            // 处理购买完成的回调
            print("IAP购买完成: 成功=\(success)")
            if success {
                // 购买成功，关闭IAP窗口
                self?.iapPurchaseWindowController?.close()
                self?.iapPurchaseWindowController = nil
            }
        }
        
        // 显示IAP购买窗口
        iapPurchaseWindowController?.showWindow()
        
        // 检查是否需要为启动弹窗队列设置观察者
        // 如果弹窗队列还没有开始（startupDialogQueue 不为空且未处理），说明可能是从 TrialReminderPanel 打开的
        if !startupDialogQueue.isEmpty && !isProcessingDialogQueue {
            print("AppDelegate: 从 TrialReminderPanel 打开了 IAP Window，设置观察者等待关闭")
            setupIAPWindowCloseObserverForStartupQueue()
        } else if isWaitingForIAPWindow || isProcessingDialogQueue {
            // 如果弹窗队列正在等待或处理中，设置观察者
            setupIAPWindowCloseObserver()
        }
    }
    
    // MARK: - 统一的更新窗口显示方法
    @objc private func showUpdateWindow() {
        // 如果已有更新窗口打开，直接激活现有窗口
        if let existingController = updateWindowController {
            existingController.window?.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        
        // 创建更新窗口控制器并保存引用
        updateWindowController = UpdateWindowController { [weak self] in
            // 窗口关闭时的处理 - 清理引用
            print("AppDelegate: 更新窗口关闭回调被调用")
            self?.updateWindowController = nil
        }
        
        // 显示更新窗口
        updateWindowController?.showWindow()
    }
    
    // MARK: - 显示安装提示窗口（用于自动升级模式）
    @objc private func showUpdateInstallPrompt(_ notification: Notification) {
        guard let fileURL = notification.object as? URL else { return }
        
        // 如果已有更新窗口打开，直接激活现有窗口
        if let existingController = updateWindowController {
            existingController.window?.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        
        // 创建更新窗口控制器，直接显示安装提示界面
        updateWindowController = UpdateWindowController(onClose: { [weak self] in
            print("AppDelegate: 安装提示窗口关闭回调被调用")
            self?.updateWindowController = nil
        }, initialFileURL: fileURL)
        
        // 显示更新窗口
        updateWindowController?.showWindow()
    }
    
    // MARK: - 强制关闭更新窗口的方法
    private func closeUpdateWindow() {
        updateWindowController?.close()
        updateWindowController = nil
    }
    
    @MainActor
    @objc private func hiding() {
        hideMainWindowWithoutDockIcon()
    }
    
    @objc private func about() {
        // 创建自定义窗口类
        class CustomWindow: NSWindow {
            override var canBecomeKey: Bool {
                return true
            }
        }
        
        // 使用 weak 变量来存储窗口引用
        weak var aboutWindow: CustomWindow?
        
        let window = CustomWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 440),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        
        aboutWindow = window
        
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.acceptsMouseMovedEvents = true
        
        // 创建自定义视图作为内容视图
        class ContentView: NSView {
            weak var parentWindow: CustomWindow?
            
            override func draw(_ dirtyRect: NSRect) {
                let gradient = NSGradient(colors: [
                    NSColor(red: 0.95, green: 0.95, blue: 1.0, alpha: 1.0),
                    NSColor(red: 1.0, green: 0.95, blue: 0.95, alpha: 1.0)
                ])
                
                let path = NSBezierPath(roundedRect: bounds, xRadius: 10, yRadius: 10)
                gradient?.draw(in: path, angle: 45)
            }
            
            override func mouseDown(with event: NSEvent) {
                if let window = self.window {
                    window.orderOut(nil)
                    // 让系统自动处理窗口的释放
                    DispatchQueue.main.async {
                        self.parentWindow = nil
                    }
                }
            }
        }
        
        let contentView = ContentView()
        contentView.parentWindow = window
        window.contentView = contentView
        
        // 图标
        let imageView = NSImageView(frame: NSRect(x: 160, y: 287, width: 80, height: 80))
        imageView.image = NSImage(named: "AppIcon")
        imageView.imageScaling = .scaleProportionallyUpOrDown
        contentView.addSubview(imageView)
        
        // 应用名称
        let titleLabel = NSTextField(labelWithString: NSLocalizedString("MacGo右键", comment: "App name"))
        titleLabel.font = .systemFont(ofSize: 26, weight: .medium)
        titleLabel.frame = NSRect(x: 0, y: 214, width: 400, height: 36)
        titleLabel.alignment = .center
        contentView.addSubview(titleLabel)
        
        // 版本号
        var version = "版本：1.0.0 (20250213)"
        
//        if let path = Bundle.main.path(forResource: "build_date", ofType: "txt"),
//           let buildVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String,
//           let ver = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String {
//            //print("编译日期是：\(buildDate)")
//            version = "版本：\(ver) (\(buildVersion))"
//        }
        if let ver = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String {
            version = "版本：\(ver)"
        }
        if let buildNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String {
        //if let buildVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String {
            print("编译日期是：\(buildNumber)")
            version = version + " (\(buildNumber))"
        }
        let versionLabel = NSTextField(labelWithString: version)
        versionLabel.font = .systemFont(ofSize: 14)
        versionLabel.textColor = .secondaryLabelColor
        versionLabel.frame = NSRect(x: 0, y: 184, width: 400, height: 20)
        versionLabel.alignment = .center
        contentView.addSubview(versionLabel)
        
        // 网站链接
        let x = (400.0-65.0)/2.0
        let linkButton = NSButton(frame: NSRect(x: x, y: 133, width: 65, height: 20))
        let attributedTitle = NSAttributedString(
            string: "macgo.cn",
            attributes: [
                .foregroundColor: NSColor.linkColor,
                .underlineStyle: NSUnderlineStyle.single.rawValue,
                .font: NSFont.systemFont(ofSize: 14)
            ]
        )
        linkButton.attributedTitle = attributedTitle
        linkButton.bezelStyle = .inline
        linkButton.isBordered = false
        linkButton.target = self
        linkButton.action = #selector(openWebsite)
        contentView.addSubview(linkButton)
        
        // 版权信息
        let copyrightLabel = NSTextField(labelWithString: NSLocalizedString("©2021-2025 Guangzhou Huamai Digital Technology\nCo., Ltd. All Rights Reserved", comment: "Copyright text"))
        copyrightLabel.font = .systemFont(ofSize: 12)
        copyrightLabel.textColor = .secondaryLabelColor
        copyrightLabel.frame = NSRect(x: 20, y: 47, width: 380, height: 40)
        copyrightLabel.alignment = .center
        copyrightLabel.isSelectable = false
        contentView.addSubview(copyrightLabel)
        
        window.level = .floating
        window.center()  // 确保窗口居中
        
        // 激活窗口并显示在最前面
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    @objc private func openWebsite() {
        if let url = URL(string: "https://macgo.cn") {
            NSWorkspace.shared.open(url)
        }
    }
    
    @objc private func quit() {
        NSApp.terminate(nil)
    }
    
    func applicationWillTerminate(_ aNotification: Notification) {
        // 停止云存储热键检测
        CloudHotkeyDetector.shared.stopMonitoring()
        
        // 清理 IAP Window 关闭观察者
        if let observer = iapWindowCloseObserver {
            NotificationCenter.default.removeObserver(observer)
            iapWindowCloseObserver = nil
        }
        
        // 清理窗口控制器
        updateWindowController?.close()
        updateWindowController = nil
        activationWindowController?.close()
        activationWindowController = nil
        iapPurchaseWindowController?.close()
        iapPurchaseWindowController = nil
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        return true
    }
    
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        guard sender == mainWindow else {return true}
        hideMainWindowWithoutDockIcon() // 隐藏窗口并隐藏Dock图标
        return false // 阻止实际关闭
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        // 标记为通过 URL Scheme 启动
        self.isLaunchedByURLScheme = true
        NSLog("AppDelegate: URL Scheme detected, isLaunchedByURLScheme = true")
        
        for url in urls {


            guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
                  let command = components.host.flatMap({ MainAppCommand(rawValue: $0) }) else {
                
                continue
            }
            
            // 解析参数
            let queryItems = components.queryItems ?? []
            let pathsString = queryItems.first(where: { $0.name == "paths" })?.value ?? ""
            let paths = pathsString.split(separator: ",").map { String($0) }
            
            // 获取通知名称
            let notificationName = queryItems.first(where: { $0.name == "notification" })?.value
            
            // 处理命令
            switch command {
            case .requestAuthorization:
                if let path = paths.first, !path.isEmpty {
                    let folderURL = URL(fileURLWithPath: path)
                    showAuthorizationPanel(for: folderURL, notificationName: notificationName)
                }
            default:
                // 处理其他命令
                let urls = paths.map { URL(fileURLWithPath: $0) }
                FinderSyncHelper.handleCommand(command, forURLs: urls)
            }
        }
    }

    func showAuthorizationPanel(for url: URL, notificationName: String?) {
        let panel = AuthorizationPanel(for: url)
        panel.notificationName = notificationName // 传递通知名称
        panel.beginAuthorization {}
    }
    

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        // 如果窗口存在但被隐藏了，就重新显示并显示Dock图标
        showMainWindowWithDockIcon()
        return true
    }
    
    // MARK: - 应用激活时检查更新
    func applicationDidBecomeActive(_ notification: Notification) {
        // 应用被激活时，检查是否应该检查更新（超过24小时）
        #if APP_STORE
        // APP_STORE 版本：检查是否应该检查更新
        let updateMode = UserDefaults.standard.integer(forKey: "updateMode")
        if updateMode == 0 { // 自动升级模式
            UpdateManager.shared.checkForUpdatesSilentlyIfNeeded()
        }
        #else
        // 非 APP_STORE 版本：检查是否应该检查更新
        let updateMode = UserDefaults.standard.integer(forKey: "updateMode")
        if updateMode == 0 { // 自动升级模式
            UpdateManager.shared.checkForUpdatesSilentlyIfNeeded()
        }
        #endif
    }

    @objc private func handleFinderSyncEchoResponse(_ notification: Notification) {
        NSLog("recv echo msg")
        // 直接取消警告显示
        unresponsiveAlertWorkItem?.cancel()
        unresponsiveAlertWorkItem = nil
    }

    /// 当未收到 Finder Sync Extension 的响应时显示警告
    public func showFinderSyncUnresponsiveAlert() {
//        if FIFinderSyncController.isExtensionEnabled == false {
//            EnableFinderSyncGuidePanel.show {
//                let currentVersion = ProcessInfo.processInfo.operatingSystemVersion
//                if currentVersion.majorVersion < 15 || (currentVersion.majorVersion == 15 && currentVersion.minorVersion > 2) {
//                    FIFinderSyncController.showExtensionManagementInterface()
//                } else {
//                    // 创建并配置 NSTask 来打开终端
//                    // 用户点击了"立即设置"按钮
//                    // 可以在这里复制命令到剪贴板
//                    let pasteboard = NSPasteboard.general
//                    pasteboard.clearContents()
//                    pasteboard.setString("pluginkit -e 'use' -i com.MacGo.RightClicks.FinderSyncExt;killall Finder", forType: .string)
//                    
//                    // 打开终端
//                    let task = Process()
//                    task.launchPath = "/usr/bin/open"
//                    task.arguments = ["-a", "Terminal"]
//                    try? task.run()
//                }
//            }
//        }
    }
    
    public func showSetLauchAtStartup(){
        // 使用 SharedDefaults 来判断是否首次运行，因为它在卸载时会被彻底删除
        guard let sharedDefaults = UserDefaults(suiteName: "group.32PM2B225A.MacGo.RightMenu") else {
            NSLog("无法访问 App Group UserDefaults")
            return
        }
        
        let hasAskedForLaunchAtStartup = sharedDefaults.bool(forKey: "HasAskedForLaunchAtStartup")
        let isCurrentlyEnabled = LaunchAtStartupManager.shared.isEnabled
        
        // 只有在之前没有询问过，且当前没有启用时，才显示询问
        if !hasAskedForLaunchAtStartup && !isCurrentlyEnabled {
            DispatchQueue.main.async {
                let alert = NSAlert()
                alert.messageText = NSLocalizedString("是否设置为开机自动启动？", comment: "Ask user to enable launch at startup")
                alert.informativeText = NSLocalizedString("您可以在设置中随时更改此选项。", comment: "You can change this option in settings at any time.")
                alert.addButton(withTitle: NSLocalizedString("是", comment: "Yes"))
                alert.addButton(withTitle: NSLocalizedString("否", comment: "No"))
                let response = alert.runModal()
                if response == .alertFirstButtonReturn {
                    // 设置开机自启动
                    LaunchAtStartupManager.shared.setLaunchAtStartup(enabled: true)
                }
                // 无论用户选择什么，都标记为已询问过（保存到 SharedDefaults）
                sharedDefaults.set(true, forKey: "HasAskedForLaunchAtStartup")
                sharedDefaults.synchronize()
            }
        }
    }
    
    // MARK: - 保存当前版本到 SharedDefaults
    /// 保存当前应用版本号到 SharedDefaults，用于首次安装检测和版本升级逻辑
    /// SharedDefaults 在卸载后会被彻底删除，因此可以可靠地检测首次安装
    private func saveCurrentVersionToSharedDefaults() {
        guard let sharedDefaults = UserDefaults(suiteName: "group.32PM2B225A.MacGo.RightMenu") else {
            NSLog("无法访问 App Group UserDefaults")
            return
        }
        
        // 获取当前版本号
        guard let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String else {
            NSLog("无法获取当前应用版本号")
            return
        }
        
        // 检查是否已保存过版本号（用于判断是否首次安装）
        let savedVersion = sharedDefaults.string(forKey: "AppVersion")
        
        if savedVersion == nil {
            NSLog("首次安装检测: 这是首次安装或重新安装")
        } else if savedVersion != currentVersion {
            NSLog("版本升级检测: 从 \(savedVersion ?? "unknown") 升级到 \(currentVersion)")
        }
        
        // 保存当前版本号
        sharedDefaults.set(currentVersion, forKey: "AppVersion")
        sharedDefaults.synchronize()
        
        NSLog("已保存应用版本号到 SharedDefaults: \(currentVersion)")
    }
    
    //MARK: 初始化主界面
    private func setupNotificationObserver(){
        // 监听打开偏好设置的通知
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(openPreferences),
                                               name: Notification.Name("OpenPreferences"),
                                               object: nil)
        
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(openContexMenuSetting),
                                               name: Notification.Name("OpenContexMenuSetting"),
                                               object: nil)
        
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(openActivationView),
                                               name: .showActiveView, //Notification.Name(.showActiveView),
                                               object: nil)
        
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(openIAPPurchaseView),
                                               name: .showIAPPurchaseView,
                                               object: nil)
        
        // 监听显示更新窗口的通知
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(showUpdateWindow),
                                               name: Notification.Name("ShowUpdateWindow"),
                                               object: nil)
        
        // 监听显示安装提示的通知（用于自动升级模式）
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(showUpdateInstallPrompt(_:)),
                                               name: Notification.Name("ShowUpdateInstallPrompt"),
                                               object: nil)
        
        DistributedNotificationCenter.default.addObserver(
            self,
            selector: #selector(handleFinderSyncEchoResponse(_:)),
            name: .finderSyncEcho,
            object: nil
        )
    }
    
    @MainActor private func setupMainWindow() {
        if mainWindow != nil { return }

        // 创建窗口
        let windowSize = NSSize(width: 238.0, height: 604.0)
        let windowRect = NSRect(origin: .zero, size: windowSize)
        mainWindow = NSWindow(contentRect: windowRect, styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
        
        // 设置窗口背景为透明
        mainWindow.isOpaque = false
        mainWindow.backgroundColor = NSColor.clear
        
        // 设置窗口标题栏透明
        mainWindow.titlebarAppearsTransparent = true
        mainWindow.titleVisibility = .hidden
        
        // 初始化并设置内容视图控制器
        contentViewController = CustomContentViewController()
        mainWindow.contentViewController = contentViewController
        
        // 设置窗口圆角
        mainWindow.contentView?.wantsLayer = true
        mainWindow.contentView?.layer?.cornerRadius = 20
        mainWindow.contentView?.layer?.masksToBounds = true
        
        // 彻底隐藏黄灯和绿灯，只保留红灯
        setupWindowButtons()
        
        mainWindow.delegate = self
        
        // 延迟检查购买状态，避免在视图加载时触发递归初始化
        Task { @MainActor in
            print("AppDelegate: 准备显示 TrialReminderPanel，当前状态: \(PurchaseManager.shared.currentStatus)")
            // 在显示主窗口之前，先显示试用提醒面板
            let shouldShowMainWindow = shouldShowMainWindowOnLaunch()
            if shouldShowMainWindow {
                let currentStatus = PurchaseManager.shared.currentStatus
                print("AppDelegate: 检查是否需要显示 TrialReminderPanel，状态: \(currentStatus)")
                if currentStatus == .expiredSubscription ||
                    currentStatus == .never || currentStatus == .expiredTrial {
                    // 显示试用提醒面板，并在用户点击继续后显示主窗口
                    print("AppDelegate: 显示 TrialReminderPanel")
                    TrialReminderPanel.show { [weak self] in
                        self?.showMainWindowWithDockIcon()
                        // TrialReminderPanel 关闭后，检查是否需要等待 IAP Window
                        self?.startStartupDialogQueueAfterTrialReminder()
                    }
                } else {
                      self.showMainWindowWithDockIcon()
                      // 不需要显示 TrialReminderPanel，直接启动弹窗队列
                      self.startStartupDialogQueueAfterTrialReminder()
                }
            } else {
                if NSWorkspace.shared.launchedAsLogInItem == true {
                    let currentStatus = PurchaseManager.shared.currentStatus
                    if currentStatus == .expiredSubscription ||
                        currentStatus == .never || currentStatus == .expiredTrial  {
                        print("AppDelegate: 登录项启动，显示 TrialReminderPanel")
                        TrialReminderPanel.show { [weak self] in
                            // TrialReminderPanel 关闭后，检查是否需要等待 IAP Window
                            self?.startStartupDialogQueueAfterTrialReminder()
                        }
                    } else {
                        // 不需要显示 TrialReminderPanel，直接启动弹窗队列
                        startStartupDialogQueueAfterTrialReminder()
                    }
                } else {
                    // 不需要显示 TrialReminderPanel，直接启动弹窗队列
                    startStartupDialogQueueAfterTrialReminder()
                }
                // 如果不显示主窗口，则设置为辅助应用（无Dock图标）
                NSApp.setActivationPolicy(.accessory)
                    
            }
        }
    }
    
    private func setupMainMenu() {
        // 创建主菜单
        let mainMenu = NSMenu()
        NSApp.mainMenu = mainMenu
        
        print("🔧 正在设置主菜单...")
        
        // 添加应用菜单
        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)
        
        let appMenu = NSMenu(title: NSLocalizedString("MacGo右键", comment: "App Display Name"))
        appMenuItem.submenu = appMenu
        
        // "关于"菜单项
        let aboutItem = NSMenuItem(title: NSLocalizedString("关于MacGO右键", comment: "About menu item"), action: #selector(about), keyEquivalent: "")
        aboutItem.target = self
        appMenu.addItem(aboutItem)
        
        appMenu.addItem(NSMenuItem.separator()) // 添加分隔线
        
        let openPreferencesItem = NSMenuItem(title: NSLocalizedString("偏好设置", comment: "Preferences menu item"), action: #selector(openPreferences), keyEquivalent: "")
        openPreferencesItem.target = self
        appMenu.addItem(openPreferencesItem)
        
        appMenu.addItem(NSMenuItem.separator()) // 添加分隔线
        
        //隐藏MacGO右键
        let hidingItem = NSMenuItem(title: NSLocalizedString("隐藏MacGO右键", comment: "Hide menu item"), action: #selector(hiding), keyEquivalent: "")
        hidingItem.target = self
        appMenu.addItem(hidingItem)
        
        appMenu.addItem(NSMenuItem.separator()) // 添加分隔线
        
        // "退出"菜单项
        let quitItem = NSMenuItem(title: NSLocalizedString("退出", comment: "Quit menu item"), action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        appMenu.addItem(quitItem)
        
        // 添加 Edit 菜单
        let editMenuItem = NSMenuItem()
        mainMenu.addItem(editMenuItem)
        
        let editMenu = NSMenu(title: "Edit")
        editMenuItem.submenu = editMenu
        
        // 添加剪贴板操作菜单项
        let undoItem = NSMenuItem(title: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(undoItem)
        
        let redoItem = NSMenuItem(title: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        editMenu.addItem(redoItem)
        
        editMenu.addItem(NSMenuItem.separator())
        
        let cutItem = NSMenuItem(title: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(cutItem)
        
        let copyItem = NSMenuItem(title: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(copyItem)
        
        let pasteItem = NSMenuItem(title: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(pasteItem)
        
        let selectAllItem = NSMenuItem(title: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenu.addItem(selectAllItem)
        
        print("✅ 主菜单设置完成")
        
        // 强制刷新菜单栏
        NSApp.mainMenu?.update()
    }
    
    // MARK: 窗口按钮设置
    private func setupWindowButtons() {
        // 获取标准窗口按钮
        let closeButton = mainWindow.standardWindowButton(.closeButton)
        let miniaturizeButton = mainWindow.standardWindowButton(.miniaturizeButton)
        let zoomButton = mainWindow.standardWindowButton(.zoomButton)
        
        // 彻底隐藏黄灯和绿灯
        miniaturizeButton?.isHidden = true
        zoomButton?.isHidden = true
        
        // 确保红灯可见
        closeButton?.isHidden = false
        closeButton?.frame.origin = CGPoint(x: 10, y: 0)
    }
    
    // MARK: 检查更新
    public func checkNewVersion() {
        var version = "0.0.0"
        if let ver = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String{
            version = ver
        }
        NetworkService.shared.checkForUpdates(currentVersion: version) { _,_,_ in
        }
    }

    // 显示主窗口并显示Dock图标
    @MainActor
    private func showMainWindowWithDockIcon() {
        if mainWindow == nil {
            setupMainWindow()
        }
        
        guard let window = mainWindow else { return }
        
        // 设置为常规应用（有Dock图标）
        NSApp.setActivationPolicy(.regular)
        
        // 显示主窗口
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    // 隐藏主窗口并隐藏Dock图标
    @MainActor
    private func hideMainWindowWithoutDockIcon() {
        // 先隐藏窗口
        mainWindow?.orderOut(nil)
        
        // 设置为辅助应用（无Dock图标）
        NSApp.setActivationPolicy(.accessory)
    }
    
    
    // 初始化语言设置
    private func initializeLanguageSettings() {
        // 从 App Group 中读取保存的语言设置
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           let userLanguage = sharedDefaults.string(forKey: "selectedLanguage") {
            // 用户选择了特定语言
            NSLog("AppDelegate: 初始化语言设置: \(userLanguage)")
            LocalizationManager.shared.setLanguage(userLanguage)
        } else {
            // 用户选择跟随系统语言
            NSLog("AppDelegate: 使用系统默认语言")
            LocalizationManager.shared.setLanguage("")
        }
    }
    
    // 检查并初始化菜单
    private func checkAndInitializeMenus() {
        let defaults = UserDefaults.standard
        let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        
        // 使用 SharedDefaults 保存和读取版本号，确保卸载后能彻底清除
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) else {
            NSLog("无法访问 App Group UserDefaults")
            return
        }
        let savedVersion = sharedDefaults.string(forKey: "LastInitializedVersion") ?? "0.0.0"
        
        // 检查语言设置是否变更
        let previousLanguageSetting = defaults.string(forKey: "PreviousLanguageSetting") ?? "system"
        let currentLanguageSetting: String
        
        if let languages = defaults.array(forKey: "AppleLanguages") as? [String],
           let firstLanguage = languages.first {
            currentLanguageSetting = firstLanguage
        } else {
            currentLanguageSetting = "system" // 表示使用系统设置
        }
        
        // 初始化新安装
        if savedVersion ==  "0.0.0" {
            // 先保存版本号到 SharedDefaults，避免重复执行
            sharedDefaults.set(currentVersion, forKey: "LastInitializedVersion")
            
            // 首次安装时保存当前语言设置
            defaults.set(currentLanguageSetting, forKey: "PreviousLanguageSetting")
            sharedDefaults.set(1, forKey: UserDefaultsKeys.cutOption)
            sharedDefaults.set(0, forKey: UserDefaultsKeys.deleteOption)
            
            // 延迟执行涉及单例的初始化
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                
                ContexMenuItems.suppressNotifications = true
                defer {
                    ContexMenuItems.suppressNotifications = false
                    DistributedNotificationCenter.default().postNotificationName(.menuItemsUpdated, object: nil)
                }
                
                // 首次安装时的必需设置
                sharedDefaults.set(true, forKey: UserDefaultsKeys.contexMenuEnable)
                sharedDefaults.synchronize()
                
                // 启用右键菜单、菜单栏图标和自动更新
                LaunchAtStartupManager.shared.setContexMenuEnable(true)
                StatusBarManager.shared.isEnabled = true
                UserDefaults.standard.set(true, forKey: "autoUpdate")
                UserDefaults.standard.set(0, forKey: "updateMode") // 0 = 自动升级
                
                // 首次安装时自动扫描并初始化打开方式功能
                self.initializeOpenWithFeature()
                
                // 初始化默认脚本
                self.initializeDefaultScripts()
            }
        }
    
        // 延迟执行所有 ContexMenuItems 检查
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            // 抑制通知
            ContexMenuItems.suppressNotifications = true
            defer {
                ContexMenuItems.suppressNotifications = false
                DistributedNotificationCenter.default().postNotificationName(.menuItemsUpdated, object: nil)
            }
            
            let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup)
            
            if ContexMenuItems.checkSharedMenusAvailable() == false {
                ContexMenuItems.createDefaultMenuItems()
                sharedDefaults?.set(true, forKey: UserDefaultsKeys.menuItemIconEnable)
                self.logInfo("createDefaultMenuItems")
            }
            
            if ContexMenuItems.checkSharedQuickLaunchAvailable() == false {
                ContexMenuItems.saveQuickLaunchItems(ContexMenuItems.defaultQuickLaunchItems())
                sharedDefaults?.set(true, forKey: UserDefaultsKeys.quickLauchIconEnable)
                sharedDefaults?.set(true, forKey: "com.macgo.rightclicks.quickLauchEnable")
                self.logInfo("createDefaultQuickLaunchItems")
            }

            if ContexMenuItems.checkSharedQuickAccessAvailable() == false {
                ContexMenuItems.saveQuickAccessItems(ContexMenuItems.defaultQuickAccessItems())
                sharedDefaults?.set(true, forKey: UserDefaultsKeys.quickAccessEnable)
                sharedDefaults?.set(true, forKey: UserDefaultsKeys.quickAccessIconEnable)
                self.logInfo("createDefaultQuickAccessItems")
            }
            if ContexMenuItems.checkSharedCopyAndMoveAvailable() == false {
                ContexMenuItems.saveCopyAndMoveItems(ContexMenuItems.defaultCopyAndMoveItems())
                sharedDefaults?.set(true, forKey: UserDefaultsKeys.copyAndMoveEnable)
                sharedDefaults?.set(true, forKey: UserDefaultsKeys.copyAndMoveIconEnable)
                self.logInfo("createDefaultCopyAndMoveItems")
            }
            if ContexMenuItems.checkSharedNewFileAvailable() == false {
                ContexMenuItems.saveNewFileItems(ContexMenuItems.defaultNewFileItems())
                sharedDefaults?.set(true, forKey: UserDefaultsKeys.newFileEnable)
                sharedDefaults?.set(true, forKey: UserDefaultsKeys.newFileIconEnable)
                self.logInfo("createNewFileItems")
            }
            
            if ContexMenuItems.checkSharedScreenCaptureAvailable() == false {
                ContexMenuItems.saveScreenCaptureItems(ContexMenuItems.defaultScreenCaptureItems())
                sharedDefaults?.set(true, forKey: UserDefaultsKeys.screenCaptureEnable)
                sharedDefaults?.set(true, forKey: UserDefaultsKeys.screenCaptureIconEnable)
                self.logInfo("createDefaultScreenCaptureItems")
            }
            
            if ContexMenuItems.checkSharedDuplicateFileCleanupAvailable() == false {
                ContexMenuItems.saveDuplicateFileCleanupItems(ContexMenuItems.defaultDuplicateFileCleanupItems())
                ContexMenuItems.saveDuplicateFileCleanupMinSize(FileSizeValue(value: 0, unit: .kb))
                ContexMenuItems.saveDuplicateFileCleanupRemovalMethod(.moveToTrash)
                ContexMenuItems.saveDuplicateFileCleanupTargetFolder("~/Desktop")
                sharedDefaults?.set(true, forKey: UserDefaultsKeys.duplicateFileCleanupEnable)
                sharedDefaults?.set(true, forKey: UserDefaultsKeys.duplicateFileCleanupIconEnable)
                self.logInfo("createDefaultDuplicateFileCleanupItems")
            }
            
            if ContexMenuItems.checkCustomIconsAvailable() == false {
                ContexMenuItems.saveCustomIconItems(ContexMenuItems.defaultCustomIconItems())
                sharedDefaults?.set(true, forKey: UserDefaultsKeys.customIconsEnable)
                self.logInfo("createDefaultCustomIconItems")
            }
            
            // 总是检查并初始化默认脚本
            self.initializeDefaultScripts()
            
            if ContexMenuItems.checkOpenWithAvailable() == false {
                ContexMenuItems.saveOpenWithItems(ContexMenuItems.defaultOpenWithItems())
                sharedDefaults?.set(true, forKey: UserDefaultsKeys.openWithEnable)
                self.logInfo("createDefaultOpenWithItems")
            }
        }
        
        // 版本升级检查
        let versionComparison = compareVersions(savedVersion, currentVersion)
        if versionComparison == .orderedAscending {
            // 版本升级，强制初始化所有菜单
            self.logInfo("Upgrading from version \(savedVersion) to \(currentVersion)")
            
            // 保存新版本号到 SharedDefaults
            sharedDefaults.set(currentVersion, forKey: "LastInitializedVersion")
            
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                
                ContexMenuItems.suppressNotifications = true
                defer {
                    ContexMenuItems.suppressNotifications = false
                    DistributedNotificationCenter.default().postNotificationName(.menuItemsUpdated, object: nil)
                }
                
                // 版本升级时启用所有功能
                sharedDefaults.set(true, forKey: UserDefaultsKeys.contexMenuEnable)
                sharedDefaults.set(true, forKey: UserDefaultsKeys.menuItemIconEnable)
                sharedDefaults.set(true, forKey: "com.macgo.rightclicks.quickLauchEnable")
                sharedDefaults.set(true, forKey: UserDefaultsKeys.quickLauchIconEnable)
                sharedDefaults.set(true, forKey: UserDefaultsKeys.quickAccessEnable)
                sharedDefaults.set(true, forKey: UserDefaultsKeys.quickAccessIconEnable)
                sharedDefaults.set(true, forKey: UserDefaultsKeys.copyAndMoveEnable)
                sharedDefaults.set(true, forKey: UserDefaultsKeys.copyAndMoveIconEnable)
                sharedDefaults.set(true, forKey: UserDefaultsKeys.newFileEnable)
                sharedDefaults.set(true, forKey: UserDefaultsKeys.newFileIconEnable)
                sharedDefaults.set(true, forKey: UserDefaultsKeys.screenCaptureEnable)
                sharedDefaults.set(true, forKey: UserDefaultsKeys.screenCaptureIconEnable)
                sharedDefaults.set(true, forKey: UserDefaultsKeys.duplicateFileCleanupEnable)
                sharedDefaults.set(true, forKey: UserDefaultsKeys.duplicateFileCleanupIconEnable)
                sharedDefaults.set(true, forKey: UserDefaultsKeys.customIconsEnable)
                
                ContexMenuItems.createDefaultMenuItems()
                ContexMenuItems.saveQuickAccessItems(ContexMenuItems.defaultQuickAccessItems())
                ContexMenuItems.saveCopyAndMoveItems(ContexMenuItems.defaultCopyAndMoveItems())
                ContexMenuItems.saveNewFileItems(ContexMenuItems.defaultNewFileItems())
                ContexMenuItems.saveDuplicateFileCleanupItems(ContexMenuItems.defaultDuplicateFileCleanupItems())
                ContexMenuItems.saveDuplicateFileCleanupMinSize(FileSizeValue(value: 0, unit: .kb))
                ContexMenuItems.saveDuplicateFileCleanupRemovalMethod(.moveToTrash)
                ContexMenuItems.saveDuplicateFileCleanupTargetFolder("~/Desktop")
                
                sharedDefaults.set(1, forKey: UserDefaultsKeys.cutOption)
                sharedDefaults.set(0, forKey: UserDefaultsKeys.deleteOption)
                
                // 升级时强制启用右键菜单、菜单栏图标和自动更新
                LaunchAtStartupManager.shared.setContexMenuEnable(true)
                StatusBarManager.shared.isEnabled = true
                UserDefaults.standard.set(true, forKey: "autoUpdate")
                UserDefaults.standard.set(0, forKey: "updateMode") // 0 = 自动升级
                
                self.initializeDefaultScripts()
                self.initializeOpenWithFeature()
                
                self.logInfo("Menu initialization completed for version \(currentVersion)")
                EventReporter.shared.reportSystemInfo()
            }
        }
        
        // 如果语言设置发生变化，执行相应操作
        if previousLanguageSetting != currentLanguageSetting {
            defaults.set(currentLanguageSetting, forKey: "PreviousLanguageSetting")
            
            if currentLanguageSetting == "system" {
                sharedDefaults.removeObject(forKey: UserDefaultsKeys.appsLocalizedTitle)
                sharedDefaults.removeObject(forKey: UserDefaultsKeys.forderLocalizedTitle)
            } else {
                updateQuickLaunchMapping()
                updateSystemFolderMapping()
            }
        }
    }
    
    // 初始化默认脚本
    private func initializeDefaultScripts() {
        logInfo("🚀 开始初始化默认脚本")
        
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) else {
            logError("❌ 无法访问共享UserDefaults")
            return
        }
        
        var scripts = ContexMenuItems.loadExecuteScriptItems()
        var saveNeeded = false
        var anyScriptInstalled = false
        
        func checkAndInstallScript(name: String, createItem: () -> ExecuteScriptItem) {
            if let index = scripts.firstIndex(where: { $0.name == name }) {
                let item = scripts[index]
                let fileExists = FileManager.default.fileExists(atPath: item.sandboxScriptPath)
                
                if !fileExists {
                    logInfo("⚠️ \(name) 脚本文件缺失，尝试重新安装")
                    do {
                        try ScriptManager.shared.installScript(item)
                        logInfo("✅ \(name) 脚本重新安装成功")
                        anyScriptInstalled = true
                    } catch {
                        logError("❌ \(name) 脚本重新安装失败: \(error.localizedDescription)")
                    }
                } else {
                    logInfo("✅ \(name) 脚本已存在且文件完整")
                }
            } else {
                let item = createItem()
                scripts.append(item)
                saveNeeded = true
                
                logInfo("➕ 添加新脚本: \(name)")
                do {
                    try ScriptManager.shared.installScript(item)
                    logInfo("✅ \(name) 脚本安装成功")
                    anyScriptInstalled = true
                } catch {
                    logError("❌ \(name) 脚本安装失败: \(error.localizedDescription)")
                }
            }
        }
        
        checkAndInstallScript(name: "禁止屏幕保护程序") {
            ExecuteScriptItem(
                name: "禁止屏幕保护程序",
                scriptPath: "",
                scriptType: .shell,
                isEnabled: true,
                isShowInMainMenu: false,
                acceptsFileParameter: false
            )
        }
        
        checkAndInstallScript(name: "恢复屏幕保护程序") {
            ExecuteScriptItem(
                name: "恢复屏幕保护程序",
                scriptPath: "",
                scriptType: .shell,
                isEnabled: true,
                isShowInMainMenu: false,
                acceptsFileParameter: false
            )
        }
        
        if saveNeeded {
            ContexMenuItems.saveExecuteScriptItems(scripts)
            sharedDefaults.set(true, forKey: UserDefaultsKeys.executeScriptsEnable)
            logInfo("💾 脚本列表已更新并保存")
        }
        
        logInfo("🎉 默认脚本初始化完成")
    }
    
    // 初始化打开方式功能
    private func initializeOpenWithFeature() {
        logInfo("🚀 开始初始化打开方式功能...")
        
        if ContexMenuItems.checkOpenWithAvailable() {
            logInfo("✅ 打开方式功能已存在，跳过初始化")
            return
        }
        
        let scannedItems = ContexMenuItems.scanInstalledDirectoryEditors()
        
        if scannedItems.isEmpty {
            logInfo("⚠️ 未找到可用的目录编辑器应用")
            return
        }
        
        ContexMenuItems.saveOpenWithItems(scannedItems)
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(true, forKey: UserDefaultsKeys.openWithEnable)
            sharedDefaults.set(true, forKey: UserDefaultsKeys.openWithIconEnable)
            sharedDefaults.synchronize()
        }
        
        logInfo("✅ 打开方式功能初始化完成，找到 \(scannedItems.count) 个应用")
    }
    
    // 更新快速启动应用程序的本地化名称映射
    private func updateQuickLaunchMapping() {
        let quickLaunchItems = ContexMenuItems.loadQuickLaunchItems()
        var appMapping: [String: String] = [:]
        
        for item in quickLaunchItems {
            if item.path.hasSuffix(".app") {
                let absolutePath: String
                if item.path.hasPrefix("~/") {
                    if let pw = getpwuid(getuid()) {
                        let homeDir = String(cString: pw.pointee.pw_dir)
                        let relativePath = String(item.path.dropFirst(2))
                        absolutePath = (homeDir as NSString).appendingPathComponent(relativePath)
                    } else {
                        absolutePath = item.path
                        print("无法获取用户主目录")
                        continue
                    }
                } else {
                    absolutePath = item.path
                }
                
                let url = URL(fileURLWithPath: absolutePath)
                do {
                    let resourceValues = try url.resourceValues(forKeys: [.localizedNameKey])
                    if let localizedName = resourceValues.localizedName {
                        appMapping[item.path] = localizedName
                    }
                } catch {
                    print("Error getting localized name: \(error)")
                }
            }
        }
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(appMapping, forKey: UserDefaultsKeys.appsLocalizedTitle)
        }
    }
    
    // 更新系统文件夹的本地化名称映射
    private func updateSystemFolderMapping() {
        let systemFolderPaths = ["~/Downloads", "~/Pictures", "~/Music", "~/Movies", "~/Documents", "~/Desktop", "/Applications"]
        var folderMapping: [String: String] = [:]
        
        for path in systemFolderPaths {
            let absolutePath: String
            if path.hasPrefix("~/") {
                if let pw = getpwuid(getuid()) {
                    let homeDir = String(cString: pw.pointee.pw_dir)
                    let relativePath = String(path.dropFirst(2))
                    absolutePath = (homeDir as NSString).appendingPathComponent(relativePath)
                } else {
                    absolutePath = path
                    print("无法获取用户主目录")
                    continue
                }
            } else {
                absolutePath = path
            }
            
            let url = URL(fileURLWithPath: absolutePath)
            do {
                let resourceValues = try url.resourceValues(forKeys: [.localizedNameKey])
                if let localizedName = resourceValues.localizedName {
                    folderMapping[path] = localizedName
                }
            } catch {
                print("Error getting localized name: \(error)")
            }
        }
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(folderMapping, forKey: UserDefaultsKeys.forderLocalizedTitle)
        }
    }
    
    // 日志辅助方法
    private func logInfo(_ message: String) {
        if #available(macOS 11.0, *) {
            let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.MacGo.RightClicks", category: "Initialization")
            logger.info("\(message, privacy: .public)")
        } else {
            os_log("%{public}@", log: .default, type: .info, message)
        }
    }
    
    private func logError(_ message: String) {
        if #available(macOS 11.0, *) {
            let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.MacGo.RightClicks", category: "Initialization")
            logger.error("\(message, privacy: .public)")
        } else {
            os_log("%{public}@", log: .default, type: .error, message)
        }
    }
    
    // 版本比较辅助方法
    private func compareVersions(_ version1: String, _ version2: String) -> ComparisonResult {
        let components1 = version1.split(separator: ".").compactMap { Int($0) }
        let components2 = version2.split(separator: ".").compactMap { Int($0) }
        
        let length = max(components1.count, components2.count)
        
        for i in 0..<length {
            let num1 = i < components1.count ? components1[i] : 0
            let num2 = i < components2.count ? components2[i] : 0
            
            if num1 < num2 {
                return .orderedAscending
            } else if num1 > num2 {
                return .orderedDescending
            }
        }
        
        return .orderedSame
        
        let _ = NSLocalizedString("查找重复存档", comment: "")
        let _ = NSLocalizedString("查找所有重复文件", comment: "")
        let _ = NSLocalizedString("查找重复图片", comment: "")
        let _ = NSLocalizedString("查找重复文稿", comment: "")
        let _ = NSLocalizedString("查找重复视频", comment: "")
        
        let _ = NSLocalizedString("存档", comment: "")
        
        let _ = NSLocalizedString("已购买：终身会员", comment: "")
        let _ = NSLocalizedString("订阅有效", comment: "")
        let _ = NSLocalizedString("订阅已过期", comment: "")
        let _ = NSLocalizedString("会员有效（1年）", comment: "")
        
        let _ = NSLocalizedString("试用期内", comment: "") //发送快捷方式到桌面"
        
        let _ = NSLocalizedString("发送快捷方式到桌面", comment: "")
        let _ = NSLocalizedString("文件信息", comment: "")
        let _ = NSLocalizedString("隔空投送", comment: "")
        let _ = NSLocalizedString("拷贝文件（夹）名称", comment: "")
        let _ = NSLocalizedString("根据文件名新建文件夹", comment: "")
        
        let _ = NSLocalizedString("剪切", comment: "")
        let _ = NSLocalizedString("粘贴", comment: "")
        let _ = NSLocalizedString("添加到快速访问", comment: "")
        let _ = NSLocalizedString("彻底删除", comment: "")
        let _ = NSLocalizedString("打开终端", comment: "")
        
        let _ = NSLocalizedString("授予选择的文件写入权限", comment: "")
        let _ = NSLocalizedString("取消隐藏所有文件", comment: "")
        let _ = NSLocalizedString("隐藏所有文件", comment: "")
        let _ = NSLocalizedString("转为jpg格式图片", comment: "")
        let _ = NSLocalizedString("", comment: "")
        
        let _ = NSLocalizedString("转为heic格式图片", comment: "")
        let _ = NSLocalizedString("转为png格式图片", comment: "")
        let _ = NSLocalizedString("转为icns格式", comment: "")
        let _ = NSLocalizedString("转为Mac的图标集", comment: "")
        let _ = NSLocalizedString("转为iOS的图标集", comment: "")
        let _ = NSLocalizedString("压缩为zip", comment: "")
        let _ = NSLocalizedString("解压到当前文件夹", comment: "")
        
        let _ = NSLocalizedString("复制文件到...", comment: "")
        let _ = NSLocalizedString("移动文件到...", comment: "")
        let _ = NSLocalizedString("购买专业版", comment: "")
        let _ = NSLocalizedString("购买激活码", comment: "")
        let _ = NSLocalizedString("快速启动", comment: "")
        let _ = NSLocalizedString("屏幕录制", comment: "")
        let _ = NSLocalizedString("Word 文档", comment: "")
        let _ = NSLocalizedString("Excel 表格", comment: "")
        let _ = NSLocalizedString("PowerPoint 演示", comment: "")
        let _ = NSLocalizedString("Office 文档", comment: "")
        let _ = NSLocalizedString("Pages 文档", comment: "")
        let _ = NSLocalizedString("Numbers 表格", comment: "")
        let _ = NSLocalizedString("Keynote 演示", comment: "")
        let _ = NSLocalizedString("iWorks 文档", comment: "")
        
        let _ = NSLocalizedString("WPS 表格", comment: "")
        let _ = NSLocalizedString("WPS 文字", comment: "")
        let _ = NSLocalizedString("", comment: "")
        let _ = NSLocalizedString("", comment: "")
        let _ = NSLocalizedString("", comment: "")
        
        
    }
}

extension NSWorkspace {
    var launchedAsLogInItem: Bool {
        guard let event = NSAppleEventManager.shared().currentAppleEvent else { return false }
        return
            event.eventID == kAEOpenApplication &&
            event.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
    }
    
}
