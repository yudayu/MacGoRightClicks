//
//  SharedMenuBuilder.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/2/16.
//

import Cocoa
import FinderSync
import OSLog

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
    func handleOpenWithAction(item: OpenWithItem, targetURL: URL)
    func handleExecuteScriptAction(scriptIndex: Int, targetURL: URL, urls: [URL])
}

/// 公用的菜单构建器和动作分发器
public class SharedMenuBuilder: NSObject, MenuActionHandler {
    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.MacGo.RightClicks", category: "SharedMenuBuilder")
    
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
    
    // 动作处理器已合并到本类中
    
    // 当前上下文（用于动作处理）
    private var currentContext: MenuContext?
    
    // MARK: - 初始化
    public override init() {
        super.init()
        loadAllData()
        initializePathLocalizations()
        
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handleMenuUpdate),
            name: .menuItemsUpdated,
            object: nil
        )
        
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handleMenuUpdate),
            name: .quickLaunchItemsUpdated,
            object: nil
        )
        
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handleMenuUpdate),
            name: .quickAccessItemsUpdated,
            object: nil
        )
        
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handleMenuUpdate),
            name: .copyAndMoveItemsUpdated,
            object: nil
        )
        
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handleMenuUpdate),
            name: .newFileItemsUpdated,
            object: nil
        )
        
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handleMenuUpdate),
            name: .screenCaptureItemsUpdated,
            object: nil
        )
        
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handleMenuUpdate),
            name: .duplicateFileCleanupItemsUpdated,
            object: nil
        )
        
        // 自定义图标更新
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handleMenuUpdate),
            name: .customIconsUpdated,
            object: nil
        )
    }
    
    @objc private func handleMenuUpdate(_ notification: Notification) {
        refreshData()
    }
    
    // MARK: - 公共方法
    
    /// 构建菜单
    public func buildMenu(for context: MenuContext, target: AnyObject? = nil) -> NSMenu {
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
        
        // 设置菜单项目标
        setMenuItemsTarget(menu, target: target)
        
        return menu
    }
    
    /// 刷新数据
    public func refreshData() {
        loadAllData()
    }
    
    /// 设置菜单项目标
    private func setMenuItemsTarget(_ menu: NSMenu, target: AnyObject?) {
        for item in menu.items {
            if let action = item.action {
                if let target = target {
                    // 如果提供了目标对象，使用提供的目标
                    item.target = target
                } else {
                    // 如果没有提供目标对象，使用 SharedMenuBuilder 本身
                    item.target = self
                }
            }
            
            // 递归设置子菜单中的菜单项目标
            if let submenu = item.submenu {
                setMenuItemsTarget(submenu, target: target)
            }
        }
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
        buildExecuteScriptMenuIfNeeded(menu, showIcon: showIcon)
        buildOpenWithMenuIfNeeded(menu, context: context, showIcon: showIcon)
        
        // 检查是否需要合并显示菜单项
        let shouldMergeMenuItems = checkMergeMenuItemsSetting()
        
        if shouldMergeMenuItems {
            // 合并显示：将所有菜单项放到"MacGO右键"子菜单中
            buildMergedMenu(menu, currentMenuItems: currentMenuItems, showIcon: showIcon)
        } else {
            // 正常显示：直接添加主要菜单项
            for item in currentMenuItems where item.isEnabled {
                let menuItem = createMenuItem(from: item, showIcon: showIcon)
                menu.addItem(menuItem)
            }
        }
    }
    
    private func buildFileMenu(_ menu: NSMenu, context: MenuContext, showIcon: Bool) {
        guard let items = context.selectedURLs else { return }
        
        var currentMenuItems: [MenuItem]?
        
        if items.count > 1 {
            // 多选菜单
            buildCopyAndMoveMenuIfNeeded(menu, showIcon: showIcon)
            buildExecuteScriptMenuIfNeeded(menu, showIcon: showIcon)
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
                buildExecuteScriptMenuIfNeeded(menu, showIcon: showIcon)
                
                // 无论点击文件夹还是文件，都显示 OpenWith 菜单
                buildOpenWithMenuIfNeeded(menu, context: context, showIcon: showIcon)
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
        
        
        // 检查是否需要合并显示菜单项
        let shouldMergeMenuItems = checkMergeMenuItemsSetting()
        
        if shouldMergeMenuItems {
            // 合并显示：将所有菜单项放到"MacGO右键"子菜单中
            buildMergedMenu(menu, currentMenuItems: currentMenuItems, showIcon: showIcon)
        } else {
            // 正常显示：直接添加主要菜单项
            if let currentMenuItems = currentMenuItems {
                for item in currentMenuItems where item.isEnabled {
                    let menuItem = createMenuItem(from: item, showIcon: showIcon)
                    menu.addItem(menuItem)
                }
            }
        }
    }
    
    // MARK: - 菜单项创建
    
    private func createMenuItem(from item: MenuItem, showIcon: Bool) -> NSMenuItem {
        var menuItem: NSMenuItem
        
        if let subMenuItems = item.subMenuItems {
            let localizedTitle = item.title
            menuItem = NSMenuItem(title: localizedTitle, action: nil, keyEquivalent: "")
            
            let subMenu = NSMenu()
            for subMenuItem in subMenuItems {
                let localizedTitle = subMenuItem.title
                let menuItem = NSMenuItem(title: localizedTitle,
                                          action: #selector(handleSubMenuAction(_:)),
                                          keyEquivalent: "")
                menuItem.target = self
                menuItem.tag = subMenuItem.actionType.rawValue
                subMenu.addItem(menuItem)
            }
            menuItem.submenu = subMenu
        } else {
            let localizedTitle = item.title
            menuItem = NSMenuItem(title: localizedTitle,
                                  action: #selector(handleMainMenuAction(_:)),
                                  keyEquivalent: "")
            // 不在这里设置目标，由调用者设置
            menuItem.tag = item.actionType.rawValue
        }
        
        if showIcon, let image = NSImage(named: item.icon) {
            menuItem.image = image
        }
        
        return menuItem
    }
    
    // MARK: - 合并菜单相关方法
    
    /// 检查是否需要合并显示菜单项
    private func checkMergeMenuItemsSetting() -> Bool {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) else {
            return false
        }
        return sharedDefaults.bool(forKey: UserDefaultsKeys.mergeMenuItems)
    }
    
    /// 构建合并的菜单
    private func buildMergedMenu(_ menu: NSMenu, currentMenuItems: [MenuItem]?, showIcon: Bool) {
        guard let currentMenuItems = currentMenuItems, !currentMenuItems.isEmpty else { return }
        
        // 创建"MacGO右键"主菜单项
        let macGoMenuItem = NSMenuItem(title: NSLocalizedString("MacGo右键", comment: "App Display Name"), action: nil, keyEquivalent: "")
        
        // 创建子菜单
        let subMenu = NSMenu()
        
        // 添加所有启用的菜单项到子菜单
        for item in currentMenuItems where item.isEnabled {
            let menuItem = createMenuItem(from: item, showIcon: showIcon)
            subMenu.addItem(menuItem)
        }
        
        // 设置子菜单
        macGoMenuItem.submenu = subMenu
        
        // 添加图标（如果启用）
        if showIcon, let image = NSImage(named: "MacGoRightClicks") {
            macGoMenuItem.image = image
        }
        
        // 将主菜单项添加到菜单
        menu.addItem(macGoMenuItem)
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
            // 只处理启用的项目
            guard item.isEnabled else { continue }
            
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
                    let resized = ContexMenuItems.resizeIcon(image, to: NSSize(width: 24, height: 24))

                    copyMenuItem.image = resized
                    moveMenuItem.image = resized
                }
            }
            copySubmenu.addItem(copyMenuItem)
            moveSubmenu.addItem(moveMenuItem)
        }
        
        // 只有当有启用的项目时才添加主菜单项
        if !copySubmenu.items.isEmpty {
            copyMenu.submenu = copySubmenu
            moveMenu.submenu = moveSubmenu
            menu.addItem(copyMenu)
            menu.addItem(moveMenu)
        }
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
    
    private func buildOpenWithMenuIfNeeded(_ menu: NSMenu, context: MenuContext, showIcon: Bool) {
        // 检查功能是否启用
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
              sharedDefaults.bool(forKey: UserDefaultsKeys.openWithEnable) else {
            return
        }
        
        let all = ContexMenuItems.loadOpenWithItems()
        let enabledItems = all.filter { $0.isEnabled }
        guard !enabledItems.isEmpty else { return }
        currentOpenWithMenuItems = enabledItems
        
        // 根据上下文确定目标路径和菜单标题
        // 如果点击的是空白处，没有选中的文件/文件夹，则不显示打开方式菜单
        if context.isEmptySpace {
            return
        }
        
        let targetURL: URL
        let menuTitle: String
        
        if let selectedURL = context.firstSelectedURL {
            if selectedURL.isDirectory && !selectedURL.isVolumes {
                // 文件夹点击：打开点击的文件夹
                targetURL = selectedURL
                menuTitle = LocalizationManager.shared.localizedString("打开方式", comment: "Open folder with app")
            } else {
                // 文件点击：打开点击的文件
                targetURL = selectedURL
                menuTitle = LocalizationManager.shared.localizedString("打开方式", comment: "Open file with app")
            }
        } else {
            return
        }
        
        let isIconEnable = sharedDefaults.bool(forKey: UserDefaultsKeys.openWithIconEnable)
        let menuItem = NSMenuItem(title: menuTitle, action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        
        for (index, item) in enabledItems.enumerated() {
            let itemTitle = item.name
            let subItem = NSMenuItem(title: itemTitle, action: #selector(handleOpenWithAction(_:)), keyEquivalent: "")
            subItem.target = self
            subItem.tag = index
            if isIconEnable, let image = NSImage(contentsOfFile: item.icon) {
                let resized = ContexMenuItems.resizeIcon(image, to: NSSize(width: 24, height: 24))
                subItem.image = resized
            }
            
            // 如果启用了"在主菜单显示"，直接添加到主菜单，使用格式化的标题
            if item.isShowInMainMenu {
                let mainMenuTitle = String(format: LocalizationManager.shared.localizedString("用 %@ 打开", comment: "Open with app format"), itemTitle)
                let mainMenuItem = NSMenuItem(title: mainMenuTitle, action: #selector(handleOpenWithAction(_:)), keyEquivalent: "")
                mainMenuItem.target = self
                mainMenuItem.tag = index
                if isIconEnable, let image = NSImage(contentsOfFile: item.icon) {
                    let resized = ContexMenuItems.resizeIcon(image, to: NSSize(width: 24, height: 24))
                    mainMenuItem.image = resized
                }
                menu.addItem(mainMenuItem)
            }
            submenu.addItem(subItem)
        }
        
        menuItem.submenu = submenu
        menu.addItem(menuItem)
    }
    
    private func buildExecuteScriptMenuIfNeeded(_ menu: NSMenu, showIcon: Bool) {
        
        // 检查执行脚本功能是否启用
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
              sharedDefaults.bool(forKey: UserDefaultsKeys.executeScriptsEnable) else {
            return
        }
        
        // 实时加载脚本列表
        let allScripts = ContexMenuItems.loadExecuteScriptItems()
        let enabledScripts = allScripts.filter { $0.isEnabled }
        guard !enabledScripts.isEmpty else { return }
        
        // 根据当前上下文过滤脚本
        let hasSelectedFiles = currentContext?.selectedURLs?.isEmpty == false
        let isEmptySpace = currentContext?.isEmptySpace == true
        let availableScripts = enabledScripts.filter { script in
            if script.acceptsFileParameter {
                // 需要文件参数的脚本：只有在选中文件时才显示
                return hasSelectedFiles
            } else {
                // 不需要文件参数的脚本：只在空白处点击时显示
                return isEmptySpace
            }
        }
        
        guard !availableScripts.isEmpty else { return }
        
        let title = LocalizationManager.shared.localizedString("执行脚本", comment: "Execute script submenu title")
        let menuItem = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        
        for (index, script) in availableScripts.enumerated() {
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
            let title = item.title
            let menuItem = NSMenuItem(title: title,
                                      action: #selector(handleNewFileAction(_:)),
                                      keyEquivalent: "")
            menuItem.target = self
            menuItem.tag = item.fileType.rawValue
            
            if isIconEnable {
                // 支持从文件路径或资源名称加载图标
                let image: NSImage?
                if FileManager.default.fileExists(atPath: item.icon) {
                    // 从文件路径加载
                    image = NSImage(contentsOfFile: item.icon)
                } else {
                    // 从应用资源加载
                    image = NSImage(named: item.icon)
                }
                if let image = image {
                    menuItem.image = image
                }
            }
            
            // 如果启用了"在主菜单显示"，直接添加到主菜单，使用格式化的标题
            if item.showInMainMenu {
                let mainMenuTitle = String(format: LocalizationManager.shared.localizedString("新建 %@", comment: "Create new file type format"), title)
                let mainMenuItem = NSMenuItem(title: mainMenuTitle,
                                              action: #selector(handleNewFileAction(_:)),
                                              keyEquivalent: "")
                mainMenuItem.target = self
                mainMenuItem.tag = item.fileType.rawValue
                if isIconEnable {
                    // 支持从文件路径或资源名称加载图标
                    let image: NSImage?
                    if FileManager.default.fileExists(atPath: item.icon) {
                        // 从文件路径加载
                        image = NSImage(contentsOfFile: item.icon)
                    } else {
                        // 从应用资源加载
                        image = NSImage(named: item.icon)
                    }
                    if let image = image {
                        mainMenuItem.image = image
                    }
                }
                menu.addItem(mainMenuItem)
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
            // 使用用户设置的标题，而不是路径的本地化名称
            let title = item.title
            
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
            let localizedTitle = item.title
            let menuItem = NSMenuItem(title: localizedTitle,
                                      action: #selector(handleScreenCaptureAction(_:)),
                                      keyEquivalent: "")
            menuItem.target = self
            
            menuItem.tag = index
            
            if isIconEnable {
                let iconName = item.actionType == .screenRecording ? "screenRecord" : "screenshotIcon"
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
            let localizedTitle = item.title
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
    
    @objc public func handleMainMenuAction(_ sender: NSMenuItem) {
        guard let context = currentContext,
              let actionType = MenuItemActionType(rawValue: sender.tag),
              let menuItemData = menuItems.first(where: { $0.actionType.rawValue == sender.tag }) else {
            return
        }
        
        let target = context.targetURL ?? URL(fileURLWithPath: "/")
        let urls = context.selectedURLs ?? []
        
        handleMenuAction(actionType: actionType, target: target, urls: urls, menuItem: menuItemData)
    }
    
    // 添加一个简单的测试方法
    @objc private func testAction(_ sender: NSMenuItem) {
        // 测试方法
    }
    
    // 添加一个公共的测试方法
    @objc public func publicTestAction(_ sender: NSMenuItem) {
        // 测试方法
    }
    
    @objc public func handleSubMenuAction(_ sender: NSMenuItem) {
        guard let context = currentContext,
              let actionType = MenuItemActionType(rawValue: sender.tag) else {
            return
        }
        
        let target = context.targetURL ?? URL(fileURLWithPath: "/")
        let urls = context.selectedURLs ?? []
        
        // 为子菜单项创建 SubMenuItem
        let subMenuItem: SubMenuItem?
        if actionType == .md5Hash || actionType == .sha1Hash || actionType == .sha256Hash || actionType == .sha512Hash {
            // 这些是哈希类型的子菜单项
            let tag: Int
            switch actionType {
            case .md5Hash:
                tag = 0
            case .sha1Hash:
                tag = 1
            case .sha256Hash:
                tag = 2
            case .sha512Hash:
                tag = 3
            default:
                tag = 0
            }
            subMenuItem = SubMenuItem(icon: nil, title: "", actionType: actionType, isEnabled: true, comment: "", tag: tag)
        } else {
            subMenuItem = nil
        }
        
        handleMenuAction(actionType: actionType, target: target, urls: urls, menuItem: subMenuItem)
    }
    
    @objc public func handleQuickLaunchAction(_ sender: NSMenuItem) {
        // 检查应用是否可用（试用期/购买状态检查）
        if !FeatureGate.canUse(feature: .quickLaunch) {
            SharedMenuBuilder.ensureMainAppRunning(withCommand: .showTrialExpiredPanel, urls: [])
            return
        }
        
        let index = sender.tag
        guard index >= 0 && index < quickLaunchItems.count else { return }
        let item = quickLaunchItems[index]
        handleQuickLaunchAction(item: item)
    }
    
    @objc public func handleQuickAccessAction(_ sender: NSMenuItem) {
        // 检查应用是否可用（试用期/购买状态检查）
        if !FeatureGate.canUse(feature: .quickAccess) {
            SharedMenuBuilder.ensureMainAppRunning(withCommand: .showTrialExpiredPanel, urls: [])
            return
        }
        
        let index = sender.tag
        guard index >= 0 && index < quickAccessItems.count else { return }
        let item = quickAccessItems[index]
        handleQuickAccessAction(item: item)
    }
    
    @objc public func handleCopyToAction(_ sender: NSMenuItem) {
        Self.logger.error("🧩 📋 handleCopyToAction 被调用")
        
        // 检查应用是否可用（试用期/购买状态检查）
        if !FeatureGate.canUse(feature: .copyMove) {
            Self.logger.error("🧩 ⚠️ 功能不可用（试用期/购买状态检查失败）")
            let urls = currentContext?.selectedURLs ?? []
            SharedMenuBuilder.ensureMainAppRunning(withCommand: .showTrialExpiredPanel, urls: urls)
            return
        }
        
        let index = sender.tag
        Self.logger.error("🧩 📋 菜单项索引: \(index)")
        guard index >= 0 && index < self.copyAndMoveItems.count else {
            Self.logger.error("🧩 ❌ 无效的菜单项索引: \(index), 总数: \(self.copyAndMoveItems.count)")
            return
        }
        
        let item = self.copyAndMoveItems[index]
        let urls = currentContext?.selectedURLs ?? []
        Self.logger.error("🧩 📋 选中的文件数量: \(urls.count)")
        handleCopyToAction(item: item, urls: urls)
    }
    
    @objc public func handleMoveToAction(_ sender: NSMenuItem) {
        Self.logger.error("🧩 📦 handleMoveToAction 被调用")
        
        // 检查应用是否可用（试用期/购买状态检查）
        if !FeatureGate.canUse(feature: .copyMove) {
            Self.logger.error("🧩 ⚠️ 功能不可用（试用期/购买状态检查失败）")
            let urls = currentContext?.selectedURLs ?? []
            SharedMenuBuilder.ensureMainAppRunning(withCommand: .showTrialExpiredPanel, urls: urls)
            return
        }
        
        let index = sender.tag
        Self.logger.error("🧩 📦 菜单项索引: \(index)")
        guard index >= 0 && index < self.copyAndMoveItems.count else {
            Self.logger.error("🧩 ❌ 无效的菜单项索引: \(index), 总数: \(self.copyAndMoveItems.count)")
            return
        }
        
        let item = self.copyAndMoveItems[index]
        let urls = currentContext?.selectedURLs ?? []
        Self.logger.error("🧩 📦 选中的文件数量: \(urls.count)")
        handleMoveToAction(item: item, urls: urls)
    }
    
    @objc public func handleNewFileAction(_ sender: NSMenuItem) {
        Self.logger.error("🧩 handleNewFileAction 被调用，tag: \(sender.tag)")
        let fileType = NewFileType(rawValue: sender.tag)
        guard let fileType = fileType else {
            Self.logger.error("🧩 ❌ 无法解析文件类型，tag: \(sender.tag)")
            return
        }
        
        Self.logger.error("🧩 文件类型: \(String(describing: fileType))")
        
        // 细粒度：按文件类型检查权限（例如 TXT/RTF 可在过期后使用）
        if !FeatureGate.canUse(feature: .newFileType(fileType)) {
            Self.logger.error("🧩 功能不可用，显示试用过期面板")
            let targetURL = currentContext?.targetURL ?? URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            SharedMenuBuilder.ensureMainAppRunning(withCommand: .showTrialExpiredPanel, urls: [targetURL])
            return
        }
        
        // 找到对应的NewFileItem
        if let item = newFileItems.first(where: { $0.fileType == fileType }) {
            let targetURL = currentContext?.targetURL ?? URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            Self.logger.error("🧩 找到 NewFileItem，准备创建文件，目标目录: \(targetURL.path)")
            handleNewFileAction(item: item, targetURL: targetURL)
        } else {
            Self.logger.error("🧩 ❌ 未找到对应的 NewFileItem，文件类型: \(String(describing: fileType))")
        }
    }
    
    @objc public func handleScreenCaptureAction(_ sender: NSMenuItem) {
        // 检查应用是否可用（试用期/购买状态检查）
        if !FeatureGate.canUse(feature: .screenCapture) {
            let targetURL = currentContext?.targetURL
            if let targetURL = targetURL {
                SharedMenuBuilder.ensureMainAppRunning(withCommand: .showTrialExpiredPanel, urls: [targetURL])
            } else {
                SharedMenuBuilder.ensureMainAppRunning(withCommand: .showTrialExpiredPanel, urls: [])
            }
            return
        }
        
        let index = sender.tag
        guard index >= 0 && index < screenCaptureItems.count else { return }
        let item = screenCaptureItems[index]
        let targetURL = currentContext?.targetURL
        handleScreenCaptureAction(item: item, targetURL: targetURL)
    }
    
    @objc public func handleDuplicateFileCleanupAction(_ sender: NSMenuItem) {
        // 检查应用是否可用（试用期/购买状态检查）
        if !FeatureGate.canUse(feature: .duplicateFileCleanup) {
            guard let targetURL = currentContext?.targetURL else { return }
            let urls = [targetURL]
            SharedMenuBuilder.ensureMainAppRunning(withCommand: .showTrialExpiredPanel, urls: urls)
            return
        }
        
        let index = sender.tag
        guard index >= 0 && index < duplicateFileCleanupItems.count else { return }
        guard let targetURL = currentContext?.targetURL else { return }
        
        let item = duplicateFileCleanupItems[index]
        let urls = [targetURL]
        handleDuplicateFileCleanupAction(item: item, urls: urls)
    }
    
    @objc public func handleCustomIconAction(_ sender: NSMenuItem) {
        // 检查应用是否可用（试用期/购买状态检查）
        if !FeatureGate.canUse(feature: .customIcon) {
            let folderURL = currentContext?.targetURL ?? URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            SharedMenuBuilder.ensureMainAppRunning(withCommand: .showTrialExpiredPanel, urls: [folderURL])
            return
        }
        
        let index = sender.tag
        guard index >= 0 && index < customIconItems.count else { return }
        let item = customIconItems[index]
        // 优先对选中的目录应用图标，其次回退到当前目标目录
        var folderURL = currentContext?.selectedURLs?.first
        if folderURL == nil || (folderURL?.isDirectory == false) {
            folderURL = currentContext?.targetURL
        }
        guard let targetFolderURL = folderURL else { return }
        handleCustomIconAction(item: item, folderURL: targetFolderURL)
    }
    
    @objc public func handleResetIconAction(_ sender: NSMenuItem) {
        // 检查应用是否可用（试用期/购买状态检查）
        if !FeatureGate.canUse(feature: .customIconReset) {
            let folderURL = currentContext?.targetURL ?? URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            SharedMenuBuilder.ensureMainAppRunning(withCommand: .showTrialExpiredPanel, urls: [folderURL])
            return
        }
        
        // 恢复原图标动作 - 对选中的目录（或当前目标目录）清除自定义图标
        var folderURL = currentContext?.selectedURLs?.first
        if folderURL == nil || (folderURL?.isDirectory == false) {
            folderURL = currentContext?.targetURL
        }
        guard let targetFolderURL = folderURL else { return }
        FinderSyncAuthorization.shared.withSecureAccess(for: targetFolderURL) {
            try NSWorkspace.shared.setIcon(nil, forFile: targetFolderURL.path, options: [])
            return true
        } completion: { _ in }
    }
    
    @objc public func handleOpenWithAction(_ sender: NSMenuItem) {
        // 检查应用是否可用（试用期/购买状态检查）
        if !FeatureGate.canUse(feature: .openWith) {
            let targetURL = currentContext?.targetURL ?? URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            SharedMenuBuilder.ensureMainAppRunning(withCommand: .showTrialExpiredPanel, urls: [targetURL])
            return
        }
        
        let index = sender.tag
        guard index >= 0 && index < currentOpenWithMenuItems.count else { return }
        let item = currentOpenWithMenuItems[index]
        
        // 根据上下文确定目标URL
        let targetURL: URL
        if let context = currentContext {
            if context.isEmptySpace {
                // 空白处点击：打开 Finder 所在的文件夹
                targetURL = context.targetURL ?? URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            } else if let selectedURL = context.firstSelectedURL {
                // 文件或文件夹点击：打开选中的文件或文件夹
                targetURL = selectedURL
            } else {
                targetURL = context.targetURL ?? URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            }
        } else {
            targetURL = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        }
        
        handleOpenWithAction(item: item, targetURL: targetURL)
    }
    
    @objc public func handleExecuteScriptAction(_ sender: NSMenuItem) {
        // 检查应用是否可用（试用期/购买状态检查）
        if !FeatureGate.canUse(feature: .executeScript) {
            let targetURL = currentContext?.targetURL ?? URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            let urls = currentContext?.selectedURLs ?? []
            SharedMenuBuilder.ensureMainAppRunning(withCommand: .showTrialExpiredPanel, urls: [targetURL] + urls)
            return
        }
        
        let scriptIndex = sender.tag
        let targetURL = currentContext?.targetURL ?? URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let urls = currentContext?.selectedURLs ?? []
        handleExecuteScriptAction(scriptIndex: scriptIndex, targetURL: targetURL, urls: urls)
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
    
    // MARK: - MenuActionHandler 协议实现
    
    public func handleMenuAction(actionType: MenuItemActionType, target: URL, urls: [URL], menuItem: MenuItemProtocol?) {
        // 检查应用是否可用（试用期/购买状态检查）
        if !FeatureGate.canUse(feature: .action(actionType)) {
            SharedMenuBuilder.ensureMainAppRunning(withCommand: .showTrialExpiredPanel, urls: urls)
            return
        }
        
        // 统一通过 ActionManager 处理，ActionManager 内部会根据环境选择处理方式
        ActionManager.shared.handle(actionType: actionType, target: target, urls: urls, menuItem: menuItem)
    }
    
    public static func ensureMainAppRunning(withCommand command: MainAppCommand, urls: [URL], notificationName: String? = nil) {
        #if FINDER_SYNC
        // FinderSync 环境：通过 URL scheme 调用主应用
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
        
        guard let commandURL = urlComponents.url else {
            return
        }
        
        // 尝试打开 URL
        let success = NSWorkspace.shared.open(commandURL)
        
        #else
        // 主应用环境：直接调用 FinderSyncHelper 处理
        FinderSyncHelper.handleCommand(command, forURLs: urls)
        #endif
    }
    
    
    public func handleQuickLaunchAction(item: QuickLaunchItem) {
        let appURL = URL(fileURLWithPath: item.path)
        do { try NSWorkspace.shared.open(appURL) } catch { print("Failed to open app: \(error)") }
    }
    
    public func handleQuickAccessAction(item: QuickAccessItem) {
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
            
            // 先检查路径是否存在
            let fm = FileManager.default
            var isDirectory: ObjCBool = false
            if !fm.fileExists(atPath: folderURL.path, isDirectory: &isDirectory) || !isDirectory.boolValue {
                Self.logger.error("🧩 ❌ 快速访问: 目标路径不存在或不是目录: \(folderURL.path)")
                // 通过主app显示alert
                if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                    sharedDefaults.set("QuickAccess", forKey: "PathNotFoundActionType")
                    sharedDefaults.set(item.path, forKey: "PathNotFoundOriginalPath")
                    sharedDefaults.synchronize()
                }
                SharedMenuBuilder.ensureMainAppRunning(withCommand: .showPathNotFoundAlert, urls: [folderURL])
                return
            }
            
            // 使用 FinderSyncAuthorization 获取权限后再打开文件夹
            FinderSyncAuthorization.shared.withSecureAccess(for: folderURL) {
                let success = NSWorkspace.shared.open(folderURL)
                if !success {
                    throw NSError(domain: "SharedMenuBuilder", code: 500, userInfo: [NSLocalizedDescriptionKey: "无法打开文件夹: \(folderURL.path)"])
                }
                return true
            } completion: { result in
                switch result {
                case .success:
                    Self.logger.error("🧩 快速访问: 成功打开文件夹: \(folderURL.path)")
                case .failure(let error):
                    Self.logger.error("🧩 快速访问: 打开文件夹失败: \(error.localizedDescription)")
                }
            }
        case .webLink:
            if let url = URL(string: item.path) { NSWorkspace.shared.open(url) }
        }
    }
    
    public func handleCopyToAction(item: CopyAndMoveItem, urls: [URL]) {
        Self.logger.error("🧩 📋 handleCopyToAction 开始")
        Self.logger.error("🧩 📋 目标路径（原始）: \(item.path)")
        
        let destPath: String = Self.absolutePath(forTildePath: item.path)
        let destinationURL = URL(fileURLWithPath: destPath)
        Self.logger.error("🧩 📋 目标路径（绝对）: \(destPath)")
        Self.logger.error("🧩 📋 目标路径（URL）: \(destinationURL.path)")
        Self.logger.error("🧩 📋 要复制的文件数量: \(urls.count)")
        
        for (index, url) in urls.enumerated() {
            Self.logger.error("🧩 📄 源文件 \(index + 1): \(url.path)")
        }
        
        FinderSyncAuthorization.shared.withSecureAccess(for: destinationURL) {
            Self.logger.error("🧩 ✅ 已获取目标目录权限: \(destinationURL.path)")
            
            let fm = FileManager.default
            var isDirectory: ObjCBool = false
            if !fm.fileExists(atPath: destPath, isDirectory: &isDirectory) || !isDirectory.boolValue {
                Self.logger.error("🧩 ❌ 目标路径不存在或不是目录: \(destPath)")
                // 通过主app显示alert
                if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                    sharedDefaults.set("CopyTo", forKey: "PathNotFoundActionType")
                    sharedDefaults.set(item.path, forKey: "PathNotFoundOriginalPath")
                    sharedDefaults.synchronize()
                }
                throw NSError(domain: "SharedMenuBuilder", code: 404, userInfo: [NSLocalizedDescriptionKey: "目标路径不存在或不是目录"])
            }
            
            var copied: [URL] = []
            var errors: [Error] = []
            
            // 按源目录分组文件，为每个源目录获取权限
            let filesBySourceDirectory = Dictionary(grouping: urls) { url -> URL in
                return url.deletingLastPathComponent()
            }
            
            Self.logger.error("🧩 📂 源文件分布在 \(filesBySourceDirectory.count) 个目录中")
            
            for (sourceDirectory, filesInDirectory) in filesBySourceDirectory {
                Self.logger.error("🧩 📂 处理源目录: \(sourceDirectory.path)，文件数量: \(filesInDirectory.count)")
                
                // 如果源目录和目标目录不同，需要在目标目录权限内嵌套获取源目录权限
                if sourceDirectory.path != destinationURL.path {
                    #if FINDER_SYNC
                    // 在 FinderSync 中，需要在目标目录权限内嵌套获取源目录权限
                    // 使用信号量同步等待内层异步操作完成
                    let semaphore = DispatchSemaphore(value: 0)
                    var copyResult: Result<[URL], Error>!
                    
                    FinderSyncAuthorization.shared.withSecureAccess(for: sourceDirectory) {
                        Self.logger.error("🧩 ✅ 已获取源目录权限: \(sourceDirectory.path)")
                        
                        // 在源目录权限内执行复制操作
                        var copiedInSource: [URL] = []
                        var errorsInSource: [Error] = []
                        
                        for src in filesInDirectory {
                            Self.logger.error("🧩 📄 复制文件，源路径: \(src.path)")
                            
                            // 检查源文件是否存在
                            guard fm.fileExists(atPath: src.path) else {
                                Self.logger.error("🧩 ❌ 源文件不存在: \(src.path)")
                                errorsInSource.append(NSError(domain: "SharedMenuBuilder", code: 404, userInfo: [NSLocalizedDescriptionKey: "源文件不存在: \(src.path)"]))
                                continue
                            }
                            
                            let fileName = src.lastPathComponent
                            var toURL = destinationURL.appendingPathComponent(fileName)
                            
                            // 处理文件名冲突
                            var counter = 1
                            while fm.fileExists(atPath: toURL.path) {
                                Self.logger.error("🧩 🔄 目标文件已存在: \(toURL.path)，尝试添加数字后缀")
                                let fileNameWithoutExt = (fileName as NSString).deletingPathExtension
                                let fileExt = (fileName as NSString).pathExtension
                                let newName = fileExt.isEmpty ? "\(fileNameWithoutExt) (\(counter))" : "\(fileNameWithoutExt) (\(counter)).\(fileExt)"
                                toURL = destinationURL.appendingPathComponent(newName)
                                counter += 1
                            }
                            
                            Self.logger.error("🧩 🎯 目标路径: \(toURL.path)")
                            
                            do {
                                try fm.copyItem(at: src, to: toURL)
                                copiedInSource.append(toURL)
                                Self.logger.error("🧩 ✅ 成功复制文件: \(src.path) -> \(toURL.path)")
                            } catch let error as NSError {
                                let errorDescription = "错误域: \(error.domain), 错误码: \(error.code), 描述: \(error.localizedDescription)"
                                Self.logger.error("🧩 ❌ 复制文件失败: \(src.path) -> \(toURL.path)")
                                Self.logger.error("🧩 ❌ 错误详情: \(errorDescription)")
                                if let underlyingError = error.userInfo[NSUnderlyingErrorKey] as? NSError {
                                    Self.logger.error("🧩 ❌ 底层错误: \(underlyingError.localizedDescription)")
                                }
                                errorsInSource.append(error)
                            }
                        }
                        
                        if !errorsInSource.isEmpty && copiedInSource.isEmpty {
                            throw errorsInSource.first!
                        }
                        
                        return copiedInSource
                    } completion: { result in
                        copyResult = result
                        semaphore.signal()
                    }
                    
                    // 等待内层操作完成（最多等待30秒）
                    if semaphore.wait(timeout: .now() + 30) == .timedOut {
                        Self.logger.error("🧩 ❌ 等待源目录权限超时: \(sourceDirectory.path)")
                        for src in filesInDirectory {
                            errors.append(NSError(domain: "SharedMenuBuilder", code: -1, userInfo: [NSLocalizedDescriptionKey: "获取源目录权限超时"]))
                        }
                        continue
                    }
                    
                    // 根据结果处理
                    switch copyResult! {
                    case .success(let copiedInSource):
                        copied.append(contentsOf: copiedInSource)
                    case .failure(let error):
                        Self.logger.error("🧩 ❌ 源目录操作失败: \(sourceDirectory.path) - \(error.localizedDescription)")
                        if let nsError = error as? NSError {
                            Self.logger.error("🧩 ❌ 错误域: \(nsError.domain), 错误码: \(nsError.code)")
                        }
                        errors.append(error)
                    }
                    #else
                    // 主应用环境：直接执行复制操作
                    for src in filesInDirectory {
                        Self.logger.error("🧩 📄 复制文件，源路径: \(src.path)")
                        
                        let fileName = src.lastPathComponent
                        var toURL = destinationURL.appendingPathComponent(fileName)
                        
                        // 处理文件名冲突
                        var counter = 1
                        while fm.fileExists(atPath: toURL.path) {
                            Self.logger.error("🧩 🔄 目标文件已存在: \(toURL.path)，尝试添加数字后缀")
                            let fileNameWithoutExt = (fileName as NSString).deletingPathExtension
                            let fileExt = (fileName as NSString).pathExtension
                            let newName = fileExt.isEmpty ? "\(fileNameWithoutExt) (\(counter))" : "\(fileNameWithoutExt) (\(counter)).\(fileExt)"
                            toURL = destinationURL.appendingPathComponent(newName)
                            counter += 1
                        }
                        
                        Self.logger.error("🧩 🎯 目标路径: \(toURL.path)")
                        
                        do {
                            try fm.copyItem(at: src, to: toURL)
                            copied.append(toURL)
                            Self.logger.error("🧩 ✅ 成功复制文件: \(src.path) -> \(toURL.path)")
                        } catch {
                            Self.logger.error("🧩 ❌ 复制文件失败: \(src.path) -> \(toURL.path), 错误: \(error.localizedDescription)")
                            errors.append(error)
                        }
                    }
                    #endif
                } else {
                    // 源目录和目标目录相同，直接执行复制操作
                    for src in filesInDirectory {
                        Self.logger.error("🧩 📄 复制文件，源路径: \(src.path)")
                        
                        let fileName = src.lastPathComponent
                        var toURL = destinationURL.appendingPathComponent(fileName)
                        
                        // 处理文件名冲突
                        var counter = 1
                        while fm.fileExists(atPath: toURL.path) {
                            Self.logger.error("🧩 🔄 目标文件已存在: \(toURL.path)，尝试添加数字后缀")
                            let fileNameWithoutExt = (fileName as NSString).deletingPathExtension
                            let fileExt = (fileName as NSString).pathExtension
                            let newName = fileExt.isEmpty ? "\(fileNameWithoutExt) (\(counter))" : "\(fileNameWithoutExt) (\(counter)).\(fileExt)"
                            toURL = destinationURL.appendingPathComponent(newName)
                            counter += 1
                        }
                        
                        Self.logger.error("🧩 🎯 目标路径: \(toURL.path)")
                        
                        do {
                            try fm.copyItem(at: src, to: toURL)
                            copied.append(toURL)
                            Self.logger.error("🧩 ✅ 成功复制文件: \(src.path) -> \(toURL.path)")
                        } catch let error as NSError {
                            let errorDescription = "错误域: \(error.domain), 错误码: \(error.code), 描述: \(error.localizedDescription)"
                            Self.logger.error("🧩 ❌ 复制文件失败: \(src.path) -> \(toURL.path)")
                            Self.logger.error("🧩 ❌ 错误详情: \(errorDescription)")
                            if let underlyingError = error.userInfo[NSUnderlyingErrorKey] as? NSError {
                                Self.logger.error("🧩 ❌ 底层错误: \(underlyingError.localizedDescription)")
                            }
                            errors.append(error)
                        }
                    }
                }
            }
            
            if !errors.isEmpty && copied.isEmpty {
                Self.logger.error("🧩 ❌ 所有文件复制失败")
                throw errors.first!
            }
            
            Self.logger.error("🧩 ✅ 复制操作完成，成功: \(copied.count), 失败: \(errors.count)")
            return copied
        } completion: { result in
            switch result {
            case .success(let copiedURLs):
                Self.logger.error("🧩 ✅ 复制操作成功完成，共复制 \(copiedURLs.count) 个文件")
                #if FINDER_SYNC
                // 确保复制的文件可见
                if !copiedURLs.isEmpty {
                    DispatchQueue.main.async {
                        // 可以在这里添加选中文件的逻辑
                    }
                }
                #endif
            case .failure(let error):
                Self.logger.error("🧩 ❌ 复制操作失败: \(error.localizedDescription)")
                // 如果是路径不存在的错误，通过主app显示alert
                if let nsError = error as NSError?, nsError.code == 404 {
                    if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
                       sharedDefaults.string(forKey: "PathNotFoundActionType") == "CopyTo" {
                        SharedMenuBuilder.ensureMainAppRunning(withCommand: .showPathNotFoundAlert, urls: [destinationURL])
                    }
                }
            }
        }
    }
    
    public func handleMoveToAction(item: CopyAndMoveItem, urls: [URL]) {
        Self.logger.error("🧩 📦 handleMoveToAction 开始")
        Self.logger.error("🧩 📦 目标路径（原始）: \(item.path)")
        
        let destPath: String = Self.absolutePath(forTildePath: item.path)
        let destinationURL = URL(fileURLWithPath: destPath)
        Self.logger.error("🧩 📦 目标路径（绝对）: \(destPath)")
        Self.logger.error("🧩 📦 目标路径（URL）: \(destinationURL.path)")
        Self.logger.error("🧩 📦 要移动的文件数量: \(urls.count)")
        
        for (index, url) in urls.enumerated() {
            Self.logger.error("🧩 📄 源文件 \(index + 1): \(url.path)")
        }
        
        // 先获取目标目录权限
        FinderSyncAuthorization.shared.withSecureAccess(for: destinationURL) {
            Self.logger.error("🧩 ✅ 已获取目标目录权限: \(destinationURL.path)")
            
            let fm = FileManager.default
            var isDirectory: ObjCBool = false
            if !fm.fileExists(atPath: destPath, isDirectory: &isDirectory) || !isDirectory.boolValue {
                Self.logger.error("🧩 ❌ 目标路径不存在或不是目录: \(destPath)")
                // 通过主app显示alert
                if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                    sharedDefaults.set("MoveTo", forKey: "PathNotFoundActionType")
                    sharedDefaults.set(item.path, forKey: "PathNotFoundOriginalPath")
                    sharedDefaults.synchronize()
                }
                throw NSError(domain: "SharedMenuBuilder", code: 404, userInfo: [NSLocalizedDescriptionKey: "目标路径不存在或不是目录"])
            }
            
            var moved: [URL] = []
            var errors: [Error] = []
            
            // 按源目录分组文件，为每个源目录获取权限
            let filesBySourceDirectory = Dictionary(grouping: urls) { url -> URL in
                return url.deletingLastPathComponent()
            }
            
            Self.logger.error("🧩 📂 源文件分布在 \(filesBySourceDirectory.count) 个目录中")
            
            for (sourceDirectory, filesInDirectory) in filesBySourceDirectory {
                Self.logger.error("🧩 📂 处理源目录: \(sourceDirectory.path)，文件数量: \(filesInDirectory.count)")
                
                // 如果源目录和目标目录不同，需要在目标目录权限内嵌套获取源目录权限
                if sourceDirectory.path != destinationURL.path {
                    #if FINDER_SYNC
                    // 在 FinderSync 中，需要在目标目录权限内嵌套获取源目录权限
                    // 使用信号量同步等待内层异步操作完成
                    let semaphore = DispatchSemaphore(value: 0)
                    var moveResult: Result<[URL], Error>!
                    
                    FinderSyncAuthorization.shared.withSecureAccess(for: sourceDirectory) {
                        Self.logger.error("🧩 ✅ 已获取源目录权限: \(sourceDirectory.path)")
                        
                        // 在源目录权限内执行移动操作
                        var movedInSource: [URL] = []
                        var errorsInSource: [Error] = []
                        
                        for src in filesInDirectory {
                            Self.logger.error("🧩 📄 移动文件，源路径: \(src.path)")
                            
                            // 检查源文件是否存在
                            guard fm.fileExists(atPath: src.path) else {
                                Self.logger.error("🧩 ❌ 源文件不存在: \(src.path)")
                                errorsInSource.append(NSError(domain: "SharedMenuBuilder", code: 404, userInfo: [NSLocalizedDescriptionKey: "源文件不存在: \(src.path)"]))
                                continue
                            }
                            
                            let fileName = src.lastPathComponent
                            var toURL = destinationURL.appendingPathComponent(fileName)
                            
                            // 处理文件名冲突
                            var counter = 1
                            while fm.fileExists(atPath: toURL.path) {
                                Self.logger.error("🧩 🔄 目标文件已存在: \(toURL.path)，尝试添加数字后缀")
                                let fileNameWithoutExt = (fileName as NSString).deletingPathExtension
                                let fileExt = (fileName as NSString).pathExtension
                                let newName = fileExt.isEmpty ? "\(fileNameWithoutExt) (\(counter))" : "\(fileNameWithoutExt) (\(counter)).\(fileExt)"
                                toURL = destinationURL.appendingPathComponent(newName)
                                counter += 1
                            }
                            
                            Self.logger.error("🧩 🎯 目标路径: \(toURL.path)")
                            
                            do {
                                try fm.moveItem(at: src, to: toURL)
                                movedInSource.append(toURL)
                                Self.logger.error("🧩 ✅ 成功移动文件: \(src.path) -> \(toURL.path)")
                            } catch let error as NSError {
                                let errorDescription = "错误域: \(error.domain), 错误码: \(error.code), 描述: \(error.localizedDescription)"
                                Self.logger.error("🧩 ❌ 移动文件失败: \(src.path) -> \(toURL.path)")
                                Self.logger.error("🧩 ❌ 错误详情: \(errorDescription)")
                                if let underlyingError = error.userInfo[NSUnderlyingErrorKey] as? NSError {
                                    Self.logger.error("🧩 ❌ 底层错误: \(underlyingError.localizedDescription)")
                                }
                                errorsInSource.append(error)
                            }
                        }
                        
                        if !errorsInSource.isEmpty && movedInSource.isEmpty {
                            throw errorsInSource.first!
                        }
                        
                        return movedInSource
                    } completion: { result in
                        moveResult = result
                        semaphore.signal()
                    }
                    
                    // 等待内层操作完成（最多等待30秒）
                    if semaphore.wait(timeout: .now() + 30) == .timedOut {
                        Self.logger.error("🧩 ❌ 等待源目录权限超时: \(sourceDirectory.path)")
                        for src in filesInDirectory {
                            errors.append(NSError(domain: "SharedMenuBuilder", code: -1, userInfo: [NSLocalizedDescriptionKey: "获取源目录权限超时"]))
                        }
                        continue
                    }
                    
                    // 根据结果处理
                    switch moveResult! {
                    case .success(let movedInSource):
                        moved.append(contentsOf: movedInSource)
                    case .failure(let error):
                        Self.logger.error("🧩 ❌ 源目录操作失败: \(sourceDirectory.path) - \(error.localizedDescription)")
                        if let nsError = error as? NSError {
                            Self.logger.error("🧩 ❌ 错误域: \(nsError.domain), 错误码: \(nsError.code)")
                        }
                        errors.append(error)
                    }
                    #else
                    // 主应用环境：直接执行移动操作
                    for src in filesInDirectory {
                        Self.logger.error("🧩 📄 移动文件，源路径: \(src.path)")
                        
                        let fileName = src.lastPathComponent
                        var toURL = destinationURL.appendingPathComponent(fileName)
                        
                        // 处理文件名冲突
                        var counter = 1
                        while fm.fileExists(atPath: toURL.path) {
                            Self.logger.error("🧩 🔄 目标文件已存在: \(toURL.path)，尝试添加数字后缀")
                            let fileNameWithoutExt = (fileName as NSString).deletingPathExtension
                            let fileExt = (fileName as NSString).pathExtension
                            let newName = fileExt.isEmpty ? "\(fileNameWithoutExt) (\(counter))" : "\(fileNameWithoutExt) (\(counter)).\(fileExt)"
                            toURL = destinationURL.appendingPathComponent(newName)
                            counter += 1
                        }
                        
                        Self.logger.error("🧩 🎯 目标路径: \(toURL.path)")
                        
                        // 检查源文件是否存在
                        guard fm.fileExists(atPath: src.path) else {
                            Self.logger.error("🧩 ❌ 源文件不存在: \(src.path)")
                            errors.append(NSError(domain: "SharedMenuBuilder", code: 404, userInfo: [NSLocalizedDescriptionKey: "源文件不存在"]))
                            continue
                        }
                        
                        do {
                            try fm.moveItem(at: src, to: toURL)
                            moved.append(toURL)
                            Self.logger.error("🧩 ✅ 成功移动文件: \(src.path) -> \(toURL.path)")
                        } catch {
                            Self.logger.error("🧩 ❌ 移动文件失败: \(src.path) -> \(toURL.path), 错误: \(error.localizedDescription)")
                            errors.append(error)
                        }
                    }
                    #endif
                } else {
                    // 源目录和目标目录相同，直接执行移动操作
                    for src in filesInDirectory {
                        Self.logger.error("🧩 📄 移动文件，源路径: \(src.path)")
                        
                        let fileName = src.lastPathComponent
                        var toURL = destinationURL.appendingPathComponent(fileName)
                        
                        // 处理文件名冲突
                        var counter = 1
                        while fm.fileExists(atPath: toURL.path) {
                            Self.logger.error("🧩 🔄 目标文件已存在: \(toURL.path)，尝试添加数字后缀")
                            let fileNameWithoutExt = (fileName as NSString).deletingPathExtension
                            let fileExt = (fileName as NSString).pathExtension
                            let newName = fileExt.isEmpty ? "\(fileNameWithoutExt) (\(counter))" : "\(fileNameWithoutExt) (\(counter)).\(fileExt)"
                            toURL = destinationURL.appendingPathComponent(newName)
                            counter += 1
                        }
                        
                        Self.logger.error("🧩 🎯 目标路径: \(toURL.path)")
                        
                        // 检查源文件是否存在
                        guard fm.fileExists(atPath: src.path) else {
                            Self.logger.error("🧩 ❌ 源文件不存在: \(src.path)")
                            errors.append(NSError(domain: "SharedMenuBuilder", code: 404, userInfo: [NSLocalizedDescriptionKey: "源文件不存在"]))
                            continue
                        }
                        
                        do {
                            try fm.moveItem(at: src, to: toURL)
                            moved.append(toURL)
                            Self.logger.error("🧩 ✅ 成功移动文件: \(src.path) -> \(toURL.path)")
                        } catch let error as NSError {
                            let errorDescription = "错误域: \(error.domain), 错误码: \(error.code), 描述: \(error.localizedDescription)"
                            Self.logger.error("🧩 ❌ 移动文件失败: \(src.path) -> \(toURL.path)")
                            Self.logger.error("🧩 ❌ 错误详情: \(errorDescription)")
                            if let underlyingError = error.userInfo[NSUnderlyingErrorKey] as? NSError {
                                Self.logger.error("🧩 ❌ 底层错误: \(underlyingError.localizedDescription)")
                            }
                            errors.append(error)
                        }
                    }
                }
            }
            
            if !errors.isEmpty && moved.isEmpty {
                Self.logger.error("🧩 ❌ 所有文件移动失败")
                throw errors.first!
            }
            
            Self.logger.error("🧩 ✅ 移动操作完成，成功: \(moved.count), 失败: \(errors.count)")
            return moved
        } completion: { result in
            switch result {
            case .success(let movedURLs):
                Self.logger.error("🧩 ✅ 移动操作成功完成，共移动 \(movedURLs.count) 个文件")
                #if FINDER_SYNC
                // 确保移动后的文件可见
                if !movedURLs.isEmpty {
                    DispatchQueue.main.async {
                        // 可以在这里添加选中文件的逻辑
                    }
                }
                #endif
            case .failure(let error):
                Self.logger.error("🧩 ❌ 移动操作失败: \(error.localizedDescription)")
                // 如果是路径不存在的错误，通过主app显示alert
                if let nsError = error as NSError?, nsError.code == 404 {
                    if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
                       sharedDefaults.string(forKey: "PathNotFoundActionType") == "MoveTo" {
                        SharedMenuBuilder.ensureMainAppRunning(withCommand: .showPathNotFoundAlert, urls: [destinationURL])
                    }
                }
            }
        }
    }
    
    public func handleNewFileAction(item: NewFileItem, targetURL: URL) {
        Self.logger.error("🧩 开始创建新文件，目标目录: \(targetURL.path)")
        FinderSyncAuthorization.shared.withSecureAccess(for: targetURL) {
            Self.logger.error("🧩 已获取权限，开始创建文件")
            var templateURL: URL
            var ext = "txt"
            
            // 处理自定义模板
            if item.fileType == .Custom, let templatePath = item.templatePath {
                templateURL = URL(fileURLWithPath: templatePath)
                // 从模板文件路径获取扩展名
                ext = templateURL.pathExtension
                Self.logger.error("🧩 使用自定义模板: \(templatePath)")
            } else {
                // 处理系统内置模板
                var templateFile = "EmptyTemplate"
                switch item.fileType {
                case .TXT: ext = "txt"
                case .RTF: ext = "rtf"
                case .Word: templateFile = "Office"; ext = "docx"
                case .Excel: templateFile = "Office"; ext = "xlsx"
                case .PPT: templateFile = "Office"; ext = "pptx"
                case .WPS_Word: templateFile = "WPS"; ext = "docx"
                case .WPS_Excel: templateFile = "WPS"; ext = "xlsx"
                case .WPS_PPT: templateFile = "WPS"; ext = "pptx"
                case .Pages: ext = "pages"
                case .Numbers: ext = "numbers"
                case .Keynote: ext = "key"
                case .AI: ext = "ai"
                case .PSD: ext = "psd"
                case .XML: ext = "xml"
                case .MD: templateFile = "EmptyTemplate"; ext = "md"
                case .Custom: ext = "txt"
                default: break
                }
                guard let bundleTemplateURL = Bundle.main.url(forResource: templateFile, withExtension: ext) else {
                    Self.logger.error("🧩 ❌ 未找到模板文件: \(templateFile).\(ext)")
                    throw NSError(domain: "SharedMenuBuilder", code: 404, userInfo: [NSLocalizedDescriptionKey: "未找到模板文件"])
                }
                templateURL = bundleTemplateURL
                Self.logger.error("🧩 使用系统模板: \(templateFile).\(ext)")
            }
            
            let fm = FileManager.default
            let untitledName = NSLocalizedString("未命名", comment: "Default filename for newly created files")
            var targetFileURL = targetURL.appendingPathComponent("\(untitledName).\(ext)")
            if fm.fileExists(atPath: targetFileURL.path) {
                Self.logger.error("🧩 文件已存在，生成新文件名")
                let base = untitledName
                var n = 1
                while true {
                    let tryURL = targetURL.appendingPathComponent("\(base) (\(n)).\(ext)")
                    if !fm.fileExists(atPath: tryURL.path) { targetFileURL = tryURL; break }
                    n += 1
                }
            }
            Self.logger.error("🧩 准备创建文件: \(targetFileURL.path)")
            try fm.copyItem(at: templateURL, to: targetFileURL)
            Self.logger.error("🧩 ✅ 文件创建成功: \(targetFileURL.path)")
            return targetFileURL
        } completion: { result in
            Self.logger.error("🧩 文件创建操作完成回调")
            switch result {
            case .success(let fileURLAny):
                if let fileURL = fileURLAny as? URL {
                    Self.logger.error("🧩 文件创建成功，文件路径: \(fileURL.path)")
                if let shared = UserDefaults(suiteName: UserDefaultsKeys.appGroup), shared.bool(forKey: UserDefaultsKeys.newFileAutoOpenEnable) {
                        Self.logger.error("🧩 自动打开已启用，准备打开文件")
                        #if FINDER_SYNC
                        // FinderSync 环境：需要先获取安全作用域访问权限才能打开文件
                        let folderURL = fileURL.deletingLastPathComponent()
                        
                        Self.logger.error("🧩 FinderSync: 准备打开文件: \(fileURL.path)")
                        Self.logger.error("🧩 FinderSync: 文件所在目录: \(folderURL.path)")
                        
                        // 先尝试获取权限
                        if FinderSyncAuthorization.shared.checkAndRestoreAccess(for: folderURL) {
                            Self.logger.error("🧩 FinderSync: 已获取权限，开始打开文件")
                            // 在主线程中打开文件
                            DispatchQueue.main.async {
                                Self.logger.error("🧩 FinderSync: 在主线程中调用 NSWorkspace.shared.open()")
                                let success = NSWorkspace.shared.open(fileURL)
                                if success {
                                    Self.logger.error("🧩 FinderSync: ✅ 文件打开成功")
                                    // 延迟释放权限，确保文件打开完成
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                                        FinderSyncAuthorization.shared.stopAccessing(for: folderURL)
                                        Self.logger.error("🧩 FinderSync: 已释放权限")
                                    }
                                } else {
                                    Self.logger.error("🧩 FinderSync: ❌ NSWorkspace.shared.open() 返回 false")
                                }
                            }
                        } else {
                            Self.logger.error("🧩 FinderSync: 无法获取权限，尝试使用 withSecureAccess")
                            // 如果直接获取权限失败，尝试使用 withSecureAccess
                            FinderSyncAuthorization.shared.withSecureAccess(for: folderURL) {
                                Self.logger.error("🧩 FinderSync: withSecureAccess 已获取权限，开始打开文件")
                                let success = NSWorkspace.shared.open(fileURL)
                                if !success {
                                    Self.logger.error("🧩 FinderSync: NSWorkspace.shared.open() 返回 false")
                                    throw NSError(domain: "SharedMenuBuilder", code: 500, userInfo: [NSLocalizedDescriptionKey: "无法打开文件: \(fileURL.path)"])
                                }
                                Self.logger.error("🧩 FinderSync: 文件打开成功")
                                return true
                            } completion: { result in
                                switch result {
                                case .success:
                                    Self.logger.error("🧩 FinderSync: 文件打开操作完成")
                                case .failure(let error):
                                    Self.logger.error("🧩 FinderSync: 文件打开失败: \(error.localizedDescription)")
                                }
                            }
                        }
                        #else
                        // 主应用环境：直接打开文件
                        let success = NSWorkspace.shared.open(fileURL)
                        if !success {
                            Self.logger.error("🧩 主应用: 无法打开文件: \(fileURL.path)")
                        }
                        #endif
                    } else {
                        Self.logger.error("🧩 自动打开未启用")
                    }
                } else {
                    Self.logger.error("🧩 ❌ 文件URL类型转换失败")
                }
            case .failure(let error):
                Self.logger.error("🧩 ❌ 文件创建失败: \(error.localizedDescription)")
            }
        }
    }
    
    public func handleScreenCaptureAction(item: ScreenCaptureItem, targetURL: URL?) {
        switch item.actionType {
        case .screenRecording:
            let appURL = URL(fileURLWithPath: "/System/Applications/Utilities/Screenshot.app")
            if FileManager.default.fileExists(atPath: appURL.path) { NSWorkspace.shared.open(appURL) }
        case .screenshot:
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            if item.storagePath.isEmpty {
                task.arguments = ["-c", "-i"]
                try? task.run()
            } else {
                // 先保存到沙盒内的临时文件，然后移动到目标位置（因为 screencapture 无法直接写入受保护的位置）
                let fm = FileManager.default
                guard let containerURL = fm.containerURL(forSecurityApplicationGroupIdentifier: UserDefaultsKeys.appGroup) else {
                    NSLog("无法获取 App Group 容器目录")
                    return
                }
                let tempDir = containerURL.appendingPathComponent("Temp")
                // 确保临时目录存在
                if !fm.fileExists(atPath: tempDir.path) {
                    try? fm.createDirectory(at: tempDir, withIntermediateDirectories: true)
                }
                let dateFormatter = DateFormatter()
                dateFormatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
                let tempFileName = "Screenshot_\(dateFormatter.string(from: Date())).png"
                let tempFilePath = tempDir.appendingPathComponent(tempFileName)
                
                // 执行截图到临时文件
                task.arguments = ["-i", "-t", "png", tempFilePath.path]
                try? task.run()
                task.waitUntilExit()
                
                // 如果截图成功，移动到目标位置
                if task.terminationStatus == 0 && FileManager.default.fileExists(atPath: tempFilePath.path) {
                    var savePath = item.storagePath
                    if savePath.hasPrefix("~/"), let pw = getpwuid(getuid()) {
                        let homeDir = String(cString: pw.pointee.pw_dir)
                        let relative = String(savePath.dropFirst(2))
                        savePath = (homeDir as NSString).appendingPathComponent(relative)
                    }
                    let fm = FileManager.default
                    if !fm.fileExists(atPath: savePath) {
                        try? fm.createDirectory(atPath: savePath, withIntermediateDirectories: true)
                    }
                    let df = DateFormatter()
                    df.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
                    let fileName = "Screenshot \(df.string(from: Date())).png"
                    let fullPath = (savePath as NSString).appendingPathComponent(fileName)
                    
                    // 使用权限移动文件
                    let saveDirectoryURL = URL(fileURLWithPath: savePath)
                    FinderSyncAuthorization.shared.withSecureAccess(for: saveDirectoryURL) {
                        try FileManager.default.moveItem(at: tempFilePath, to: URL(fileURLWithPath: fullPath))
                        return true
                    } completion: { result in
                        if case .failure(let error) = result {
                            NSLog("移动截图文件失败: %@", error.localizedDescription)
                        }
                    }
                }
            }
        case .screenshotSaveAs:
            // 截图到临时文件，然后通知主app显示保存面板
            screenshotToTempAndNotifyMainApp()
        }
    }
    
    private func screenshotToTempAndNotifyMainApp() {
        // 创建沙盒内的临时文件路径
        let fm = FileManager.default
        guard let containerURL = fm.containerURL(forSecurityApplicationGroupIdentifier: UserDefaultsKeys.appGroup) else {
            NSLog("无法获取 App Group 容器目录")
            return
        }
        let tempDir = containerURL.appendingPathComponent("Temp")
        // 确保临时目录存在
        if !fm.fileExists(atPath: tempDir.path) {
            try? fm.createDirectory(at: tempDir, withIntermediateDirectories: true)
        }
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        let fileName = "Screenshot_\(dateFormatter.string(from: Date())).png"
        let tempFilePath = tempDir.appendingPathComponent(fileName)
        
        // 执行截图到临时文件
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        task.arguments = ["-i", "-t", "png", tempFilePath.path]
        
        do {
            try task.run()
            task.waitUntilExit()
            
            // 检查截图是否成功
            if task.terminationStatus == 0 && FileManager.default.fileExists(atPath: tempFilePath.path) {
                // 通知主app显示保存面板
                SharedMenuBuilder.ensureMainAppRunning(withCommand: .screenshotSaveAs, urls: [tempFilePath])
            } else {
                NSLog("截图失败，退出状态: %d", task.terminationStatus)
            }
        } catch {
            NSLog("执行截图命令失败: %@", error.localizedDescription)
        }
    }
    
    public func handleDuplicateFileCleanupAction(item: DuplicateFileCleanupItem, urls: [URL]) {
//        #if FINDER_SYNC
        // FinderSync 环境：通过 URL scheme 调用主应用
        let command: MainAppCommand
        switch item.actionType {
        case .allFiles:
            command = .duplicateFileCleanupAll
        case .images:
            command = .duplicateFileCleanupImages
        case .videos:
            command = .duplicateFileCleanupVideos
        case .documents:
            command = .duplicateFileCleanupDocuments
        case .archives:
            command = .duplicateFileCleanupArchives
        }
        
        SharedMenuBuilder.ensureMainAppRunning(withCommand: command, urls: urls)
//        #else
//        // 主应用环境：直接调用 FinderSyncHelper
//        switch item.actionType {
//        case .allFiles:
//            FinderSyncHelper.duplicateFileCleanupAll(forURLs: urls)
//        case .images:
//            FinderSyncHelper.duplicateFileCleanupImages(forURLs: urls)
//        case .videos:
//            FinderSyncHelper.duplicateFileCleanupVideos(forURLs: urls)
//        case .documents:
//            FinderSyncHelper.duplicateFileCleanupDocuments(forURLs: urls)
//        case .archives:
//            FinderSyncHelper.duplicateFileCleanupArchives(forURLs: urls)
//        }
//        #endif
    }
    
    public func handleCustomIconAction(item: CustomIconItem, folderURL: URL) {
        let iconImage: NSImage? = NSImage(named: item.icon) ?? NSImage(contentsOfFile: item.icon)
        guard let image = iconImage else { return }
        FinderSyncAuthorization.shared.withSecureAccess(for: folderURL) {
            // 先清除旧图标，然后设置新图标，这样可以确保替换已存在的自定义图标
            try NSWorkspace.shared.setIcon(nil, forFile: folderURL.path, options: [])
            try NSWorkspace.shared.setIcon(image, forFile: folderURL.path, options: [])
            return true
        } completion: { _ in }
    }
    
    public func handleOpenWithAction(item: OpenWithItem, targetURL: URL) {
        let runOpenCommand: () -> Void = {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
            var args: [String] = []
            var targetPath = targetURL.path
            
            // 对于 Xcode，如果是文件夹，需要查找合适的入口文件
            if item.bundleIdentifier == "com.apple.dt.Xcode" && targetURL.isDirectory {
                if let candidate = self.findXcodeEntry(in: targetURL) { 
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
            try? process.run(); process.waitUntilExit()
        }
        FinderSyncAuthorization.shared.withSecureAccess(for: targetURL) { runOpenCommand(); return true } completion: { _ in }
    }
    
    public func handleExecuteScriptAction(scriptIndex: Int, targetURL: URL, urls: [URL]) {
        // 通过 URL Scheme 通知主应用执行脚本，传递脚本索引和上下文信息
        // URLs格式: [targetURL, selectedURL1, selectedURL2, ..., 脚本索引URL]
        // 脚本索引放在URLs最后一个位置，格式为 "scriptIndex:脚本索引"
        let scriptIndexURL = URL(fileURLWithPath: "/scriptIndex:\(scriptIndex)")
        SharedMenuBuilder.ensureMainAppRunning(withCommand: .executeScript, urls: [targetURL] + urls + [scriptIndexURL])
    }
    
    // MARK: - Helpers
    
    private static func absolutePath(forTildePath path: String) -> String {
        if path.hasPrefix("~/"), let pw = getpwuid(getuid()) {
            let homeDir = String(cString: pw.pointee.pw_dir)
            let relative = String(path.dropFirst(2))
            return (homeDir as NSString).appendingPathComponent(relative)
        }
        return path
    }
    
    private func findXcodeEntry(in folderURL: URL) -> String? {
        let fm = FileManager.default
        if let contents = try? fm.contentsOfDirectory(atPath: folderURL.path) {
            if let ws = contents.first(where: { $0.hasSuffix(".xcworkspace") }) { return folderURL.appendingPathComponent(ws).path }
            if let pj = contents.first(where: { $0.hasSuffix(".xcodeproj") }) { return folderURL.appendingPathComponent(pj).path }
            if contents.contains("Package.swift") { return folderURL.path }
        }
        return nil
    }
}
