//
//  MainView.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//

import Cocoa

class MainView: NSView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupView()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
    }
    
    private func setupView() {
        self.wantsLayer = true
        self.layer?.cornerRadius = 10
        
        let imageView = NSImageView(frame: self.bounds)
        imageView.image = NSImage(named: "main_Background")
        imageView.imageScaling = .scaleAxesIndependently
        imageView.wantsLayer = true
        self.addSubview(imageView) // 将图片视图添加到主视图中
        self.layer?.insertSublayer(imageView.layer!, at: 0)  // 将图片层置于底层
    }
}

extension Notification.Name {
    static let rightClickSettingClicked = Notification.Name("rightClickSettingClicked")
    static let preferencesClicked = Notification.Name("preferencesClicked")
    static let tutorialClicked = Notification.Name("tutorialClicked")
    static let activeAppClicked = Notification.Name("activeAppClicked")
    static let moreAppsClicked = Notification.Name("moreAppsClicked")
    static let contactUsClicked = Notification.Name("contactUsClicked")
    
    // 对象菜单的四个功能通知
    static let rightClickOperationsClicked = Notification.Name("rightClickOperationsClicked")
    static let quickMoveCopyClicked = Notification.Name("quickMoveCopyClicked")
    static let customIconsClicked = Notification.Name("customIconsClicked")
    static let openWithClicked = Notification.Name("openWithClicked")
    
    // 环境菜单的六个功能通知
    static let createBlankFileClicked = Notification.Name("createBlankFileClicked")
    static let duplicateFileCleanupClicked = Notification.Name("duplicateFileCleanupClicked")
    static let launchSwitchAppClicked = Notification.Name("launchSwitchAppClicked")
    static let executeScriptClicked = Notification.Name("executeScriptClicked")
    static let accessFolderWebClicked = Notification.Name("accessFolderWebClicked")
    static let screenRecordScreenshotClicked = Notification.Name("screenRecordScreenshotClicked")
    
    static let showRightClickSettingView = Notification.Name("showRightClickSettingView")
    static let showPreferencesView = Notification.Name("showPreferencesView")
    static let showActiveView = Notification.Name("showActiveView")
    static let showIAPPurchaseView = Notification.Name("showIAPPurchaseView")
    static let hideSecondaryView = Notification.Name("hideSecondaryView")
    
    // 页面状态通知 - 用于控制按钮选中状态
    static let pageOpened = Notification.Name("pageOpened")
    static let pageClosed = Notification.Name("pageClosed")
    
    // 主视图变化通知 - 用于隐藏二级页面
    static let mainViewChanged = Notification.Name("mainViewChanged")
    static let mainViewChangedBack = Notification.Name("mainViewChangedBack")
    
    // 切换主视图到对象操作菜单
    static let switchToObjectMenu = Notification.Name("switchToObjectMenu")
    
    // 切换主视图到环境操作菜单
    static let switchToEnvironmentMenu = Notification.Name("switchToEnvironmentMenu")
}
