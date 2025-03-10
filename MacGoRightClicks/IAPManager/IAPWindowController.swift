import Cocoa

class IAPWindowController: NSWindowController {
    
    // MARK: - 初始化
    
    convenience init() {
        // 创建窗口
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 500, height: 400),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        
        window.center()
        window.title = NSLocalizedString("Upgrade Options", comment: "IAP window title")
        window.isReleasedWhenClosed = false
        
        // 初始化窗口控制器
        self.init(window: window)
        
        // 设置内容视图控制器
        let viewController = IAPViewController()
        contentViewController = viewController
    }
    
    // MARK: - 生命周期
    
    override func windowDidLoad() {
        super.windowDidLoad()
        
        // 设置窗口层级
        window?.level = .floating
    }
    
    // MARK: - 显示窗口
    
    func showWindow() {
        // 如果窗口不存在，则创建窗口
        if window == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 500, height: 400),
                styleMask: [.titled, .closable, .miniaturizable],
                backing: .buffered,
                defer: false
            )
            
            window.center()
            window.title = NSLocalizedString("Upgrade Options", comment: "IAP window title")
            window.isReleasedWhenClosed = false
            
            self.window = window
            
            // 设置内容视图控制器
            let viewController = IAPViewController()
            contentViewController = viewController
        }
        
        // 显示窗口
        window?.center()
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
} 