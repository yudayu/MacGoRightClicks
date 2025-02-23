import Cocoa

class StatusBarManager {
    static let shared = StatusBarManager()
    
    private var statusItem: NSStatusItem?
    private let statusBarMenu = NSMenu()
    
    // 用于保存用户设置
    private let defaults = UserDefaults.standard
    private let showMenuBarIconKey = "showMenuBarIcon"
    
    private var trialMenuItem: NSMenuItem?
    private var updateTrialTimer: Timer?
    
    var isEnabled: Bool {
        get { defaults.bool(forKey: showMenuBarIconKey) }
        set {
            defaults.set(newValue, forKey: showMenuBarIconKey)
            updateStatusBarVisibility()
        }
    }
    
    private init() {
        setupMenu()
        updateStatusBarVisibility()
    }
    
    private func setupMenu() {
        // 创建菜单项
        statusBarMenu.addItem(NSMenuItem(title: "右键菜单设置", action: #selector(openContexMenuSetting), keyEquivalent: ","))
        statusBarMenu.addItem(NSMenuItem(title: "偏好设置", action: #selector(openPreferences), keyEquivalent: ","))
        statusBarMenu.addItem(NSMenuItem(title: "自动检测更新", action: #selector(checkForUpdates), keyEquivalent: ""))
        statusBarMenu.addItem(NSMenuItem.separator())
        statusBarMenu.addItem(NSMenuItem(title: "问题反馈", action: #selector(checkForUpdates), keyEquivalent: ""))
        statusBarMenu.addItem(NSMenuItem.separator())
        
        // 添加试用时间菜单项（禁用点击）
        trialMenuItem = NSMenuItem(title: "正在计算试用时间...", action: nil, keyEquivalent: "")
        trialMenuItem?.image = NSImage(named: "Clock")
        trialMenuItem?.isEnabled = false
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
        NotificationCenter.default.post(name: Notification.Name("openContexMenuSetting"), object: nil)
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
        updateTrialTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.updateTrialTimeDisplay()
        }
    }
    
    private func updateTrialTimeDisplay() {
        // 这里替换为你的实际试用时间计算逻辑
        let remainingTime = calculateRemainingTrialTime()
        DispatchQueue.main.async { [weak self] in
            self?.trialMenuItem?.title = "试用时长还剩 \(remainingTime)"
        }
    }
    
    private func calculateRemainingTrialTime() -> String {
        // 这里添加你的试用时间计算逻辑
        // 示例代码：
        let remainingDays = 6
        let remainingHours = 12
        return "\(remainingDays) 天 \(remainingHours) 小时"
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
