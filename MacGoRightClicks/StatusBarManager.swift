import Cocoa

class StatusBarManager {
    static let shared = StatusBarManager()
    
    private var statusItem: NSStatusItem?
    private let statusBarMenu = NSMenu()
    
    // 用于保存用户设置
    private let defaults = UserDefaults.standard
    private let showMenuBarIconKey = "showMenuBarIcon"
    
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
        statusBarMenu.addItem(NSMenuItem(title: "偏好设置...", action: #selector(openPreferences), keyEquivalent: ","))
        statusBarMenu.addItem(NSMenuItem.separator())
        statusBarMenu.addItem(NSMenuItem(title: "检查更新...", action: #selector(checkForUpdates), keyEquivalent: ""))
        statusBarMenu.addItem(NSMenuItem.separator())
        statusBarMenu.addItem(NSMenuItem(title: "退出", action: #selector(quit), keyEquivalent: "q"))
        
        // 设置菜单项的目标
        statusBarMenu.items.forEach { item in
            item.target = self
        }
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
//                DispatchQueue.main.async { [weak self] in
//                    self?.updateStatusBarVisibility()
//                }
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
    
    @objc private func checkForUpdates() {
        // 实现检查更新逻辑
    }
    
    @objc private func quit() {
        NSApp.terminate(nil)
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
