//
//  FinderSync.swift
//  MacGoSync
//
//  Created by Yu Dayu on 2025/2/16.
//

import Cocoa
import FinderSync

class FinderSync: FIFinderSync {

    var myFolderURL  = FileManager.default.homeDirectoryForCurrentUser
    //URL(fileURLWithPath: "/Users/Shared/MySyncExtension Documents")
    
    private var menuItems: [MenuItem] = []
    
    override init() {
        super.init()
                
        // 初始加载菜单项
        loadMenuItems()
        
        // 注册观察者以监听菜单项更新
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handleMenuItemsUpdate),
            name: NSNotification.Name("com.macgo.menuItems.updated"),
            object: nil
        )
        
        // 检查 Bundle 信息
        if let bundleIdentifier = Bundle.main.bundleIdentifier {
            NSLog("Bundle ID: %@", bundleIdentifier)
        }
        
        NSLog("FinderSync() launched from %@", Bundle.main.bundlePath as NSString)
        
        // 设置为监控根目录，这样可以在所有位置显示右键菜单
        let rootURL = URL(fileURLWithPath: "/")
        FIFinderSyncController.default().directoryURLs = Set([rootURL])
        
        // Set up images for our badge identifiers. For demonstration purposes, this uses off-the-shelf images.
        FIFinderSyncController.default().setBadgeImage(NSImage(named: NSImage.colorPanelName)!, label: "Status One" , forBadgeIdentifier: "One")
        FIFinderSyncController.default().setBadgeImage(NSImage(named: NSImage.cautionName)!, label: "Status Two", forBadgeIdentifier: "Two")
    }
    
    // 将菜单项加载逻辑抽取为单独的方法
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
    
    @objc private func handleMenuItemsUpdate(_ notification: Notification) {
        NSLog("收到菜单项更新通知")
        loadMenuItems()
    }
    
    // MARK: - Primary Finder Sync protocol methods
    
    override func beginObservingDirectory(at url: URL) {
        // The user is now seeing the container's contents.
        // If they see it in more than one view at a time, we're only told once.
        NSLog("beginObservingDirectoryAtURL: %@", url.path as NSString)
    }
    
    
    override func endObservingDirectory(at url: URL) {
        // The user is no longer seeing the container's contents.
        NSLog("endObservingDirectoryAtURL: %@", url.path as NSString)
    }
    
    override func requestBadgeIdentifier(for url: URL) {
        NSLog("requestBadgeIdentifierForURL: %@", url.path as NSString)
        
        // For demonstration purposes, this picks one of our two badges, or no badge at all, based on the filename.
        let whichBadge = abs(url.path.hash) % 3
        let badgeIdentifier = ["", "One", "Two"][whichBadge]
        FIFinderSyncController.default().setBadgeIdentifier(badgeIdentifier, for: url)
    }
    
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
        NSLog("menu called for menuKind: \(menuKind.rawValue)")
        let menu = NSMenu(title: "")
        
        switch menuKind {
        case .contextualMenuForItems:
            // 只显示启用的菜单项
            for item in menuItems where item.isEnabled {
                let menuItem = NSMenuItem(title: item.title,
                                        action: #selector(sampleAction(_:)),
                                        keyEquivalent: "")
                if let image = NSImage(named: item.icon) {
                    menuItem.image = image
                }
                menu.addItem(menuItem)
            }
        case .contextualMenuForContainer:
            menu.addItem(withTitle: "文件夹菜单项", action: #selector(sampleAction(_:)), keyEquivalent: "")
        case .toolbarItemMenu:
            menu.addItem(withTitle: "工具栏菜单项", action: #selector(sampleAction(_:)), keyEquivalent: "")
        default:
            break
        }
        
        return menu
    }
    
    @IBAction func sampleAction(_ sender: AnyObject?) {
        guard let menuItem = sender as? NSMenuItem,
              let target = FIFinderSyncController.default().targetedURL(),
              let items = FIFinderSyncController.default().selectedItemURLs() else {
            return
        }
        
        // 找到对应的 MenuItem
        if let menuItemData = menuItems.first(where: { $0.title == menuItem.title }) {
            // 执行对应的动作
            ActionManager.shared.handle(actionType: menuItemData.actionType, target:target, urls: items)
        }
    }
}

