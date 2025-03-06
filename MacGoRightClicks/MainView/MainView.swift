//
//  MainView.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//


import Cocoa

class MainView: NSView {
    // 图标视图
    let iconImageView: NSImageView = {
        let imageView = NSImageView()
        imageView.image = NSImage(named: "home_logo")
        imageView.imageScaling = .scaleProportionallyUpOrDown
        return imageView
    }()

    // 文字标签（MacGo右键）
    let textLabel: NSTextField = {
        let label = NSTextField(labelWithString: "MacGo右键")
        label.font = NSFont.systemFont(ofSize: 19.2)
        label.textColor = NSColor.white
        label.isEditable = false
        label.isBezeled = false
        label.backgroundColor = NSColor.clear
        return label
    }()

    // 版本号标签
    let versionLabel: NSTextField = {
        var label = NSTextField()
        label.stringValue = "版本：1.0.0"
        if let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String {
            label.stringValue = "版本：\(version)"
        }
        label.font = NSFont.systemFont(ofSize: 9.6)
        label.textColor = NSColor.white
        label.isEditable = false
        label.isBezeled = false
        label.backgroundColor = NSColor.clear
        label.alignment = .left
        return label
    }()

    // 按钮数据
    let buttonTitles = ["右键功能", "偏好设置", "使用教程", "更多免费Apps", "联系我们"]
    let buttonIcons = ["home_icon_rightclicksettings", "home_icon_Preferences", "home_icon_Tutorial", "home_icon_morefreeapps", "home_icon_Contact"]
    var buttons: [NSButton] = []
    var buttonBackviews: [NSImageView] = []
    
    // 激活软件按钮
    let activeAppButton: NSButton = {
        let button = NSButton()
        button.title = "激活软件"
        button.font = NSFont.systemFont(ofSize: 14.4)
        button.alignment = .center
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor.clear.cgColor
        button.contentTintColor = NSColor.white
        button.imagePosition = .imageOverlaps
        
        if let borderImage = NSImage(named: "home_btn_vip_default") {
            button.image = borderImage
            button.imageScaling = .scaleAxesIndependently
        }
        
        return button
    }()
    
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupView()
        setupLayout()
        setupButtonActions()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
        setupLayout()
        setupButtonActions()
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
        gradientLayer.startPoint = CGPoint(x: 1.0, y: 0.86) //startPoint
        gradientLayer.endPoint = CGPoint(x: 0.0, y: 0.0)
        self.layer?.addSublayer(gradientLayer)
        
        addSubview(iconImageView)
        addSubview(textLabel)
        addSubview(versionLabel)
        
        // 创建按钮
        for i in 0..<buttonTitles.count {
            let backImageView = NSImageView(image: NSImage(named: "click_btn_nav_selected")!)
            backImageView.isHidden = true
            buttonBackviews.append(backImageView)
            addSubview(backImageView)
            
            let button = createButton(iconName: buttonIcons[i], title: buttonTitles[i])
            buttons.append(button)
            addSubview(button)
        }
        
        addSubview(activeAppButton)
        
        NotificationCenter.default.addObserver(self,
                                             selector: #selector(showRightClickSettingView),
                                             name: .showRightClickSettingView,
                                             object: nil)
        
        NotificationCenter.default.addObserver(self,
                                             selector: #selector(showPreferencesView),
                                               name: .showPreferencesView,
                                             object: nil)

    }
    
    private func setupLayout() {
        // 禁用 Autoresizing Mask
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        textLabel.translatesAutoresizingMaskIntoConstraints = false
        versionLabel.translatesAutoresizingMaskIntoConstraints = false
        buttons.forEach { $0.translatesAutoresizingMaskIntoConstraints = false }
        buttonBackviews.forEach { $0.translatesAutoresizingMaskIntoConstraints = false }
        activeAppButton.translatesAutoresizingMaskIntoConstraints = false
        
        // 设置约束
        NSLayoutConstraint.activate([
            // 图标约束
            iconImageView.widthAnchor.constraint(equalToConstant: 50.4),
            iconImageView.heightAnchor.constraint(equalToConstant: 50.4),
            iconImageView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            iconImageView.topAnchor.constraint(equalTo: topAnchor, constant: 63),
            
            // 文字标签约束
            textLabel.leadingAnchor.constraint(equalTo: iconImageView.trailingAnchor, constant: 13.6),
            textLabel.topAnchor.constraint(equalTo: iconImageView.topAnchor, constant: 6),
            
            // 版本号标签约束
            versionLabel.leadingAnchor.constraint(equalTo: textLabel.leadingAnchor),
            versionLabel.bottomAnchor.constraint(equalTo: iconImageView.bottomAnchor),
            
            // 激活按钮约束
            activeAppButton.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 15),
            activeAppButton.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -15),
            activeAppButton.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -30),
            activeAppButton.heightAnchor.constraint(equalToConstant: 34)
        ])
        
        // 按钮约束
        for (index, button) in buttons.enumerated() {
            let titleWidth = (button.title as NSString).size(withAttributes: [NSAttributedString.Key.font: button.font!]).width
            let iconWidth = button.image?.size.width ?? 0
            let spacing: CGFloat = 20.0
            let buttonWidth = titleWidth + spacing + iconWidth
            
            let buttonBackView = buttonBackviews[index]
            
            NSLayoutConstraint.activate([
                button.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 35),
                button.widthAnchor.constraint(equalToConstant: buttonWidth),
                button.heightAnchor.constraint(equalToConstant: 24),
                
                buttonBackView.widthAnchor.constraint(equalToConstant: 190),
                buttonBackView.heightAnchor.constraint(equalToConstant: 38),
                buttonBackView.centerXAnchor.constraint(equalTo: self.centerXAnchor),
                buttonBackView.centerYAnchor.constraint(equalTo: button.centerYAnchor),
            ])
            
            if index == 0 {
                button.topAnchor.constraint(equalTo: iconImageView.bottomAnchor, constant: 82.6).isActive = true
            } else {
                button.topAnchor.constraint(equalTo: buttons[index - 1].bottomAnchor, constant: 22).isActive = true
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
    
    @objc private func activeAppButtonClicked(_ sender: NSButton) {
        buttonBackviews[0].isHidden = true
        buttonBackviews[1].isHidden = true
        buttonBackviews[2].isHidden = true
        buttonBackviews[3].isHidden = true
        buttonBackviews[4].isHidden = true
        
        buttons.forEach { $0.isHidden = false }
        
        NotificationCenter.default.post(name: .activeAppClicked, object: nil)
    }
    
    @objc private func rightClickSettingClicked(_ sender: NSButton) {
        buttonBackviews[0].isHidden = !buttonBackviews[0].isHidden
        buttonBackviews[1].isHidden = true
        buttonBackviews[2].isHidden = true
        buttonBackviews[3].isHidden = true
        buttonBackviews[4].isHidden = true
        buttons.forEach { $0.isHidden = false }
        NotificationCenter.default.post(name: .rightClickSettingClicked, object: nil)
    }
    
    @objc private func preferencesClicked(_ sender: NSButton) {
        buttonBackviews[0].isHidden = true
        buttonBackviews[1].isHidden = !buttonBackviews[1].isHidden
        buttonBackviews[2].isHidden = true
        buttonBackviews[3].isHidden = true
        buttonBackviews[4].isHidden = true
        buttons.forEach { $0.isHidden = false }
        NotificationCenter.default.post(name: .preferencesClicked, object: nil)
    }
    
    @objc private func tutorialClicked(_ sender: NSButton) {
        buttonBackviews[0].isHidden = true
        buttonBackviews[1].isHidden = true
        buttonBackviews[2].isHidden = !buttonBackviews[2].isHidden
        buttonBackviews[3].isHidden = true
        buttonBackviews[4].isHidden = true
        buttons.forEach { $0.isHidden = false }
        NotificationCenter.default.post(name: .tutorialClicked, object: nil)
    }
    
    @objc private func moreAppsClicked(_ sender: NSButton) {
        buttonBackviews[0].isHidden = true
        buttonBackviews[1].isHidden = true
        buttonBackviews[2].isHidden = true
        buttonBackviews[3].isHidden = !buttonBackviews[3].isHidden
        buttonBackviews[4].isHidden = true
        buttons.forEach { $0.isHidden = false }
        NotificationCenter.default.post(name: .moreAppsClicked, object: nil)
    }
    
    @objc private func contactUsClicked(_ sender: NSButton) {
        buttonBackviews[0].isHidden = true
        buttonBackviews[1].isHidden = true
        buttonBackviews[2].isHidden = true
        buttonBackviews[3].isHidden = true
        buttonBackviews[4].isHidden = !buttonBackviews[4].isHidden
        buttons.forEach { $0.isHidden = false }
        NotificationCenter.default.post(name: .contactUsClicked, object: nil)
    }
    
    @objc private func showRightClickSettingView(notification: Notification) {
        guard buttons[0].state == .off else {return}
        buttons[0].state = .on
        self.rightClickSettingClicked(buttons[0])
    }
    
    @objc private func showPreferencesView(notification: Notification) {
        guard buttons[1].state == .off else {return}
        buttons[1].state = .on
        self.preferencesClicked(buttons[1])
    }
    
    private func createButton(iconName: String, title: String) -> NSButton {
        let button = NSButton()
        button.title = title
        button.font = NSFont.systemFont(ofSize: 15)
        button.alignment = .right
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor.clear.cgColor
        button.contentTintColor = NSColor.white
        
        if let icon = NSImage(named: iconName) {
            button.image = icon
            button.imagePosition = .imageLeft
            button.imageScaling = .scaleProportionallyUpOrDown
        }
        
        return button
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
}
