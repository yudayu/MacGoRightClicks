//
//  WebLinkPanel.swift
//  MacGo右键
//
//  Created by Yu Dayu on 2025/2/26.
//

import Cocoa

class WebLinkPanel: NSPanel {
    private let urlLabel = NSTextField(labelWithString: NSLocalizedString("链接地址", comment: "Web link URL label"))
    private let nameLabel = NSTextField(labelWithString: NSLocalizedString("名称", comment: "Name label"))
    
    private let urlField = NSTextField()
    private let nameField = NSTextField()
    
    private let confirmButton = NSButton(title: NSLocalizedString("确定", comment: "Confirm button title"), target: nil, action: nil)
    private let cancelButton = NSButton(title: NSLocalizedString("取消", comment: "Cancel button title"), target: nil, action: nil)
    
    private var completion: ((NSApplication.ModalResponse, String, String) -> Void)?
    
    public convenience init() {
        self.init(contentRect: NSRect(x: 0, y: 0, width: 515, height: 236),
                                styleMask: [.titled, .closable, .miniaturizable],
                                backing: .buffered,
                                defer: false)
        
    }
    
    override init(contentRect: NSRect, 
                 styleMask style: NSWindow.StyleMask, 
                 backing backingStoreType: NSWindow.BackingStoreType, 
                 defer flag: Bool) {
        super.init(contentRect: contentRect, 
                  styleMask: [.borderless],  // 移除标题栏
                  backing: .buffered,
                  defer: false)
        
        self.isMovableByWindowBackground = true
        self.backgroundColor = .clear  // 清除背景色以便应用渐变
        self.hasShadow = true
        self.level = .modalPanel
        
        // 设置圆角和背景渐变
        self.contentView?.wantsLayer = true
        if let layer = self.contentView?.layer {
            layer.cornerRadius = 8
            
            // 创建渐变
            let gradient = CAGradientLayer()
            gradient.frame = contentRect
            gradient.cornerRadius = 8
            
            // 设置渐变色
            gradient.colors = [
                NSColor(white: 1.0, alpha: 0.95).cgColor,
                NSColor(white: 0.98, alpha: 0.95).cgColor
            ]
            gradient.locations = [0.0, 1.0]
            
            layer.addSublayer(gradient)
        }
        
        setupUI()
    }
    
    private func setupUI() {
        guard let contentView = self.contentView else { return }
        
        // 配置文本框
        urlField.isEditable = true
        urlField.isSelectable = true
        urlField.font = .systemFont(ofSize: 12)
        urlField.font = .systemFont(ofSize: 12)
        
        nameField.isEditable = true
        nameField.isSelectable = true
        nameField.font = .systemFont(ofSize: 12)
        nameLabel.font = .systemFont(ofSize: 12)
        
        // 配置输入框
        urlField.translatesAutoresizingMaskIntoConstraints = false
        nameField.translatesAutoresizingMaskIntoConstraints = false
        urlLabel.translatesAutoresizingMaskIntoConstraints = false
        nameLabel.translatesAutoresizingMaskIntoConstraints = false
        confirmButton.translatesAutoresizingMaskIntoConstraints = false
        cancelButton.translatesAutoresizingMaskIntoConstraints = false
        
        contentView.addSubview(urlLabel)
        contentView.addSubview(nameLabel)
        contentView.addSubview(urlField)
        contentView.addSubview(nameField)
        contentView.addSubview(confirmButton)
        contentView.addSubview(cancelButton)
        
        // 配置文本框样式
        urlField.wantsLayer = true
        urlField.layer?.cornerRadius = 4
        urlField.layer?.backgroundColor = NSColor.white.cgColor
        urlField.layer?.borderWidth = 1
        urlField.layer?.borderColor = NSColor.gray.withAlphaComponent(0.2).cgColor
        urlField.focusRingType = .none
        
        nameField.wantsLayer = true
        nameField.layer?.cornerRadius = 4
        nameField.layer?.backgroundColor = NSColor.white.cgColor
        nameField.layer?.borderWidth = 1
        nameField.layer?.borderColor = NSColor.gray.withAlphaComponent(0.2).cgColor
        nameField.focusRingType = .none
        
        // 配置按钮样式
        confirmButton.wantsLayer = true
        confirmButton.layer?.cornerRadius = 4
        confirmButton.bezelStyle = .regularSquare
        confirmButton.isBordered = false
        confirmButton.layer?.backgroundColor = NSColor.systemBlue.cgColor
        confirmButton.font = .systemFont(ofSize: 13)
        confirmButton.contentTintColor = .white
        
        cancelButton.wantsLayer = true
        cancelButton.layer?.cornerRadius = 4
        cancelButton.bezelStyle = .regularSquare
        cancelButton.isBordered = false
        cancelButton.layer?.backgroundColor = NSColor.gray.withAlphaComponent(0.1).cgColor
        cancelButton.font = .systemFont(ofSize: 13)
        cancelButton.contentTintColor = .black
         
//        // 设置按钮文字颜色
//        let confirmAttributes: [NSAttributedString.Key: Any] = [
//            .foregroundColor: NSColor.white,
//            .font: NSFont.systemFont(ofSize: 13)
//        ]
//        confirmButton.attributedTitle = NSAttributedString(string: "确定", attributes: confirmAttributes)
//        
//        let cancelAttributes: [NSAttributedString.Key: Any] = [
//            .foregroundColor: NSColor.black,
//            .font: NSFont.systemFont(ofSize: 13)
//        ]
//        cancelButton.attributedTitle = NSAttributedString(string: "取消", attributes: cancelAttributes)
        
        // 调整文本框的内边距
        urlField.cell?.setAccessibilityFrame(NSRect(x: 8, y: 0, width: 0, height: 0))
        nameField.cell?.setAccessibilityFrame(NSRect(x: 8, y: 0, width: 0, height: 0))
        
        // 设置按钮动作
        confirmButton.target = self
        confirmButton.action = #selector(confirmButtonClicked)
        confirmButton.bezelStyle = .rounded
        confirmButton.keyEquivalent = "\r"
        
        cancelButton.target = self
        cancelButton.action = #selector(cancelButtonClicked)
        cancelButton.bezelStyle = .rounded
        cancelButton.keyEquivalent = "\u{1b}" // ESC key
        
        NSLayoutConstraint.activate([
            // URL输入框布局
            urlLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 20),
            urlLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 21),
            
            urlField.topAnchor.constraint(equalTo: urlLabel.bottomAnchor, constant: 10),
            urlField.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 21),
            urlField.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -21),
            urlField.heightAnchor.constraint(equalToConstant: 30),
            
            // 名称输入框布局
            nameLabel.topAnchor.constraint(equalTo: urlField.bottomAnchor, constant: 10),
            nameLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 21),
            
            nameField.topAnchor.constraint(equalTo: nameLabel.bottomAnchor, constant: 10),
            nameField.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 21),
            nameField.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -21),
            nameField.heightAnchor.constraint(equalToConstant: 30),
            
            // 按钮布局
            confirmButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -27),
            confirmButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -132),
            confirmButton.widthAnchor.constraint(equalToConstant: 103),
            confirmButton.heightAnchor.constraint(equalToConstant: 16),
            
            cancelButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -27),
            cancelButton.leadingAnchor.constraint(equalTo: confirmButton.trailingAnchor, constant: 6),
            cancelButton.widthAnchor.constraint(equalToConstant: 103),
            cancelButton.heightAnchor.constraint(equalToConstant: 16),
        ])
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleBecomeKey),
            name: NSWindow.didBecomeKeyNotification,
            object: self
        )
    }
    
    @objc private func handleBecomeKey() {
        self.makeFirstResponder(urlField)
    }
    
    func begin(completion: @escaping (NSApplication.ModalResponse, String, String) -> Void) {
        self.completion = completion
        
        // 设置为面板的关键窗口并成为第一响应者
        NSApp.activate(ignoringOtherApps: true)
        self.makeKeyAndOrderFront(nil)
        self.makeFirstResponder(urlField)  // 直接设置 urlField 为第一响应者
        
        // 开始模态会话
        NSApp.runModal(for: self)
    }
    
    @objc private func confirmButtonClicked() {
        completion?(.OK, urlField.stringValue, nameField.stringValue)
        NSApp.stopModal()
        close()
    }
    
    @objc private func cancelButtonClicked() {
        completion?(.cancel, "", "")
        NSApp.stopModal()
        close()
    }
    
    override var canBecomeKey: Bool {
        return true
    }
} 
