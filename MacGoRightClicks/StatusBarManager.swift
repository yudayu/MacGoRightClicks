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
    private var updateWindow: NSWindow?
    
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
        
        // 监听购买状态变化，及时更新菜单显示
        NotificationCenter.default.addObserver(
            forName: PurchaseManager.purchaseStatusDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            // 状态变化时，更新菜单显示（下次打开菜单时会显示最新状态）
            // 注意：菜单打开时会自动调用 menuWillOpen，这里不需要手动调用
        }
        
        // 监听激活状态变化
        NotificationCenter.default.addObserver(
            forName: ActivationManager.activationStateDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            // 状态变化时，更新菜单显示（下次打开菜单时会显示最新状态）
            // 注意：菜单打开时会自动调用 menuWillOpen，这里不需要手动调用
        }
    }
    
    private func setupMenu() {
        // 创建菜单项
        statusBarMenu.addItem(NSMenuItem(title: NSLocalizedString("右键菜单设置", comment: "Right-click menu settings menu item"), action: #selector(openContexMenuSetting), keyEquivalent: ","))
        statusBarMenu.addItem(NSMenuItem(title: NSLocalizedString("偏好设置", comment: "Preferences menu item"), action: #selector(openPreferences), keyEquivalent: ","))
        
        let isContexMenuEnabled = LaunchAtStartupManager.shared.isContexMenuEnabled
        enableContexMenuItem = NSMenuItem(title: isContexMenuEnabled ? NSLocalizedString("禁用右键菜单", comment: "Disable right-click menu") : NSLocalizedString("启用右键菜单", comment: "Enable right-click menu"), action: #selector(toggleContexMenuEnabled), keyEquivalent: "")
        statusBarMenu.addItem(enableContexMenuItem!)
#if STANDALONE
        statusBarMenu.addItem(NSMenuItem(title: NSLocalizedString("检查更新", comment: "check for updates menu item"), action: #selector(checkForUpdates), keyEquivalent: ""))
#endif
        statusBarMenu.addItem(NSMenuItem.separator())
        statusBarMenu.addItem(NSMenuItem(title: NSLocalizedString("问题反馈", comment: "Feedback menu item"), action: #selector(feedback), keyEquivalent: ""))
        statusBarMenu.addItem(NSMenuItem.separator())
        
        // 添加试用时间菜单项（禁用点击）
        trialMenuItem = NSMenuItem(title: NSLocalizedString("正在计算试用时间...", comment: "Calculating trial time menu item"), action: nil, keyEquivalent: "")
        trialMenuItem?.image = NSImage(named: "Clock")
        trialMenuItem?.isEnabled = true
        statusBarMenu.addItem(trialMenuItem!)
        
        purchaseMenuItem = NSMenuItem(title: NSLocalizedString("购买MacGo右键", comment: "Purchase menu item"), action: #selector(purchase), keyEquivalent: "")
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
    
    @MainActor
    @objc private func toggleContexMenuEnabled() {
        let isContexMenuEnabled = LaunchAtStartupManager.shared.isContexMenuEnabled
        LaunchAtStartupManager.shared.setContexMenuEnable(!isContexMenuEnabled)
        
        NotificationCenter.default.post(name: .contexMunuEnable, object: nil)
    }
    
    @objc private func checkForUpdates() {
        // 通过通知显示更新窗口，由 AppDelegate 统一处理
        NotificationCenter.default.post(name: Notification.Name("ShowUpdateWindow"), object: nil)
    }
    
    @objc private func purchase() {
        NSApp.activate(ignoringOtherApps: true)
        NotificationCenter.default.post(name: Notification.Name("OpenActiveView"), object: nil)
    }
    
    @objc private func feedback() {
        if let url = URL(string: "http://www.macgo.cn/contact") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
    
    private func startTrialTimeUpdate() {
        // 立即更新一次（在主线程上执行）
        Task { @MainActor in
            updateTrialTimeDisplay()
        }
    }
    
    @MainActor
    private func updateTrialTimeDisplay() {
        // 这里替换为你的实际试用时间计算逻辑
        let remainingTime = calculateRemainingTrialTime()
        // 如果返回空字符串，说明是正式版用户，不更新标题（会在menuWillOpen中隐藏）
        if remainingTime.isEmpty {
            return
        }
        let attributes: [NSAttributedString.Key: Any] = [
            .foregroundColor: NSColor.red
        ]
        trialMenuItem?.title = remainingTime
    }
    
    @MainActor
    private func calculateRemainingTrialTime() -> String {
        print("🧐 [StatusBarManager] calculateRemainingTrialTime 开始检查")
        
        // 优先检查是否有激活信息（直接检查 licenseType，不依赖可能延迟的 currentState）
        // 检查是否有终身权益
        let hasLifetime = ActivationManager.shared.hasLifetimeEntitlement()
        print("🧐 [StatusBarManager] hasLifetimeEntitlement: \(hasLifetime)")
        if hasLifetime {
            print("🧐 [StatusBarManager] 检测到终身权益，返回空字符串")
            return "" // 终身用户不显示试用期时间
        }
        
        // 检查是否有有效的订阅（通过检查过期时间）
        if let expirationDate = ActivationManager.shared.getSubscriptionExpirationDate() {
            let isValid = expirationDate > Date()
            print("🧐 [StatusBarManager] 订阅过期时间: \(expirationDate), 是否有效: \(isValid)")
            if isValid {
                print("🧐 [StatusBarManager] 检测到有效订阅，返回空字符串")
                return "" // 有效订阅用户不显示试用期时间
            }
        } else {
            print("🧐 [StatusBarManager] 没有订阅过期时间")
        }
        
        // 检查 ActivationManager 的当前状态（作为备用检查）
        let activationState = ActivationManager.shared.currentState
        print("🧐 [StatusBarManager] ActivationManager.currentState: \(activationState)")
        if activationState == .activeLifetime || activationState == .activeSubscription {
            print("🧐 [StatusBarManager] 检测到激活状态，返回空字符串")
            return "" // 已激活用户不显示试用期时间
        }
        
        // 检查 PurchaseManager 的状态（作为备用检查）
        let currentStatus = PurchaseManager.shared.currentStatus
        print("🧐 [StatusBarManager] PurchaseManager.currentStatus: \(currentStatus)")
        if currentStatus == .lifetime || currentStatus == .activeSubscription || currentStatus == .activeOneYear {
            print("🧐 [StatusBarManager] 检测到购买状态，返回空字符串")
            return "" // 正式版用户不显示试用期时间
        }
        
        print("🧐 [StatusBarManager] 所有检查都未通过，继续计算试用期时间")
        
        // 优先使用服务器返回的试用期信息
        if let trialEndDate = ActivationManager.shared.getTrialEndDate() {
            let now = Date()
            if now >= trialEndDate {
                return NSLocalizedString("已过期", comment: "Trial has expired")
            }
            
            let remainingTime = trialEndDate.timeIntervalSince(now)
            let remainingDays = Int(remainingTime / (24 * 60 * 60))
            let remainingHours = Int((remainingTime.truncatingRemainder(dividingBy: 24 * 60 * 60)) / (60 * 60))
            
            if remainingHours == 0 {
                return String(format: NSLocalizedString("试用时长还剩 %d 天", comment: "Trial time remaining: %d days"), remainingDays)
            } else {
                return String(format: NSLocalizedString("试用时长还剩 %1$d 天 %2$d 小时", comment: "Trial time remaining: %d days %d hours"), remainingDays, remainingHours)
            }
        }
        
        // 如果没有服务器数据，使用本地计算的试用期
        let trialPeriod: TimeInterval = TimeInterval(ActivationManager.shared.trialDays * 24 * 60 * 60) // trialDays 天（秒）
        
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
            return String(format: NSLocalizedString("试用时长还剩 %d 天", comment: "Trial time remaining: %d days"), remainingDays)
        } else {
            return String(format: NSLocalizedString("试用时长还剩 %1$d 天 %2$d 小时", comment: "Trial time remaining: %d days %d hours"), remainingDays, remainingHours)
        }
    }
    
    @MainActor
    func menuWillOpen(_ menu: NSMenu) {
        print("🧐 [StatusBarManager] menuWillOpen 被调用")
        let isContexMenuEnabled = LaunchAtStartupManager.shared.isContexMenuEnabled
        enableContexMenuItem?.title = isContexMenuEnabled ? NSLocalizedString("禁用右键菜单", comment: "Disable right-click menu") : NSLocalizedString("启用右键菜单", comment: "Enable right-click menu")
        
        // 优先检查是否有激活信息（直接检查 licenseType，不依赖可能延迟的 currentState）
        // 检查是否有终身权益
        let hasLifetime = ActivationManager.shared.hasLifetimeEntitlement()
        print("🧐 [StatusBarManager] menuWillOpen - hasLifetimeEntitlement: \(hasLifetime)")
        if hasLifetime {
            print("🧐 [StatusBarManager] menuWillOpen - 检测到终身权益，隐藏菜单项")
            trialMenuItem?.isHidden = true
            purchaseMenuItem?.isHidden = true
            return
        }
        
        // 检查是否有有效的订阅（通过检查过期时间）
        if let expirationDate = ActivationManager.shared.getSubscriptionExpirationDate() {
            let isValid = expirationDate > Date()
            print("🧐 [StatusBarManager] menuWillOpen - 订阅过期时间: \(expirationDate), 是否有效: \(isValid)")
            if isValid {
                print("🧐 [StatusBarManager] menuWillOpen - 检测到有效订阅，隐藏菜单项")
                trialMenuItem?.isHidden = true
                purchaseMenuItem?.isHidden = true
                return
            }
        } else {
            print("🧐 [StatusBarManager] menuWillOpen - 没有订阅过期时间")
        }
        
        // 备用检查：检查 ActivationManager 的当前状态
        let activationState = ActivationManager.shared.currentState
        print("🧐 [StatusBarManager] menuWillOpen - ActivationManager.currentState: \(activationState)")
        if activationState == .activeLifetime || activationState == .activeSubscription {
            print("🧐 [StatusBarManager] menuWillOpen - 检测到激活状态，隐藏菜单项")
            trialMenuItem?.isHidden = true
            purchaseMenuItem?.isHidden = true
            return
        }
        
        // 备用检查：检查 PurchaseManager 的状态
        let currentState = PurchaseManager.shared.currentStatus
        print("🧐 [StatusBarManager] menuWillOpen - PurchaseManager.currentStatus: \(currentState)")
        switch currentState{
        case .never:
            print("🧐 [StatusBarManager] menuWillOpen - 状态为 never，显示试用期")
            updateTrialTimeDisplay()
            trialMenuItem?.isHidden = false
            purchaseMenuItem?.isHidden = false
        case .expiredSubscription, .expiredTrial:
            print("🧐 [StatusBarManager] menuWillOpen - 状态为过期，显示已过期")
            trialMenuItem?.title = NSLocalizedString("已经过期", comment: "Trial has expired")
            trialMenuItem?.isHidden = false
            purchaseMenuItem?.isHidden = false
        case .activeSubscription, .activeOneYear:
            print("🧐 [StatusBarManager] menuWillOpen - 状态为有效订阅，隐藏菜单项")
            trialMenuItem?.isHidden = true
            purchaseMenuItem?.isHidden = true
        case .lifetime:
            print("🧐 [StatusBarManager] menuWillOpen - 状态为终身，隐藏菜单项")
            trialMenuItem?.isHidden = true
            purchaseMenuItem?.isHidden = true
        }
    }
    
    deinit {
        updateTrialTimer?.invalidate()
        updateTrialTimer = nil
        NotificationCenter.default.removeObserver(self)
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
