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

class FinderSync: FIFinderSync {

    var myFolderURL  = FileManager.default.homeDirectoryForCurrentUser
    
    // MARK: - 私有属性（数据加载已移至 SharedMenuBuilder）
    
    // 菜单构建器
    private let menuBuilder = SharedMenuBuilder()
    
    // 动作分发器
    // MenuActionDispatcher 已合并到 SharedMenuBuilder 中
    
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
        // actionHandler 已合并到 SharedMenuBuilder 中
        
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
        
        // 数据加载已移至 SharedMenuBuilder
        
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
    
    // MARK: - 数据加载已移至 SharedMenuBuilder
    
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
        menuBuilder.refreshData()
    }
    
    @objc private func handleQuickLaunchItemsUpdate(_ notification: Notification) {
        NSLog("收到快速启动更新通知")
        menuBuilder.refreshData()
    }
    
    @objc private func handleQuickAccessItemsUpdate(_ notification: Notification) {
        NSLog("收到快速访问更新通知")
        appLocalizations = [:]
        menuBuilder.refreshData()
    }
    
    @objc private func handleCopyAndMoveItemsUpdate(_ notification: Notification) {
        NSLog("收到复制移动更新通知")
        menuBuilder.refreshData()
    }

    @objc private func handlenewFileItemsUpdated(_ notification: Notification) {
        NSLog("收到新文件更新通知")
        menuBuilder.refreshData()
    }

    @objc private func handleScreenCaptureItemsUpdate(_ notification: Notification) {
        NSLog("收到录屏/截屏更新通知")
        menuBuilder.refreshData()
    }
    
    @objc private func handleDuplicateFileCleanupItemsUpdate(_ notification: Notification) {
        NSLog("收到重复文件清理更新通知")
        menuBuilder.refreshData()
    }

    @objc private func handleCustomIconItemsUpdate(_ notification: Notification) {
        NSLog("收到自定义图标更新通知")
        menuBuilder.refreshData()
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
        
        logInfo("🦜 FinderSync.menu 被调用，items: \(items?.count ?? 0), targetURL: \(targetURL?.path ?? "nil")")
        
        // 创建菜单上下文
        let context = MenuContext(
            targetURL: targetURL,
            selectedURLs: items,
            menuKind: menuKind,
            location: nil
        )
        
        // 使用共享菜单构建器构建菜单，传递 FinderSync 作为目标
        let menu = menuBuilder.buildMenu(for: context, target: self)
        
        // 添加 FinderSync 测试菜单项
        let finderSyncTestItem = NSMenuItem(title: "🦜 FinderSync测试", action: #selector(testFinderSyncAction(_:)), keyEquivalent: "")
        finderSyncTestItem.target = self
        menu.insertItem(finderSyncTestItem, at: 0)
        
        // 检查菜单项的目标设置
        for item in menu.items {
            if let action = item.action {
                let targetInfo = item.target != nil ? "已设置(\(item.target!))" : "未设置"
                logInfo("🦜 菜单项: \(item.title), action: \(action), target: \(targetInfo)")
                logInfo("🦜 menuBuilder实例: \(menuBuilder)")
            }
        }
        
        return menu
    }

    // MARK: - 已移除：retargetMenuActions 和 mapSelectorFromSharedToFinderSync 方法，现在由 MenuActionDispatcher 统一处理
    
    // MARK: - 已移除：sampleAction @IBAction 方法，现在由 MenuActionDispatcher 统一处理

    // MARK: - 已移除：executeScript @IBAction 方法，现在由 MenuActionDispatcher 统一处理
    
    // MARK: - 已移除：openWithApp @IBAction 方法，现在由 MenuActionDispatcher 统一处理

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
    
    // MARK: - 已移除：fileInfo @IBAction 方法，现在由 MenuActionDispatcher 统一处理
    
    // MARK: - 已移除：quickLauch @IBAction 方法，现在由 MenuActionDispatcher 统一处理
    
    // MARK: - 已移除：quickAccess @IBAction 方法，现在由 MenuActionDispatcher 统一处理
    
    // MARK: - 已移除：setFolderIcon @IBAction 方法，现在由 MenuActionDispatcher 统一处理

    // MARK: - 已移除：copyTo @IBAction 方法，现在由 MenuActionDispatcher 统一处理
    
    // MARK: - 已移除：newFile @IBAction 方法，现在由 MenuActionDispatcher 统一处理
    
    // MARK: - 已移除：screenCapture @IBAction 方法，现在由 MenuActionDispatcher 统一处理
    
    // MARK: - 已移除：duplicateFileCleanup @IBAction 方法，现在由 MenuActionDispatcher 统一处理
    
    
    // MARK: - 已移除：moveTo @IBAction 方法，现在由 MenuActionDispatcher 统一处理
    
    // MARK: - 已移除：filterMenuItems 和 evaluateCondition 方法，现在由 SharedMenuBuilder 统一处理
    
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
    
    //TODO: 迁移到 MenuActionDispatcher
    // MARK: - 已移除：applyCustomIcon @IBAction 方法，现在由 MenuActionDispatcher 统一处理

    //TODO: 迁移到 MenuActionDispatcher
    // MARK: - 已移除：resetFolderIcon @IBAction 方法，现在由 MenuActionDispatcher 统一处理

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
    
    // MARK: - 测试方法
    
    @objc private func testFinderSyncAction(_ sender: NSMenuItem) {
        logInfo("🦜 FinderSync.testFinderSyncAction 被调用！")
    }
    
    // MARK: - 菜单项动作处理方法
    
    @objc private func handleMainMenuAction(_ sender: NSMenuItem) {
        logInfo("🦜 FinderSync.handleMainMenuAction 被调用，tag: \(sender.tag)")
        // 调用 SharedMenuBuilder 的方法
        menuBuilder.handleMainMenuAction(sender)
    }
    
    @objc private func handleSubMenuAction(_ sender: NSMenuItem) {
        logInfo("🦜 FinderSync.handleSubMenuAction 被调用，tag: \(sender.tag)")
        // 调用 SharedMenuBuilder 的方法
        menuBuilder.handleSubMenuAction(sender)
    }
    
    @objc private func handleQuickLaunchAction(_ sender: NSMenuItem) {
        logInfo("🦜 FinderSync.handleQuickLaunchAction 被调用，tag: \(sender.tag)")
        menuBuilder.handleQuickLaunchAction(sender)
    }
    
    @objc private func handleQuickAccessAction(_ sender: NSMenuItem) {
        logInfo("🦜 FinderSync.handleQuickAccessAction 被调用，tag: \(sender.tag)")
        menuBuilder.handleQuickAccessAction(sender)
    }
    
    @objc private func handleCopyToAction(_ sender: NSMenuItem) {
        logInfo("🦜 FinderSync.handleCopyToAction 被调用，tag: \(sender.tag)")
        menuBuilder.handleCopyToAction(sender)
    }
    
    @objc private func handleMoveToAction(_ sender: NSMenuItem) {
        logInfo("🦜 FinderSync.handleMoveToAction 被调用，tag: \(sender.tag)")
        menuBuilder.handleMoveToAction(sender)
    }
    
    @objc private func handleNewFileAction(_ sender: NSMenuItem) {
        logInfo("🦜 FinderSync.handleNewFileAction 被调用，tag: \(sender.tag)")
        menuBuilder.handleNewFileAction(sender)
    }
    
    @objc private func handleScreenCaptureAction(_ sender: NSMenuItem) {
        logInfo("🦜 FinderSync.handleScreenCaptureAction 被调用，tag: \(sender.tag)")
        menuBuilder.handleScreenCaptureAction(sender)
    }
    
    @objc private func handleDuplicateFileCleanupAction(_ sender: NSMenuItem) {
        logInfo("🦜 FinderSync.handleDuplicateFileCleanupAction 被调用，tag: \(sender.tag)")
        menuBuilder.handleDuplicateFileCleanupAction(sender)
    }
    
    @objc private func handleCustomIconAction(_ sender: NSMenuItem) {
        logInfo("🦜 FinderSync.handleCustomIconAction 被调用，tag: \(sender.tag)")
        menuBuilder.handleCustomIconAction(sender)
    }
    
    @objc private func handleResetIconAction(_ sender: NSMenuItem) {
        logInfo("🦜 FinderSync.handleResetIconAction 被调用，tag: \(sender.tag)")
        menuBuilder.handleResetIconAction(sender)
    }
    
    @objc private func handleOpenWithAction(_ sender: NSMenuItem) {
        logInfo("🦜 FinderSync.handleOpenWithAction 被调用，tag: \(sender.tag)")
        menuBuilder.handleOpenWithAction(sender)
    }
    
    @objc private func handleExecuteScriptAction(_ sender: NSMenuItem) {
        logInfo("🦜 FinderSync.handleExecuteScriptAction 被调用，tag: \(sender.tag)")
        menuBuilder.handleExecuteScriptAction(sender)
    }
    
    // MARK: - 已移除：MenuActionHandler 协议实现，现在由 SharedMenuBuilder 统一处理
}
