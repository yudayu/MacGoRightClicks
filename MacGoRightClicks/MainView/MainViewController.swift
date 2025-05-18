//
//  MainViewController.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/14.
//

import Cocoa
import OSLog
import ServiceManagement
import Darwin

class MainViewController: NSViewController {
    
    private var mainView: MainView {
        return view as! MainView
    }
    
    // 图标视图
    let iconImageView = NSImageView()
    // 文字标签（MacGo右键）
    let textLabel = NSTextField()
    // 版本号标签
    let versionLabel = NSTextField()
    // 按钮数组
    var buttons: [NSButton] = []

    // 激活软件按钮
    let activeAppButton = NSButton()
    
    // 按钮数据
    let buttonTitles = [
        NSLocalizedString("右键功能", comment: "Main menu button - Right-click functions"),
        NSLocalizedString("偏好设置", comment: "Main menu button - Preferences"),
        NSLocalizedString("使用教程", comment: "Main menu button - Tutorial"),
        NSLocalizedString("更多免费Apps", comment: "Main menu button - More free apps"),
        NSLocalizedString("联系我们", comment: "Main menu button - Contact us")
    ]
    let buttonIcons = ["home_icon_rightclicksettings", "home_icon_Preferences", "home_icon_Tutorial", "home_icon_morefreeapps", "home_icon_Contact"]
    
    override func loadView() {
        self.view = MainView(frame: NSRect(x: 0, y: 0, width: 206.0, height: 660.0))
    }
    
    override func viewDidAppear() {
        AppDelegate().showFinderSyncUnresponsiveAlert()
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 20){
            AppDelegate().showSetLauchAtStartup()
        }
        
        // 设置UI控件
        setupUIControls()
        setupLayout()
        setupButtonActions()
    
        // 检查并初始化菜单
        checkAndInitializeMenus()
        
        // 添加通知观察者
        setupNotificationObservers()
        
        #if APP_STORE
        // 初始化IAP管理器并检查购买状态
        Task {
            await PurchaseManager.shared.initialize()
            let purchaseStatus = await PurchaseManager.shared.getCurrentStatus()
            await MainActor.run {
                updateUIForPurchaseStatus(purchaseStatus)
            }
        }
        #else
        // 检查购买状态
        Task {
            let purchaseStatus = await PurchaseManager.shared.getCurrentStatus()
            await MainActor.run {
                updateUIForPurchaseStatus(purchaseStatus)
            }
        }
        #endif
        DispatchQueue.main.asyncAfter(deadline: .now() + 20.0) {
            if let appDelegate = NSApplication.shared.delegate as? AppDelegate {
                appDelegate.echoFinderSync()
            }
        }
        
        // 添加激活状态变化的观察者
        NotificationCenter.default.addObserver(self,
                                             selector: #selector(handleActivationStatusChange),
                                               name: ActivationManager.activationStateDidChangeNotification,
                                             object: nil)
        
        
//        requestFolderAccess()
        
    }
    
    private func setupUIControls() {
        // 图标视图
        iconImageView.image = NSImage(named: "home_logo")
        iconImageView.imageScaling = .scaleProportionallyUpOrDown
        view.addSubview(iconImageView)
        
        // 文字标签（MacGo右键）
        textLabel.stringValue = NSLocalizedString("MacGo右键", comment: "App name")
        textLabel.font = NSFont.systemFont(ofSize: 19.2)
        textLabel.textColor = NSColor.white
        textLabel.isEditable = false
        textLabel.isBezeled = false
        textLabel.backgroundColor = NSColor.clear
        view.addSubview(textLabel)
        
        // 版本号标签
        if let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String {
            versionLabel.stringValue = String(format: NSLocalizedString("版本:%@", comment: "Version label format"), version)
        } else {
            versionLabel.stringValue = NSLocalizedString("版本：1.0.0", comment: "Default version label")
        }
        versionLabel.font = NSFont.systemFont(ofSize: 9.6)
        versionLabel.textColor = NSColor.white
        versionLabel.isEditable = false
        versionLabel.isBezeled = false
        versionLabel.backgroundColor = NSColor.clear
        versionLabel.alignment = .left
        view.addSubview(versionLabel)
    
        // 创建按钮
        for i in 0..<buttonTitles.count {
            let button = createButton(iconName: buttonIcons[i], title: buttonTitles[i])
            buttons.append(button)
            view.addSubview(button)
        }
        
        // 激活软件按钮
        if PurchaseManager.shared.isPremiumUser {
        //if currentStatus == .activeOneYear || currentStatus == .activeSubscription || currentStatus == .lifetime {
            activeAppButton.title = NSLocalizedString("专业版", comment: "Activate software button")
            if let borderImage = NSImage(named: "home_btn_vip_active") {
                activeAppButton.image = borderImage
                activeAppButton.imageScaling = .scaleAxesIndependently
            }
        } else {
            activeAppButton.title = NSLocalizedString("激活软件", comment: "Activate software button")
            if let borderImage = NSImage(named: "home_btn_vip_default") {
                activeAppButton.image = borderImage
                activeAppButton.imageScaling = .scaleAxesIndependently
            }
        }
        
        activeAppButton.font = NSFont.systemFont(ofSize: 14, weight: .medium)
        activeAppButton.alignment = .center
        activeAppButton.isBordered = false
        activeAppButton.wantsLayer = true
        activeAppButton.layer?.backgroundColor = NSColor.clear.cgColor
        activeAppButton.contentTintColor = NSColor.white
        activeAppButton.imagePosition = .imageOverlaps
        view.addSubview(activeAppButton)
    }
    
    private func setupLayout() {
        // 禁用 Autoresizing Mask
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        textLabel.translatesAutoresizingMaskIntoConstraints = false
        versionLabel.translatesAutoresizingMaskIntoConstraints = false
        buttons.forEach { $0.translatesAutoresizingMaskIntoConstraints = false }
        activeAppButton.translatesAutoresizingMaskIntoConstraints = false
        
        // 设置约束
        NSLayoutConstraint.activate([
            // 图标约束
            iconImageView.widthAnchor.constraint(equalToConstant: 50.4),
            iconImageView.heightAnchor.constraint(equalToConstant: 50.4),
            iconImageView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 14),
            iconImageView.topAnchor.constraint(equalTo: view.topAnchor, constant: 63),
            
            // 文字标签约束
            textLabel.leadingAnchor.constraint(equalTo: iconImageView.trailingAnchor, constant: 13.6),
            textLabel.topAnchor.constraint(equalTo: iconImageView.topAnchor, constant: 6),
            
            // 版本号标签约束
            versionLabel.leadingAnchor.constraint(equalTo: textLabel.leadingAnchor),
            versionLabel.bottomAnchor.constraint(equalTo: iconImageView.bottomAnchor),
            
            // 激活按钮约束
            activeAppButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 15),
            activeAppButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -15),
            activeAppButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -30),
            activeAppButton.heightAnchor.constraint(equalToConstant: 34)
        ])
        
        // 按钮约束
        for (index, button) in buttons.enumerated() {
            
            // 确保按钮始终可见
            button.wantsLayer = true
            button.layer?.zPosition = 1
            
            NSLayoutConstraint.activate([
                button.centerXAnchor.constraint(equalTo: view.centerXAnchor, constant: 0),
                button.widthAnchor.constraint(equalToConstant: 190),
                button.heightAnchor.constraint(equalToConstant: 39),
            ])
            
            if index == 0 {
                button.topAnchor.constraint(equalTo: view.topAnchor, constant: 189).isActive = true
            } else {
                button.topAnchor.constraint(equalTo: buttons[index - 1].bottomAnchor, constant: 8).isActive = true
            }
        }
    }
    
    private func setupButtonActions() {
        activeAppButton.target = self
        activeAppButton.action = #selector(activeAppButtonClicked(_:))
        
        buttons[0].target = self
        buttons[0].action = #selector(rightClickSettingClicked(_:))
        
        buttons[1].target = self
        buttons[1].action = #selector(preferencesClicked(_:))
        
        buttons[2].target = self
        buttons[2].action = #selector(tutorialClicked(_:))
        
        buttons[3].target = self
        buttons[3].action = #selector(moreAppsClicked(_:))
        
        buttons[4].target = self
        buttons[4].action = #selector(contactUsClicked(_:))
    }
    
    private func setupNotificationObservers() {
        NotificationCenter.default.addObserver(self,
                                             selector: #selector(showRightClickSettingView),
                                             name: .showRightClickSettingView,
                                             object: nil)
        
        NotificationCenter.default.addObserver(self,
                                             selector: #selector(showPreferencesView),
                                             name: .showPreferencesView,
                                             object: nil)
        
        NotificationCenter.default.addObserver(self,
                                             selector: #selector(showActiveView),
                                               name: .showActiveView,
                                             object: nil)
    }
    
    private func createButton(iconName: String, title: String) -> NSButton {
        let button = NSButton()
        button.title = title
        button.font = NSFont.systemFont(ofSize: 14, weight: .medium)
        button.alignment = .right
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor.clear.cgColor
        button.contentTintColor = NSColor.white
    
        button.image = nil
        button.alternateImage = NSImage(named: "click_btn_nav_selected")
        button.imageScaling = .scaleProportionallyUpOrDown
        
        let icon = NSImageView(image: NSImage(named: iconName)!)
        button.addSubview(icon)
        
        let lable = NSTextField(labelWithString: title)
        lable.textColor = .white
        lable.font = NSFont.systemFont(ofSize: 14, weight: .medium)
        button.addSubview(lable)
        
        button.setButtonType(.toggle)
        button.state = .off
        
        icon.translatesAutoresizingMaskIntoConstraints = false
        lable.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            icon.widthAnchor.constraint(equalToConstant: 24),
            icon.heightAnchor.constraint(equalToConstant: 24),
            icon.leadingAnchor.constraint(equalTo: button.leadingAnchor, constant: 27),
            icon.centerYAnchor.constraint(equalTo: button.centerYAnchor),
            
            lable.widthAnchor.constraint(equalToConstant: 100),
            lable.heightAnchor.constraint(equalToConstant: 20),
            lable.leadingAnchor.constraint(equalTo: icon.trailingAnchor, constant: 20),
            lable.centerYAnchor.constraint(equalTo: icon.centerYAnchor),
        ])
        
        return button
    }
    
    @objc private func activeAppButtonClicked(_ sender: NSButton) {
        buttons.forEach { $0.state = .off }
        NotificationCenter.default.post(name: .activeAppClicked, object: nil)
    }
    
    @objc private func rightClickSettingClicked(_ sender: NSButton) {
        buttons.enumerated().forEach { index, button in
            if index != 0 {
                button.state = .off
            }
        }
        activeAppButton.state = .off
        NotificationCenter.default.post(name: .rightClickSettingClicked, object: nil)
    }
    
    @objc private func preferencesClicked(_ sender: NSButton) {
        buttons.enumerated().forEach { index, button in
            if index != 1 {
                button.state = .off
            }
        }
        activeAppButton.state = .off
        NotificationCenter.default.post(name: .preferencesClicked, object: nil)
    }
    
    @objc private func tutorialClicked(_ sender: NSButton) {
        buttons.enumerated().forEach { index, button in
            if index != 2 {
                button.state = .off
            }
        }
        activeAppButton.state = .off
        NotificationCenter.default.post(name: .tutorialClicked, object: nil)
    }
    
    @objc private func moreAppsClicked(_ sender: NSButton) {
        buttons.enumerated().forEach { index, button in
            if index != 3 {
                button.state = .off
            }
        }
        activeAppButton.state = .off
        NotificationCenter.default.post(name: .moreAppsClicked, object: nil)
    }
    
    @objc private func contactUsClicked(_ sender: NSButton) {
        buttons.enumerated().forEach { index, button in
            if index != 4 {
                button.state = .off
            }
        }
        activeAppButton.state = .off
        NotificationCenter.default.post(name: .contactUsClicked, object: nil)
    }
    
    @objc private func showRightClickSettingView(notification: Notification) {
        guard buttons[0].state == .off else {return}
        buttons[0].state = .on
        activeAppButton.state = .off
        self.rightClickSettingClicked(buttons[0])
    }
    
    @objc private func showPreferencesView(notification: Notification) {
        guard buttons[1].state == .off else {return}
        buttons[1].state = .on
        activeAppButton.state = .off
        self.preferencesClicked(buttons[1])
    }
    
    @objc private func showActiveView(notification: Notification) {
        guard activeAppButton.state == .off else {return}
        activeAppButton.state = .on
        self.activeAppButtonClicked(activeAppButton)
    }
    
    private func checkAndInitializeMenus() {
        let defaults = UserDefaults.standard
        let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let savedVersion = defaults.string(forKey: "LastInitializedVersion") ?? "0.0.0"
        let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup)
        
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
//            LaunchAtStartupManager.shared.setLaunchAtStartup(enabled: true)
//            LaunchAtStartupManager.shared.setContexMenuEnable(true)
            StatusBarManager.shared.isEnabled = true
            UserDefaults.standard.set(true, forKey: "autoUpdate")
            
            // 首次安装时保存当前语言设置
            defaults.set(currentLanguageSetting, forKey: "PreviousLanguageSetting")
            
            sharedDefaults?.set(1, forKey: UserDefaultsKeys.cutOption)
            sharedDefaults?.set(0, forKey: UserDefaultsKeys.deleteOption)
            
            AppDelegate().requestFullDiskAccess()
        }
    
        
        if ContexMenuItems.checkSharedMenusAvailable() == false {
            ContexMenuItems.createDefaultMenuItems()
            sharedDefaults?.set(true, forKey: UserDefaultsKeys.menuItemIconEnable)
            os_log(.info, "createDefaultMenuItems")
        }
        
        if ContexMenuItems.checkSharedQuickLaunchAvailable() == false {
            ContexMenuItems.saveQuickLaunchItems(ContexMenuItems.defaultQuickLaunchItems())
//            sharedDefaults?.set(true, forKey: UserDefaultsKeys.quickLauchEnable)
            sharedDefaults?.set(true, forKey: UserDefaultsKeys.quickLauchIconEnable)
            os_log(.info, "createDefaultQuickLaunchItems")
        }

        if ContexMenuItems.checkSharedQuickAccessAvailable() == false {
            ContexMenuItems.saveQuickAccessItems(ContexMenuItems.defaultQuickAccessItems())
            sharedDefaults?.set(true, forKey: UserDefaultsKeys.quickAccessEnable)
            sharedDefaults?.set(true, forKey: UserDefaultsKeys.quickAccessIconEnable)
            os_log(.info, "createDefaultQuickAccessItems")
        }
        if ContexMenuItems.checkSharedCopyAndMoveAvailable() == false {
            ContexMenuItems.saveCopyAndMoveItems(ContexMenuItems.defaultCopyAndMoveItems())
            sharedDefaults?.set(true, forKey: UserDefaultsKeys.copyAndMoveEnable)
            sharedDefaults?.set(true, forKey: UserDefaultsKeys.copyAndMoveIconEnable)
            os_log(.info, "createDefaultCopyAndMoveItems")
        }
        if ContexMenuItems.checkSharedNewFileAvailable() == false {
            ContexMenuItems.saveNewFileItems(ContexMenuItems.defaultNewFileItems())
            sharedDefaults?.set(true, forKey: UserDefaultsKeys.newFileEnable)
            sharedDefaults?.set(true, forKey: UserDefaultsKeys.newFileIconEnable)
            os_log(.info, "createNewFileItems")
        }
        
        // 版本升级检查
        if compareVersions(savedVersion, currentVersion) == .orderedAscending {
            // 版本升级，强制初始化所有菜单
            os_log(.info, "Upgrading from version %@ to %@", savedVersion, currentVersion)
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup){
//                sharedDefaults.set(true, forKey: UserDefaultsKeys.quickLauchEnable)
                sharedDefaults.set(true, forKey: UserDefaultsKeys.quickLauchIconEnable)
                
                sharedDefaults.set(true, forKey: UserDefaultsKeys.quickAccessEnable)
                sharedDefaults.set(true, forKey: UserDefaultsKeys.quickAccessIconEnable)
                
                sharedDefaults.set(true, forKey: UserDefaultsKeys.copyAndMoveEnable)
                sharedDefaults.set(true, forKey: UserDefaultsKeys.copyAndMoveIconEnable)
                
                sharedDefaults.set(true, forKey: UserDefaultsKeys.newFileEnable)
                sharedDefaults.set(true, forKey: UserDefaultsKeys.newFileIconEnable)
            }
            
            ContexMenuItems.createDefaultMenuItems()
            ContexMenuItems.saveQuickAccessItems(ContexMenuItems.defaultQuickAccessItems())
            ContexMenuItems.saveCopyAndMoveItems(ContexMenuItems.defaultCopyAndMoveItems())
            ContexMenuItems.saveNewFileItems(ContexMenuItems.defaultNewFileItems())
            LaunchAtStartupManager.shared.setContexMenuEnable(true)
            
            sharedDefaults?.set(1, forKey: UserDefaultsKeys.cutOption)
            sharedDefaults?.set(0, forKey: UserDefaultsKeys.deleteOption)
            
            // 保存新版本号
            defaults.set(currentVersion, forKey: "LastInitializedVersion")
            os_log(.info, "Menu initialization completed for version %@", currentVersion)
            EventReporter.shared.reportSystemInfo()
        }
        
        // 如果语言设置发生变化，执行相应操作
        if previousLanguageSetting != currentLanguageSetting {
            NSLog("语言设置已变更: \(previousLanguageSetting) -> \(currentLanguageSetting)")
            
            // 保存当前语言设置以便下次比较
            defaults.set(currentLanguageSetting, forKey: "PreviousLanguageSetting")
            
            if currentLanguageSetting == "system" {
                // 如果切换到系统语言，删除本地化映射
                sharedDefaults?.removeObject(forKey: UserDefaultsKeys.appsLocalizedTitle)
                sharedDefaults?.removeObject(forKey: UserDefaultsKeys.forderLocalizedTitle)
            } else {
                // 更新快速启动应用程序和系统文件夹的本地化名称映射
                updateQuickLaunchMapping()
                updateSystemFolderMapping()
            }
        }
        
    }
    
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
    }
    
    private func installEnableScript() {
//
//        RightClickMenuKit.runShellScript(command: "pluginkit -e 'use' -i com.MacGo.RightClicks.FinderSyncExt")
//
    }
    
    private func installRestartScript() {
//
//        RightClickMenuKit.runShellScript(command: "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -kill -r -domain local -domain system -domain user;killall Finder;pluginkit -e 'use' -i com.MacGo.RightClicks.FinderSyncExt")
    }
    
    private func runEnableScript() {
        let enableURL = MacGoScript.enableExtension.scriptURL

        let arguments = [
            "/bin/sh",
            enableURL.path,
            "",
        ]

        do {
            let task = try NSUserUnixTask(url: enableURL)

            task.execute(withArguments: arguments) { error in
                error.map { os_log(.debug, "%@", $0.localizedDescription) }
                os_log(.debug, "complete")
                RightClickMenuKit.showDebugAlert(message: "complete")
            }
        } catch {
            os_log(.debug, "%@", error.localizedDescription)
            RightClickMenuKit.showDebugAlert(message: error.localizedDescription)
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    // 添加新方法来更新UI
    private func updateUIForPurchaseStatus(_ status: PurchaseStatus) {
        DispatchQueue.main.async{
            switch status {
            case .never, .expiredTrial:
                self.activeAppButton.title = NSLocalizedString("激活软件", comment: "Activate software button")
                self.activeAppButton.image = NSImage(named: "home_btn_vip_default")
            case .lifetime:
                self.activeAppButton.title = NSLocalizedString("专业版", comment: "Lifetime member button")
                self.activeAppButton.image = NSImage(named: "home_btn_vip_active")
            case .activeSubscription:
                self.activeAppButton.title = NSLocalizedString("专业版", comment: "Active subscription button")
                self.activeAppButton.image = NSImage(named: "home_btn_vip_active")
            case .expiredSubscription:
                self.activeAppButton.title = NSLocalizedString("激活软件", comment: "Activate software button")
                self.activeAppButton.image = NSImage(named: "home_btn_vip_default")
            case .activeOneYear:
                self.activeAppButton.title = NSLocalizedString("专业版", comment: "Lifetime member button")
                self.activeAppButton.image = NSImage(named: "home_btn_vip_active")
            }
        }
    }
    
    // 更新快速启动应用程序的本地化名称映射
    private func updateQuickLaunchMapping() {
        let quickLaunchItems = ContexMenuItems.loadQuickLaunchItems()
        var appMapping: [String: String] = [:]
        
        for item in quickLaunchItems {
            if item.path.hasSuffix(".app") {
                // 获取应用程序的绝对路径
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
                
                // 获取应用程序的本地化名称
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
        
        // 保存映射到 shared defaults
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(appMapping, forKey: UserDefaultsKeys.appsLocalizedTitle)
        }
    }
    
    // 更新系统文件夹的本地化名称映射
    private func updateSystemFolderMapping() {
        let systemFolderPaths = ["~/Downloads", "~/Pictures", "~/Music", "~/Movies", "~/Documents", "~/Desktop", "/Applications"]
        var folderMapping: [String: String] = [:]
        
        for path in systemFolderPaths {
            // 获取文件夹的绝对路径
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
            
            // 获取文件夹的本地化名称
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
        
        // 保存映射到 shared defaults
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(folderMapping, forKey: UserDefaultsKeys.forderLocalizedTitle)
        }
    }
    
    @objc private func handleActivationStatusChange() {
        // 更新UI状态
        updateUIForPurchaseStatus(PurchaseManager.shared.currentStatus) //(ActivationManager.shared.currentState)
    }
    
    func requestFolderAccess() {
        // 获取所有需要访问的文件夹路径
        let folderPaths: [(String, String)] = [
            ("Downloads", "下载"),
            ("Pictures", "图片"),
            ("Music", "音乐"),
            ("Movies", "影片"),
            ("Documents", "文档"),
            ("Desktop", "桌面")
        ]
        
        let realHomeDir = getRealHomeDirectory()
        let path = URL(fileURLWithPath: realHomeDir).appendingPathComponent("Downloads")
        
        // 依次请求每个文件夹的访问权限
        for (directory, name) in folderPaths {
            let path = URL(fileURLWithPath: realHomeDir).appendingPathComponent(directory)
            //if let url = FileManager.default.urls(for: path, in: .userDomainMask).first {
            // 尝试列出文件夹内容，这会触发系统权限请求
            tryAccessFolder(url: path, name: name)
        }
    }
        
    func tryAccessFolder(url: URL, name: String) {
        do {
            // 尝试列出文件夹内容，这会触发系统权限请求
            let _ = try FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil)
            print("\(name)文件夹访问成功")
        } catch {
            print("\(name)文件夹访问失败: \(error)")
        }
    }
    
    func getRealHomeDirectory() -> String {
        let pw = getpwuid(getuid())
        if let pw = pw {
            let homedir = String(cString: pw.pointee.pw_dir)
            return homedir
        }
        return NSHomeDirectory()
    }

    
}

