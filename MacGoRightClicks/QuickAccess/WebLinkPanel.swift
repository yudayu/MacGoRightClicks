//
//  WebLinkPanel.swift
//  MacGo右键
//
//  Created by Yu Dayu on 2025/2/26.
//

import Cocoa

class WebLinkPanel: NSPanel {
    private let urlLabel = NSTextField(labelWithString: "链接地址")
    private let nameLabel = NSTextField(labelWithString: "名称")
    
    private let urlField = NSTextField()
    private let nameField = NSTextField()
    
    private let confirmButton = NSButton(title: "确定", target: nil, action: nil)
    private let cancelButton = NSButton(title: "取消", target: nil, action: nil)
    
    private var completion: ((NSApplication.ModalResponse, String, String) -> Void)?
    
    public convenience init() {
        self.init(contentRect: NSRect(x: 0, y: 0, width: 515, height: 236),
                                styleMask: [.titled, .closable, .miniaturizable],
                                backing: .buffered,
                                defer: false)
        
    }
    
    override var canBecomeKey: Bool {
        return true
    }
    
    override init(contentRect: NSRect, 
                 styleMask style: NSWindow.StyleMask, 
                 backing backingStoreType: NSWindow.BackingStoreType, 
                 defer flag: Bool) {
        super.init(contentRect: contentRect, 
                  styleMask: [.titled, .closable, .miniaturizable],
                  backing: .buffered,
                  defer: false)
        self.title = "添加网页链接"
        self.contentView = NSView(frame: contentRect)
        self.isReleasedWhenClosed = false
        self.level = .modalPanel  // 设置窗口级别为模态面板
        self.isMovableByWindowBackground = true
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
} 
