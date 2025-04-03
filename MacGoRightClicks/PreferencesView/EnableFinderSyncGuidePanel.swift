//
//  EnableFinderSyncGuidePanel.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/4/3.
//

import Cocoa

class EnableFinderSyncGuidePanel: NSPanel {
    private let titleLabel = NSTextField(labelWithString: NSLocalizedString("设置Finder扩展", comment: "Setup Finder extension title"))
    private let instructionLabel = NSTextField(labelWithString: NSLocalizedString("您使用的系统需要命令来启动访达扩展，请按以下步骤操作：", comment: "Instruction text for enabling Finder extension"))
    
    private let step1Label = NSTextField(labelWithString: NSLocalizedString("1、点下面\"立即设置\"按钮", comment: "Step 1 instruction"))
    private let step2Label = NSTextField(labelWithString: NSLocalizedString("2、在自动弹出的终端窗口，按\"Command+V\"粘贴，然后按\"回车键\"", comment: "Step 2 instruction"))
    private let step3Label = NSTextField(labelWithString: NSLocalizedString("就成功打开访达扩展了。", comment: "Step 3 confirmation"))
    
    private let setupButton = NSButton(title: NSLocalizedString("立即设置", comment: "Setup now button title"), target: nil, action: nil)
    
    private var completion: ((NSApplication.ModalResponse) -> Void)?
    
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
        
        // 配置标题和说明文本
        titleLabel.font = .systemFont(ofSize: 16, weight: .medium)
        titleLabel.alignment = .center
        
        instructionLabel.font = .systemFont(ofSize: 13)
        instructionLabel.lineBreakMode = .byWordWrapping
        instructionLabel.usesSingleLineMode = false
        
        step1Label.font = .systemFont(ofSize: 13)
        step2Label.font = .systemFont(ofSize: 13)
        step2Label.lineBreakMode = .byWordWrapping
        step2Label.usesSingleLineMode = false
        step3Label.font = .systemFont(ofSize: 13)
        
        // 配置自动布局
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        instructionLabel.translatesAutoresizingMaskIntoConstraints = false
        step1Label.translatesAutoresizingMaskIntoConstraints = false
        step2Label.translatesAutoresizingMaskIntoConstraints = false
        step3Label.translatesAutoresizingMaskIntoConstraints = false
        setupButton.translatesAutoresizingMaskIntoConstraints = false
        
        contentView.addSubview(titleLabel)
        contentView.addSubview(instructionLabel)
        contentView.addSubview(step1Label)
        contentView.addSubview(step2Label)
        contentView.addSubview(step3Label)
        contentView.addSubview(setupButton)
        
        // 配置按钮样式
        setupButton.wantsLayer = true
        setupButton.layer?.cornerRadius = 4
        setupButton.bezelStyle = .regularSquare
        setupButton.isBordered = false
        setupButton.layer?.backgroundColor = NSColor.systemBlue.cgColor
        setupButton.font = .systemFont(ofSize: 13)
        setupButton.contentTintColor = .white
        
        // 设置按钮动作
        setupButton.target = self
        setupButton.action = #selector(setupButtonClicked)
        setupButton.bezelStyle = .rounded
        setupButton.keyEquivalent = "\r"
        
        NSLayoutConstraint.activate([
            // 标题布局
            titleLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 20),
            titleLabel.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            
            // 说明文本布局
            instructionLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 20),
            instructionLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 21),
            instructionLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -21),
            
            // 步骤1布局
            step1Label.topAnchor.constraint(equalTo: instructionLabel.bottomAnchor, constant: 15),
            step1Label.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 21),
            step1Label.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -21),
            
            // 步骤2布局
            step2Label.topAnchor.constraint(equalTo: step1Label.bottomAnchor, constant: 10),
            step2Label.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 21),
            step2Label.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -21),
            
            // 步骤3布局
            step3Label.topAnchor.constraint(equalTo: step2Label.bottomAnchor, constant: 10),
            step3Label.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 21),
            step3Label.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -21),
            
            // 按钮布局
            setupButton.topAnchor.constraint(equalTo: step3Label.bottomAnchor, constant: 20),
            setupButton.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            setupButton.widthAnchor.constraint(equalToConstant: 120),
            setupButton.heightAnchor.constraint(equalToConstant: 30),
            setupButton.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -20)
        ])
    }
    
    func begin(completion: @escaping (NSApplication.ModalResponse) -> Void) {
        self.completion = completion
        
        // 设置为面板的关键窗口
        NSApp.activate(ignoringOtherApps: true)
        self.makeKeyAndOrderFront(nil)
        
        // 开始模态会话
        NSApp.runModal(for: self)
    }
    
    @objc private func setupButtonClicked() {
        completion?(.OK)
        NSApp.stopModal()
        close()
    }
    
    override var canBecomeKey: Bool {
        return true
    }
} 
