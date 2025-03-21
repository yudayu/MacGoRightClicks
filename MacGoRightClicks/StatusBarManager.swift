import Cocoa

class StatusBarManager: NSObject,  NSMenuDelegate {
    static let shared = StatusBarManager()
    
    private var statusItem: NSStatusItem?
    private let statusBarMenu = NSMenu()
    
    // 用于保存用户设置
    private let defaults = UserDefaults.standard
    private let showMenuBarIconKey = "showMenuBarIcon"
    
    private var trialMenuItem: NSMenuItem?
    private var purchaseMenuItem: NSMenuItem?
    private var enableContexMenuItem: NSMenuItem?
    private var updateTrialTimer: Timer?
    
    var isEnabled: Bool {
        get { defaults.bool(forKey: showMenuBarIconKey) }
        set {
            defaults.set(newValue, forKey: showMenuBarIconKey)
            updateStatusBarVisibility()
        }
    }
    
    private override init() {
        super.init()
        setupMenu()
        updateStatusBarVisibility()
    }
    
    private func setupMenu() {
        // 创建菜单项
        statusBarMenu.addItem(NSMenuItem(title: NSLocalizedString("右键菜单设置", comment: "Right-click menu settings menu item"), action: #selector(openContexMenuSetting), keyEquivalent: ","))
        statusBarMenu.addItem(NSMenuItem(title: NSLocalizedString("偏好设置", comment: "Preferences menu item"), action: #selector(openPreferences), keyEquivalent: ","))
        
        let isContexMenuEnabled = LaunchAtStartupManager.shared.isContexMenuEnabled
        enableContexMenuItem = NSMenuItem(title: isContexMenuEnabled ? NSLocalizedString("禁用右键菜单", comment: "Disable right-click menu") : NSLocalizedString("启用右键菜单", comment: "Enable right-click menu"), action: #selector(toggleContexMenuEnabled), keyEquivalent: "")
        statusBarMenu.addItem(enableContexMenuItem!)
        statusBarMenu.addItem(NSMenuItem(title: NSLocalizedString("检测更新", comment: "check for updates menu item"), action: #selector(checkForUpdates), keyEquivalent: ""))
        statusBarMenu.addItem(NSMenuItem.separator())
        statusBarMenu.addItem(NSMenuItem(title: NSLocalizedString("问题反馈", comment: "Feedback menu item"), action: #selector(checkForUpdates), keyEquivalent: ""))
        statusBarMenu.addItem(NSMenuItem.separator())
        
        // 添加试用时间菜单项（禁用点击）
        trialMenuItem = NSMenuItem(title: NSLocalizedString("正在计算试用时间...", comment: "Calculating trial time menu item"), action: #selector(checkForUpdates), keyEquivalent: "")
        trialMenuItem?.image = NSImage(named: "Clock")
        trialMenuItem?.isEnabled = true
        statusBarMenu.addItem(trialMenuItem!)
        
        purchaseMenuItem = NSMenuItem(title: NSLocalizedString("购买MacGo右键", comment: "Purchase menu item"), action: #selector(checkForUpdates), keyEquivalent: "")
        statusBarMenu.addItem(purchaseMenuItem!)
        
        statusBarMenu.addItem(NSMenuItem.separator())
        statusBarMenu.addItem(NSMenuItem(title: NSLocalizedString("退出", comment: "Quit menu item"), action: #selector(quit), keyEquivalent: "q"))
        
        // 设置菜单项的目标
        statusBarMenu.items.forEach { item in
            item.target = self
        }
        
        startTrialTimeUpdate()
        
        statusBarMenu.delegate = self
    }
    
    private func updateStatusBarVisibility() {
        if isEnabled {
            if statusItem == nil {
                statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
                if let button = statusItem?.button {
                    button.image = NSImage(named: "MenuBarIcon")?.resized(to: NSSize(width: 18, height: 18))
                    button.image?.isTemplate = true // 支持深色模式
                }
                statusItem?.menu = statusBarMenu
                DispatchQueue.main.async { [weak self] in
                    self?.statusItem?.button?.needsDisplay = true
                    self?.updateStatusBarVisibility()
                }
            }
        } else {
            if let statusItem = statusItem {
                NSStatusBar.system.removeStatusItem(statusItem)
                self.statusItem = nil
            }
        }
    }
    
    @objc private func openPreferences() {
        NSApp.activate(ignoringOtherApps: true)
        NotificationCenter.default.post(name: Notification.Name("OpenPreferences"), object: nil)
    }
    
    @objc private func openContexMenuSetting() {
        NSApp.activate(ignoringOtherApps: true)
        NotificationCenter.default.post(name: Notification.Name("OpenContexMenuSetting"), object: nil)
    }
    
    @objc private func toggleContexMenuEnabled() {
        let isContexMenuEnabled = LaunchAtStartupManager.shared.isContexMenuEnabled
        LaunchAtStartupManager.shared.setContexMenuEnable(!isContexMenuEnabled)
        
        NotificationCenter.default.post(name: .contexMunuEnable, object: nil)
        
    }
    
    @objc private func checkForUpdates() {
        let updateManager = UpdateManager.shared
        
        updateManager.onStatusChanged = { [weak self] status in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                switch status {
                case .available(let version, let downloadURL, let remark):
                    // 有新版本可用，显示通知
                    self.showUpdateNotification(version: version, downloadURL: downloadURL, remark: remark)
                    
                case .notAvailable:
                    // 当前已是最新版本
                    let alert = NSAlert()
                    alert.messageText = "当前已是最新版本"
                    alert.informativeText = "您的应用已是最新版本。"
                    alert.alertStyle = .informational
                    alert.addButton(withTitle: "确定")
                    alert.runModal()
                    
                case .error(let message):
                    // 检查更新出错
                    let alert = NSAlert()
                    alert.messageText = "检查更新失败"
                    alert.informativeText = message
                    alert.alertStyle = .warning
                    alert.addButton(withTitle: "确定")
                    alert.runModal()
                    
                default:
                    break
                }
            }
        }
        
        // 开始检查更新
        updateManager.checkForUpdates()
    }
    
    private func showUpdateNotification(version: String, downloadURL: URL, remark: String?) {
        let alert = NSAlert()
        alert.messageText = "发现新版本"
        
        var infoText = "新版本 \(version) 已可用。您想现在更新吗？"
        if let remark = remark, !remark.isEmpty {
            infoText += "\n\n更新说明: \(remark)"
        }
        
        alert.informativeText = infoText
        alert.alertStyle = .informational
        alert.addButton(withTitle: "立即更新")
        alert.addButton(withTitle: "稍后提醒")
        
        if alert.runModal() == .alertFirstButtonReturn {
            // 用户选择立即更新
            let updateVC = UpdateViewController()
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 400, height: 250),
                styleMask: [.titled, .closable],
                backing: .buffered,
                defer: false
            )
            window.contentViewController = updateVC
            window.title = "软件更新"
            window.center()
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
    }
    
    @objc private func quit() {
        NSApp.terminate(nil)
    }
    
    private func startTrialTimeUpdate() {
        // 立即更新一次
        updateTrialTimeDisplay()
    }
    
    private func updateTrialTimeDisplay() {
        // 这里替换为你的实际试用时间计算逻辑
        let remainingTime = calculateRemainingTrialTime()
        DispatchQueue.main.async { [weak self] in
            let attributes: [NSAttributedString.Key: Any] = [
                .foregroundColor: NSColor.red
            ]
            self?.trialMenuItem?.title = remainingTime
//            self?.trialMenuItem?.attributedTitle = NSAttributedString(string: remainingTime, attributes: attributes)
            //self?.trialMenuItem?.isAlternate = true
        }
    }
    
    private func calculateRemainingTrialTime() -> String {
        let trialPeriod: TimeInterval = 7 * 24 * 60 * 60 // 7 天（秒）
        
        guard let firstLaunchDate = ActivationManager.shared.getFirstLaunchDate() else {
            return NSLocalizedString("无法获取试用开始时间", comment: "Unable to get trial start time")
        }
        
        let now = Date()
        let trialEndDate = firstLaunchDate.addingTimeInterval(trialPeriod)
        
        if now >= trialEndDate {
            return NSLocalizedString("已过期", comment: "Trial has expired")
        }
        
        let remainingTime = trialEndDate.timeIntervalSince(now)
        let remainingDays = Int(remainingTime / (24 * 60 * 60))
        let remainingHours = Int((remainingTime.truncatingRemainder(dividingBy: 24 * 60 * 60)) / (60 * 60))
        
        if remainingHours == 0 {
            return NSLocalizedString("试用时长还剩 \(remainingDays) 天", comment: "Trial time remaining: \(remainingDays) days")
        } else {
            return NSLocalizedString("试用时长还剩 \(remainingDays) 天 \(remainingHours) 小时", comment: "Trial time remaining: \(remainingDays) days \(remainingHours) hours")
        }
    }
    
    func menuWillOpen(_ menu: NSMenu) {
        let isContexMenuEnabled = LaunchAtStartupManager.shared.isContexMenuEnabled
        enableContexMenuItem?.title = isContexMenuEnabled ? NSLocalizedString("禁用右键菜单", comment: "Disable right-click menu") : NSLocalizedString("启用右键菜单", comment: "Enable right-click menu")
        
        let currentState = ActivationManager.shared.currentState
        switch currentState{
        case .trial:
            updateTrialTimeDisplay()
            trialMenuItem?.isHidden = false
            purchaseMenuItem?.isHidden = false
        case .trialExpired:
            trialMenuItem?.title = NSLocalizedString("已经过期", comment: "Trial has expired")
            trialMenuItem?.isHidden = false
            purchaseMenuItem?.isHidden = false
        case .activeSubscription:
            trialMenuItem?.isHidden = true
            purchaseMenuItem?.isHidden = true
        case .activeLifetime:
            trialMenuItem?.isHidden = true
            purchaseMenuItem?.isHidden = true
        case .subscriptionExpired:
            trialMenuItem?.title = NSLocalizedString("已经过期", comment: "Trial has expired")
            trialMenuItem?.isHidden = false
            purchaseMenuItem?.isHidden = false
        }
    }
    
    deinit {
        updateTrialTimer?.invalidate()
        updateTrialTimer = nil
    }
}

// 用于调整图标大小的扩展
extension NSImage {
    func resized(to newSize: NSSize) -> NSImage {
        let newImage = NSImage(size: newSize)
        newImage.lockFocus()
        self.draw(in: NSRect(origin: .zero, size: newSize),
                 from: NSRect(origin: .zero, size: size),
                 operation: .sourceOver,
                 fraction: 1.0)
        newImage.unlockFocus()
        return newImage
    }
} 
