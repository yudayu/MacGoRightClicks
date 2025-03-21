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
        
        // 设置圆角
        self.layer?.cornerRadius = 8
        
        // 设置渐变背景
        let gradientLayer = CAGradientLayer()
        gradientLayer.frame = bounds
        gradientLayer.cornerRadius = 8  // 渐变层也需要圆角
        gradientLayer.colors = [
            NSColor(red: 0.577, green: 0.371, blue: 0.284, alpha: 1).cgColor,
            NSColor(red: 0.055, green: 0.192, blue: 0.376, alpha: 1).cgColor,
            NSColor(red: 0.071, green: 0.169, blue: 0.349, alpha: 1).cgColor,
        ]
        gradientLayer.locations = [0, 0.59, 1]
        gradientLayer.startPoint = CGPoint(x: 0, y: 1)   // Y 轴翻转
        gradientLayer.endPoint = CGPoint(x: 0.86, y: 0)
        self.layer?.addSublayer(gradientLayer)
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
}
