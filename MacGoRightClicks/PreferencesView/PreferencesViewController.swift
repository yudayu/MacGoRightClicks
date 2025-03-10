//
//  PreferencesViewController.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//


import Cocoa
import Combine

class PreferencesViewController: NSViewController {
    
    private var cancellables = Set<AnyCancellable>()
            
    // MARK: - UI Elements
    private lazy var topIcon: NSImageView = {
        let image = NSImage(named: "Icon")!
        let imageView = NSImageView(image: image)
        return imageView
    }()
    
    private lazy var titleLabel: NSTextField = {
        let label = NSTextField(labelWithString: "偏好设置")
        label.font = .systemFont(ofSize: 14, weight: .regular)
        return label
    }()
    
    private lazy var generalLabel: NSTextField = {
        let label = NSTextField(labelWithString: "常规")
        label.font = .systemFont(ofSize: 16, weight: .regular)
        return label
    }()
    
    private lazy var launchAtStartupCheckbox:NSButton = {
        let button = NSButton(checkboxWithTitle: "开机自动启动", target: self, action: #selector(launchAtStartupClicked(_:)))
        button.imagePosition = .imageLeft
        let font = NSFont.systemFont(ofSize: 12)
        let color = NSColor.black
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .right
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: paragraphStyle
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
        button.image = NSImage(named: "SwitchOff")
        button.alternateImage = NSImage(named: "SwitchOn")
        button.font = .systemFont(ofSize: 12)
        return button
    }()
    
    private lazy var enableContexMenuCheckbox:NSButton = {
        let button = NSButton(checkboxWithTitle: "启用右键菜单", target: self, action: #selector(enableContexMenuClicked(_:)))
        button.imagePosition = .imageLeft
        let font = NSFont.systemFont(ofSize: 12)
        let color = NSColor.black
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .right
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: paragraphStyle
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
        button.image = NSImage(named: "SwitchOff")
        button.alternateImage = NSImage(named: "SwitchOn")
        button.font = .systemFont(ofSize: 12)
        return button
    }()
    
    private lazy var showMenuBarIconCheckbox:NSButton = {
        let button = NSButton(checkboxWithTitle: "显示菜单栏图标", target: self, action: #selector(showMenuBarIconClicked(_:)))
        button.imagePosition = .imageLeft
        let font = NSFont.systemFont(ofSize: 12)
        let color = NSColor.black
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .right
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: paragraphStyle
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
        button.image = NSImage(named: "SwitchOff")
        button.alternateImage = NSImage(named: "SwitchOn")
        button.font = .systemFont(ofSize: 12)
        return button
    }()
    
    private lazy var autoCheckUpdateCheckbox:NSButton = {
        let button = NSButton(checkboxWithTitle: "自动检查更新", target: self, action: #selector(autoCheckUpdateClicked(_:)))
        button.imagePosition = .imageLeft
        let font = NSFont.systemFont(ofSize: 12)
        let color = NSColor.black
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .right
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: paragraphStyle
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
        button.image = NSImage(named: "SwitchOff")
        button.alternateImage = NSImage(named: "SwitchOn")
        button.font = .systemFont(ofSize: 12)
        return button
    }()
    
    private lazy var languageLabel: NSTextField = {
        let label = NSTextField(labelWithString: "语言")
        label.font = .systemFont(ofSize: 16)
        return label
    }()
    
    private lazy var languagePopup: NSPopUpButton = {
        let popup = NSPopUpButton()
        popup.addItems(withTitles: ["简体中文", "English"])
        popup.font = .systemFont(ofSize: 12)
        return popup
    }()
    
    private lazy var cloudLabel: NSTextField = {
        let label = NSTextField(labelWithString: "在iCloud、One Drive文件夹中显示菜单")
        label.font = .systemFont(ofSize: 16.8)
        return label
    }()
    
    private lazy var permissionLabel: NSTextField = {
        let label = NSTextField(labelWithString: "开启/关闭")
        label.font = .systemFont(ofSize: 12)
        return label
    }()
    
    private lazy var accessibilityButton: NSButton = {
        let button = NSButton(title: "已授权辅助功能权限", target: self, action: #selector(accessibilityClicked(_:)))
        button.font = .systemFont(ofSize: 12)
        return button
    }()
    
    private lazy var automationButton: NSButton = {
        let button = NSButton(title: "授权自动化权限", target: self, action: #selector(automationClicked(_:)))
        button.font = .systemFont(ofSize: 12)
        return button
    }()
    
    private lazy var howToLabel: NSTextField = {
        let label = NSTextField(labelWithString: "权限")
        label.font = .systemFont(ofSize: 16)
        return label
    }()
    
    private lazy var descriptionLabel: NSTextField = {
        let label = NSTextField(labelWithString: "如果第一次启动用户拒绝授权，导致功能无法使用；因此可能需要手动设置权限")
        label.font = .systemFont(ofSize: 12)
        return label
    }()
    
    private lazy var howToButton: NSButton = {
        let button = NSButton(title: "点击查看如何设置权限", target: self, action: #selector(automationClicked(_:)))
        button.font = .systemFont(ofSize: 12)
        button.isBordered = false
        let color = NSColor.red
        let attributes: [NSAttributedString.Key: Any] = [
            .font: button.font!,
            .foregroundColor: color,
            .underlineStyle: NSUnderlineStyle.single.rawValue,
            .baselineOffset: 4
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
        
        return button
    }()
    
    // 添加IAP相关UI元素
    private lazy var upgradeLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("Upgrade", comment: "Upgrade section title"))
        label.font = .systemFont(ofSize: 16, weight: .regular)
        return label
    }()
    
    private lazy var upgradeButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("Upgrade to Premium", comment: "Upgrade button title"), target: self, action: #selector(upgradeButtonClicked(_:)))
        button.bezelStyle = .rounded
        button.font = .systemFont(ofSize: 12)
        return button
    }()
    
    private lazy var restorePurchasesButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("Restore Purchases", comment: "Restore purchases button title"), target: self, action: #selector(restorePurchasesButtonClicked(_:)))
        button.bezelStyle = .rounded
        button.font = .systemFont(ofSize: 12)
        return button
    }()
    
    private lazy var premiumStatusLabel: NSTextField = {
        let label = NSTextField(labelWithString: "")
        label.font = .systemFont(ofSize: 12)
        label.textColor = .secondaryLabelColor
        label.isEditable = false
        label.isBordered = false
        label.backgroundColor = .clear
        return label
    }()
    
    // MARK: - View Lifecycle
    override func loadView() {
        self.view = PreferencesView(frame: NSRect(x: 0, y: 0, width: 558, height: 660))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        
        // 设置复选框初始状态
        launchAtStartupCheckbox.state = LaunchAtStartupManager.shared.isEnabled ? .on : .off
        showMenuBarIconCheckbox.state = StatusBarManager.shared.isEnabled ? .on : .off
        enableContexMenuCheckbox.state = LaunchAtStartupManager.shared.isContexMenuEnabled ? .on : .off
        autoCheckUpdateCheckbox.state = UserDefaults.standard.bool(forKey: "autoUpdate") ? .on : .off
        
        NotificationCenter.default.addObserver(self, selector: #selector(updateCheckbox), name: .contexMunuEnable, object: nil)
        
        // 添加IAP相关UI元素
        setupIAPUI()
        
        // 更新高级功能状态
        updatePremiumStatus()
        
        // 监听IAP相关通知
        setupIAPNotifications()
    }
    
    @objc func updateCheckbox() {
            //let isEnabled = UserDefaults.standard.bool(forKey: UserDefaultsKeys.contexMenuEnable)
            enableContexMenuCheckbox.state = LaunchAtStartupManager.shared.isContexMenuEnabled ? .on : .off
        }
    
    // MARK: - Private Methods
    private func setupUI() {
        // Add subviews
        [topIcon, titleLabel, generalLabel, launchAtStartupCheckbox, enableContexMenuCheckbox, showMenuBarIconCheckbox,
         autoCheckUpdateCheckbox, languageLabel, languagePopup, cloudLabel,
         permissionLabel, accessibilityButton, automationButton, howToLabel, descriptionLabel, howToButton,].forEach {
            view.addSubview($0)
            $0.translatesAutoresizingMaskIntoConstraints = false
        }
        
        let launchTitleWidth = (launchAtStartupCheckbox.title as NSString).size(withAttributes: [NSAttributedString.Key.font: launchAtStartupCheckbox.font!]).width
        let iconWidth = launchAtStartupCheckbox.image?.size.width ?? 0
        let spacing: CGFloat = 6.8
        let launchButtonWidth = launchTitleWidth + spacing + iconWidth
        
        let showMenuTitleWidth = (showMenuBarIconCheckbox.title as NSString).size(withAttributes: [NSAttributedString.Key.font: showMenuBarIconCheckbox.font!]).width
        let showMenuButtonWidth = showMenuTitleWidth + spacing + iconWidth
        
        let showContexMenuTitleWidth = (enableContexMenuCheckbox.title as NSString).size(withAttributes: [NSAttributedString.Key.font: enableContexMenuCheckbox.font!]).width
        let showContexMenuButtonWidth = showContexMenuTitleWidth + spacing + iconWidth
        
        
        let autoCheckUpdateTitleWidth = (autoCheckUpdateCheckbox.title as NSString).size(withAttributes: [NSAttributedString.Key.font: autoCheckUpdateCheckbox.font!]).width
        let autoCheckUpdateButtonWidth = autoCheckUpdateTitleWidth + spacing + iconWidth
        
        NSLayoutConstraint.activate([
            // 标题
            topIcon.widthAnchor.constraint(equalToConstant:20),
            topIcon.heightAnchor.constraint(equalToConstant: 20),
            topIcon.topAnchor.constraint(equalTo: view.topAnchor, constant: 18),
            topIcon.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 21),
            
            titleLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 18),
            titleLabel.leadingAnchor.constraint(equalTo: topIcon.trailingAnchor, constant: 8),
            
            // 常规设置
            generalLabel.widthAnchor.constraint(equalToConstant:32),
            generalLabel.heightAnchor.constraint(equalToConstant: 22),
            generalLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 86),
            generalLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 86),
            
            // 复选框组
            launchAtStartupCheckbox.widthAnchor.constraint(equalToConstant: launchButtonWidth),
            launchAtStartupCheckbox.topAnchor.constraint(equalTo: generalLabel.bottomAnchor, constant: 18),
            launchAtStartupCheckbox.leadingAnchor.constraint(equalTo: generalLabel.leadingAnchor, constant: 0),
            
            showMenuBarIconCheckbox.widthAnchor.constraint(equalToConstant: showMenuButtonWidth),
            showMenuBarIconCheckbox.topAnchor.constraint(equalTo: launchAtStartupCheckbox.bottomAnchor, constant: 17),
            showMenuBarIconCheckbox.leadingAnchor.constraint(equalTo: generalLabel.leadingAnchor, constant: 0),
            
            enableContexMenuCheckbox.widthAnchor.constraint(equalToConstant: showContexMenuButtonWidth),
            enableContexMenuCheckbox.topAnchor.constraint(equalTo: showMenuBarIconCheckbox.bottomAnchor, constant: 17),
            enableContexMenuCheckbox.leadingAnchor.constraint(equalTo: generalLabel.leadingAnchor, constant: 0),
            
            autoCheckUpdateCheckbox.widthAnchor.constraint(equalToConstant: autoCheckUpdateButtonWidth),
            autoCheckUpdateCheckbox.topAnchor.constraint(equalTo: enableContexMenuCheckbox.bottomAnchor, constant: 17),
            autoCheckUpdateCheckbox.leadingAnchor.constraint(equalTo: enableContexMenuCheckbox.leadingAnchor,constant: 0),
            
            // 语言设置
            languageLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 259),
            languageLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 86),
            
            languagePopup.topAnchor.constraint(equalTo: languageLabel.bottomAnchor, constant: 8.2),
            languagePopup.leadingAnchor.constraint(equalTo: languageLabel.leadingAnchor, constant: 0),
            languagePopup.widthAnchor.constraint(equalToConstant: 124),
            
            // 云存储设置
            cloudLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 361),
            cloudLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 86),
            
            // 权限设置
            permissionLabel.topAnchor.constraint(equalTo: cloudLabel.bottomAnchor, constant: 13),
            permissionLabel.leadingAnchor.constraint(equalTo: cloudLabel.leadingAnchor, constant: 0),
            
            // 权限按钮
            accessibilityButton.topAnchor.constraint(equalTo: permissionLabel.bottomAnchor, constant: 11),
            accessibilityButton.leadingAnchor.constraint(equalTo: permissionLabel.leadingAnchor, constant: 0),
            accessibilityButton.widthAnchor.constraint(equalToConstant: 130),
            accessibilityButton.heightAnchor.constraint(equalToConstant: 18),
            
            automationButton.topAnchor.constraint(equalTo: permissionLabel.bottomAnchor, constant: 11),
            automationButton.leadingAnchor.constraint(equalTo: accessibilityButton.trailingAnchor, constant: 20),
            automationButton.widthAnchor.constraint(equalToConstant: 130),
            automationButton.heightAnchor.constraint(equalToConstant: 18),
            
            howToLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 498),
            howToLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 86),
            
            descriptionLabel.topAnchor.constraint(equalTo: howToLabel.bottomAnchor, constant: 16),
            descriptionLabel.leadingAnchor.constraint(equalTo: howToLabel.leadingAnchor, constant: 0),
            
            howToButton.topAnchor.constraint(equalTo: descriptionLabel.bottomAnchor, constant: 10),
            howToButton.leadingAnchor.constraint(equalTo: descriptionLabel.leadingAnchor, constant: 0),
        ])
        
        // 设置按钮样式
        [accessibilityButton, automationButton].forEach { button in
            button.bezelStyle = .rounded
            button.setButtonType(.momentaryPushIn)
        }
    }
    
    // MARK: - Actions
    @objc private func launchAtStartupClicked(_ sender: NSButton) {
        LaunchAtStartupManager.shared.setLaunchAtStartup(enabled: sender.state == .on)
    }
    
    @objc private func showMenuBarIconClicked(_ sender: NSButton) {
        StatusBarManager.shared.isEnabled = (sender.state == .on)
    }
    
    //enableContexMenuClicked
    @objc private func enableContexMenuClicked(_ sender: NSButton) {
        LaunchAtStartupManager.shared.setContexMenuEnable(sender.state == .on)
    }

    @objc private func autoCheckUpdateClicked(_ sender: NSButton) {
        UserDefaults.standard.set(sender.state == .on ? true : false, forKey: "autoUpdate")
    }
    
    @objc private func accessibilityClicked(_ sender: NSButton) {
        // 处理权限按钮点击事件
        RightClickMenuKit.openAccessibilitySettings()
    }
    
    @objc private func automationClicked(_ sender: NSButton) {
        // 处理权限按钮点击事件
        RightClickMenuKit.showExtensionPreferences()
    }
    
    // MARK: - IAP相关方法
    
    /// 设置IAP相关UI
    private func setupIAPUI() {
        // 添加IAP相关UI元素到视图
        view.addSubview(upgradeLabel)
        view.addSubview(upgradeButton)
        view.addSubview(restorePurchasesButton)
        view.addSubview(premiumStatusLabel)
        
        // 设置约束
        upgradeLabel.translatesAutoresizingMaskIntoConstraints = false
        upgradeButton.translatesAutoresizingMaskIntoConstraints = false
        restorePurchasesButton.translatesAutoresizingMaskIntoConstraints = false
        premiumStatusLabel.translatesAutoresizingMaskIntoConstraints = false
        
        // 这里需要根据您的UI布局添加适当的约束
        // 以下是一个示例，您可能需要根据实际情况进行调整
        NSLayoutConstraint.activate([
            // 升级标签
            upgradeLabel.topAnchor.constraint(equalTo: /* 上一个元素的底部 */ view.topAnchor, constant: 300),
            upgradeLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            
            // 升级按钮
            upgradeButton.topAnchor.constraint(equalTo: upgradeLabel.bottomAnchor, constant: 10),
            upgradeButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            
            // 恢复购买按钮
            restorePurchasesButton.topAnchor.constraint(equalTo: upgradeButton.bottomAnchor, constant: 10),
            restorePurchasesButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            
            // 高级功能状态标签
            premiumStatusLabel.topAnchor.constraint(equalTo: restorePurchasesButton.bottomAnchor, constant: 10),
            premiumStatusLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            premiumStatusLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20)
        ])
    }
    
    /// 设置IAP相关通知
    private func setupIAPNotifications() {
        // 监听高级功能解锁通知
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(premiumFeaturesUnlocked),
            name: Notification.Name("PremiumFeaturesUnlocked"),
            object: nil
        )
    }
    
    /// 更新高级功能状态
    private func updatePremiumStatus() {
        if IAPHelper.shared.hasPremiumAccess() {
            // 用户已购买高级功能
            if IAPHelper.shared.hasLifetimeAccess() {
                premiumStatusLabel.stringValue = NSLocalizedString("You have lifetime access to all premium features.", comment: "Lifetime access status")
            } else if IAPHelper.shared.hasValidSubscription() {
                premiumStatusLabel.stringValue = NSLocalizedString("You have an active subscription to all premium features.", comment: "Subscription status")
            }
            
            // 禁用升级按钮
            upgradeButton.isEnabled = false
            upgradeButton.title = NSLocalizedString("Premium Access", comment: "Premium access button title")
        } else {
            // 用户未购买高级功能
            premiumStatusLabel.stringValue = NSLocalizedString("Upgrade to unlock all premium features.", comment: "No premium access status")
            
            // 启用升级按钮
            upgradeButton.isEnabled = true
            upgradeButton.title = NSLocalizedString("Upgrade to Premium", comment: "Upgrade button title")
        }
    }
    
    /// 升级按钮点击事件
    @objc private func upgradeButtonClicked(_ sender: NSButton) {
        // 显示IAP窗口
        IAPHelper.shared.showIAPWindow()
    }
    
    /// 恢复购买按钮点击事件
    @objc private func restorePurchasesButtonClicked(_ sender: NSButton) {
        // 恢复购买
        IAPHelper.shared.restorePurchases { [weak self] success in
            guard let self = self else { return }
            
            if success {
                // 恢复成功
                self.updatePremiumStatus()
            } else {
                // 恢复失败
                let alert = NSAlert()
                alert.messageText = NSLocalizedString("Restore Failed", comment: "Restore failed title")
                alert.informativeText = NSLocalizedString("Failed to restore purchases. Please try again later.", comment: "Restore failed message")
                alert.addButton(withTitle: NSLocalizedString("OK", comment: "OK button"))
                alert.beginSheetModal(for: self.view.window!) { _ in }
            }
        }
    }
    
    /// 高级功能解锁通知处理
    @objc private func premiumFeaturesUnlocked() {
        // 更新高级功能状态
        updatePremiumStatus()
    }
}
