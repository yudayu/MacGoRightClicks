//
//  SharedMenuBuilder.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/2/16.
//

import Cocoa
import FinderSync

/// 菜单上下文信息
public struct MenuContext {
    let targetURL: URL?
    let selectedURLs: [URL]?
    let menuKind: FIMenuKind?
    let location: CGPoint?
    
    public init(targetURL: URL? = nil, selectedURLs: [URL]? = nil, menuKind: FIMenuKind? = nil, location: CGPoint? = nil) {
        self.targetURL = targetURL
        self.selectedURLs = selectedURLs
        self.menuKind = menuKind
        self.location = location
    }
    
    /// 是否为空白区域点击
    var isEmptySpace: Bool {
        return menuKind == .contextualMenuForContainer
    }
    
    /// 是否为多选
    var isMultipleSelection: Bool {
        return selectedURLs?.count ?? 0 > 1
    }
    
    /// 是否为单选
    var isSingleSelection: Bool {
        return selectedURLs?.count == 1
    }
    
    /// 获取第一个选中的URL
    var firstSelectedURL: URL? {
        return selectedURLs?.first
    }
}

/// 菜单动作处理器协议
public protocol MenuActionHandler: AnyObject {
    func handleMenuAction(actionType: MenuItemActionType, target: URL, urls: [URL], menuItem: MenuItemProtocol?)
    func handleQuickLaunchAction(item: QuickLaunchItem)
    func handleQuickAccessAction(item: QuickAccessItem)
    func handleCopyToAction(item: CopyAndMoveItem, urls: [URL])
    func handleMoveToAction(item: CopyAndMoveItem, urls: [URL])
    func handleNewFileAction(item: NewFileItem, targetURL: URL)
    func handleScreenCaptureAction(item: ScreenCaptureItem, targetURL: URL?)
    func handleDuplicateFileCleanupAction(item: DuplicateFileCleanupItem, urls: [URL])
    func handleCustomIconAction(item: CustomIconItem, folderURL: URL)
    func handleOpenWithAction(item: OpenWithItem, folderURL: URL)
    func handleExecuteScriptAction(scriptIndex: Int, targetURL: URL, urls: [URL])
}

/// 公用的菜单构建器
public class SharedMenuBuilder {
    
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
    
    // 路径和应用本地化缓存
    private var pathLocalizations: [String: String] = [:]
    private var appLocalizations: [String: String] = [:]
    
    // 动作处理器
    public weak var actionHandler: MenuActionHandler?
    
    // 当前上下文（用于动作处理）
    private var currentContext: MenuContext?
    
    // MARK: - 初始化
    public init() {
        loadAllData()
        initializePathLocalizations()
    }
    
    // MARK: - 公共方法
    
    /// 构建菜单
    public func buildMenu(for context: MenuContext) -> NSMenu {
        // 保存当前上下文
        currentContext = context
        
        // 检查是否启用上下文菜单
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           sharedDefaults.bool(forKey: UserDefaultsKeys.contexMenuEnable) == false {
            return NSMenu(title: "")
        }
        
        let menu = NSMenu(title: "")
        // 禁用自动禁用，确保未实现 validate 时不被系统置灰
        menu.autoenablesItems = false
        let items = context.selectedURLs
        
        var showIcon = true
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            showIcon = sharedDefaults.bool(forKey: UserDefaultsKeys.menuItemIconEnable)
        }
        
        // 根据上下文类型构建菜单
        if context.isEmptySpace {
            // 空白区域菜单
            buildEmptySpaceMenu(menu, context: context, showIcon: showIcon)
        } else if items != nil {
            // 文件/文件夹菜单
            buildFileMenu(menu, context: context, showIcon: showIcon)
        }
        
        return menu
    }
    
    /// 刷新数据
    public func refreshData() {
        loadAllData()
    }
    
    // MARK: - 私有方法
    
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
                NSLog("成功加载快速启动项：\(quickLaunchItems.count) 个")
            } catch {
                NSLog("Failed to load quick launch items: \(error)")
            }
        } else {
            NSLog("未找到保存的快速启动数据")
        }
    }
    
    private func loadQuickAccessItems() {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           let data = sharedDefaults.data(forKey: UserDefaultsKeys.quickAccessItems) {
            do {
                quickAccessItems = try JSONDecoder().decode([QuickAccessItem].self, from: data)
                NSLog("成功加载快速访问项：\(quickAccessItems.count) 个")
            } catch {
                NSLog("Failed to load quick access items: \(error)")
            }
        } else {
            NSLog("未找到保存的快速访问数据")
        }
    }
    
    private func loadCopyAndMoveItems() {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           let data = sharedDefaults.data(forKey: UserDefaultsKeys.copyAndMoveItems) {
            do {
                copyAndMoveItems = try JSONDecoder().decode([CopyAndMoveItem].self, from: data)
                NSLog("成功加载复制移动项：\(copyAndMoveItems.count) 个")
            } catch {
                NSLog("Failed to load copy and move items: \(error)")
            }
        } else {
            NSLog("未找到保存的复制移动数据")
        }
    }
    
    private func loadNewFileItems() {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           let data = sharedDefaults.data(forKey: UserDefaultsKeys.newFileItems) {
            do {
                newFileItems = try JSONDecoder().decode([NewFileItem].self, from: data)
                NSLog("成功加载新建文件项：\(newFileItems.count) 个")
            } catch {
                NSLog("Failed to load new file items: \(error)")
            }
        } else {
            NSLog("未找到保存的新建文件数据")
        }
    }
    
    private func loadScreenCaptureItems() {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           let data = sharedDefaults.data(forKey: UserDefaultsKeys.screenCaptureItems) {
            do {
                screenCaptureItems = try JSONDecoder().decode([ScreenCaptureItem].self, from: data)
                NSLog("成功加载录屏截屏项：\(screenCaptureItems.count) 个")
            } catch {
                NSLog("Failed to load screen capture items: \(error)")
            }
        } else {
            NSLog("未找到保存的录屏截屏数据")
        }
    }
    
    private func loadDuplicateFileCleanupItems() {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           let data = sharedDefaults.data(forKey: UserDefaultsKeys.duplicateFileCleanupItems) {
            do {
                duplicateFileCleanupItems = try JSONDecoder().decode([DuplicateFileCleanupItem].self, from: data)
                NSLog("成功加载重复文件清理项：\(duplicateFileCleanupItems.count) 个")
            } catch {
                NSLog("Failed to load duplicate file cleanup items: \(error)")
            }
        } else {
            NSLog("未找到保存的重复文件清理数据")
        }
    }
    
    private func loadCustomIconItems() {
        customIconItems = ContexMenuItems.loadCustomIconItems()
        NSLog("成功加载自定义图标项：\(customIconItems.count) 个")
    }
    
    private func loadOpenWithItems() {
        openWithItems = ContexMenuItems.loadOpenWithItems()
        NSLog("成功加载打开方式项：\(openWithItems.count) 个")
    }
    
    // MARK: - 菜单构建方法
    
    private func buildEmptySpaceMenu(_ menu: NSMenu, context: MenuContext, showIcon: Bool) {
        let currentMenuItems = filterMenuItems(
            isFile: false,
            isFolder: false,
            isVolumes: false,
            isImage: false,
            isArchive: false,
            isEmptySpace: true,
            isMultipleSelection: false
        )
        
        // 构建各种子菜单
        buildNewFileMenuIfNeeded(menu, showIcon: showIcon)
        buildQuickLaunchMenuIfNeeded(menu, showIcon: showIcon)
        buildQuickAccessMenuIfNeeded(menu, showIcon: showIcon)
        buildScreenCaptureMenuIfNeeded(menu, showIcon: showIcon)
        buildDuplicateFileCleanupMenuIfNeeded(menu, showIcon: showIcon)
        
        // 添加主要菜单项
        for item in currentMenuItems where item.isEnabled {
            let menuItem = createMenuItem(from: item, showIcon: showIcon)
            menu.addItem(menuItem)
        }
    }
    
    private func buildFileMenu(_ menu: NSMenu, context: MenuContext, showIcon: Bool) {
        guard let items = context.selectedURLs else { return }
        
        var currentMenuItems: [MenuItem]?
        
        if items.count > 1 {
            // 多选菜单
            buildCopyAndMoveMenuIfNeeded(menu, showIcon: showIcon)
            currentMenuItems = filterMenuItems(
                isFile: true,
                isFolder: true,
                isVolumes: true,
                isImage: true,
                isArchive: true,
                isEmptySpace: false,
                isMultipleSelection: true
            )
        } else if let URL = items.first {
            // 单选菜单
            if !URL.isVolumes {
                buildCopyAndMoveMenuIfNeeded(menu, showIcon: showIcon)
                buildCustomIconsMenuIfNeeded(menu, selectedURL: URL, showIcon: showIcon)
                
                if URL.isDirectory {
                    buildOpenWithMenuIfNeeded(menu, selectedFolderURL: URL, showIcon: showIcon)
                    buildExecuteScriptMenuIfNeeded(menu, selectedFolderURL: URL, showIcon: showIcon)
                }
            }
            
            currentMenuItems = filterMenuItems(
                isFile: URL.isFile,
                isFolder: URL.isDirectory,
                isVolumes: URL.isVolumes,
                isImage: URL.isImage,
                isArchive: URL.isArchive,
                isEmptySpace: false,
                isMultipleSelection: false,
                selectedURL: URL
            )
        }
        
        // 添加主要菜单项
        if let currentMenuItems = currentMenuItems {
            for item in currentMenuItems where item.isEnabled {
                let menuItem = createMenuItem(from: item, showIcon: showIcon)
                menu.addItem(menuItem)
            }
        }
    }
    
    // MARK: - 菜单项创建
    
    private func createMenuItem(from item: MenuItem, showIcon: Bool) -> NSMenuItem {
        var menuItem: NSMenuItem
        
        if let subMenuItems = item.subMenuItems {
            let localizedTitle = LocalizationManager.shared.localizedString(item.title, comment: item.comment)
            menuItem = NSMenuItem(title: localizedTitle, action: nil, keyEquivalent: "")
            
            let subMenu = NSMenu()
            for subMenuItem in subMenuItems {
                let localizedTitle = LocalizationManager.shared.localizedString(subMenuItem.title, comment: subMenuItem.comment)
                let menuItem = NSMenuItem(title: localizedTitle,
                                          action: #selector(handleSubMenuAction(_:)),
                                          keyEquivalent: "")
                menuItem.target = self
                menuItem.tag = subMenuItem.actionType.rawValue
                subMenu.addItem(menuItem)
            }
            menuItem.submenu = subMenu
        } else {
            let localizedTitle = LocalizationManager.shared.localizedString(item.title, comment: item.comment)
            menuItem = NSMenuItem(title: localizedTitle,
                                  action: #selector(handleMainMenuAction(_:)),
                                  keyEquivalent: "")
            menuItem.target = self
            menuItem.tag = item.actionType.rawValue
        }
        
        if showIcon, let image = NSImage(named: item.icon) {
            menuItem.image = image
        }
        
        return menuItem
    }
    
    // MARK: - 子菜单构建方法
    
    private func buildCopyAndMoveMenuIfNeeded(_ menu: NSMenu, showIcon: Bool) {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
              sharedDefaults.bool(forKey: UserDefaultsKeys.copyAndMoveEnable) else {
            return
        }
        
        let isIconEnable = sharedDefaults.bool(forKey: UserDefaultsKeys.copyAndMoveIconEnable)
        let localizedCopy = LocalizationManager.shared.localizedString("复制文件到...", comment: "")
        let copyMenu = NSMenuItem(title: localizedCopy, action: nil, keyEquivalent: "")
        let localizedMove = LocalizationManager.shared.localizedString("移动文件到...", comment: "")
        let moveMenu = NSMenuItem(title: localizedMove, action: nil, keyEquivalent: "")
        let copySubmenu = NSMenu()
        let moveSubmenu = NSMenu()
        
        for (index, item) in copyAndMoveItems.enumerated() {
            let localizedTitle = getFolderLocalizedName(item.path)
        let copyMenuItem = NSMenuItem(title: localizedTitle,
                                      action: #selector(handleCopyToAction(_:)),
                                      keyEquivalent: "")
        copyMenuItem.target = self
        let moveMenuItem = NSMenuItem(title: localizedTitle,
                                      action: #selector(handleMoveToAction(_:)),
                                      keyEquivalent: "")
        moveMenuItem.target = self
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
    
    private func buildCustomIconsMenuIfNeeded(_ menu: NSMenu, selectedURL: URL, showIcon: Bool) {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) else { return }
        
        // 实时加载，保证获取到最新保存的数据
        self.customIconItems = ContexMenuItems.loadCustomIconItems()
        let hasFlag = sharedDefaults.object(forKey: UserDefaultsKeys.customIconsEnable) != nil
        let featureEnabled = hasFlag ? sharedDefaults.bool(forKey: UserDefaultsKeys.customIconsEnable) : !customIconItems.isEmpty
        guard featureEnabled else { return }
        
        guard selectedURL.isDirectory && !selectedURL.isVolumes else { return }
        
        // 无可用项目不显示
        let enabledItems = customIconItems.filter { $0.isEnabled }
        if enabledItems.isEmpty { return }
        
        let title = LocalizationManager.shared.localizedString("自定义图标", comment: "")
        let menuItem = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        
        // 动态添加自定义图标项
        for (index, item) in enabledItems.enumerated() {
            let itemTitle = item.name
            let subItem = NSMenuItem(title: itemTitle, action: #selector(handleCustomIconAction(_:)), keyEquivalent: "")
            subItem.target = self
            subItem.tag = index
            if let image = NSImage(contentsOfFile: item.icon) ?? NSImage(named: item.icon) {
                let resized = ContexMenuItems.resizeIcon(image, to: NSSize(width: 24, height: 24))
                subItem.image = resized
            }
            submenu.addItem(subItem)
        }
        
        // 分隔线 + 恢复原图标
        let resetTitle = LocalizationManager.shared.localizedString("恢复原图标", comment: "")
        let resetItem = NSMenuItem(title: resetTitle, action: #selector(handleResetIconAction(_:)), keyEquivalent: "")
        resetItem.target = self
        resetItem.tag = -1
        submenu.addItem(resetItem)
        
        menuItem.submenu = submenu
        menu.addItem(menuItem)
    }
    
    private func buildOpenWithMenuIfNeeded(_ menu: NSMenu, selectedFolderURL: URL, showIcon: Bool) {
        guard selectedFolderURL.isDirectory, !selectedFolderURL.isVolumes else { return }
        
        let all = ContexMenuItems.loadOpenWithItems()
        let enabledItems = all.filter { $0.isEnabled }
        guard !enabledItems.isEmpty else { return }
        currentOpenWithMenuItems = enabledItems
        
        let title = LocalizationManager.shared.localizedString("用指定应用打开", comment: "Open with submenu title")
        let menuItem = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        
        for (index, item) in enabledItems.enumerated() {
            let itemTitle = item.name
            let subItem = NSMenuItem(title: itemTitle, action: #selector(handleOpenWithAction(_:)), keyEquivalent: "")
            subItem.target = self
            subItem.tag = index
            if let image = NSImage(contentsOfFile: item.icon) {
                subItem.image = image
            }
            submenu.addItem(subItem)
        }
        
        menuItem.submenu = submenu
        menu.addItem(menuItem)
    }
    
    private func buildExecuteScriptMenuIfNeeded(_ menu: NSMenu, selectedFolderURL: URL, showIcon: Bool) {
        guard selectedFolderURL.isDirectory, !selectedFolderURL.isVolumes else { return }
        
        // 检查执行脚本功能是否启用
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
              sharedDefaults.bool(forKey: UserDefaultsKeys.executeScriptsEnable) else {
            return
        }
        
        // 实时加载脚本列表
        let allScripts = ContexMenuItems.loadExecuteScriptItems()
        let enabledScripts = allScripts.filter { $0.isEnabled }
        guard !enabledScripts.isEmpty else { return }
        
        let title = LocalizationManager.shared.localizedString("执行脚本", comment: "Execute script submenu title")
        let menuItem = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        
        for (index, script) in enabledScripts.enumerated() {
            let itemTitle = script.name
            let subItem = NSMenuItem(title: itemTitle, action: #selector(handleExecuteScriptAction(_:)), keyEquivalent: "")
            subItem.target = self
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
    
    private func buildNewFileMenuIfNeeded(_ menu: NSMenu, showIcon: Bool) {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
              sharedDefaults.bool(forKey: UserDefaultsKeys.newFileEnable) else {
            return
        }
        
        let isIconEnable = sharedDefaults.bool(forKey: UserDefaultsKeys.newFileIconEnable)
        let title = LocalizationManager.shared.localizedString("新建文件", comment: "")
        let newFileMenu = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        
        for item in newFileItems where item.isEnabled == true {
            let title = LocalizationManager.shared.localizedString(item.title, comment: "")
            let menuItem = NSMenuItem(title: title,
                                      action: #selector(handleNewFileAction(_:)),
                                      keyEquivalent: "")
            menuItem.target = self
            menuItem.tag = item.fileType.rawValue
            
            if isIconEnable, let image = NSImage(named: item.icon) {
                menuItem.image = image
            }
            submenu.addItem(menuItem)
        }
        
        if submenu.items.count > 0 {
            newFileMenu.submenu = submenu
            menu.addItem(newFileMenu)
        }
    }
    
    private func buildQuickLaunchMenuIfNeeded(_ menu: NSMenu, showIcon: Bool) {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) else {
            return
        }
        
        let isIconEnable = sharedDefaults.bool(forKey: UserDefaultsKeys.quickLauchIconEnable)
        let localizedTitle = LocalizationManager.shared.localizedString("快速启动", comment: "")
        let quickLaunchMenu = NSMenuItem(title: localizedTitle, action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        
        for (index, item) in quickLaunchItems.enumerated() where item.isEnabled {
            let localizedTitle = getAppLocalizedName(item.path)
            let menuItem = NSMenuItem(title: localizedTitle,
                                      action: #selector(handleQuickLaunchAction(_:)),
                                      keyEquivalent: "")
            menuItem.target = self
            
            menuItem.tag = index
            
            if isIconEnable, let image = NSImage(contentsOfFile: item.icon) {
                let resized = ContexMenuItems.resizeIcon(image, to: NSSize(width: 24, height: 24))
                menuItem.image = resized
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
    
    private func buildQuickAccessMenuIfNeeded(_ menu: NSMenu, showIcon: Bool) {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
              sharedDefaults.bool(forKey: UserDefaultsKeys.quickAccessEnable) else {
            return
        }
        
        let isIconEnable = sharedDefaults.bool(forKey: UserDefaultsKeys.quickAccessIconEnable)
        let localizedTitle = LocalizationManager.shared.localizedString("快速访问", comment: "")
        let quickAccessMenu = NSMenuItem(title: localizedTitle, action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        
        for (index, item) in quickAccessItems.enumerated() {
            var title = item.title
            if item.type != .webLink {
                title = getFolderLocalizedName(item.path)
            }
            
            let menuItem = NSMenuItem(title: title,
                                      action: #selector(handleQuickAccessAction(_:)),
                                      keyEquivalent: "")
            menuItem.target = self
            
            menuItem.tag = index
            
            if isIconEnable, let image = item.type == .folder ? NSImage(contentsOfFile: item.icon) : NSImage(named: "WebLink") {
                let resized = ContexMenuItems.resizeIcon(image, to: NSSize(width: 24, height: 24))
                menuItem.image = resized
            }
            submenu.addItem(menuItem)
        }
        
        if submenu.items.count > 0 {
            quickAccessMenu.submenu = submenu
            menu.addItem(quickAccessMenu)
        }
    }
    
    private func buildScreenCaptureMenuIfNeeded(_ menu: NSMenu, showIcon: Bool) {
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
                                      action: #selector(handleScreenCaptureAction(_:)),
                                      keyEquivalent: "")
            menuItem.target = self
            
            menuItem.tag = index
            
            if isIconEnable {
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
    
    private func buildDuplicateFileCleanupMenuIfNeeded(_ menu: NSMenu, showIcon: Bool) {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
              sharedDefaults.bool(forKey: UserDefaultsKeys.duplicateFileCleanupEnable) else {
            return
        }
        
        let hasEnabledItems = duplicateFileCleanupItems.contains { $0.isEnabled }
        guard hasEnabledItems else { return }
        
        let isIconEnable = sharedDefaults.bool(forKey: UserDefaultsKeys.duplicateFileCleanupIconEnable)
        let localizedTitle = LocalizationManager.shared.localizedString("重复文件清理", comment: "")
        let duplicateFileCleanupMenu = NSMenuItem(title: localizedTitle, action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        
        for (index, item) in duplicateFileCleanupItems.enumerated() where item.isEnabled {
            let localizedTitle = LocalizationManager.shared.localizedString(item.title, comment: "")
            let menuItem = NSMenuItem(title: localizedTitle,
                                      action: #selector(handleDuplicateFileCleanupAction(_:)),
                                      keyEquivalent: "")
            menuItem.target = self
            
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
    
    // MARK: - 动作处理方法
    
    @objc private func handleMainMenuAction(_ sender: NSMenuItem) {
        guard let context = currentContext,
              let actionType = MenuItemActionType(rawValue: sender.tag),
              let menuItemData = menuItems.first(where: { $0.actionType.rawValue == sender.tag }) else {
            return
        }
        
        let target = context.targetURL ?? URL(fileURLWithPath: "/")
        let urls = context.selectedURLs ?? []
        
        actionHandler?.handleMenuAction(actionType: actionType, target: target, urls: urls, menuItem: menuItemData)
    }
    
    @objc private func handleSubMenuAction(_ sender: NSMenuItem) {
        guard let context = currentContext,
              let actionType = MenuItemActionType(rawValue: sender.tag) else {
            return
        }
        
        let target = context.targetURL ?? URL(fileURLWithPath: "/")
        let urls = context.selectedURLs ?? []
        
        actionHandler?.handleMenuAction(actionType: actionType, target: target, urls: urls, menuItem: nil)
    }
    
    @objc private func handleQuickLaunchAction(_ sender: NSMenuItem) {
        let index = sender.tag
        guard index >= 0 && index < quickLaunchItems.count else { return }
        let item = quickLaunchItems[index]
        actionHandler?.handleQuickLaunchAction(item: item)
    }
    
    @objc private func handleQuickAccessAction(_ sender: NSMenuItem) {
        let index = sender.tag
        guard index >= 0 && index < quickAccessItems.count else { return }
        let item = quickAccessItems[index]
        actionHandler?.handleQuickAccessAction(item: item)
    }
    
    @objc private func handleCopyToAction(_ sender: NSMenuItem) {
        let index = sender.tag
        guard index >= 0 && index < copyAndMoveItems.count else { return }
        let item = copyAndMoveItems[index]
        let urls = currentContext?.selectedURLs ?? []
        actionHandler?.handleCopyToAction(item: item, urls: urls)
    }
    
    @objc private func handleMoveToAction(_ sender: NSMenuItem) {
        let index = sender.tag
        guard index >= 0 && index < copyAndMoveItems.count else { return }
        let item = copyAndMoveItems[index]
        let urls = currentContext?.selectedURLs ?? []
        actionHandler?.handleMoveToAction(item: item, urls: urls)
    }
    
    @objc private func handleNewFileAction(_ sender: NSMenuItem) {
        let fileType = NewFileType(rawValue: sender.tag)
        guard let fileType = fileType else { return }
        
        // 找到对应的NewFileItem
        if let item = newFileItems.first(where: { $0.fileType == fileType }) {
            let targetURL = currentContext?.targetURL ?? URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            actionHandler?.handleNewFileAction(item: item, targetURL: targetURL)
        }
    }
    
    @objc private func handleScreenCaptureAction(_ sender: NSMenuItem) {
        let index = sender.tag
        guard index >= 0 && index < screenCaptureItems.count else { return }
        let item = screenCaptureItems[index]
        let targetURL = currentContext?.targetURL
        actionHandler?.handleScreenCaptureAction(item: item, targetURL: targetURL)
    }
    
    @objc private func handleDuplicateFileCleanupAction(_ sender: NSMenuItem) {
        let index = sender.tag
        guard index >= 0 && index < duplicateFileCleanupItems.count else { return }
        let item = duplicateFileCleanupItems[index]
        let urls = currentContext?.selectedURLs ?? []
        actionHandler?.handleDuplicateFileCleanupAction(item: item, urls: urls)
    }
    
    @objc private func handleCustomIconAction(_ sender: NSMenuItem) {
        let index = sender.tag
        guard index >= 0 && index < customIconItems.count else { return }
        let item = customIconItems[index]
        let folderURL = currentContext?.targetURL ?? URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        actionHandler?.handleCustomIconAction(item: item, folderURL: folderURL)
    }
    
    @objc private func handleResetIconAction(_ sender: NSMenuItem) {
        // 恢复原图标动作 - 这里需要实现具体逻辑
        print("恢复原图标")
    }
    
    @objc private func handleOpenWithAction(_ sender: NSMenuItem) {
        let index = sender.tag
        guard index >= 0 && index < currentOpenWithMenuItems.count else { return }
        let item = currentOpenWithMenuItems[index]
        let folderURL = currentContext?.targetURL ?? URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        actionHandler?.handleOpenWithAction(item: item, folderURL: folderURL)
    }
    
    @objc private func handleExecuteScriptAction(_ sender: NSMenuItem) {
        let scriptIndex = sender.tag
        let targetURL = currentContext?.targetURL ?? URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let urls = currentContext?.selectedURLs ?? []
        actionHandler?.handleExecuteScriptAction(scriptIndex: scriptIndex, targetURL: targetURL, urls: urls)
    }
    
    // MARK: - 辅助方法
    
    private func filterMenuItems(isFile: Bool,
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
    
    // MARK: - 本地化方法
    
    private func initializePathLocalizations() {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           let savedMapping = sharedDefaults.dictionary(forKey: UserDefaultsKeys.forderLocalizedTitle) as? [String: String] {
            pathLocalizations = savedMapping
        } else {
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
    
    private func getFolderLocalizedName(_ path: String) -> String {
        if pathLocalizations.count > 0 {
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
    
    private func getAppLocalizedName(_ path: String) -> String {
        if let cachedName = appLocalizations[path] {
            return cachedName
        }
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           let savedMapping = sharedDefaults.dictionary(forKey: UserDefaultsKeys.appsLocalizedTitle) as? [String: String]{
            appLocalizations = savedMapping
            if let localizedName = appLocalizations[path]{
                return localizedName
            }
        }
        
        let absolutePath: String
        if path.hasPrefix("~/") {
            if let pw = getpwuid(getuid()) {
                let homeDir = String(cString: pw.pointee.pw_dir)
                let relativePath = String(path.dropFirst(2))
                absolutePath = (homeDir as NSString).appendingPathComponent(relativePath)
            } else {
                absolutePath = path
            }
        } else {
            absolutePath = path
        }
        
        let url = URL(fileURLWithPath: absolutePath)
        
        do {
            let resourceValues = try url.resourceValues(forKeys: [.localizedNameKey])
            if let localizedName = resourceValues.localizedName {
                appLocalizations[path] = localizedName
                return localizedName
            }
        } catch {
            NSLog("获取应用本地化名称失败: \(error)")
        }
        
        let fallbackName = (path as NSString).lastPathComponent.replacingOccurrences(of: ".app", with: "")
        appLocalizations[path] = fallbackName
        return fallbackName
    }
}
