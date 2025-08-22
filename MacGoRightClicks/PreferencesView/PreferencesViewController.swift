//
//  PreferencesViewController.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//


import Cocoa
import Combine
import UserNotifications
import FinderSync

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
//        label.textColor = .black
        return label
    }()
    
    private lazy var generalLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("常规",comment: ""))
        label.font = .systemFont(ofSize: 16, weight: .regular)
//        label.textColor = .black
        return label
    }()
    
    private lazy var launchAtStartupCheckbox:NSButton = {
        let button = NSButton(checkboxWithTitle:  NSLocalizedString("开机自动启动", comment: ""), target: self, action: #selector(launchAtStartupClicked(_:)))
        button.imagePosition = .imageLeft
        let font = NSFont.systemFont(ofSize: 12, weight: .medium)
//        let color = NSColor.black
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .right
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
//            .foregroundColor: color,
            .paragraphStyle: paragraphStyle
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
//        button.image = NSImage(named: "SwitchOff")
//        button.alternateImage = NSImage(named: "SwitchOn")
        button.font = .systemFont(ofSize: 12, weight: .medium)
        return button
    }()
    
    private lazy var enableContexMenuCheckbox:NSButton = {
        let button = NSButton(checkboxWithTitle: NSLocalizedString("启用右键菜单",comment: ""), target: self, action: #selector(enableContexMenuClicked(_:)))
        button.imagePosition = .imageLeft
        let font = NSFont.systemFont(ofSize: 12, weight: .medium)
//        let color = NSColor.black
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .right
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
//            .foregroundColor: color,
            .paragraphStyle: paragraphStyle
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
//        button.image = NSImage(named: "SwitchOff")
//        button.alternateImage = NSImage(named: "SwitchOn")
        button.font = .systemFont(ofSize: 12, weight: .medium)
        return button
    }()
    
    private lazy var showMenuBarIconCheckbox:NSButton = {
        let button = NSButton(checkboxWithTitle: NSLocalizedString("显示菜单栏图标",comment: ""), target: self, action: #selector(showMenuBarIconClicked(_:)))
        button.imagePosition = .imageLeft
        let font = NSFont.systemFont(ofSize: 12, weight: .medium)
//        let color = NSColor.black
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .right
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
//            .foregroundColor: color,
            .paragraphStyle: paragraphStyle
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
//        button.image = NSImage(named: "SwitchOff")
//        button.alternateImage = NSImage(named: "SwitchOn")
        button.font = .systemFont(ofSize: 12, weight: .medium)
        return button
    }()
    
    private lazy var autoCheckUpdateCheckbox:NSButton = {
        let button = NSButton(checkboxWithTitle: NSLocalizedString("自动检查更新",comment: ""), target: self, action: #selector(autoCheckUpdateClicked(_:)))
        button.imagePosition = .imageLeft
        let font = NSFont.systemFont(ofSize: 12, weight: .medium)
//        let color = NSColor.black
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .right
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
//            .foregroundColor: color,
            .paragraphStyle: paragraphStyle
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
//        button.image = NSImage(named: "SwitchOff")
//        button.alternateImage = NSImage(named: "SwitchOn")
        button.font = .systemFont(ofSize: 12, weight: .medium)
        return button
    }()
    
    private lazy var languageLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("语言", comment: ""))
        label.font = .systemFont(ofSize: 16)
//        label.textColor = .black
        return label
    }()
    
    // 添加语言代码和显示名称的映射
    private let languageMapping: [(code: String, name: String)] = [
        ("zh-Hans", "简体中文"),
        ("zh-Hant", "繁體中文"),
        ("en", "English"),
        ("ja", "日本語"),
        ("ko", "한국어"),
        ("fr", "Français"),
        ("ar", "العربية"),
        ("de", "Deutsch"),
        ("es", "Español"),
        ("hi", "हिन्दी"),
        ("id", "Bahasa Indonesia"),
        ("it", "Italiano"),
        ("nl", "Nederlands"),
        ("pt", "Português"),
        ("ru", "Русский"),
        ("ta", "தமிழ்"),
        ("tr", "Türkçe")
    ]

    private lazy var languagePopup: NSPopUpButton = {
        let popup = NSPopUpButton()
        // 添加"操作系统设置"选项作为第一项
        popup.addItem(withTitle: NSLocalizedString("操作系统设置", comment: "Language setting to follow system language"))
        // 添加所有支持的语言
        popup.addItems(withTitles: languageMapping.map { $0.name })
        
        popup.wantsLayer = true
        popup.layer?.backgroundColor = NSColor.white.cgColor
        popup.layer?.cornerRadius = 4
        popup.isBordered = false
        
        popup.font = .systemFont(ofSize: 12, weight: .medium)
        popup.contentTintColor = .black
        popup.target = self
        popup.action = #selector(languageChanged(_:))
        return popup
    }()
    
    private lazy var cloudLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("在iCloud、One Drive文件夹中显示菜单", comment: ""))
        label.font = .systemFont(ofSize: 16.8)
//        label.textColor = .black
        return label
    }()
    
    private lazy var permissionLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("开启/关闭", comment: ""))
        label.font = .systemFont(ofSize: 12, weight: .medium)
        return label
    }()
    
    private lazy var accessibilityButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("已授权辅助功能权限", comment: ""), target: self, action: #selector(accessibilityClicked(_:)))
        button.font = .systemFont(ofSize: 12, weight: .medium)
//        button.contentTintColor = .black
        return button
    }()
    
    private lazy var automationButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("授权自动化权限", comment: ""), target: self, action: #selector(automationClicked(_:)))
        button.font = .systemFont(ofSize: 12, weight: .medium)
//        button.contentTintColor = .black
        return button
    }()
    
    private lazy var enableFinderSynButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("授权访达扩展", comment: ""), target: self, action: #selector(enableFinderSyncClicked(_:)))
        button.bezelStyle = .regularSquare
        button.isBordered = false
        button.font = .systemFont(ofSize: 12, weight: .medium)
        button.contentTintColor = .black
        
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor.white.cgColor
        button.layer?.cornerRadius = 4
    
        return button
    }()
    
    private lazy var authFolderButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("授权文件夹权限", comment: ""), target: self, action: #selector(authFolderClicked(_:)))
        button.bezelStyle = .regularSquare
        button.isBordered = false
        button.font = .systemFont(ofSize: 12, weight: .medium)
        button.contentTintColor = .black
        
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor.white.cgColor
        button.layer?.cornerRadius = 4
    
        return button
    }()
    
    private lazy var grantFullDiskAccessButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("授权完全磁盘访问权限", comment: ""), target: self, action: #selector(grantFullDiskAccessClicked(_:)))
        button.bezelStyle = .regularSquare
        button.isBordered = false
        button.font = .systemFont(ofSize: 12, weight: .medium)
        button.contentTintColor = .black
        
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor.white.cgColor
        button.layer?.cornerRadius = 4
        
        return button
    }()
    
    private lazy var permissionsLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("权限", comment: ""))
        label.font = .systemFont(ofSize: 16)
//        label.textColor = .black
        return label
    }()
    
    private lazy var descriptionLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("为了更好的使用右键功能，需要授权以下权限", comment: ""))
        label.font = .systemFont(ofSize: 12, weight: .medium)
//        label.textColor = .black
        return label
    }()
    
    private lazy var howToButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("点击查看如何设置权限", comment: ""), target: self, action: #selector(automationClicked(_:)))
        button.font = .systemFont(ofSize: 12, weight: .medium)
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
        self.view = PreferencesView(frame: NSRect(x: 0, y: 0, width: 542, height: 604))
    }
    
    override func viewDidAppear() {
        super.viewDidAppear()
        AppDelegate().showFinderSyncUnresponsiveAlert()
        triggerFullDiskAccessPrompt()
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        
        // 请求通知权限
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert]) { granted, error in
            if let error = error {
                print("通知权限请求错误: \(error)")
            }
        }
        
        // 设置复选框初始状态
        launchAtStartupCheckbox.state = LaunchAtStartupManager.shared.isEnabled ? .on : .off
        showMenuBarIconCheckbox.state = StatusBarManager.shared.isEnabled ? .on : .off
        enableContexMenuCheckbox.state = LaunchAtStartupManager.shared.isContexMenuEnabled ? .on : .off
        autoCheckUpdateCheckbox.state = UserDefaults.standard.bool(forKey: "autoUpdate") ? .on : .off
        
        NotificationCenter.default.addObserver(self, selector: #selector(updateCheckbox), name: .contexMunuEnable, object: nil)
        
        // 设置语言选择器的初始值
        setupLanguageSelection()
        
        // 添加IAP相关UI元素
//        setupIAPUI()
    }
    
    @objc func updateCheckbox() {
            //let isEnabled = UserDefaults.standard.bool(forKey: UserDefaultsKeys.contexMenuEnable)
            enableContexMenuCheckbox.state = LaunchAtStartupManager.shared.isContexMenuEnabled ? .on : .off
        }
    
    var popSelected: Int = 0
    private func setupLanguageSelection() {
        // 检查是否有用户设置的语言
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           let userLanguage = sharedDefaults.string(forKey: "selectedLanguage"){
            // 用户设置了特定语言
            if let index = languageMapping.firstIndex(where: { $0.code == userLanguage }) {
                languagePopup.selectItem(at: index + 1) // +1 因为第一项是"操作系统设置"
                popSelected = index + 1
            }
        } else {
            // 用户使用系统设置
            languagePopup.selectItem(at: 0)
            popSelected = 0
        }
    }

    @objc private func languageChanged(_ sender: NSPopUpButton) {
        let selectedIndex = sender.indexOfSelectedItem
        
        if selectedIndex == popSelected {
            return
        }
        
        if selectedIndex == 0 {
            // 选择了"操作系统设置"选项
            // 获取系统当前语言（而不是应用当前语言）
            let systemLanguage = getSystemLanguage()
            
            UserDefaults.standard.removeObject(forKey: "AppleLanguages")
            UserDefaults.standard.synchronize()
            
            // 如果有App Group，也更新共享设置
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                sharedDefaults.removeObject(forKey: "selectedLanguage")
                sharedDefaults.synchronize()
                
                // 通知Finder Sync Extension更新语言
                DistributedNotificationCenter.default().postNotificationName(
                    .languageChanged,
                    object: nil,
                    userInfo: nil,
                    deliverImmediately: true
                )
            }
            
            // 获取当前使用的特定语言
            let currentSpecificLangIndex = popSelected - 1
            if currentSpecificLangIndex >= 0 && currentSpecificLangIndex < languageMapping.count {
                let currentSpecificLang = languageMapping[currentSpecificLangIndex].code
                let specificLangCode = currentSpecificLang.components(separatedBy: "-").first ?? currentSpecificLang
                
                // 当前特定语言与系统语言相同时，不需要重启
                if specificLangCode == systemLanguage {
                    // 更新选中状态但不提示重启
                    popSelected = selectedIndex
//                    applyLanguageChangeWithoutRestart()
                    return
                }
            }
            
            // 需要重启
            showRestartAlert()
        } else {
            // 选择了特定语言
            let adjustedIndex = selectedIndex - 1 // 因为第一项是"操作系统设置"
            let selectedLanguage = languageMapping[adjustedIndex]
            
            // 当前选择的是系统语言且系统语言与所选特定语言相同，不需要重启
            if popSelected == 0 {
                let systemLanguage = getSystemLanguage()
                let specificLangCode = selectedLanguage.code.components(separatedBy: "-").first ?? selectedLanguage.code
                
                if specificLangCode == systemLanguage {
                    // 设置语言但不重启
                    let languageSettings = [selectedLanguage.code]
                    UserDefaults.standard.set(languageSettings, forKey: "AppleLanguages")
                    UserDefaults.standard.synchronize()
                    
                    if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                        sharedDefaults.set(selectedLanguage.code, forKey: "selectedLanguage")
                        sharedDefaults.synchronize()
                        
                        DistributedNotificationCenter.default().postNotificationName(
                            .languageChanged,
                            object: nil,
                            userInfo: nil,
                            deliverImmediately: true
                        )
                    }
                    
                    // 更新选中状态但不提示重启
                    popSelected = selectedIndex
//                    applyLanguageChangeWithoutRestart()
                    return
                }
            }
            
            // 设置语言
            let languageSettings = [selectedLanguage.code]
            UserDefaults.standard.set(languageSettings, forKey: "AppleLanguages")
            UserDefaults.standard.synchronize()
            
            // 如果有App Group，也更新共享设置
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                sharedDefaults.set(selectedLanguage.code, forKey: "selectedLanguage")
                sharedDefaults.synchronize()
                
                // 通知Finder Sync Extension更新语言
                DistributedNotificationCenter.default().postNotificationName(
                    .languageChanged,
                    object: nil,
                    userInfo: nil,
                    deliverImmediately: true
                )
            }
            // 显示重启提示
            showRestartAlert()
        }
    }
    
    // 获取系统语言（不受应用内语言设置影响）
    private func getSystemLanguage() -> String {
        // 使用CFPreferences获取系统全局语言设置
        var languageCode = "en"
        
        if let languages = CFPreferencesCopyAppValue("AppleLanguages" as CFString, kCFPreferencesAnyApplication) as? [String],
           let primaryLanguage = languages.first {
            languageCode = primaryLanguage
        }
        
        // 检查这个语言代码是否在我们支持的语言列表中
        let supportedLanguageCodes = languageMapping.map { $0.code.components(separatedBy: "-").first ?? $0.code }
        
        // 查找精确匹配
        if supportedLanguageCodes.contains(languageCode) {
            return languageCode
        }
        
        // 查找部分匹配 (例如，系统为zh-TW但我们支持zh-Hant)
        for supported in languageMapping {
            let supportedBase = supported.code.components(separatedBy: "-").first ?? supported.code
            if supportedBase == languageCode {
                print("找到匹配的语言: \(supported.code) 匹配系统语言 \(languageCode)")
                return supportedBase
            }
        }
        
        print("未找到匹配的系统语言，默认使用英语")
        return "en" // 默认返回英语
    }
    
    private func showRestartAlert() {
        let alert = NSAlert()
        alert.messageText = NSLocalizedString("需要重启应用", comment: "")
        alert.informativeText = NSLocalizedString("语言设置已更改，请重启应用以使更改生效。", comment: "")
        alert.alertStyle = .informational
        alert.addButton(withTitle: NSLocalizedString("现在重启", comment: ""))
        alert.addButton(withTitle: NSLocalizedString("稍后重启", comment: ""))
        
        if let window = view.window {
            alert.beginSheetModal(for: window) { response in
                if response == .alertFirstButtonReturn {
                    // 重启应用
                    self.restartApplication()
                }
            }
        }
    }
    
    private func restartApplication() {
        // 保存当前应用的 bundleURL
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
    
    /// 尝试访问受保护目录，促使系统将App加入完全磁盘访问权限列表
    private func triggerFullDiskAccessPrompt() {
//        let homeDir = FileManager.default.homeDirectoryForCurrentUser
//        let libraryPath = homeDir.appendingPathComponent("Library")
        do {
            let list = try FileManager.default.contentsOfDirectory(atPath: "/Library")
            print("Library \(list)")
        } catch {
            print("访问受限目录失败，这有助于将应用添加到完全磁盘访问列表: \(error)")
        }
    }
    
    // MARK: - Private Methods
    private func setupUI() {
        // Add subviews
        [topIcon, titleLabel, generalLabel, launchAtStartupCheckbox, enableContexMenuCheckbox, showMenuBarIconCheckbox,
         autoCheckUpdateCheckbox, languageLabel, languagePopup, cloudLabel,
         permissionLabel, accessibilityButton, automationButton, permissionsLabel, descriptionLabel, howToButton,enableFinderSynButton, grantFullDiskAccessButton, authFolderButton].forEach {
            view.addSubview($0)
            $0.translatesAutoresizingMaskIntoConstraints = false
        }
        
#if STANDALONE
        authFolderButton.isHidden = true
        grantFullDiskAccessButton.isHidden = true
#else
        autoCheckUpdateCheckbox.isHidden = true
        authFolderButton.isHidden = true
        grantFullDiskAccessButton.isHidden = false
#endif
    
        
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
            titleLabel.widthAnchor.constraint(equalToConstant: 200),
            
            // 常规设置
            generalLabel.widthAnchor.constraint(equalToConstant:200),
            generalLabel.heightAnchor.constraint(equalToConstant: 22),
            generalLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 68),
            generalLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 69),
            
            // 复选框组
//            launchAtStartupCheckbox.widthAnchor.constraint(equalToConstant: launchButtonWidth),
            launchAtStartupCheckbox.topAnchor.constraint(equalTo: generalLabel.bottomAnchor, constant: 18),
            launchAtStartupCheckbox.leadingAnchor.constraint(equalTo: generalLabel.leadingAnchor, constant: 0),
            
//            showMenuBarIconCheckbox.widthAnchor.constraint(equalToConstant: showMenuButtonWidth),
            showMenuBarIconCheckbox.topAnchor.constraint(equalTo: launchAtStartupCheckbox.bottomAnchor, constant: 18),
            showMenuBarIconCheckbox.leadingAnchor.constraint(equalTo: generalLabel.leadingAnchor, constant: 0),
            
//            enableContexMenuCheckbox.widthAnchor.constraint(equalToConstant: showContexMenuButtonWidth),
            enableContexMenuCheckbox.topAnchor.constraint(equalTo: showMenuBarIconCheckbox.bottomAnchor, constant: 18),
            enableContexMenuCheckbox.leadingAnchor.constraint(equalTo: generalLabel.leadingAnchor, constant: 0),
            
//            autoCheckUpdateCheckbox.widthAnchor.constraint(equalToConstant: autoCheckUpdateButtonWidth),
            autoCheckUpdateCheckbox.topAnchor.constraint(equalTo: enableContexMenuCheckbox.bottomAnchor, constant: 18),
            autoCheckUpdateCheckbox.leadingAnchor.constraint(equalTo: enableContexMenuCheckbox.leadingAnchor,constant: 0),
            
            // 语言设置
            languageLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 252),
            languageLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 69),
            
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
            
            permissionsLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 321),
            permissionsLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 69),
            
            descriptionLabel.topAnchor.constraint(equalTo: permissionsLabel.bottomAnchor, constant: 16),
            descriptionLabel.leadingAnchor.constraint(equalTo: permissionsLabel.leadingAnchor, constant: 0),
            
            howToButton.topAnchor.constraint(equalTo: descriptionLabel.bottomAnchor, constant: 5.6),
            howToButton.leadingAnchor.constraint(equalTo: descriptionLabel.leadingAnchor, constant: 0),
            
            enableFinderSynButton.widthAnchor.constraint(equalToConstant: 160),
            enableFinderSynButton.heightAnchor.constraint(equalToConstant: 18),
            enableFinderSynButton.topAnchor.constraint(equalTo: howToButton.bottomAnchor, constant: 11.2),
            enableFinderSynButton.leadingAnchor.constraint(equalTo: howToButton.leadingAnchor, constant: 0),
            
            grantFullDiskAccessButton.widthAnchor.constraint(equalToConstant: 160),
            grantFullDiskAccessButton.heightAnchor.constraint(equalToConstant: 18),
            grantFullDiskAccessButton.topAnchor.constraint(equalTo: enableFinderSynButton.topAnchor, constant: 0),
            grantFullDiskAccessButton.leadingAnchor.constraint(equalTo: enableFinderSynButton.trailingAnchor, constant: 18),
            
            authFolderButton.widthAnchor.constraint(equalToConstant: 160),
            authFolderButton.heightAnchor.constraint(equalToConstant: 18),
            authFolderButton.topAnchor.constraint(equalTo: enableFinderSynButton.bottomAnchor, constant: 8),
            authFolderButton.leadingAnchor.constraint(equalTo: enableFinderSynButton.leadingAnchor, constant: 0),
        ])
        
        permissionLabel.isHidden = true
        accessibilityButton.isHidden = true
        cloudLabel.isHidden = true
    
        
        // 设置按钮样式
        [accessibilityButton, automationButton].forEach { button in
            button.bezelStyle = .rounded
            button.setButtonType(.momentaryPushIn)
            
        }
        accessibilityButton.isHidden = true
        automationButton.isHidden = true
    }
    
    // MARK: - Actions
    @objc private func launchAtStartupClicked(_ sender: NSButton) {
        LaunchAtStartupManager.shared.setLaunchAtStartup(enabled: sender.state == .on)
    }
    
    @objc private func showMenuBarIconClicked(_ sender: NSButton) {
        StatusBarManager.shared.isEnabled = (sender.state == .on)
        
        if StatusBarManager.shared.isEnabled == true {
            AppDelegate().showFinderSyncUnresponsiveAlert()
        }
    }
    
    //enableContexMenuClicked
    @objc private func enableContexMenuClicked(_ sender: NSButton) {
        LaunchAtStartupManager.shared.setContexMenuEnable(sender.state == .on ? true : false)
        if sender.state == .on {
            AppDelegate().showFinderSyncUnresponsiveAlert()
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            sender.state = LaunchAtStartupManager.shared.isContexMenuEnabled ? .on : .off
        }
        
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
    
    @objc private func enableFinderSyncClicked(_ sender: NSButton) {
        EnableFinderSyncGuidePanel.show {
            let currentVersion = ProcessInfo.processInfo.operatingSystemVersion
            if currentVersion.majorVersion < 15 || (currentVersion.majorVersion == 15 && currentVersion.minorVersion > 2){
                FIFinderSyncController.showExtensionManagementInterface()
            } else {
                // 创建并配置 NSTask 来打开终端
                // 用户点击了"立即设置"按钮
                // 可以在这里复制命令到剪贴板
                let pasteboard = NSPasteboard.general
                pasteboard.clearContents()
                pasteboard.setString("pluginkit -e 'use' -i com.MacGo.RightClicks.FinderSyncExt;killall Finder", forType: .string)
                
                // 打开终端
                let task = Process()
                task.launchPath = "/usr/bin/open"
                task.arguments = ["-a", "Terminal"]
                try? task.run()
            }
        }
    }
    
    @objc private func authFolderClicked(_ sender: NSButton) {
        let openPanel = AuthorizationPanel()
        openPanel.beginAuthorization {}
    }
    
    @objc private func grantFullDiskAccessClicked(_ sender: NSButton) {
        // 尝试访问受保护目录，这将触发系统将应用添加到完全磁盘访问列表（未选中状态）
        let homeDir = FileManager.default.homeDirectoryForCurrentUser
        let libraryPath = homeDir.appendingPathComponent("Library")
        
        // 尝试列出Library目录内容，这通常需要完全磁盘访问权限
        do {
            let _ = try FileManager.default.contentsOfDirectory(atPath: libraryPath.path)
        } catch {
            // 预期会失败，这会触发系统将应用添加到完全磁盘访问列表
            print("访问受限目录失败，这有助于将应用添加到完全磁盘访问列表: \(error)")
        }
        
         // 打开系统偏好设置的隐私与安全性面板
         let osVersion = ProcessInfo.processInfo.operatingSystemVersion
         if osVersion.majorVersion >= 13 { // macOS Ventura 及更新
             if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
                 NSWorkspace.shared.open(url)
             }
         } else { // macOS Monterey 及更早版本
             if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy") {
                 NSWorkspace.shared.open(url)
             }
         }
    }
    
    deinit {
        NSLog("PreferencesViewController deinit")
    }
}
