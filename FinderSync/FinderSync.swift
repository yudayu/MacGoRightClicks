//
//  FinderSync.swift
//  MacGoSync
//
//  Created by Yu Dayu on 2025/2/16.
//

import Cocoa
import FinderSync
import Darwin
import OSLog

class FinderSync: FIFinderSync, MenuActionHandler {

    var myFolderURL  = FileManager.default.homeDirectoryForCurrentUser
    
    // MARK: - 私有属性
    private var menuItems: [MenuItem] = []
    private var quickAccessItems: [QuickAccessItem] = []
    private var quickLaunchItems: [QuickLaunchItem] = []
    private var copyAndMoveItems: [CopyAndMoveItem] = []
    private var newFileItems: [NewFileItem] = []
    private var screenCaptureItems: [ScreenCaptureItem] = []
    private var duplicateFileCleanupItems: [DuplicateFileCleanupItem] = []
    private var customIconItems: [CustomIconItem] = []
    private var openWithItems: [OpenWithItem] = []
    private var currentOpenWithMenuItems: [OpenWithItem] = []
    
    // 菜单构建器
    private let menuBuilder = SharedMenuBuilder()
    
    //["~/Downloads", "~/Pictures", "~/Music", "~/Movies", "~/Documents", "~/Desktop", "/Applications"]
    private var pathLocalizations: [String: String] = [:]
    
    private func getFolderLocalizedName(_ path: String) -> String {
        // 如果缓存中已有该应用的本地化名称，直接返回
        if  pathLocalizations.count > 0 {
            if let cachedName = pathLocalizations[path] {
                return cachedName
            } else {
                return path
            }
        }
        
        initializePathLocalizations()
        if let cachedName = pathLocalizations[path] {
            return cachedName
        } else {
            return path
        }
    }
    

    private func initializePathLocalizations() {
        // 从 shared defaults 读取系统文件夹的本地化映射
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           let savedMapping = sharedDefaults.dictionary(forKey: UserDefaultsKeys.forderLocalizedTitle) as? [String: String] {
            pathLocalizations = savedMapping
        } else {
            // 如果没有保存的映射,使用原来的方法获取
            if let pw = getpwuid(getuid()) {
                let homeDir = String(cString: pw.pointee.pw_dir)
                
                let paths = [
                    ("~/Downloads", "Downloads"),
                    ("~/Pictures", "Pictures"),
                    ("~/Music", "Music"),
                    ("~/Movies", "Movies"),
                    ("~/Documents", "Documents"),
                    ("~/Desktop", "Desktop"),
                    ("/Applications", "Applications")
                ]
                
                for (shortPath, folderName) in paths {
                    let absolutePath: String
                    if shortPath.hasPrefix("~/") {
                        absolutePath = (homeDir as NSString).appendingPathComponent(folderName)
                    } else {
                        absolutePath = shortPath
                    }
                
                    if let url = URL(fileURLWithPath: absolutePath) as NSURL? {
                        var displayName: AnyObject?
                        try? url.getResourceValue(&displayName, forKey: .localizedNameKey)
                        if let name = displayName as? String {
                            pathLocalizations[shortPath] = name
                        } else {
                            pathLocalizations[shortPath] = shortPath
                        }
                    }
                }
            }
        }
    }

    //实现成了可变字典。传入app路径查找字典，字典中已经有本地化名称就返回，如果没有就生成并存在字典中
    private var appLocalizations: [String: String] = [:]
    
    private func getAppLocalizedName(_ path: String) -> String {
        
        // 如果缓存中已有该应用的本地化名称，直接返回
        if let cachedName = appLocalizations[path] {
            return cachedName
        }
        
        // 从 shared defaults 读取应用程序的本地化映射
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           let savedMapping = sharedDefaults.dictionary(forKey: UserDefaultsKeys.appsLocalizedTitle) as? [String: String]{
            appLocalizations = savedMapping
            if let localizedName = appLocalizations[path]{
                return localizedName
            }
        }
        
        // 将带波浪号的路径转换为绝对路径
        let absolutePath: String
        if path.hasPrefix("~/") {
            if let pw = getpwuid(getuid()) {
                let homeDir = String(cString: pw.pointee.pw_dir)
                let relativePath = String(path.dropFirst(2)) // 移除 "~/"
                absolutePath = (homeDir as NSString).appendingPathComponent(relativePath)
            } else {
                absolutePath = path
                NSLog("无法获取用户主目录")
            }
        } else {
            absolutePath = path
        }
        
        // 获取应用程序的本地化名称
        let url = URL(fileURLWithPath: absolutePath)
        
        // 使用系统默认方法获取
        do {
            let resourceValues = try url.resourceValues(forKeys: [.localizedNameKey])
            if let localizedName = resourceValues.localizedName {
                // 将新获取的本地化名称存入缓存
                appLocalizations[path] = localizedName
                return localizedName
            }
        } catch {
            NSLog("获取应用本地化名称失败: \(error)")
        }
        
        // 如果获取失败，返回原始路径的最后一个组件（去掉.app后缀）
        let fallbackName = (path as NSString).lastPathComponent.replacingOccurrences(of: ".app", with: "")
        appLocalizations[path] = fallbackName
        return fallbackName
    }
    
    static let mainAppBundleId = "com.MacGo.RightClicks" // 主应用 Bundle ID//com.MacGo.RightClicks dayu.MacGoRightClicks
    
    override init() {
        super.init()
        
        // 设置菜单构建器的动作处理器
        menuBuilder.actionHandler = self
        
        // 初始化时从 App Group 读取用户选择的语言设置
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            // 同步语言设置
            syncLanguageSettings(from: sharedDefaults)
            
            // 获取用户选择的语言
            if let selectedLanguage = sharedDefaults.string(forKey: "selectedLanguage") {
                // 设置本地化管理器的语言
                LocalizationManager.shared.setLanguage(selectedLanguage)
                NSLog("初始化时设置语言为: \(selectedLanguage)")
            } else {
                // 如果用户没有选择语言，则使用系统语言
                LocalizationManager.shared.setLanguage("")
                NSLog("使用系统语言")
            }
        }
        
        // 初始化 pathLocalizations
        initializePathLocalizations()
        
        // 初始加载菜单项
        loadAllData()
        
        // 注册观察者以监听菜单项更新
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handleMenuItemsUpdate),
            name: .menuItemsUpdated,
            object: nil
        )
        
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handleQuickLaunchItemsUpdate),
            name: .quickLaunchItemsUpdated,
            object: nil
        )
        
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handleQuickAccessItemsUpdate),
            name: .quickAccessItemsUpdated,
            object: nil
        )
        
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handleCopyAndMoveItemsUpdate),
            name: .copyAndMoveItemsUpdated,
            object: nil
        )
        
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handlenewFileItemsUpdated),
            name: .newFileItemsUpdated,
            object: nil
        )
        
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handleScreenCaptureItemsUpdate),
            name: .screenCaptureItemsUpdated,
            object: nil
        )
        
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handleDuplicateFileCleanupItemsUpdate),
            name: .duplicateFileCleanupItemsUpdated,
            object: nil
        )
        
        // 自定义图标更新
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handleCustomIconItemsUpdate),
            name: .customIconsUpdated,
            object: nil
        )
        
        // 监听语言变更通知
        DistributedNotificationCenter.default.addObserver(
            self,
            selector: #selector(languageChanged(_:)),
            name: .languageChanged,
            object: nil
        )
        
        DistributedNotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAppEchoResponse(_:)),
            name: .macGOEcho,
            object: nil
        )
        
        // 检查 Bundle 信息
        if let bundleIdentifier = Bundle.main.bundleIdentifier {
            NSLog("Bundle ID: %@", bundleIdentifier)
        }
        
        NSLog("FinderSync() launched from %@", Bundle.main.bundlePath as NSString)
        
        // 设置为监控根目录，这样可以在所有位置显示右键菜单
//        let rootURL = URL(fileURLWithPath: "/")
//        FIFinderSyncController.default().directoryURLs = Set([rootURL])
        
        // 监听外置硬盘挂载事件
        let mountObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didMountNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.handleVolumeChange()
        }
        
        let unmountObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didUnmountNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.handleVolumeChange()
        }
        
        observers += [mountObserver, unmountObserver]
        
        addAllMountPoint()
    }
    
    private var observers: [NSObjectProtocol] = []
    
    private func addAllMountPoint() {
        // 监控本地与外置硬盘
        let mountedVolumes = FileManager.default.mountedVolumeURLs(
            includingResourceValuesForKeys: nil,
            options: [.skipHiddenVolumes]
        ) ?? []
        
        let allDirectories = mountedVolumes.filter { url in
            // 排除系统卷（可选）
            !url.path.hasPrefix("/System/Volumes/")
        }
        
        FIFinderSyncController.default().directoryURLs = Set(allDirectories)

    }
    
    private func reloadMonitoringPaths() {
        let volumes = FileManager.default.mountedVolumeURLs(
            includingResourceValuesForKeys: [.volumeIsRemovableKey],
            options: .skipHiddenVolumes
        )?.filter {
            (try? $0.resourceValues(forKeys: [.volumeIsRemovableKey]))?.volumeIsRemovable == true
        } ?? []
        
        // 合并本地需要监控的路径
        let allPaths = Set(volumes + [URL(fileURLWithPath: "/Users")])
        
        DispatchQueue.main.async {
            FIFinderSyncController.default().directoryURLs = allPaths
        }
    }

    @objc private func handleVolumeChange() {
        os_log(.info, "检测到存储设备变化")
        addAllMountPoint()
        //reloadMonitoringPaths()
        
        // 强制刷新Finder
        DistributedNotificationCenter.default().post(
            name: Notification.Name("com.apple.finder.SyncExtensionsRequestsReload"),
            object: nil
        )
    }
    
    // MARK: - 数据加载和保存
    private func loadAllData() {
        loadMenuItems()
        loadQuickAccessItems()
        loadQuickLaunchItems()
        loadCopyAndMoveItems()
        loadNewFileItems()
        loadScreenCaptureItems()
        loadDuplicateFileCleanupItems()
        loadCustomIconItems()
        loadOpenWithItems()
    }
    
    private func loadMenuItems() {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           let data = sharedDefaults.data(forKey: UserDefaultsKeys.menuItems) {
            do {
                menuItems = try JSONDecoder().decode([MenuItem].self, from: data)
                NSLog("成功加载菜单项：\(menuItems.count) 个")
            } catch {
                NSLog("Failed to load menu items: \(error)")
            }
        } else {
            NSLog("未找到保存的菜单项数据")
        }
    }
    
    private func loadQuickLaunchItems() {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           let data = sharedDefaults.data(forKey: UserDefaultsKeys.quickLauchItems) {
            do {
                quickLaunchItems = try JSONDecoder().decode([QuickLaunchItem].self, from: data)
                NSLog("成功加载菜单项：\(quickLaunchItems.count) 个")
            } catch {
                NSLog("Failed to load menu items: \(error)")
            }
        } else {
            NSLog("未找到保存的菜单项数据")
        }
    }
    
    private func loadQuickAccessItems() {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           let data = sharedDefaults.data(forKey: UserDefaultsKeys.quickAccessItems) {
            do {
                quickAccessItems = try JSONDecoder().decode([QuickAccessItem].self, from: data)
                NSLog("成功加载菜单项：\(quickAccessItems.count) 个")
            } catch {
                NSLog("Failed to load menu items: \(error)")
            }
        } else {
            NSLog("未找到保存的菜单项数据")
        }
    }
    
    private func loadCopyAndMoveItems() {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           let data = sharedDefaults.data(forKey: UserDefaultsKeys.copyAndMoveItems) {
            do {
                copyAndMoveItems = try JSONDecoder().decode([CopyAndMoveItem].self, from: data)
                NSLog("成功加载菜单项：\(copyAndMoveItems.count) 个")
            } catch {
                NSLog("Failed to load menu items: \(error)")
            }
        } else {
            NSLog("未找到保存的菜单项数据")
        }
    }
    
    private func loadNewFileItems() {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           let data = sharedDefaults.data(forKey: UserDefaultsKeys.newFileItems) {
            do {
                newFileItems = try JSONDecoder().decode([NewFileItem].self, from: data)
                NSLog("成功加载菜单项：\(newFileItems.count) 个")
            } catch {
                NSLog("Failed to load menu items: \(error)")
            }
        } else {
            NSLog("未找到保存的菜单项数据")
        }
    }
    
    private func loadScreenCaptureItems() {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           let data = sharedDefaults.data(forKey: UserDefaultsKeys.screenCaptureItems) {
            do {
                screenCaptureItems = try JSONDecoder().decode([ScreenCaptureItem].self, from: data)
                NSLog("成功加载录屏/截屏菜单项：\(screenCaptureItems.count) 个")
            } catch {
                NSLog("Failed to load screen capture items: \(error)")
            }
        } else {
            NSLog("未找到保存的录屏/截屏数据")
        }
    }
    
    private func loadDuplicateFileCleanupItems() {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           let data = sharedDefaults.data(forKey: UserDefaultsKeys.duplicateFileCleanupItems) {
            do {
                duplicateFileCleanupItems = try JSONDecoder().decode([DuplicateFileCleanupItem].self, from: data)
                NSLog("成功加载重复文件清理菜单项：\(duplicateFileCleanupItems.count) 个")
            } catch {
                NSLog("Failed to load duplicate file cleanup items: \(error)")
            }
        } else {
            NSLog("未找到保存的重复文件清理数据")
        }
    }

    private func loadCustomIconItems() {
        // 使用 ContexMenuItems 提供的方法加载自定义图标项
        customIconItems = ContexMenuItems.loadCustomIconItems()
        NSLog("成功加载自定义图标项：\(customIconItems.count) 个")
    }
    
    private func loadOpenWithItems() {
        openWithItems = ContexMenuItems.loadOpenWithItems()
        NSLog("成功加载打开方式项：\(openWithItems.count) 个")
    }
    
    @objc private func languageChanged(_ notification: Notification) {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            // 同步语言设置
            syncLanguageSettings(from: sharedDefaults)
            
            let language = sharedDefaults.string(forKey: "selectedLanguage") ?? ""
            
            
            // 获取基础语言代码
            //                let baseLanguage = language.components(separatedBy: "-").first ?? language
            
            // 设置本地化管理器的语言
            LocalizationManager.shared.setLanguage(language)
            
            // 清除本地化缓存
            pathLocalizations = [:]
            appLocalizations = [:]
            
            // 强制刷新 Finder 菜单
            DispatchQueue.main.async {
                FIFinderSyncController.default().directoryURLs.removeAll()
                self.addAllMountPoint()
                
                DistributedNotificationCenter.default().post(
                    name: Notification.Name("com.apple.finder.SyncExtensionsRequestsReload"),
                    object: nil
                )
            }
        }
    }
    
    @objc private func handleAppEchoResponse(_ notification: Notification) {
        NSLog("finder sync recv echo msg")
        
        DistributedNotificationCenter.default().postNotificationName(
            .finderSyncEcho,
            object: nil,
            userInfo: nil,
            deliverImmediately: true
        )
    }
    
    // 同步 App Group 中的语言设置到 UserDefaults.standard
    private func syncLanguageSettings(from sharedDefaults: UserDefaults) {
        // 同步 AppleLanguages 设置
        if let languages = sharedDefaults.array(forKey: "AppleLanguages") {
            UserDefaults.standard.set(languages, forKey: "AppleLanguages")
            UserDefaults.standard.synchronize()
            NSLog("已同步语言设置: \(languages)")
        }
        
        // 同步其他可能的语言相关设置
//        if let locale = sharedDefaults.string(forKey: "AppleLocale") {
//            UserDefaults.standard.set(locale, forKey: "AppleLocale")
//        }
//        
//        if let region = sharedDefaults.string(forKey: "AppleMetricUnits") {
//            UserDefaults.standard.set(region, forKey: "AppleMetricUnits")
//        }
        
        UserDefaults.standard.synchronize()
    }
    
//    private func updateMenuItems() {
//        // 重新创建菜单项以更新本地化文本
//        // 这里需要根据你的具体实现来刷新菜单项
//    }
    
    @objc private func handleMenuItemsUpdate(_ notification: Notification) {
        NSLog("收到菜单项更新通知")
        loadMenuItems()
    }
    
    @objc private func handleQuickLaunchItemsUpdate(_ notification: Notification) {
        NSLog("收到快速启动更新通知")
        loadQuickLaunchItems()
    }
    
    @objc private func handleQuickAccessItemsUpdate(_ notification: Notification) {
        NSLog("收到快速启动更新通知")
        appLocalizations = [:]
        loadQuickAccessItems()
    }
    
    @objc private func handleCopyAndMoveItemsUpdate(_ notification: Notification) {
        NSLog("收到快速启动更新通知")
        loadCopyAndMoveItems()
    }

    @objc private func handlenewFileItemsUpdated(_ notification: Notification) {
        NSLog("收到新文件更新通知")
        loadNewFileItems()
    }

    @objc private func handleScreenCaptureItemsUpdate(_ notification: Notification) {
        NSLog("收到录屏/截屏更新通知")
        // 重新加载录屏/截屏菜单项
        loadScreenCaptureItems()
    }
    
    @objc private func handleDuplicateFileCleanupItemsUpdate(_ notification: Notification) {
        NSLog("收到重复文件清理更新通知")
        // 重新加载重复文件清理菜单项
        loadDuplicateFileCleanupItems()
    }

    @objc private func handleCustomIconItemsUpdate(_ notification: Notification) {
        NSLog("收到自定义图标更新通知")
        loadCustomIconItems()
        // 强制 Finder 重新询问菜单
        DistributedNotificationCenter.default().post(
            name: Notification.Name("com.apple.finder.SyncExtensionsRequestsReload"),
            object: nil
        )
    }

    @objc private func handleObserveVolumePath(_ notification: Notification) {
        print("FinderSync 收到 observeVolumePath 通知")
        guard let userInfo = notification.userInfo,
              let pathString = userInfo["path"] as? String,
              let url = URL(string: pathString)
        else {
            print("通知的 userInfo 无效")
            return
        }
        print("准备添加监控目录: \(url.path)")
        FIFinderSyncController.default().directoryURLs.insert(url)
        print("已添加监控目录")
    }
    
    @objc private func handleStopObserveVolumePath(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let pathString = userInfo["path"] as? String,
              let url = URL(string: pathString)
        else {
            print("通知的 userInfo 无效")
            return
        }
        print("准备移除监控目录: \(url.path)")
        FIFinderSyncController.default().directoryURLs.remove(url)
        print("已移除监控目录")
    }
    
    
    // MARK: - Primary Finder Sync protocol methods
    
//    override func beginObservingDirectory(at url: URL) {
//        // The user is now seeing the container's contents.
//        // If they see it in more than one view at a time, we're only told once.
//        NSLog("beginObservingDirectoryAtURL: %@", url.path as NSString)
//    }
//    override func beginObservingDirectory(at url: URL) {
//        print("开始监听目录: \(url.path)")
//        FIFinderSyncController.default().directoryURLs.insert(url)
//    }
//
//    
//    override func endObservingDirectory(at url: URL) {
//        // The user is no longer seeing the container's contents.
//        NSLog("endObservingDirectoryAtURL: %@", url.path as NSString)
//    }
    
//    override func requestBadgeIdentifier(for url: URL) {
//        NSLog("requestBadgeIdentifierForURL: %@", url.path as NSString)
//        
//        // For demonstration purposes, this picks one of our two badges, or no badge at all, based on the filename.
//        let whichBadge = abs(url.path.hash) % 3
//        let badgeIdentifier = ["", "One", "Two"][whichBadge]
//        FIFinderSyncController.default().setBadgeIdentifier(badgeIdentifier, for: url)
//    }
    
    // MARK: - Menu and toolbar item support
    
    override var toolbarItemName: String {
        return "FinderSy"
    }
    
    override var toolbarItemToolTip: String {
        return "FinderSy: Click the toolbar item for a menu."
    }
    
    override var toolbarItemImage: NSImage {
        return NSImage(named: NSImage.cautionName)!
    }
    
    override func menu(for menuKind: FIMenuKind) -> NSMenu {
        // 获取选中的项目
        let items = FIFinderSyncController.default().selectedItemURLs()
        let targetURL = FIFinderSyncController.default().targetedURL()
        
        // 创建菜单上下文
        let context = MenuContext(
            targetURL: targetURL,
            selectedURLs: items,
            menuKind: menuKind,
            location: nil
        )
        
        // 使用共享菜单构建器构建菜单
        return menuBuilder.buildMenu(for: context)
    }
    
    @IBAction func sampleAction(_ sender: AnyObject?) {
        guard let menuItem = sender as? NSMenuItem,
              let target = FIFinderSyncController.default().targetedURL(),
              let items = FIFinderSyncController.default().selectedItemURLs() else {
            return
        }
        
        //appEnable 表示app是否可用。如果试用期已过未激活，则 appEnable = false
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           sharedDefaults.bool(forKey: UserDefaultsKeys.appEnable) == false {
            FinderSync.ensureMainAppRunning(withCommand:.showTrialExpiredPanel , urls: items)
            return
        }
        
        // 找到对应的 MenuIte
        if let actionType = MenuItemActionType(rawValue: menuItem.tag),
           let menuItemData = menuItems.first(where: { $0.actionType.rawValue == menuItem.tag }){
            
//            if FinderSyncAuthorization.shared.checkAndRestoreAccess(for: items[0]) == false {
//                FinderSyncAuthorization.shared.requestAuthorizationFromMainApp(for: items[0]){
//                    ActionManager.shared.handle(actionType: actionType, target:target, urls: items, menuItem: menuItemData)
//                }
//                return
//            }
        
            ActionManager.shared.handle(actionType: actionType, target:target, urls: items, menuItem: menuItemData)
        }
    }

    @IBAction func executeScript(_ sender: AnyObject?) {
        guard let menuItem = sender as? NSMenuItem,
              let targetURL = FIFinderSyncController.default().targetedURL(),
              let selectedURLs = FIFinderSyncController.default().selectedItemURLs() else {
            logError("❌ executeScript: 无法获取必要参数")
            return
        }
        
        logInfo("🔍 executeScript: menuItem.tag = \(menuItem.tag)")
        logInfo("🔍 executeScript: menuItem.title = \(menuItem.title)")
        logInfo("🔍 executeScript: menuItem类型 = \(type(of: menuItem))")
        logInfo("🔍 executeScript: menuItem.action = \(String(describing: menuItem.action))")
        
        // 创建临时的SubMenuItem对象用于传递脚本ID
        let tempMenuItem = SubMenuItem(
            icon: nil,
            title: "",
            actionType: .executeScript,
            isEnabled: true,
            comment: "",
            tag: menuItem.tag
        )
        
        logInfo("🔍 executeScript: tempMenuItem.tag = \(tempMenuItem.tag)")
        logInfo("🔍 executeScript: tempMenuItem.actionType = \(tempMenuItem.actionType)")
        
        // 使用ActionManager执行脚本
        ActionManager.shared.handle(actionType: .executeScript, target: targetURL, urls: selectedURLs, menuItem: tempMenuItem as MenuItemProtocol)
    }
    
    @IBAction func openWithApp(_ sender: AnyObject?) {
        guard let menuItem = sender as? NSMenuItem,
              let items = FIFinderSyncController.default().selectedItemURLs(),
              items.count == 1 else {
            return
        }
        let folderURL = items[0]
        guard folderURL.isDirectory else { return }
        let index = menuItem.tag
        guard index >= 0 && index < currentOpenWithMenuItems.count else { return }
        let app = currentOpenWithMenuItems[index]
        let runOpenCommand: () -> Void = { [self] in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
            var args: [String] = []
            var targetPath = folderURL.path
            if app.bundleIdentifier == "com.apple.dt.Xcode" {
                // Xcode 更稳妥的做法：优先打开 .xcworkspace 其后 .xcodeproj
                if let candidate = self.findXcodeEntry(in: folderURL) {
                    targetPath = candidate
                }
                args = ["-a", "Xcode", targetPath]
            } else if !app.bundleIdentifier.isEmpty {
                args = ["-b", app.bundleIdentifier, targetPath]
            } else if !app.name.isEmpty {
                args = ["-a", app.name, targetPath]
            } else {
                args = [targetPath]
            }
            process.arguments = args
            let stdoutPipe = Pipe()
            let stderrPipe = Pipe()
            process.standardOutput = stdoutPipe
            process.standardError = stderrPipe
            let cmdLine = "open " + args.map{ "\"\($0)\"" }.joined(separator: " ")
            NSLog("💃 执行 /usr/bin/open 命令: \(cmdLine)")
            self.appendDebugLog("EXEC: \(cmdLine)")
            do {
                try process.run()
                process.waitUntilExit()
                let status = process.terminationStatus
                let outData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
                let errData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
                let outStr = String(data: outData, encoding: .utf8) ?? ""
                let errStr = String(data: errData, encoding: .utf8) ?? ""
                NSLog("💃 open 退出码: \(status)")
                self.appendDebugLog("EXIT: \(status)")
                if !outStr.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    NSLog("💃 open stdout: \(outStr)")
                    self.appendDebugLog("STDOUT: \(outStr)")
                }
                if !errStr.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    NSLog("💃 open stderr: \(errStr)")
                    self.appendDebugLog("STDERR: \(errStr)")
                }
            } catch {
                NSLog("💃 openWith 执行失败: app=\\(app.name) bundleId=\\(app.bundleIdentifier) path=\\(app.path) error=\\(error.localizedDescription)")
                self.appendDebugLog("ERROR: \(error.localizedDescription)")
            }
        }
        
        // 用安全访问包装，以确保对选中文件夹的路径访问在沙盒下可用
        FinderSyncAuthorization.shared.withSecureAccess(for: folderURL) {
            runOpenCommand()
            return true
        } completion: { _ in }
    }

    // 在选中的目录里寻找可供 Xcode 打开的入口（.xcworkspace 优先，其次 .xcodeproj）
    private func findXcodeEntry(in folderURL: URL) -> String? {
        let fm = FileManager.default
        if let contents = try? fm.contentsOfDirectory(atPath: folderURL.path) {
            if let ws = contents.first(where: { $0.hasSuffix(".xcworkspace") }) {
                return folderURL.appendingPathComponent(ws).path
            }
            if let pj = contents.first(where: { $0.hasSuffix(".xcodeproj") }) {
                return folderURL.appendingPathComponent(pj).path
            }
            if contents.contains("Package.swift") {
                // 对于 Swift Package，Xcode 支持直接打开目录
                return folderURL.path
            }
        }
        return nil
    }

    // 将调试日志写入 App Group 容器（FinderSync 扩展可写），便于在 macOS 26 下查看
    private func appendDebugLog(_ line: String) {
        let fm = FileManager.default
        // 优先使用 App Group 容器，确保扩展与宿主共享并可写
        let baseURL: URL? = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: UserDefaultsKeys.appGroup)
            ?? fm.urls(for: .cachesDirectory, in: .userDomainMask).first
        guard let root = baseURL else { return }
        let dir = root.appendingPathComponent("Logs", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        let fileURL = dir.appendingPathComponent("openwith.log")
        let text = ("[" + ISO8601DateFormatter().string(from: Date()) + "] " + line + "\n")
        if let data = text.data(using: .utf8) {
            if fm.fileExists(atPath: fileURL.path) {
                if let handle = try? FileHandle(forWritingTo: fileURL) {
                    defer { try? handle.close() }
                    try? handle.seekToEnd()
                    try? handle.write(contentsOf: data)
                }
            } else {
                try? data.write(to: fileURL)
            }
        }
    }
    
    @IBAction func fileInfo(_ sender: AnyObject?) {
        guard let menuItem = sender as? NSMenuItem,
              let target = FIFinderSyncController.default().targetedURL(),
              let items = FIFinderSyncController.default().selectedItemURLs() else {
            return
        }
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           sharedDefaults.bool(forKey: UserDefaultsKeys.appEnable) == false {
            FinderSync.ensureMainAppRunning(withCommand:.showTrialExpiredPanel , urls: items)
            return
        }
        
        if menuItem.tag == MenuItemActionType.md5Hash.rawValue {
            FinderSync.ensureMainAppRunning(withCommand:.MD5 , urls: items)
            return
        }
        if menuItem.tag == MenuItemActionType.sha1Hash.rawValue {
            FinderSync.ensureMainAppRunning(withCommand:.SHA1 , urls: items)
            return
        }
        if menuItem.tag == MenuItemActionType.sha256Hash.rawValue {
            FinderSync.ensureMainAppRunning(withCommand:.SHA256 , urls: items)
            return
        }
        if menuItem.tag == MenuItemActionType.sha512Hash.rawValue {
            FinderSync.ensureMainAppRunning(withCommand:.SHA512 , urls: items)
            return
        }
        
        //if let menuItemData = menuItems.first(where: { $0.title == "录屏截屏" }){
        
        let subMenuItem = sender as! NSMenuItem
        if let actionType = MenuItemActionType(rawValue: subMenuItem.tag){
            ActionManager.shared.handle(actionType:actionType, target:target, urls: items, menuItem: nil)
        }
    }
    
    @IBAction func quickLauch(_ sender: AnyObject?) {
        guard let menuItem = sender as? NSMenuItem,
              let _ = FIFinderSyncController.default().targetedURL(),
              let _ = FIFinderSyncController.default().selectedItemURLs() else {
            return
        }
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
            sharedDefaults.bool(forKey: UserDefaultsKeys.appEnable) == false {
            FinderSync.ensureMainAppRunning(withCommand:.showTrialExpiredPanel , urls: [])
            return
        }
        
        let menuItemData = quickLaunchItems[menuItem.tag]
        
        let appPath = menuItemData.path
        
        // 确保路径是绝对路径
        let appURL = URL(fileURLWithPath: appPath)
        
        // 打印路径以调试
        print("App Path: \(appURL.path)")
        
        // 使用 NSWorkspace 尝试打开应用
        let workspace = NSWorkspace.shared
        do {
            try workspace.open(appURL)
        } catch {
            print("Failed to open app: \(error)")
        }
    }
    
    @IBAction func quickAccess(_ sender: AnyObject?) {
        guard let menuItem = sender as? NSMenuItem else { return }
        
        let index = menuItem.tag
        guard index >= 0 && index < quickAccessItems.count else { return }
        
        let item = quickAccessItems[index]
        
        switch item.type {
        case .folder:
            var folderURL: URL
            let path = item.path
            
            // 处理带波浪号的路径
            if path.hasPrefix("~/") {
                if let pw = getpwuid(getuid()) {
                    let homeDir = String(cString: pw.pointee.pw_dir)
                    let relativePath = String(path.dropFirst(2)) // 移除 "~/"
                    folderURL = URL(fileURLWithPath: (homeDir as NSString).appendingPathComponent(relativePath))
                } else {
                    folderURL = URL(fileURLWithPath: path)
                    NSLog("无法获取用户主目录")
                }
            } else {
                folderURL = URL(fileURLWithPath: path)
            }
            
            // 使用 FinderSyncAuthorization 执行需要权限的操作
            FinderSyncAuthorization.shared.withSecureAccess(for: folderURL) {
                // 检查目录是否存在
                if !FileManager.default.fileExists(atPath: folderURL.path) {
                    NSLog("FinderSync: 目录不存在: \(folderURL.path)")
                    throw NSError(domain: "FinderSync", code: 404, userInfo: [NSLocalizedDescriptionKey: "目录不存在"])
                }
                
                // 打开目录
                NSWorkspace.shared.open(folderURL)
                NSLog("FinderSync: 成功打开目录: \(folderURL.path)")
                return folderURL
            } completion: { result in
                switch result {
                case .success:
                    NSLog("FinderSync: 快速访问目录操作成功完成")
                case .failure(let error):
                    NSLog("FinderSync: 快速访问目录操作失败: \(error.localizedDescription)")
                    // 显示错误提示
                    // DispatchQueue.main.async {
                    //     let alert = NSAlert()
                    //     alert.messageText = "访问目录失败"
                    //     alert.informativeText = error.localizedDescription
                    //     alert.alertStyle = .warning
                    //     alert.addButton(withTitle: "确定")
                    //     alert.runModal()
                    // }
                }
            }
            
        case .webLink:
            if let url = URL(string: item.path) {
                NSWorkspace.shared.open(url)
            }
        }
    }
    
    @IBAction func setFolderIcon(_ sender: AnyObject?) {
        guard let _ = sender as? NSMenuItem,
              let urls = FIFinderSyncController.default().selectedItemURLs(),
              urls.count == 1 else {
            return
        }
        let folderURL = urls[0]
        guard folderURL.isDirectory else { return }

        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           sharedDefaults.bool(forKey: UserDefaultsKeys.appEnable) == false {
            FinderSync.ensureMainAppRunning(withCommand:.showTrialExpiredPanel , urls: urls)
            return
        }

        guard let image = NSImage(named: "bird") else {
            NSLog("未找到资源图标：bird")
            return
        }

        FinderSyncAuthorization.shared.withSecureAccess(for: folderURL) {
            do {
                try NSWorkspace.shared.setIcon(image, forFile: folderURL.path, options: [])
                NSLog("FinderSync: 成功为文件夹设置图标：\(folderURL.path)")
                return true
            } catch {
                NSLog("FinderSync: 设置图标失败：\(error.localizedDescription)")
                throw error
            }
        } completion: { result in
            switch result {
            case .success:
                // 请求 Finder 刷新以显示新图标
                DistributedNotificationCenter.default().post(
                    name: Notification.Name("com.apple.finder.SyncExtensionsRequestsReload"),
                    object: nil
                )
            case .failure(let error):
                NSLog("FinderSync: 设置文件夹图标操作失败: \(error.localizedDescription)")
            }
        }
    }

    @IBAction func copyTo(_ sender: AnyObject?) {
        guard let menuItem = sender as? NSMenuItem,
              let _ = FIFinderSyncController.default().targetedURL(),
              let URLs = FIFinderSyncController.default().selectedItemURLs() else {
            return
        }
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           sharedDefaults.bool(forKey: UserDefaultsKeys.appEnable) == false {
            FinderSync.ensureMainAppRunning(withCommand:.showTrialExpiredPanel , urls: [])
            return
        }

        let destPath = copyAndMoveItems[menuItem.tag].path

        // 将相对路径转换为绝对路径
        let absolutePath: String
        if destPath.hasPrefix("~/") {
            if let pw = getpwuid(getuid()) {
                let homeDir = String(cString: pw.pointee.pw_dir)
                let relativePath = String(destPath.dropFirst(2)) // 移除 "~/"
                absolutePath = (homeDir as NSString).appendingPathComponent(relativePath)
            } else {
                NSLog("无法获取用户主目录")
                return
            }
        } else {
            absolutePath = destPath
        }
        
        let destinationURL = URL(fileURLWithPath: absolutePath)
        
        // 使用 FinderSyncAuthorization 执行需要权限的操作
        FinderSyncAuthorization.shared.withSecureAccess(for: destinationURL) {
            let fileManager = FileManager.default
            
            // 确保目标目录存在
            var isDirectory: ObjCBool = false
            if !fileManager.fileExists(atPath: absolutePath, isDirectory: &isDirectory) || !isDirectory.boolValue {
                NSLog("FinderSync: 目标路径不存在或不是目录：\(absolutePath)")
                throw NSError(domain: "FinderSync", code: 404, userInfo: [NSLocalizedDescriptionKey: "目标路径不存在或不是目录"])
            }
            
            // 复制所有选中的文件
            var copiedFiles: [URL] = []
            var errors: [Error] = []
            
            for sourceURL in URLs {
                // 获取源文件所在目录
                let sourceDirectory = sourceURL.deletingLastPathComponent()
                
                let fileName = sourceURL.lastPathComponent
                let destinationFileURL = destinationURL.appendingPathComponent(fileName)
                
                do {
                    try fileManager.copyItem(at: sourceURL, to: destinationFileURL)
                    NSLog("FinderSync: 成功复制文件：\(sourceURL.path) 到 \(destinationFileURL.path)")
                    copiedFiles.append(destinationFileURL)
                } catch {
                    NSLog("FinderSync: 复制文件失败：\(error.localizedDescription)")
                    errors.append(error)
                }
            }
            
            // 如果有错误但也有成功复制的文件，返回成功复制的文件
            if !errors.isEmpty {
                if copiedFiles.isEmpty {
                    // 如果没有成功复制任何文件，抛出第一个错误
                    throw errors.first!
                } else {
                    // 如果有部分文件复制成功，记录警告但返回成功复制的文件
                    NSLog("FinderSync: 部分文件复制失败，共 \(errors.count) 个错误")
                }
            }
            
            return copiedFiles
        } completion: { result in
            switch result {
            case .success(let copiedURLs):
                if let urls = copiedURLs as? [URL], !urls.isEmpty {
                    NSLog("FinderSync: 文件复制操作成功完成，共复制 \(urls.count) 个文件")
                    // 可以在这里添加成功后的操作，如选中复制后的文件
                    // ActionManager.shared.selectItemsInFinder(urls: urls)
                }
            case .failure(let error):
                NSLog("FinderSync: 文件复制操作失败: \(error.localizedDescription)")
                // 显示错误提示
                // DispatchQueue.main.async {
                //     let alert = NSAlert()
                //     alert.messageText = "复制文件失败"
                //     alert.informativeText = error.localizedDescription
                //     alert.alertStyle = .warning
                //     alert.addButton(withTitle: "确定")
                //     alert.runModal()
                // }
            }
        }
    }
    
    //newFile
    @IBAction func newFile(_ sender: AnyObject?) {
        guard let menuItem = sender as? NSMenuItem,
              let targetURL = FIFinderSyncController.default().targetedURL(),
              let URLs = FIFinderSyncController.default().selectedItemURLs() else {
            return
        }
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           sharedDefaults.bool(forKey: UserDefaultsKeys.appEnable) == false {
            FinderSync.ensureMainAppRunning(withCommand:.showTrialExpiredPanel , urls: [])
            return
        }
        
        // 获取菜单项对应的NewFileItem
        let newFileItems = ContexMenuItems.loadNewFileItems()
        let selectedItem = newFileItems.first { $0.fileType.rawValue == menuItem.tag }
        
        // 如果是自定义模板且有模板路径
        if let selectedItem = selectedItem,
           selectedItem.fileType == .Custom,
           let templatePath = selectedItem.templatePath {
            do {
                let templateURL = URL(fileURLWithPath: templatePath)
                let fileName = templateURL.lastPathComponent
                var newFileName = fileName
                var counter = 1
                
                // 检查文件是否已存在，如果存在则添加数字后缀
                while FileManager.default.fileExists(atPath: targetURL.appendingPathComponent(newFileName).path) {
                    let fileNameWithoutExtension = (fileName as NSString).deletingPathExtension
                    let fileExtension = (fileName as NSString).pathExtension
                    newFileName = "\(fileNameWithoutExtension) \(counter).\(fileExtension)"
                    counter += 1
                }
                
                let destinationURL = targetURL.appendingPathComponent(newFileName)
                
                // 复制模板文件到目标位置
                try FileManager.default.copyItem(at: templateURL, to: destinationURL)
                
                // 如果启用了自动打开
                if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
                   sharedDefaults.bool(forKey: UserDefaultsKeys.newFileAutoOpenEnable) {
                    NSWorkspace.shared.open(destinationURL)
                }
                
                return
            } catch {
                print("Error creating file from template: \(error)")
                return
            }
        }
        
        var templateFile = "EmptyTemplate"
        var templateFileExtension = "txt"
        let fileType = NewFileType(rawValue: menuItem.tag)
        switch fileType {
        case .newFile:
            //转主app
            FinderSync.ensureMainAppRunning(withCommand:.newFile , urls: URLs)
            return
        case .TXT:
            templateFileExtension =  "txt"
            break
        case .RTF:
            templateFileExtension =  "rtf"
            break
        case .Word:
            templateFile = "Office"
            templateFileExtension =  "docx"
            break
        case .Excel:
            templateFile = "Office"
            templateFileExtension =  "xlsx"
            break
        case .PPT:
            templateFile = "Office"
            templateFileExtension =  "pptx"
            break
        case .WPS_Word:
            templateFile = "WPS"
            templateFileExtension =  "docx"
            break
        case .WPS_Excel:
            templateFile = "WPS"
            templateFileExtension =  "xlsx"
            break
        case .WPS_PPT:
            templateFile = "WPS"
            templateFileExtension =  "pptx"
            break
        case .Pages:
            templateFileExtension =  "pages"
            break
        case .Numbers:
            templateFileExtension =  "numbers"
            break
        case .Keynote:
            templateFileExtension =  "key"
            break
        case .AI:
            templateFileExtension =  "ai"
            break
        case .PSD:
            templateFileExtension =  "psd"
            break
        case .XML:
            templateFileExtension =  "xml"
            break
        case .Custom:
            templateFileExtension =  "txt"
            break
        case .none:
            break
        }
        
        guard let templateURL = Bundle.main.url(forResource: templateFile, withExtension: templateFileExtension) else {
            print("未找到 模板文件")
            return
        }
        
        let targetFolder = URLs.first!
        
        // 确定目标目录（如果选中的是文件，则使用其所在目录；如果是目录，则直接使用）
        let targetDirectory = targetFolder.hasDirectoryPath ? targetFolder : targetFolder.deletingLastPathComponent()
        
        // 使用 FinderSyncAuthorization 执行需要权限的操作
        FinderSyncAuthorization.shared.withSecureAccess(for: targetDirectory) {
            let targetFilename = "未命名." + templateFileExtension
            var targetURL = targetDirectory.appendingPathComponent(targetFilename)
            
            let fileManager = FileManager.default
            // 复制文件到目标位置
            if fileManager.fileExists(atPath: targetURL.path) {
                let newFileName = "未命名"
                let fileExtension = templateFileExtension
                var counter = 1
                
                // 生成新的文件名，直到找到一个不重复的文件名
                repeat {
                    let newFilePath = targetDirectory.appendingPathComponent("\(newFileName) (\(counter)).\(fileExtension)")
                    if !fileManager.fileExists(atPath: newFilePath.path) {
                        targetURL = newFilePath // 更新目标 URL
                        break
                    }
                    counter += 1
                } while true
            }
            
            try fileManager.copyItem(at: templateURL, to: targetURL)
            NSLog("FinderSync: 成功创建新文件：\(targetURL.path)")
            
            return targetURL
        } completion: { result in
            switch result {
            case .success(let fileURL):
                NSLog("FinderSync: 文件创建操作成功完成: \(fileURL.path)")
                // 如果设置了自动打开新文件，则打开它
                if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
                   sharedDefaults.bool(forKey: UserDefaultsKeys.newFileAutoOpenEnable) == true {
                    NSWorkspace.shared.open(fileURL)
                } else {
                    // 否则选中新创建的文件
//                    ActionManager.shared.selectItemsInFinder(urls: [fileURL])
                }
            case .failure(let error):
                NSLog("FinderSync: 文件创建操作失败: \(error.localizedDescription)")
                // 显示错误提示
                // DispatchQueue.main.async {
                //     let alert = NSAlert()
                //     alert.messageText = "创建文件失败"
                //     alert.informativeText = error.localizedDescription
                //     alert.alertStyle = .warning
                //     alert.addButton(withTitle: "确定")
                //     alert.runModal()
                // }
            }
        }
    }
    
    @IBAction func screenCapture(_ sender: AnyObject?) {
        guard let menuItem = sender as? NSMenuItem,
              let target = FIFinderSyncController.default().targetedURL() else {
            return
        }
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           sharedDefaults.bool(forKey: UserDefaultsKeys.appEnable) == false {
            FinderSync.ensureMainAppRunning(withCommand:.showTrialExpiredPanel , urls: [])
            return
        }
        
        // 获取选中的录屏/截屏菜单项
        let index = menuItem.tag
        guard index >= 0 && index < screenCaptureItems.count else { return }
        
        let item = screenCaptureItems[index]
        
        // 根据操作类型执行相应的功能
        switch item.actionType {
        case .screenRecording:
            // 录屏功能：打开系统录屏应用
            let screenshotAppURL = URL(fileURLWithPath: "/System/Applications/Utilities/Screenshot.app")
            if FileManager.default.fileExists(atPath: screenshotAppURL.path) {
                NSWorkspace.shared.open(screenshotAppURL)
            }
            
        case .screenshot:
            // 截图功能：根据存储路径执行截图
            if item.storagePath.isEmpty {
                // 保存到剪贴板
                let task = Process()
                task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
                task.arguments = ["-c", "-i"]  // -c: 剪贴板, -i: 交互式
                do {
                    try task.run()
                } catch {
                    NSLog("执行截图命令失败: \(error)")
                }
            } else {
                // 保存到指定路径
                let task = Process()
                task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
                
                // 处理路径（支持 ~ 展开）
                var savePath = item.storagePath
                if savePath.hasPrefix("~/") {
                    if let pw = getpwuid(getuid()) {
                        let homeDir = String(cString: pw.pointee.pw_dir)
                        let relativePath = String(savePath.dropFirst(2))
                        savePath = (homeDir as NSString).appendingPathComponent(relativePath)
                    }
                }
                
                // 确保目标目录存在
                let fileManager = FileManager.default
                let saveDirectory = (savePath as NSString).deletingLastPathComponent
                if !fileManager.fileExists(atPath: saveDirectory) {
                    do {
                        try fileManager.createDirectory(atPath: saveDirectory, withIntermediateDirectories: true, attributes: nil)
                    } catch {
                        NSLog("无法创建目标目录: \(error)")
                        return
                    }
                }
                
                // 生成文件名
                let dateFormatter = DateFormatter()
                dateFormatter.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
                let dateString = dateFormatter.string(from: Date())
                let fileName = "Screenshot \(dateString).png"
                let fullPath = (savePath as NSString).appendingPathComponent(fileName)
                
                task.arguments = ["-i", "-t", "png", fullPath]
                do {
                    try task.run()
                } catch {
                    NSLog("执行截图命令失败: \(error)")
                }
            }
        }
    }
    
    @IBAction func duplicateFileCleanup(_ sender: AnyObject?) {
        guard let menuItem = sender as? NSMenuItem,
              let target = FIFinderSyncController.default().targetedURL(),
              let items = FIFinderSyncController.default().selectedItemURLs() else {
            return
        }
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           sharedDefaults.bool(forKey: UserDefaultsKeys.appEnable) == false {
            FinderSync.ensureMainAppRunning(withCommand:.showTrialExpiredPanel , urls: items)
            return
        }
        
        // 获取选中的重复文件清理菜单项
        let index = menuItem.tag
        guard index >= 0 && index < duplicateFileCleanupItems.count else { return }
        
        let item = duplicateFileCleanupItems[index]
        
        // 根据操作类型执行相应的功能
        switch item.actionType {
        case .allFiles:
            FinderSync.ensureMainAppRunning(withCommand: .duplicateFileCleanupAll, urls: items)
        case .images:
            FinderSync.ensureMainAppRunning(withCommand: .duplicateFileCleanupImages, urls: items)
        case .videos:
            FinderSync.ensureMainAppRunning(withCommand: .duplicateFileCleanupVideos, urls: items)
        case .documents:
            FinderSync.ensureMainAppRunning(withCommand: .duplicateFileCleanupDocuments, urls: items)
        case .archives:
            FinderSync.ensureMainAppRunning(withCommand: .duplicateFileCleanupArchives, urls: items)
        }
    }
    
    
    @IBAction func moveTo(_ sender: AnyObject?) {
        guard let menuItem = sender as? NSMenuItem,
              let _ = FIFinderSyncController.default().targetedURL(),
              let URLs = FIFinderSyncController.default().selectedItemURLs() else {
            return
        }
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           sharedDefaults.bool(forKey: UserDefaultsKeys.appEnable) == false {
            FinderSync.ensureMainAppRunning(withCommand:.showTrialExpiredPanel , urls: [])
            return
        }

        let destPath = copyAndMoveItems[menuItem.tag].path
        
        // 将相对路径转换为绝对路径
        let absolutePath: String
        if destPath.hasPrefix("~/") {
            if let pw = getpwuid(getuid()) {
                let homeDir = String(cString: pw.pointee.pw_dir)
                let relativePath = String(destPath.dropFirst(2)) // 移除 "~/"
                absolutePath = (homeDir as NSString).appendingPathComponent(relativePath)
            } else {
                NSLog("无法获取用户主目录")
                return
            }
        } else {
            absolutePath = destPath
        }
        
        let destinationURL = URL(fileURLWithPath: absolutePath)
        
        // 使用 FinderSyncAuthorization 执行需要权限的操作
        FinderSyncAuthorization.shared.withSecureAccess(for: destinationURL) {
            let fileManager = FileManager.default
            
            // 确保目标目录存在
            var isDirectory: ObjCBool = false
            if !fileManager.fileExists(atPath: absolutePath, isDirectory: &isDirectory) || !isDirectory.boolValue {
                NSLog("FinderSync: 目标路径不存在或不是目录：\(absolutePath)")
                throw NSError(domain: "FinderSync", code: 404, userInfo: [NSLocalizedDescriptionKey: "目标路径不存在或不是目录"])
            }
            
            // 移动所有选中的文件
            var movedFiles: [URL] = []
            var errors: [Error] = []
            
            for sourceURL in URLs {
                // 获取源文件所在目录
                let sourceDirectory = sourceURL.deletingLastPathComponent()
                
                let fileName = sourceURL.lastPathComponent
                let destinationFileURL = destinationURL.appendingPathComponent(fileName)
                
                do {
                    try fileManager.moveItem(at: sourceURL, to: destinationFileURL)
                    NSLog("FinderSync: 成功移动文件：\(sourceURL.path) 到 \(destinationFileURL.path)")
                    movedFiles.append(destinationFileURL)
                } catch {
                    NSLog("FinderSync: 移动文件失败：\(error.localizedDescription)")
                    errors.append(error)
                }
            }
            
            // 如果有错误但也有成功移动的文件，返回成功移动的文件
            if !errors.isEmpty {
                if movedFiles.isEmpty {
                    // 如果没有成功移动任何文件，抛出第一个错误
                    throw errors.first!
                } else {
                    // 如果有部分文件移动成功，记录警告但返回成功移动的文件
                    NSLog("FinderSync: 部分文件移动失败，共 \(errors.count) 个错误")
                }
            }
            
            return movedFiles
        } completion: { result in
            switch result {
            case .success(let movedURLs):
                if let urls = movedURLs as? [URL], !urls.isEmpty {
                    NSLog("FinderSync: 文件移动操作成功完成，共移动 \(urls.count) 个文件")
                    // 可以在这里添加成功后的操作，如选中移动后的文件
                    // ActionManager.shared.selectItemsInFinder(urls: urls)
                }
            case .failure(let error):
                NSLog("FinderSync: 文件移动操作失败: \(error.localizedDescription)")
                // 显示错误提示
                // DispatchQueue.main.async {
                //     let alert = NSAlert()
                //     alert.messageText = "移动文件失败"
                //     alert.informativeText = error.localizedDescription
                //     alert.alertStyle = .warning
                //     alert.addButton(withTitle: "确定")
                //     alert.runModal()
                // }
            }
        }
    }
    
    func filterMenuItems(isFile: Bool,
                        isFolder: Bool,
                        isVolumes: Bool,
                        isImage: Bool,
                        isArchive: Bool,
                        isEmptySpace: Bool,
                        isMultipleSelection: Bool,
                        selectedURL: URL? = nil) -> [MenuItem] {
        return menuItems.filter { menuItem in
            if menuItem.displayConditions.contains(.any) {
                return true
            }
            
            return menuItem.displayConditions.contains(where: { condition in
                evaluateCondition(condition,
                                isFile: isFile,
                                isFolder: isFolder,
                                isVolumes: isVolumes,
                                isImage: isImage,
                                isArchive: isArchive,
                                isEmptySpace: isEmptySpace,
                                isMultipleSelection: isMultipleSelection,
                                selectedURL: selectedURL)
            })
        }
    }
    
    private func evaluateCondition(_ condition: MenuItemDisplayCondition,
                                 isFile: Bool,
                                 isFolder: Bool,
                                 isVolumes: Bool,
                                 isImage: Bool,
                                 isArchive: Bool,
                                 isEmptySpace: Bool,
                                 isMultipleSelection: Bool,
                                 selectedURL: URL? = nil) -> Bool {
        switch condition {
        case .file:
            return isFile
        case .folder:
            return isFolder
        case .image:
            return isImage
        case .archive:
            return isArchive
        case .volumes:
            return isVolumes
        case .emptySpace:
            return isEmptySpace
        case .multiple:
            return isMultipleSelection
        case .single:
            return !isMultipleSelection
        case .any:
            return true
        case .hasCutFiles:
            return ActionManager.shared.hasCutFiles
        case .and(let conditions):
            return conditions.allSatisfy { evaluateCondition($0, isFile: isFile, isFolder: isFolder, isVolumes: isVolumes, isImage: isImage, isArchive: isArchive, isEmptySpace: isEmptySpace, isMultipleSelection: isMultipleSelection, selectedURL: selectedURL) }
        case .or(let conditions):
            return conditions.contains { evaluateCondition($0, isFile: isFile, isFolder: isFolder, isVolumes: isVolumes, isImage: isImage, isArchive: isArchive, isEmptySpace: isEmptySpace, isMultipleSelection: isMultipleSelection, selectedURL: selectedURL) }
        case .not(let condition):
            return !evaluateCondition(condition, isFile: isFile, isFolder: isFolder, isVolumes: isVolumes, isImage: isImage, isArchive: isArchive, isEmptySpace: isEmptySpace, isMultipleSelection: isMultipleSelection, selectedURL: selectedURL)
        case .imageFormat(let format):
            guard let url = selectedURL, isImage else {
                return false
            }
            let fileExtension = url.pathExtension.lowercased()
            return fileExtension == format.lowercased()
        }
    }
    
    public static func ensureMainAppRunning(withCommand command: MainAppCommand, urls: [URL], notificationName: String? = nil) {
        // 构建命令 URL
        var urlComponents = URLComponents(string: "macgorightclicks://\(command.rawValue)")!
        
        // 添加 URL 参数
        var queryItems: [URLQueryItem] = []
        
        // 添加文件路径参数
        if !urls.isEmpty {
            let pathsString = urls.map { $0.path }.joined(separator: ",")
            queryItems.append(URLQueryItem(name: "paths", value: pathsString))
        }
        
        // 添加通知名称参数
        if let notificationName = notificationName {
            queryItems.append(URLQueryItem(name: "notification", value: notificationName))
        }
        
        urlComponents.queryItems = queryItems
        
        guard let commandURL = urlComponents.url else { return }
        
        // 尝试打开 URL
        NSWorkspace.shared.open(commandURL)
    }
    
    // MARK: helper
    private func buildCopyAndMoveMenuIfNeede(_ menu: NSMenu) {
        guard let  sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup)
                ,sharedDefaults.bool(forKey: UserDefaultsKeys.copyAndMoveEnable)
        else {
            return
        }
        
        let isIconEnable = sharedDefaults.bool(forKey: UserDefaultsKeys.copyAndMoveIconEnable)
        let localizedCopy = LocalizationManager.shared.localizedString("复制文件到...", comment: "")
        let copyMenu = NSMenuItem(title: localizedCopy, action: nil, keyEquivalent: "")
        let localizedMove = LocalizationManager.shared.localizedString("移动文件到...", comment: "")
        let moveMenu = NSMenuItem(title: localizedMove, action: nil, keyEquivalent: "")
        let copySubmenu = NSMenu()
        let moveSubmenu = NSMenu()
        for  (index, item) in copyAndMoveItems.enumerated() {
//            var title = item.title
            let p = item.path
            NSLog("path = \(p)")
            let localizedTitle = getFolderLocalizedName(item.path)
            let copyMenuItem = NSMenuItem(title: localizedTitle,
                                      action: #selector(copyTo(_:)),
                                      keyEquivalent: "")
            let moveMenuItem = NSMenuItem(title: localizedTitle,
                                      action: #selector(moveTo(_:)),
                                      keyEquivalent: "")
            copyMenuItem.tag = index
            moveMenuItem.tag = index
            
            if isIconEnable {
                if let image = NSImage(contentsOfFile: item.icon) {
                    copyMenuItem.image = image
                    moveMenuItem.image = image
                }
            }
            copySubmenu.addItem(copyMenuItem)
            moveSubmenu.addItem(moveMenuItem)
        }
        copyMenu.submenu = copySubmenu
        moveMenu.submenu = moveSubmenu
        menu.addItem(copyMenu)
        menu.addItem(moveMenu)
    }

    private func buildCustomIconsMenuIfNeede(_ menu: NSMenu) {
        // 条件：仅当选中的是单个文件夹，且功能启用
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) else { return }
        // 实时加载，保证获取到最新保存的数据
        self.customIconItems = ContexMenuItems.loadCustomIconItems()
        appendDebugLog("CustomIcons: loaded items = \(customIconItems.count)")
        let hasFlag = sharedDefaults.object(forKey: UserDefaultsKeys.customIconsEnable) != nil
        let featureEnabled = hasFlag ? sharedDefaults.bool(forKey: UserDefaultsKeys.customIconsEnable) : !customIconItems.isEmpty
        guard featureEnabled else { return }
 
        guard let items = FIFinderSyncController.default().selectedItemURLs(),
              items.count == 1,
              let only = items.first,
              only.isDirectory,
              !only.isVolumes else {
            return
        }
 
        // 无可用项目不显示
        let enabledItems = customIconItems.filter { $0.isEnabled }
        if enabledItems.isEmpty { return }
        appendDebugLog("CustomIcons: enabled items = \(enabledItems.count), first=\(enabledItems.first?.icon ?? "-")")
 
        let title = LocalizationManager.shared.localizedString("自定义图标", comment: "")
        let menuItem = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let submenu = NSMenu()
 
        // 动态添加自定义图标项
        for (index, item) in enabledItems.enumerated() {
            let itemTitle = item.name
            let subItem = NSMenuItem(title: itemTitle, action: #selector(applyCustomIcon(_:)), keyEquivalent: "")
            subItem.tag = index
            if let image = NSImage(contentsOfFile: item.icon) ?? NSImage(named: item.icon) {
                subItem.image = image
            } else {
                appendDebugLog("CustomIcons: image not found for icon=\(item.icon)")
            }
            submenu.addItem(subItem)
        }
 
        // 分隔线 + 恢复原图标
        //submenu.addItem(NSMenuItem.separator())
        let resetTitle = LocalizationManager.shared.localizedString("恢复原图标", comment: "")
        let resetItem = NSMenuItem(title: resetTitle, action: #selector(resetFolderIcon(_:)), keyEquivalent: "")
        resetItem.tag = -1
        submenu.addItem(resetItem)
 
        menuItem.submenu = submenu
        menu.addItem(menuItem)
    }

    private func buildOpenWithMenuIfNeeded(_ menu: NSMenu, selectedFolderURL: URL) {
        // 仅单个目录时显示
        guard selectedFolderURL.isDirectory, !selectedFolderURL.isVolumes else { return }
        // 实时加载，避免无通知时旧数据
        let all = ContexMenuItems.loadOpenWithItems()
        let enabledItems = all.filter { $0.isEnabled }
        guard !enabledItems.isEmpty else { return }
        currentOpenWithMenuItems = enabledItems
        
        let title = LocalizationManager.shared.localizedString("用指定应用打开", comment: "Open with submenu title")
        let menuItem = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        
        for (index, item) in enabledItems.enumerated() {
            let itemTitle = item.name
            let subItem = NSMenuItem(title: itemTitle, action: #selector(openWithApp(_:)), keyEquivalent: "")
            subItem.tag = index
            // Finder 菜单使用沙盒里保存的 PNG，避免运行时取图标带来的性能开销
            if let image = NSImage(contentsOfFile: item.icon) {
                subItem.image = image
            } else {
                appendDebugLog("ICON_MISSING: \(item.name) path=\(item.icon)")
            }
            submenu.addItem(subItem)
        }
        
        menuItem.submenu = submenu
        menu.addItem(menuItem)
    }
    
    private func buildExecuteScriptMenuIfNeeded(_ menu: NSMenu, selectedFolderURL: URL) {
        // 仅单个目录时显示
        guard selectedFolderURL.isDirectory, !selectedFolderURL.isVolumes else { return }
        
        // 检查执行脚本功能是否启用
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
              sharedDefaults.bool(forKey: UserDefaultsKeys.executeScriptsEnable) else {
            logInfo("⚠️ 执行脚本功能未启用")
            return
        }
        
        // 实时加载脚本列表
        let allScripts = ContexMenuItems.loadExecuteScriptItems()
        let enabledScripts = allScripts.filter { $0.isEnabled }
        logInfo("📋 加载到 \(allScripts.count) 个脚本，其中 \(enabledScripts.count) 个已启用")
        guard !enabledScripts.isEmpty else { 
            logInfo("⚠️ 没有启用的脚本")
            return 
        }
        
        let title = LocalizationManager.shared.localizedString("执行脚本", comment: "Execute script submenu title")
        let menuItem = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        
        for (index, script) in enabledScripts.enumerated() {
            let itemTitle = script.name
            let subItem = NSMenuItem(title: itemTitle, action: #selector(executeScript(_:)), keyEquivalent: "")
            subItem.tag = index
            
            // 根据脚本类型设置图标
            let iconName = getScriptIconName(for: script.scriptType)
            if let image = NSImage(named: iconName) {
                subItem.image = image
            }
            
            submenu.addItem(subItem)
        }
        
        menuItem.submenu = submenu
        menu.addItem(menuItem)
    }
    
    /// 根据脚本类型获取图标名称
    private func getScriptIconName(for scriptType: ScriptType) -> String {
        switch scriptType {
        case .shell:
            return "icon_shell"
        case .python:
            return "icon_python"
        case .appleScript:
            return "icon_applescript"
        case .javascript:
            return "icon_javascript"
        }
    }

    @IBAction private func applyCustomIcon(_ sender: AnyObject?) {
        guard let menuItem = sender as? NSMenuItem,
              let urls = FIFinderSyncController.default().selectedItemURLs(),
              urls.count == 1 else { return }

        let folderURL = urls[0]
        guard folderURL.isDirectory else { return }

        let enabledItems = customIconItems.filter { $0.isEnabled }
        let index = menuItem.tag
        guard index >= 0 && index < enabledItems.count else { return }
        let item = enabledItems[index]

        // 读取图片：优先按资源名，其次按文件路径
        let iconImage: NSImage? = NSImage(named: item.icon) ?? NSImage(contentsOfFile: item.icon)
        guard let image = iconImage else { return }

        FinderSyncAuthorization.shared.withSecureAccess(for: folderURL) {
            do {
                try NSWorkspace.shared.setIcon(image, forFile: folderURL.path, options: [])
                NSLog("FinderSync: 已设置自定义图标 \(item.name) -> \(folderURL.path)")
                return true
            } catch {
                NSLog("FinderSync: 设置自定义图标失败：\(error.localizedDescription)")
                throw error
            }
        } completion: { result in
            switch result {
            case .success:
                DistributedNotificationCenter.default().post(
                    name: Notification.Name("com.apple.finder.SyncExtensionsRequestsReload"),
                    object: nil
                )
            case .failure(let error):
                NSLog("FinderSync: 设置图标操作失败: \(error.localizedDescription)")
            }
        }
    }

    @IBAction private func resetFolderIcon(_ sender: AnyObject?) {
        guard let _ = sender as? NSMenuItem,
              let urls = FIFinderSyncController.default().selectedItemURLs(),
              urls.count == 1 else { return }

        let folderURL = urls[0]
        guard folderURL.isDirectory else { return }

        FinderSyncAuthorization.shared.withSecureAccess(for: folderURL) {
            do {
                try NSWorkspace.shared.setIcon(nil, forFile: folderURL.path, options: [])
                NSLog("FinderSync: 已恢复原始图标 -> \(folderURL.path)")
                return true
            } catch {
                NSLog("FinderSync: 恢复原图标失败：\(error.localizedDescription)")
                throw error
            }
        } completion: { result in
            switch result {
            case .success:
                DistributedNotificationCenter.default().post(
                    name: Notification.Name("com.apple.finder.SyncExtensionsRequestsReload"),
                    object: nil
                )
            case .failure(let error):
                NSLog("FinderSync: 恢复原图标操作失败: \(error.localizedDescription)")
            }
        }
    }
    
    private func buildQuickLaunchMenuIfNeede(_ menu: NSMenu) {
        guard let  sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup)
//                ,sharedDefaults.bool(forKey: UserDefaultsKeys.quickLauchEnable)
        else {
            return
        }
        
        let isIconEnable = sharedDefaults.bool(forKey: UserDefaultsKeys.quickLauchIconEnable)
        let localizedTitle = LocalizationManager.shared.localizedString("快速启动", comment: "")
        let quickLaunchMenu = NSMenuItem(title: localizedTitle, action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        for (index,item) in quickLaunchItems.enumerated() where item.isEnabled {
            let localizedTitle =  getAppLocalizedName(item.path)
            let menuItem = NSMenuItem(title: localizedTitle,
                                      action: #selector(quickLauch(_:)),
                                      keyEquivalent: "")
            
            menuItem.tag = index
            
            if isIconEnable, let image = NSImage(contentsOfFile: item.icon) {
                menuItem.image = image
            }
            if item.isShowInMainMenu {
                menu.addItem(menuItem)
            }
            submenu.addItem(menuItem.copy() as! NSMenuItem)
        }
        
        if submenu.items.count > 0 {
            quickLaunchMenu.submenu = submenu
            menu.addItem(quickLaunchMenu)
        }
    }
    
    private func buildQuickAccessIfNeede(_ menu: NSMenu){
        guard let  sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup)
                ,sharedDefaults.bool(forKey: UserDefaultsKeys.quickAccessEnable)
        else {
            return
        }
        
        let isIconEnable =  sharedDefaults.bool(forKey: UserDefaultsKeys.quickAccessIconEnable)
        let localizedTitle = LocalizationManager.shared.localizedString("快速访问", comment: "")
        let quickAccessMenu = NSMenuItem(title: localizedTitle, action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        for (index,item) in quickAccessItems.enumerated() {
            var title = item.title
            if item.type != .webLink {
                title = getFolderLocalizedName(item.path)
            }
            
            let menuItem = NSMenuItem(title: title,
                                      action: #selector(quickAccess(_:)),
                                      keyEquivalent: "")
            
            menuItem.tag = index
        
            if isIconEnable, let image = item.type == .folder ? NSImage(contentsOfFile: item.icon) : NSImage(named: "WebLink") {
                menuItem.image = image
            }
            submenu.addItem(menuItem)
        }
        
        if submenu.items.count > 0 {
            quickAccessMenu.submenu = submenu
            menu.addItem(quickAccessMenu)
        }
    }
    
    private func buildNewFileMenuIfNeede(_ menu: NSMenu){
        guard let  sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup)
                ,sharedDefaults.bool(forKey: UserDefaultsKeys.newFileEnable)
        else {
            return
        }
        
        let isIconEnable =  sharedDefaults.bool(forKey: UserDefaultsKeys.newFileIconEnable)
        let title = LocalizationManager.shared.localizedString("新建文件", comment: "")
        let newFileMenu = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        for item in newFileItems where item.isEnabled == true {
            let title = LocalizationManager.shared.localizedString(item.title, comment: "")
            let menuItem = NSMenuItem(title: title,
                                      action: #selector(newFile(_:)),
                                      keyEquivalent: "")
            menuItem.tag = item.fileType.rawValue
            
            if isIconEnable, let image = NSImage(named: item.icon) {
                menuItem.image = image
            }
            submenu.addItem(menuItem.copy() as! NSMenuItem)
        }
        
        if submenu.items.count > 0 {
            newFileMenu.submenu = submenu
            menu.addItem(newFileMenu)
        }
    }

    private func buildScreenCaptureMenuIfNeeded(_ menu: NSMenu) {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
              sharedDefaults.bool(forKey: UserDefaultsKeys.screenCaptureEnable) else {
            return
        }

        let isIconEnable = sharedDefaults.bool(forKey: UserDefaultsKeys.screenCaptureIconEnable)
        let localizedTitle = LocalizationManager.shared.localizedString("录屏/截屏", comment: "")
        let screenCaptureMenu = NSMenuItem(title: localizedTitle, action: nil, keyEquivalent: "")
        let submenu = NSMenu()

        for (index, item) in screenCaptureItems.enumerated() where item.isEnabled {
            let localizedTitle = LocalizationManager.shared.localizedString(item.title, comment: "")
            let menuItem = NSMenuItem(title: localizedTitle, 
                                   action: #selector(screenCapture(_:)), 
                                   keyEquivalent: "")

            menuItem.tag = index

            if isIconEnable {
                // 根据操作类型选择图标
                let iconName = item.actionType == .screenRecording ? "icon_screenrecording" : "icon_screenshot"
                if let image = NSImage(named: iconName) {
                    menuItem.image = image
                }
            }
            submenu.addItem(menuItem)
        }

        if submenu.items.count > 0 {
            screenCaptureMenu.submenu = submenu
            menu.addItem(screenCaptureMenu)
        }
    }
    
    private func buildDuplicateFileCleanupMenuIfNeede(_ menu: NSMenu) {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
              sharedDefaults.bool(forKey: UserDefaultsKeys.duplicateFileCleanupEnable) else {
            return
        }
        
        // 检查是否有启用的项目
        let hasEnabledItems = duplicateFileCleanupItems.contains { $0.isEnabled }
        guard hasEnabledItems else {
            return
        }
        
        let isIconEnable = sharedDefaults.bool(forKey: UserDefaultsKeys.duplicateFileCleanupIconEnable)
        let localizedTitle = LocalizationManager.shared.localizedString("重复文件清理", comment: "")
        let duplicateFileCleanupMenu = NSMenuItem(title: localizedTitle, action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        
        for (index, item) in duplicateFileCleanupItems.enumerated() where item.isEnabled {
            let localizedTitle = LocalizationManager.shared.localizedString(item.title, comment: "")
            let menuItem = NSMenuItem(title: localizedTitle,
                                   action: #selector(duplicateFileCleanup(_:)),
                                   keyEquivalent: "")
            
            menuItem.tag = index
            
            if isIconEnable, let image = NSImage(named: item.icon) {
                menuItem.image = image
            }
            
            if item.showInMainMenu {
                menu.addItem(menuItem.copy() as! NSMenuItem)
            }
            submenu.addItem(menuItem)
        }
        
        if submenu.items.count > 0 {
            duplicateFileCleanupMenu.submenu = submenu
            menu.addItem(duplicateFileCleanupMenu)
        }
    }

    func checkMountedVolumes() {
        let fileManager = FileManager.default
        let volumesURL = URL(fileURLWithPath: "/Volumes/")
        
        do {
            let mountedVolumes = try fileManager.contentsOfDirectory(atPath: volumesURL.path)
            for volume in mountedVolumes {
                let volumePath = volumesURL.appendingPathComponent(volume)
                
                // 只监听外置磁盘（排除系统磁盘）
                if isExternalDrive(volumePath) {
                    print("启动时发现外置硬盘: \(volumePath.path)")
                    FIFinderSyncController.default().directoryURLs.insert(volumePath)
                }
            }
        } catch {
            print("获取挂载卷失败: \(error)")
        }
    }

    func isExternalDrive(_ url: URL) -> Bool {
        do {
            let resourceValues = try url.resourceValues(forKeys: [.volumeIsInternalKey])
            return resourceValues.volumeIsInternal == false
        } catch {
            return false
        }
    }
    
    @objc func handleVolumeMounted(_ notification: Notification) {
        if let userInfo = notification.userInfo,
           let volumePath = userInfo[NSWorkspace.volumeURLUserInfoKey] as? URL {
            print("新磁盘已挂载: \(volumePath.path)")
            if isExternalDrive(volumePath) {
                print("添加外置磁盘监控: \(volumePath.path)")
                FIFinderSyncController.default().directoryURLs.insert(volumePath)
            }
        }
    }

    @objc func handleVolumeUnmounted(_ notification: Notification) {
        if let userInfo = notification.userInfo,
           let volumePath = userInfo[NSWorkspace.volumeURLUserInfoKey] as? URL {
            print("磁盘已卸载: \(volumePath.path)")
            FIFinderSyncController.default().directoryURLs.remove(volumePath)
        }
    }
    
    // MARK: - MenuActionHandler 协议实现
    
    func handleMenuAction(actionType: MenuItemActionType, target: URL, urls: [URL], menuItem: MenuItemProtocol?) {
        // 使用现有的 sampleAction 逻辑
        if let menuItemData = menuItems.first(where: { $0.actionType.rawValue == actionType.rawValue }) {
            ActionManager.shared.handle(actionType: actionType, target: target, urls: urls, menuItem: menuItemData)
        }
    }
    
    func handleQuickLaunchAction(item: QuickLaunchItem) {
        // 使用现有的 quickLauch 逻辑
        let appPath = item.path
        let appURL = URL(fileURLWithPath: appPath)
        
        do {
            try NSWorkspace.shared.open(appURL)
        } catch {
            print("Failed to open app: \(error)")
        }
    }
    
    func handleQuickAccessAction(item: QuickAccessItem) {
        // 使用现有的 quickAccess 逻辑
        switch item.type {
        case .folder:
            var folderURL: URL
            let path = item.path
            
            if path.hasPrefix("~/") {
                if let pw = getpwuid(getuid()) {
                    let homeDir = String(cString: pw.pointee.pw_dir)
                    let relativePath = String(path.dropFirst(2))
                    folderURL = URL(fileURLWithPath: (homeDir as NSString).appendingPathComponent(relativePath))
                } else {
                    folderURL = URL(fileURLWithPath: path)
                }
            } else {
                folderURL = URL(fileURLWithPath: path)
            }
            
            NSWorkspace.shared.open(folderURL)
            
        case .webLink:
            if let url = URL(string: item.path) {
                NSWorkspace.shared.open(url)
            }
        }
    }
    
    func handleCopyToAction(item: CopyAndMoveItem, urls: [URL]) {
        // 使用现有的 copyTo 逻辑
        let destPath = item.path
        
        // 将相对路径转换为绝对路径
        let absolutePath: String
        if destPath.hasPrefix("~/") {
            if let pw = getpwuid(getuid()) {
                let homeDir = String(cString: pw.pointee.pw_dir)
                let relativePath = String(destPath.dropFirst(2))
                absolutePath = (homeDir as NSString).appendingPathComponent(relativePath)
            } else {
                return
            }
        } else {
            absolutePath = destPath
        }
        
        let destinationURL = URL(fileURLWithPath: absolutePath)
        
        // 使用 FinderSyncAuthorization 执行需要权限的操作
        FinderSyncAuthorization.shared.withSecureAccess(for: destinationURL) {
            let fileManager = FileManager.default
            
            // 确保目标目录存在
            var isDirectory: ObjCBool = false
            if !fileManager.fileExists(atPath: absolutePath, isDirectory: &isDirectory) || !isDirectory.boolValue {
                throw NSError(domain: "FinderSync", code: 404, userInfo: [NSLocalizedDescriptionKey: "目标路径不存在或不是目录"])
            }
            
            // 复制所有选中的文件
            var copiedFiles: [URL] = []
            var errors: [Error] = []
            
            for sourceURL in urls {
                let fileName = sourceURL.lastPathComponent
                let destinationFileURL = destinationURL.appendingPathComponent(fileName)
                
                do {
                    try fileManager.copyItem(at: sourceURL, to: destinationFileURL)
                    copiedFiles.append(destinationFileURL)
                } catch {
                    errors.append(error)
                }
            }
            
            if !errors.isEmpty && copiedFiles.isEmpty {
                throw errors.first!
            }
            
            return copiedFiles
        } completion: { result in
            switch result {
            case .success:
                print("文件复制操作成功完成")
            case .failure(let error):
                print("文件复制操作失败: \(error.localizedDescription)")
            }
        }
    }
    
    func handleMoveToAction(item: CopyAndMoveItem, urls: [URL]) {
        // 使用现有的 moveTo 逻辑
        let destPath = item.path
        
        // 将相对路径转换为绝对路径
        let absolutePath: String
        if destPath.hasPrefix("~/") {
            if let pw = getpwuid(getuid()) {
                let homeDir = String(cString: pw.pointee.pw_dir)
                let relativePath = String(destPath.dropFirst(2))
                absolutePath = (homeDir as NSString).appendingPathComponent(relativePath)
            } else {
                return
            }
        } else {
            absolutePath = destPath
        }
        
        let destinationURL = URL(fileURLWithPath: absolutePath)
        
        // 使用 FinderSyncAuthorization 执行需要权限的操作
        FinderSyncAuthorization.shared.withSecureAccess(for: destinationURL) {
            let fileManager = FileManager.default
            
            // 确保目标目录存在
            var isDirectory: ObjCBool = false
            if !fileManager.fileExists(atPath: absolutePath, isDirectory: &isDirectory) || !isDirectory.boolValue {
                throw NSError(domain: "FinderSync", code: 404, userInfo: [NSLocalizedDescriptionKey: "目标路径不存在或不是目录"])
            }
            
            // 移动所有选中的文件
            var movedFiles: [URL] = []
            var errors: [Error] = []
            
            for sourceURL in urls {
                let fileName = sourceURL.lastPathComponent
                let destinationFileURL = destinationURL.appendingPathComponent(fileName)
                
                do {
                    try fileManager.moveItem(at: sourceURL, to: destinationFileURL)
                    movedFiles.append(destinationFileURL)
                } catch {
                    errors.append(error)
                }
            }
            
            if !errors.isEmpty && movedFiles.isEmpty {
                throw errors.first!
            }
            
            return movedFiles
        } completion: { result in
            switch result {
            case .success:
                print("文件移动操作成功完成")
            case .failure(let error):
                print("文件移动操作失败: \(error.localizedDescription)")
            }
        }
    }
    
    func handleNewFileAction(item: NewFileItem, targetURL: URL) {
        // 使用现有的 newFile 逻辑
        var templateFile = "EmptyTemplate"
        var templateFileExtension = "txt"
        
        switch item.fileType {
        case .TXT:
            templateFileExtension = "txt"
        case .RTF:
            templateFileExtension = "rtf"
        case .Word:
            templateFile = "Office"
            templateFileExtension = "docx"
        case .Excel:
            templateFile = "Office"
            templateFileExtension = "xlsx"
        case .PPT:
            templateFile = "Office"
            templateFileExtension = "pptx"
        case .WPS_Word:
            templateFile = "WPS"
            templateFileExtension = "docx"
        case .WPS_Excel:
            templateFile = "WPS"
            templateFileExtension = "xlsx"
        case .WPS_PPT:
            templateFile = "WPS"
            templateFileExtension = "pptx"
        case .Pages:
            templateFileExtension = "pages"
        case .Numbers:
            templateFileExtension = "numbers"
        case .Keynote:
            templateFileExtension = "key"
        case .AI:
            templateFileExtension = "ai"
        case .PSD:
            templateFileExtension = "psd"
        case .XML:
            templateFileExtension = "xml"
        case .Custom:
            templateFileExtension = "txt"
        default:
            break
        }
        
        guard let templateURL = Bundle.main.url(forResource: templateFile, withExtension: templateFileExtension) else {
            print("未找到模板文件")
            return
        }
        
        // 使用 FinderSyncAuthorization 执行需要权限的操作
        FinderSyncAuthorization.shared.withSecureAccess(for: targetURL) {
            let targetFilename = "未命名." + templateFileExtension
            var targetFileURL = targetURL.appendingPathComponent(targetFilename)
            
            let fileManager = FileManager.default
            if fileManager.fileExists(atPath: targetFileURL.path) {
                let newFileName = "未命名"
                let fileExtension = templateFileExtension
                var counter = 1
                
                repeat {
                    let newFilePath = targetURL.appendingPathComponent("\(newFileName) (\(counter)).\(fileExtension)")
                    if !fileManager.fileExists(atPath: newFilePath.path) {
                        targetFileURL = newFilePath
                        break
                    }
                    counter += 1
                } while true
            }
            
            try fileManager.copyItem(at: templateURL, to: targetFileURL)
            return targetFileURL
        } completion: { result in
            switch result {
            case .success(let fileURL):
                print("文件创建操作成功完成: \(fileURL.path)")
                if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
                   sharedDefaults.bool(forKey: UserDefaultsKeys.newFileAutoOpenEnable) == true {
                    NSWorkspace.shared.open(fileURL)
                }
            case .failure(let error):
                print("文件创建操作失败: \(error.localizedDescription)")
            }
        }
    }
    
    func handleScreenCaptureAction(item: ScreenCaptureItem, targetURL: URL?) {
        // 使用现有的 screenCapture 逻辑
        switch item.actionType {
        case .screenRecording:
            let screenshotAppURL = URL(fileURLWithPath: "/System/Applications/Utilities/Screenshot.app")
            if FileManager.default.fileExists(atPath: screenshotAppURL.path) {
                NSWorkspace.shared.open(screenshotAppURL)
            }
            
        case .screenshot:
            if item.storagePath.isEmpty {
                let task = Process()
                task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
                task.arguments = ["-c", "-i"]
                do {
                    try task.run()
                } catch {
                    print("执行截图命令失败: \(error)")
                }
            } else {
                let task = Process()
                task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
                
                var savePath = item.storagePath
                if savePath.hasPrefix("~/") {
                    if let pw = getpwuid(getuid()) {
                        let homeDir = String(cString: pw.pointee.pw_dir)
                        let relativePath = String(savePath.dropFirst(2))
                        savePath = (homeDir as NSString).appendingPathComponent(relativePath)
                    }
                }
                
                let fileManager = FileManager.default
                let saveDirectory = (savePath as NSString).deletingLastPathComponent
                if !fileManager.fileExists(atPath: saveDirectory) {
                    do {
                        try fileManager.createDirectory(atPath: saveDirectory, withIntermediateDirectories: true, attributes: nil)
                    } catch {
                        print("无法创建目标目录: \(error)")
                        return
                    }
                }
                
                let dateFormatter = DateFormatter()
                dateFormatter.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
                let dateString = dateFormatter.string(from: Date())
                let fileName = "Screenshot \(dateString).png"
                let fullPath = (savePath as NSString).appendingPathComponent(fileName)
                
                task.arguments = ["-i", "-t", "png", fullPath]
                do {
                    try task.run()
                } catch {
                    print("执行截图命令失败: \(error)")
                }
            }
        }
    }
    
    func handleDuplicateFileCleanupAction(item: DuplicateFileCleanupItem, urls: [URL]) {
        // 使用现有的 duplicateFileCleanup 逻辑
        switch item.actionType {
        case .allFiles:
            FinderSync.ensureMainAppRunning(withCommand: .duplicateFileCleanupAll, urls: urls)
        case .images:
            FinderSync.ensureMainAppRunning(withCommand: .duplicateFileCleanupImages, urls: urls)
        case .videos:
            FinderSync.ensureMainAppRunning(withCommand: .duplicateFileCleanupVideos, urls: urls)
        case .documents:
            FinderSync.ensureMainAppRunning(withCommand: .duplicateFileCleanupDocuments, urls: urls)
        case .archives:
            FinderSync.ensureMainAppRunning(withCommand: .duplicateFileCleanupArchives, urls: urls)
        }
    }
    
    func handleCustomIconAction(item: CustomIconItem, folderURL: URL) {
        // 使用现有的 applyCustomIcon 逻辑
        let iconImage: NSImage? = NSImage(named: item.icon) ?? NSImage(contentsOfFile: item.icon)
        guard let image = iconImage else { return }
        
        FinderSyncAuthorization.shared.withSecureAccess(for: folderURL) {
            do {
                try NSWorkspace.shared.setIcon(image, forFile: folderURL.path, options: [])
                return true
            } catch {
                throw error
            }
        } completion: { result in
            switch result {
            case .success:
                print("已设置自定义图标 \(item.name) -> \(folderURL.path)")
                DistributedNotificationCenter.default().post(
                    name: Notification.Name("com.apple.finder.SyncExtensionsRequestsReload"),
                    object: nil
                )
            case .failure(let error):
                print("设置自定义图标失败: \(error.localizedDescription)")
            }
        }
    }
    
    func handleOpenWithAction(item: OpenWithItem, folderURL: URL) {
        // 使用现有的 openWithApp 逻辑
        let runOpenCommand: () -> Void = { [self] in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
            var args: [String] = []
            var targetPath = folderURL.path
            
            if item.bundleIdentifier == "com.apple.dt.Xcode" {
                if let candidate = self.findXcodeEntry(in: folderURL) {
                    targetPath = candidate
                }
                args = ["-a", "Xcode", targetPath]
            } else if !item.bundleIdentifier.isEmpty {
                args = ["-b", item.bundleIdentifier, targetPath]
            } else if !item.name.isEmpty {
                args = ["-a", item.name, targetPath]
            } else {
                args = [targetPath]
            }
            
            process.arguments = args
            let cmdLine = "open " + args.map{ "\"\($0)\"" }.joined(separator: " ")
            print("执行 /usr/bin/open 命令: \(cmdLine)")
            
            do {
                try process.run()
                process.waitUntilExit()
                let status = process.terminationStatus
                print("open 退出码: \(status)")
            } catch {
                print("openWith 执行失败: app=\(item.name) bundleId=\(item.bundleIdentifier) path=\(item.path) error=\(error.localizedDescription)")
            }
        }
        
        FinderSyncAuthorization.shared.withSecureAccess(for: folderURL) {
            runOpenCommand()
            return true
        } completion: { _ in }
    }
    
    func handleExecuteScriptAction(scriptIndex: Int, targetURL: URL, urls: [URL]) {
        // 使用现有的 executeScript 逻辑
        let scriptItems = ContexMenuItems.loadExecuteScriptItems()
        guard scriptIndex >= 0 && scriptIndex < scriptItems.count else {
            print("无效的脚本索引: \(scriptIndex)")
            return
        }
        
        let tempMenuItem = SubMenuItem(
            icon: nil,
            title: "",
            actionType: .executeScript,
            isEnabled: true,
            comment: "",
            tag: scriptIndex
        )
        
        ActionManager.shared.handle(actionType: .executeScript, target: targetURL, urls: urls, menuItem: tempMenuItem as MenuItemProtocol)
    }
}

/*
 // 调用确认框
 ensureMainAppRunning(withCommand: .confirmDialog, url: fileURL)

 // 调用计算MD5
 ensureMainAppRunning(withCommand: .calculateMD5, url: fileURL)
 */
