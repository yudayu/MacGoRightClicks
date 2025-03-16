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
        let label = NSTextField(labelWithString:  NSLocalizedString("偏好设置",comment: "") )
        label.font = .systemFont(ofSize: 14, weight: .regular)
        return label
    }()
    
    private lazy var generalLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("常规",comment: ""))
        label.font = .systemFont(ofSize: 16, weight: .regular)
        return label
    }()
    
    private lazy var launchAtStartupCheckbox:NSButton = {
        let button = NSButton(checkboxWithTitle:  NSLocalizedString("开机自动启动", comment: ""), target: self, action: #selector(launchAtStartupClicked(_:)))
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
        let button = NSButton(checkboxWithTitle: NSLocalizedString("启用右键菜单",comment: ""), target: self, action: #selector(enableContexMenuClicked(_:)))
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
        let button = NSButton(checkboxWithTitle: NSLocalizedString("显示菜单栏图标",comment: ""), target: self, action: #selector(showMenuBarIconClicked(_:)))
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
        let button = NSButton(checkboxWithTitle: NSLocalizedString("自动检查更新",comment: ""), target: self, action: #selector(autoCheckUpdateClicked(_:)))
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
        let label = NSTextField(labelWithString: NSLocalizedString("语言", comment: ""))
        label.font = .systemFont(ofSize: 16)
        return label
    }()
    
    // 添加语言代码和显示名称的映射
    private let languageMapping: [(code: String, name: String)] = [
        ("zh-Hans", "简体中文"),
        ("zh-Hant", "繁體中文"),
        ("en", "English"),
        ("ar", "العربية"),
        ("de", "Deutsch"),
        ("es", "Español"),
        ("fr", "Français"),
        ("hi", "हिन्दी"),
        ("id", "Bahasa Indonesia"),
        ("it", "Italiano"),
        ("ja", "日本語"),
        ("ko", "한국어"),
        ("nl", "Nederlands"),
        ("pt", "Português"),
        ("ru", "Русский"),
        ("ta", "தமிழ்"),
        ("tr", "Türkçe")
    ]

    private lazy var languagePopup: NSPopUpButton = {
        let popup = NSPopUpButton()
        // 添加所有支持的语言
        popup.addItems(withTitles: languageMapping.map { $0.name })
        popup.font = .systemFont(ofSize: 12)
        popup.target = self
        popup.action = #selector(languageChanged(_:))
        return popup
    }()
    
    private lazy var cloudLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("在iCloud、One Drive文件夹中显示菜单", comment: ""))
        label.font = .systemFont(ofSize: 16.8)
        return label
    }()
    
    private lazy var permissionLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("开启/关闭", comment: ""))
        label.font = .systemFont(ofSize: 12)
        return label
    }()
    
    private lazy var accessibilityButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("已授权辅助功能权限", comment: ""), target: self, action: #selector(accessibilityClicked(_:)))
        button.font = .systemFont(ofSize: 12)
        return button
    }()
    
    private lazy var automationButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("授权自动化权限", comment: ""), target: self, action: #selector(automationClicked(_:)))
        button.font = .systemFont(ofSize: 12)
        return button
    }()
    
    private lazy var howToLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("权限", comment: ""))
        label.font = .systemFont(ofSize: 16)
        return label
    }()
    
    private lazy var descriptionLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("如果第一次启动用户拒绝授权，导致功能无法使用；因此可能需要手动设置权限", comment: ""))
        label.font = .systemFont(ofSize: 12)
        return label
    }()
    
    private lazy var howToButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("点击查看如何设置权限", comment: ""), target: self, action: #selector(automationClicked(_:)))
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
        
        // 设置语言选择器的初始值
        setupInitialLanguage()
        
        // 添加IAP相关UI元素
//        setupIAPUI()
    }
    
    @objc func updateCheckbox() {
            //let isEnabled = UserDefaults.standard.bool(forKey: UserDefaultsKeys.contexMenuEnable)
            enableContexMenuCheckbox.state = LaunchAtStartupManager.shared.isContexMenuEnabled ? .on : .off
        }
    
    private func setupInitialLanguage() {
        // 获取当前语言设置
        let currentLanguage: String
    
        // 首先检查用户是否已经设置了语言偏好
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           let languages = sharedDefaults.array(forKey: "AppleLanguages") as? [String],
           let userLanguage = languages.first {  // 修改这里，从数组中获取第一个语言
            currentLanguage = userLanguage
        } else {
            // 如果用户没有设置，则使用系统语言
            if #available(macOS 13, *) {
                currentLanguage = Locale.current.language.languageCode?.identifier ?? "en"
            } else {
                // 对于旧版本，使用 Locale.preferredLanguages
                currentLanguage = Locale.preferredLanguages.first?.components(separatedBy: "-").first ?? "en"
            }
        }
        
        // 查找匹配的语言并设置选择器
        if let index = languageMapping.firstIndex(where: { language in
            if currentLanguage.contains("-") {
                // 对于带地区的语言代码（如 zh-Hans），直接比较
                return language.code == currentLanguage
            } else {
                // 对于不带地区的语言代码（如 zh），比较主要语言部分
                return language.code.starts(with: currentLanguage)
            }
        }) {
            languagePopup.selectItem(at: index)
        } else {
            // 如果没有找到匹配的语言，默认使用英语
            if let englishIndex = languageMapping.firstIndex(where: { $0.code == "en" }) {
                languagePopup.selectItem(at: englishIndex)
            }
        }
    }

    @objc private func languageChanged(_ sender: NSPopUpButton) {
        let selectedLanguage = languageMapping[sender.indexOfSelectedItem].code
    
        // 语言设置必须是数组
        let languageSettings = [selectedLanguage]
        
        // 保存到标准 UserDefaults
        UserDefaults.standard.set(languageSettings, forKey: "AppleLanguages")
        UserDefaults.standard.synchronize()
        
        // 保存语言设置到共享的 App Group
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(languageSettings, forKey: "AppleLanguages")
            // 重要：单独保存用户选择的语言，这样 Finder Sync 可以直接使用
            sharedDefaults.set(selectedLanguage, forKey: "selectedLanguage")
            sharedDefaults.synchronize()
            
            // 通知 Finder Sync Extension 更新语言
            DistributedNotificationCenter.default().postNotificationName(
                .languageChanged,
                object: nil,
                userInfo: nil,  // 不需要传递语言信息，Finder Sync 会从 UserDefaults 读取
                deliverImmediately: true
            )
        }
        
        // 显示重启提示对话框
        let alert = NSAlert()
        alert.messageText = NSLocalizedString("需要重启应用", comment: "")
        alert.informativeText = NSLocalizedString("语言设置已更改，请重启应用以使更改生效。", comment: "")
        alert.alertStyle = .informational
        alert.addButton(withTitle: NSLocalizedString("现在重启", comment: ""))
        alert.addButton(withTitle: NSLocalizedString("稍后重启", comment: ""))
        
        alert.beginSheetModal(for: self.view.window!) { response in
            if response == .alertFirstButtonReturn {
                // 重启应用
                DispatchQueue.main.async {
                    // 保存当前应用的 bundleIdentifier
                    guard let bundleIdentifier = Bundle.main.bundleIdentifier else { return }
                    
                    // 获取应用的路径
                    guard let appURL = NSRunningApplication.current.bundleURL else { return }
                    
                    // 创建一个新的进程来启动应用
                    let configuration = NSWorkspace.OpenConfiguration()
                    configuration.createsNewApplicationInstance = true // 创建新实例
                    
                    // 启动新的应用实例
                    NSWorkspace.shared.openApplication(at: appURL, 
                                                    configuration: configuration) { (app, error) in
                        if let error = error {
                            print("Failed to launch new instance: \(error)")
                            return
                        }
                        
                        // 等待新实例启动后再终止当前实例
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                            NSApplication.shared.terminate(nil)
                        }
                    }
                }
            }
        }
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
    
    deinit {
        NSLog("PreferencesViewController deinit")
    }
}
