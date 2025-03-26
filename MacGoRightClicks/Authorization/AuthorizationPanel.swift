//
//  AuthorizationPanel.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/3/26.
//


import Cocoa

class AuthorizationPanel: NSOpenPanel {
    
    private var targetURL: URL?
    
    convenience init(for url: URL) {
        self.init(contentRect: .zero, styleMask: .titled, backing: .buffered, defer: false)
        
        self.targetURL = url
        
        // 基础配置
        self.canChooseFiles = false
        self.canChooseDirectories = true
        self.allowsMultipleSelection = false
        self.canCreateDirectories = false
        
        // 设置初始目录为目标URL
        self.directoryURL = url
        
        // 自定义标题和按钮
        self.message = "请授权 MacGO 访问您的文件夹，以提供更流畅的使用体验"
        self.prompt = "授权"
        
        // 添加自定义视图
        setupCustomView()
        
        // 确保 accessoryView 默认展开
        self.isAccessoryViewDisclosed = true
    }
    
    func beginAuthorization(completion: @escaping () -> Void) {
        self.begin() { [weak self] response in
            guard let self = self,
                  response == .OK,
                  let selectedURL = self.url else { return }
            
            self.handleFolderSelection(selectedURL)
            completion()
        }
    }
    
    private func setupCustomView() {
        let customView = NSView(frame: NSRect(x: 0, y: 0, width: 450, height: 80))
        
        // 添加提示文本
        let label = NSTextField(wrappingLabelWithString: "为了提供更流畅的使用体验，MacGO 需要您的授权以访问整个文件系统。这样您无需反复授予权限，即可顺畅地管理文件。请放心，您的隐私和数据安全始终受到严格保护。")
        label.isSelectable = false
        label.frame = NSRect(x: 0, y: 10, width: 320, height: 50)
        customView.addSubview(label)
        
        let acceptButton = NSButton(frame: NSRect(x: 340, y: 16, width: 80, height: 20))
        acceptButton.title = "同意"
        acceptButton.target = self
        acceptButton.action = #selector(handleacceptClick)
        let button2 = NSButton(frame: NSRect(x: 340, y: 42, width: 80, height: 20))
        button2.title = "了解更多"
        
        customView.addSubview(acceptButton)
        customView.addSubview(button2)
        button2.isHidden = true
    
        // 设置为 accessory view
        self.accessoryView = customView
    }
    
    private func handleFolderSelection(_ url: URL) {
        do {
            try AuthorizationManager.shared.saveAccess(for: url)
        } catch {
            let alert = NSAlert()
            alert.messageText = "权限授权失败"
            alert.informativeText = "无法保存文件夹访问权限：\(error.localizedDescription)"
            alert.alertStyle = .warning
            alert.addButton(withTitle: "确定")
            alert.runModal()
        }
    }
    
    @objc private func handleacceptClick() {
        guard let currentURL = self.directoryURL else { return }
        
        let rootURL = URL(fileURLWithPath: "/")
        if currentURL == rootURL {
            return
        }
        
        self.directoryURL = rootURL
    }
}
