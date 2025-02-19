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
    
    override init() {
        NSLog("即将调用 super.init()")
        super.init()
        NSLog("super.init() 调用完成")
        
        // 检查进程信息
        NSLog("进程名称: %@", ProcessInfo.processInfo.processName)
        NSLog("进程标识符: %d", ProcessInfo.processInfo.processIdentifier)
        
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
        
        // 根据不同的菜单类型显示不同的菜单项
        switch menuKind {
        case .contextualMenuForItems:
            let shortcutItem = NSMenuItem(title: "发送快捷方式到桌面", action: #selector(sampleAction(_:)), keyEquivalent: "")
            //shortcutItem.image = NSImage(named: "rightclicksettings_icon_sendtodesktop")
            menu.addItem(shortcutItem)
                        
            let airdropItem = NSMenuItem(title: "隔空投送", action: #selector(sampleAction(_:)), keyEquivalent: "")
            //airdropItem.image = NSImage(named: "rightclicksettings_icon_airdrop")
            menu.addItem(airdropItem)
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
        let target = FIFinderSyncController.default().targetedURL()
        let items = FIFinderSyncController.default().selectedItemURLs()
        
        let item = sender as! NSMenuItem
        NSLog("sampleAction: menu item: %@, target = %@, items = ", item.title as NSString, target!.path as NSString)
        for obj in items! {
            NSLog("    %@", obj.path as NSString)
        }
    }

}

