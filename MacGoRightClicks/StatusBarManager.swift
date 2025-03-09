import Cocoa

class StatusBarManager: NSObject,  NSMenuDelegate {
    static let shared = StatusBarManager()
    
    private var statusItem: NSStatusItem?
    private let statusBarMenu = NSMenu()
    
    // 用于保存用户设置
    private let defaults = UserDefaults.standard
    private let showMenuBarIconKey = "showMenuBarIcon"
    
    private var trialMenuItem: NSMenuItem?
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
        statusBarMenu.addItem(NSMenuItem(title: "右键菜单设置", action: #selector(openContexMenuSetting), keyEquivalent: ","))
        statusBarMenu.addItem(NSMenuItem(title: "偏好设置", action: #selector(openPreferences), keyEquivalent: ","))
        
        let isContexMenuEnabled = LaunchAtStartupManager.shared.isContexMenuEnabled
        enableContexMenuItem = NSMenuItem(title: isContexMenuEnabled ? "禁用右键菜单" : "启用右键菜单", action: #selector(toggleContexMenuEnabled), keyEquivalent: "")
        statusBarMenu.addItem(enableContexMenuItem!)
        statusBarMenu.addItem(NSMenuItem(title: "自动检测更新", action: #selector(checkForUpdates), keyEquivalent: ""))
        statusBarMenu.addItem(NSMenuItem.separator())
        statusBarMenu.addItem(NSMenuItem(title: "问题反馈", action: #selector(checkForUpdates), keyEquivalent: ""))
        statusBarMenu.addItem(NSMenuItem.separator())
        
        // 添加试用时间菜单项（禁用点击）
        trialMenuItem = NSMenuItem(title: "正在计算试用时间...", action: #selector(checkForUpdates), keyEquivalent: "")
        trialMenuItem?.image = NSImage(named: "Clock")
        trialMenuItem?.isEnabled = true
        statusBarMenu.addItem(trialMenuItem!)
        
        statusBarMenu.addItem(NSMenuItem(title: "购买MacGo右键", action: #selector(checkForUpdates), keyEquivalent: ""))
        statusBarMenu.addItem(NSMenuItem.separator())
        statusBarMenu.addItem(NSMenuItem(title: "退出", action: #selector(quit), keyEquivalent: "q"))
        
        // 设置菜单项的目标
        statusBarMenu.items.forEach { item in
            item.target = self
        }
        
        // 启动定时器，每分钟更新一次试用时间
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
        // 实现检查更新逻辑
    }
    
    @objc private func quit() {
        NSApp.terminate(nil)
    }
    
    private func startTrialTimeUpdate() {
        // 立即更新一次
        updateTrialTimeDisplay()
        
        // 设置定时器每分钟更新一次
//        updateTrialTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
//            self?.updateTrialTimeDisplay()
//        }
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
            return "无法获取试用开始时间"
        }
        
        let now = Date()
        let trialEndDate = firstLaunchDate.addingTimeInterval(trialPeriod)
        
        if now >= trialEndDate {
            return "已过期"
        }
        
        let remainingTime = trialEndDate.timeIntervalSince(now)
        let remainingDays = Int(remainingTime / (24 * 60 * 60))
        let remainingHours = Int((remainingTime.truncatingRemainder(dividingBy: 24 * 60 * 60)) / (60 * 60))
        
        if remainingHours == 0 {
            return "试用时长还剩 \(remainingDays) 天"
        } else {
            return "试用时长还剩 \(remainingDays) 天 \(remainingHours) 小时"
        }
    }
    
    func menuWillOpen(_ menu: NSMenu) {
        let isContexMenuEnabled = LaunchAtStartupManager.shared.isContexMenuEnabled
        enableContexMenuItem?.title = isContexMenuEnabled ? "禁用右键菜单" : "启用右键菜单"
        
        let currentState = ActivationManager.shared.currentState
        switch currentState{
        case .trial:
            updateTrialTimeDisplay()
            trialMenuItem?.isHidden = false
        case .trialExpired:
            trialMenuItem?.title = "已经过期"
            trialMenuItem?.isHidden = false
        case .activeSubscription:
            trialMenuItem?.isHidden = true
        case .activeLifetime:
            trialMenuItem?.isHidden = true
        case .subscriptionExpired:
            trialMenuItem?.title = "已经过期"
            trialMenuItem?.isHidden = false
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
