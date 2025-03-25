import Cocoa

class AuthorizationPanel: NSOpenPanel {
    
    convenience init() {
        self.init(contentRect: .zero, styleMask: .titled, backing: .buffered, defer: false)
        
        // 基础配置
        self.canChooseFiles = false
        self.canChooseDirectories = true 
        self.allowsMultipleSelection = false
        self.canCreateDirectories = false
        
        // 自定义标题和按钮
        self.message = "请授权 MacGO 访问您的文件夹，以提供更流畅的使用体验"
        self.prompt = "授权"
        
        // 添加自定义视图
        setupCustomView()
    }
    
    private func setupCustomView() {
        let customView = NSView(frame: NSRect(x: 0, y: 0, width: 450, height: 80))
        
        // 添加提示文本
        let label = NSTextField(wrappingLabelWithString: "为了提供更流畅的使用体验，MacGO 需要您的授权以访问整个文件系统。这样您无需反复授予权限，即可顺畅地管理文件。请放心，您的隐私和数据安全始终受到严格保护。")
        label.isSelectable = false
        label.frame = NSRect(x: 0, y: 10, width: 320, height: 50)
        customView.addSubview(label)
        
        let button1 = NSButton(frame: NSRect(x: 340, y: 16, width: 80, height: 20))
        button1.title = "同意"
        let button2 = NSButton(frame: NSRect(x: 340, y: 42, width: 80, height: 20))
        button2.title = "了解更多"
        
        customView.addSubview(button1)
        customView.addSubview(button2)
    
        // 设置为 accessory view
        self.accessoryView = customView
    }
    
    // 处理权限检查
    func checkPermission(for url: URL) -> Bool {
        let manager = FileManager.default
        // 检查读写权限
        return manager.isWritableFile(atPath: url.path) && 
               manager.isReadableFile(atPath: url.path)
    }
} 
