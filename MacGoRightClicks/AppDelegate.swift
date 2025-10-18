//
//  AppDelegate.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//

import Cocoa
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

    // 添加全局访问 CustomContentView 的方法
    static func getCustomContentView() -> CustomContentView? {
        return NSApp.mainWindow?.contentViewController?.view as? CustomContentView
    }
    
    static func getContentViewController() -> NSViewController? {
        return NSApp.mainWindow?.contentViewController as? NSViewController
    }

    // 添加属性来保存延时执行的工作项
    private var unresponsiveAlertWorkItem: DispatchWorkItem?

    func applicationDidFinishLaunching(_ notification: Notification) {        
        // 安装器场景：用于 PKG postinstall 静默安装 Helper（以 root 运行时）
        if CommandLine.arguments.contains("--install-helper") {
#if STANDALONE
            do {
                let isRoot = geteuid() == 0
                if isRoot {
                    _ = try installPrivilegedHelper()
                    exit(0)
                } else {
                    // 非 root 环境不执行静默安装
                    exit(2)
                }
            } catch {
                fputs("SMJobBless 静默安装失败: \(error)\n", stderr)
                exit(1)
            }
#else
            exit(0)
#endif
        }
        // 确保 StatusBarManager 被初始化
        _ = StatusBarManager.shared
        
        // 初始化云存储热键检测器
        CloudHotkeyDetector.shared.startMonitoring()
        
//        let defaults = UserDefaults.standard
//        let appDomain = Bundle.main.bundleIdentifier!
//        defaults.removePersistentDomain(forName: appDomain)
//        defaults.synchronize()
        
        // 无论是App Store版本还是Standalone版本，都通过接口检查激活和试用状态
        // 对于App Store版本，将同时检查IAP状态和服务器试用状态
#if APP_STORE
        Task {
            // 初始化IAP
            do {
                await IAPManager.shared.setup()
                let _ = try await IAPManager.shared.loadProducts()
                
                // 不管IAP状态如何，都检查服务器的激活/试用状态
                // 这样可以确保即使没有购买也能使用服务器下发的试用期
                ActivationManager.shared.checkActivation()
            } catch {
                print("IAP初始化失败: \(error)")
                // 即使IAP初始化失败，仍然检查服务器激活状态
                ActivationManager.shared.checkActivation()
            }
        }
#endif
        
        
        //处理试用期时间：
        ActivationManager.shared.recordFirstLaunch()

        //如果是试用期/订阅过期 直接禁用右键功能
        if PurchaseManager.shared.canUseApp == false {
            //            LaunchAtStartupManager.shared.setAppEnable(false)
        }
        
        setupNotificationObserver()
        setupMainWindow()
        
        // 延迟设置菜单，确保应用完全启动
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.setupMainMenu()
        }
        
        // 脚本初始化已移至版本升级逻辑中
        
#if STANDALONE
        // STANDALONE版本直接检查激活状态
        ActivationManager.shared.checkActivation()
        // 触发主应用加入 FDA 候选列表（静默触碰受保护路径）
        triggerFullDiskAccessCandidateForMainApp()
#endif
    }

    func setupMenus() {
        func setupMainMenu() {
            let mainMenu = NSMenu()

            // 🔹 App 菜单（Quit 等）
            let appMenuItem = NSMenuItem()
            let appMenu = NSMenu()
            appMenuItem.submenu = appMenu
            mainMenu.addItem(appMenuItem)

            let appName = ProcessInfo.processInfo.processName
            appMenu.addItem(withTitle: "Quit \(appName)", action: #selector(NSApp.terminate(_:)), keyEquivalent: "q")

            // 🔹 Edit 菜单
            let editMenuItem = NSMenuItem()
            let editMenu = NSMenu(title: "Edit")
            editMenuItem.submenu = editMenu
            mainMenu.addItem(editMenuItem)

            editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
            editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
            editMenu.addItem(NSMenuItem.separator())
            editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
            editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
            editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
            editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")

            // 🔹 应用菜单设置
            NSApp.mainMenu = mainMenu
        }
    }
    
    
    // 判断是否应该在启动时显示主窗口
    private func shouldShowMainWindowOnLaunch() -> Bool {
        // 如果是通过 URL Scheme 启动的，不显示主窗口
        if isLaunchedByURLScheme {
            return false
        }
        
        // 检查是否是通过登录项启动的
        let isLaunchedAtLogin = NSWorkspace.shared.launchedAsLogInItem
        
        // 只有用户手动启动应用时才显示主窗口
        return !isLaunchedAtLogin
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
    
    
    @objc private func openContexMenuSetting() {
        // 先判断主窗口是否已经显示
        if mainWindow.isVisible {
            // 主窗口已显示，直接显示右键操作功能页面
            if let customContentView = AppDelegate.getCustomContentView() {
                customContentView.showRightClickOperationsView()
            }
        } else {
            // 主窗口未显示，先显示主窗口再显示右键操作功能页面
            showMainWindowWithDockIcon()
            
            // 延迟显示右键操作功能页面，确保主窗口完全显示后再执行
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                if let customContentView = AppDelegate.getCustomContentView() {
                    customContentView.showRightClickOperationsView()
                }
            }
        }
    }
    
    @objc private func openPreferences() {
        // 先判断主窗口是否已经显示
        if mainWindow.isVisible {
            // 主窗口已显示，直接显示设置页面
            if let customContentView = AppDelegate.getCustomContentView() {
                customContentView.showPreferencesView()
            }
        } else {
            // 主窗口未显示，先显示主窗口再显示设置页面
            showMainWindowWithDockIcon()
            
            // 延迟显示设置页面，确保主窗口完全显示后再执行
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                if let customContentView = AppDelegate.getCustomContentView() {
                    customContentView.showPreferencesView()
                }
            }
        }
    }
    
    // 添加属性来保持窗口控制器的引用
    private var activationWindowController: ActivationCodeWindowController?
    private var updateWindowController: UpdateWindowController?
    private var iapPurchaseWindowController: IAPPurchaseWindowController?
    
    @objc private func openActivationView() {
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
    
    @objc private func openIAPPurchaseView() {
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
    
    // MARK: - 强制关闭更新窗口的方法
    private func closeUpdateWindow() {
        updateWindowController?.close()
        updateWindowController = nil
    }
    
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

    @objc private func handleFinderSyncEchoResponse(_ notification: Notification) {
        NSLog("recv echo msg")
        // 直接取消警告显示
        unresponsiveAlertWorkItem?.cancel()
        unresponsiveAlertWorkItem = nil
    }

    /// 当未收到 Finder Sync Extension 的响应时显示警告
    public func showFinderSyncUnresponsiveAlert() {
        if FIFinderSyncController.isExtensionEnabled == false {
            EnableFinderSyncGuidePanel.show {
                let currentVersion = ProcessInfo.processInfo.operatingSystemVersion
                if currentVersion.majorVersion < 15 || (currentVersion.majorVersion == 15 && currentVersion.minorVersion > 2) {
                    FIFinderSyncController.showExtensionManagementInterface()
                } else {
                    // 创建并配置 NSTask 来打开终端
                    // 用户点击了"立即设置"按钮
                    // 可以在这里复制命令到剪贴板
                    let pasteboard = NSPasteboard.general
                    pasteboard.clearContents()
                    pasteboard.setString("pluginkit -e 'use' -i com.MacGo.RightClicks.FinderSyncExt;killall Finder", forType: .string)
                    
                    // 打开终端
                    let task = Process()
                    task.launchPath = "/usr/bin/open"
                    task.arguments = ["-a", "Terminal"]
                    try? task.run()
                }
            }
        }
    }
    
    public func showSetLauchAtStartup(){
        let defaults = UserDefaults.standard
        let hasAskedForLaunchAtStartup = defaults.bool(forKey: "HasAskedForLaunchAtStartup")
        if !hasAskedForLaunchAtStartup && !LaunchAtStartupManager.shared.isEnabled {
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
                defaults.set(true, forKey: "HasAskedForLaunchAtStartup")
            }
        }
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
        
        DistributedNotificationCenter.default.addObserver(
            self,
            selector: #selector(handleFinderSyncEchoResponse(_:)),
            name: .finderSyncEcho,
            object: nil
        )
    }
    
    @MainActor private func setupMainWindow() {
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
        
        // 在显示主窗口之前，先显示试用提醒面板
        var appStoreVer = false
        
#if APP_STORE
        appStoreVer = true
#endif
        
        let shouldShowMainWindow = shouldShowMainWindowOnLaunch()
        if shouldShowMainWindow {
            let currentStatus = PurchaseManager.shared.currentStatus
            if (currentStatus == .expiredSubscription ||
                currentStatus == .never || currentStatus == .expiredTrial) && !appStoreVer  {
                // 显示试用提醒面板，并在用户点击继续后显示主窗口
                TrialReminderPanel.show { [weak self] in
                    self?.showMainWindowWithDockIcon()
                }
            } else {
                  self.showMainWindowWithDockIcon()
            }
        } else {
            if NSWorkspace.shared.launchedAsLogInItem == true {
                let currentStatus = PurchaseManager.shared.currentStatus
                if currentStatus == .expiredSubscription ||
                    currentStatus == .never || currentStatus == .expiredTrial  {
                    TrialReminderPanel.show{}
                }
            }
            // 如果不显示主窗口，则设置为辅助应用（无Dock图标）
            NSApp.setActivationPolicy(.accessory)
                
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
        
        let appMenu = NSMenu(title: "MacGo右键")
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
        print("🔄 菜单栏已刷新")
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
    private func showMainWindowWithDockIcon() {
        // 设置为常规应用（有Dock图标）
        NSApp.setActivationPolicy(.regular)
        
        // 显示主窗口
        mainWindow.center()
        mainWindow.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    // 隐藏主窗口并隐藏Dock图标
    private func hideMainWindowWithoutDockIcon() {
        // 先隐藏窗口
        mainWindow.orderOut(nil)
        
        // 设置为辅助应用（无Dock图标）
        NSApp.setActivationPolicy(.accessory)
    }
    
    // MARK: - FDA 候选触发（主 App）
#if STANDALONE
    private func triggerFullDiskAccessCandidateForMainApp() {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let candidatePaths: [String] = [
            "\(home)/Library/Messages/chat.db",
            "\(home)/Library/Messages",
            "\(home)/Library/Mail",
            "\(home)/Library/Calendars",
            "\(home)/Library/Containers/com.apple.mail",
            "/Library/Application Support/com.apple.TCC/TCC.db",
            "/private/var/db",
            "/System/Volumes/Data/private/var/db"
        ]

        for path in candidatePaths {
            attemptRead(forPath: path)
        }
    }

    private func attemptRead(forPath path: String) {
        let fm = FileManager.default
        var isDirectory: ObjCBool = false
        if fm.fileExists(atPath: path, isDirectory: &isDirectory) {
            if isDirectory.boolValue {
                _ = try? fm.contentsOfDirectory(atPath: path)
            } else {
                _ = try? fm.attributesOfItem(atPath: path)
                _ = try? Data(contentsOf: URL(fileURLWithPath: path), options: .mappedIfSafe)
            }
        } else {
            // 若文件不存在，尝试读取其父目录以触发权限
            let parent = (path as NSString).deletingLastPathComponent
            _ = try? fm.contentsOfDirectory(atPath: parent)
        }
    }
#endif

    // MARK: - SMJobBless Helper 安装
#if STANDALONE
    private func isHelperInstalled() -> Bool {
        let label = "com.MacGo.RightClicks.Helper"
        let helperPath = "/Library/PrivilegedHelperTools/\(label)"
        return FileManager.default.fileExists(atPath: helperPath)
    }

    @discardableResult
    private func installPrivilegedHelper() throws -> Bool {
        var authorizationRef: AuthorizationRef?
        let flags: AuthorizationFlags = [.interactionAllowed, .extendRights, .preAuthorize]
        let status = AuthorizationCreate(nil, nil, flags, &authorizationRef)
        guard status == errAuthorizationSuccess, let authRef = authorizationRef else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }

        var cfError: Unmanaged<CFError>?
        let label = "com.MacGo.RightClicks.Helper" as CFString
        let ok = SMJobBless(kSMDomainSystemLaunchd, label, authRef, &cfError)
        if !ok {
            if let error = cfError?.takeRetainedValue() {
                throw error
            }
            throw NSError(domain: "SMJobBless", code: -1)
        }
        return ok
    }
#endif

    func requestFullDiskAccess() {
        // 尝试访问TCC数据库，这会触发系统将应用添加到Full Disk Access列表
        let tccPath = "/Library/Application Support/com.apple.TCC/TCC.db"
        do {
            // 只尝试读取文件属性，不实际读取文件内容
            try FileManager.default.attributesOfItem(atPath: tccPath)
            print("成功访问TCC数据库")
        } catch {
            print("需要完全磁盘访问权限: \(error)")
        }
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
