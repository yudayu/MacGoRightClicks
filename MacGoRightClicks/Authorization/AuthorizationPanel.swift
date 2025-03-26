import Cocoa

class AuthorizationPanel: NSOpenPanel {
    
    // 修改为使用共享的 UserDefaults
    private let sharedDefaults = UserDefaults(suiteName: "group.com.yourapp.macgo")!
    private let bookmarkKey = "FolderAccessBookmark"
    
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
        
        // 添加完成回调处理
        self.beginSheetModal(for: NSApp.mainWindow!) { [weak self] response in
            guard let self = self,
                  response == .OK,
                  let url = self.url else { return }
            
            self.handleFolderSelection(url)
        }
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
    
    // 处理文件夹选择和权限保存
    private func handleFolderSelection(_ url: URL) {
        do {
            let bookmarkData = try url.bookmarkData(
                options: .withSecurityScope,
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            
            // 使用共享的 UserDefaults 保存
            sharedDefaults.set(bookmarkData, forKey: bookmarkKey)
            startAccessingSecurityScopedResource(for: url)
            
        } catch {
            // 处理错误
            let alert = NSAlert()
            alert.messageText = "权限授权失败"
            alert.informativeText = "无法保存文件夹访问权限：\(error.localizedDescription)"
            alert.alertStyle = .warning
            alert.addButton(withTitle: "确定")
            alert.runModal()
        }
    }
    
    // 开始访问安全作用域资源
    private func startAccessingSecurityScopedResource(for url: URL) {
        guard url.startAccessingSecurityScopedResource() else {
            print("无法访问安全作用域资源：\(url.path)")
            return
        }
    }
    
    // 修改静态方法使用共享的 UserDefaults
    static func restoreSavedAccess() -> URL? {
        let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup)!
        guard let bookmarkData = sharedDefaults.data(forKey: "FolderAccessBookmark") else {
            return nil
        }
        
        do {
            var isStale = false
            let url = try URL(
                resolvingBookmarkData: bookmarkData,
                options: .withSecurityScope,
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            
            if isStale {
                // bookmark 已过期，需要重新授权
                return nil
            }
            
            return url
            
        } catch {
            print("恢复保存的访问权限失败：\(error)")
            return nil
        }
    }
    
    // 检查是否已有权限
    static func hasStoredPermission() -> Bool {
        let sharedDefaults = UserDefaults(suiteName: "group.com.yourapp.macgo")!
        return sharedDefaults.data(forKey: "FolderAccessBookmark") != nil
    }
} 
