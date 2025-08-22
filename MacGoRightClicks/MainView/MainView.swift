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
    
    static let showRightClickSettingView = Notification.Name("showRightClickSettingView")
    static let showPreferencesView = Notification.Name("showPreferencesView")
    static let showActiveView = Notification.Name("showActiveView")
    static let hideSecondaryView = Notification.Name("hideSecondaryView")
}
