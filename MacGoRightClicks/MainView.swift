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
        label.font = NSFont.systemFont(ofSize: 16)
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
        label.font = NSFont.systemFont(ofSize: 8)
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
        button.font = NSFont.systemFont(ofSize: 12)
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
            NSColor(red: 0.065, green: 0.065, blue: 0.065, alpha: 1).cgColor,
            NSColor(red: 0.263, green: 0.263, blue: 0.263, alpha: 1).cgColor
        ]
        gradientLayer.startPoint = CGPoint(x: 0.5, y: 0)
        gradientLayer.endPoint = CGPoint(x: 0.5, y: 1)
        self.layer?.addSublayer(gradientLayer)
        
        addSubview(iconImageView)
        addSubview(textLabel)
        addSubview(versionLabel)
        
        // 创建按钮
        for i in 0..<buttonTitles.count {
            let button = createButton(iconName: buttonIcons[i], title: buttonTitles[i])
            buttons.append(button)
            addSubview(button)
            
            let backImageView = NSImageView(image: NSImage(named: "click_btn_nav_selected")!)
            backImageView.isHidden = true
            buttonBackviews.append(backImageView)
            addSubview(backImageView)
        }
        
        addSubview(activeAppButton)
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
            iconImageView.widthAnchor.constraint(equalToConstant: 42),
            iconImageView.heightAnchor.constraint(equalToConstant: 42),
            iconImageView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 7),
            iconImageView.topAnchor.constraint(equalTo: topAnchor, constant: 53),
            
            // 文字标签约束
            textLabel.leadingAnchor.constraint(equalTo: iconImageView.trailingAnchor, constant: 15),
            textLabel.centerYAnchor.constraint(equalTo: iconImageView.centerYAnchor),
            
            // 版本号标签约束
            versionLabel.leadingAnchor.constraint(equalTo: textLabel.leadingAnchor),
            versionLabel.bottomAnchor.constraint(equalTo: iconImageView.bottomAnchor),
            
            // 激活按钮约束
            activeAppButton.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 13),
            activeAppButton.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            activeAppButton.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -23),
            activeAppButton.heightAnchor.constraint(equalToConstant: 28)
        ])
        
        // 按钮约束
        for (index, button) in buttons.enumerated() {
            let titleWidth = (button.title as NSString).size(withAttributes: [NSAttributedString.Key.font: button.font!]).width
            let iconWidth = button.image?.size.width ?? 0
            let spacing: CGFloat = 17.0
            let buttonWidth = titleWidth + spacing + iconWidth
            
            let buttonBackView = buttonBackviews[index]
            
            NSLayoutConstraint.activate([
                button.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 30),
                button.widthAnchor.constraint(equalToConstant: buttonWidth),
                button.heightAnchor.constraint(equalToConstant: 20),
                
                buttonBackView.widthAnchor.constraint(equalToConstant: 162),
                buttonBackView.heightAnchor.constraint(equalToConstant: 27),
                buttonBackView.centerXAnchor.constraint(equalTo: self.centerXAnchor),
                buttonBackView.centerYAnchor.constraint(equalTo: button.centerYAnchor),
            ])
            
            if index == 0 {
                button.topAnchor.constraint(equalTo: iconImageView.bottomAnchor, constant: 68).isActive = true
            } else {
                button.topAnchor.constraint(equalTo: buttons[index - 1].bottomAnchor, constant: 15).isActive = true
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
    }
    
    @objc private func activeAppButtonClicked(_ sender: NSButton) {
        buttonBackviews[1].isHidden = true
        buttonBackviews[2].isHidden = true
        buttonBackviews[0].isHidden = true
        NotificationCenter.default.post(name: .activeAppClicked, object: nil)
    }
    
    @objc private func rightClickSettingClicked(_ sender: NSButton) {
        buttonBackviews[1].isHidden = true
        buttonBackviews[2].isHidden = true
        buttonBackviews[0].isHidden = !buttonBackviews[2].isHidden
        NotificationCenter.default.post(name: .rightClickSettingClicked, object: nil)
    }
    
    @objc private func preferencesClicked(_ sender: NSButton) {
        buttonBackviews[0].isHidden = true
        buttonBackviews[2].isHidden = true
        buttonBackviews[1].isHidden = !buttonBackviews[2].isHidden
        NotificationCenter.default.post(name: .preferencesClicked, object: nil)
    }
    
    @objc private func tutorialClicked(_ sender: NSButton) {
        buttonBackviews[0].isHidden = true
        buttonBackviews[1].isHidden = true
        buttonBackviews[2].isHidden = !buttonBackviews[2].isHidden
        NotificationCenter.default.post(name: .tutorialClicked, object: nil)
    }
    
    private func createButton(iconName: String, title: String) -> NSButton {
        let button = NSButton()
        button.title = title
        button.font = NSFont.systemFont(ofSize: 12)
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
}
