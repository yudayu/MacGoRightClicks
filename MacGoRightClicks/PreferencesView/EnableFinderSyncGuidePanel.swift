//
//  EnableFinderSyncGuidePanel.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/4/3.
//


import Cocoa

class EnableFinderSyncGuidePanel: NSPanel {
    
    private lazy var titleLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("设置Finder扩展", comment: "Set up Finder Extension"))
        label.font = .systemFont(ofSize: 18, weight: .regular)
        label.textColor = .black
        return label
    }()
    
    private lazy var descriptionLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("您使用的系统需要命令来启动访达扩展，请按以下步骤操作：", comment: "Your system needs commands to start the Finder extension, please follow these steps:"))
        label.font = .systemFont(ofSize: 14)
        label.lineBreakMode = .byWordWrapping
        label.textColor = .black
        return label
    }()
    
    private lazy var stepsLabel: NSTextField = {
        let label = NSTextField(labelWithString: "1、点下面“立即设置”按钮\n2、在自动弹出的终端窗口，按“Command+V”粘贴，然后按“回车键”就成功打开访达扩展了。")
        label.font = .systemFont(ofSize: 14)
        label.lineBreakMode = .byWordWrapping
        label.textColor = .black
        return label
    }()
    
    private lazy var setupButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("立即设置", comment: "Set up now"), target: self, action: #selector(setupButtonTapped))
        button.bezelStyle = .rounded
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.cornerRadius = 13.5
        button.bezelStyle = .regularSquare
        button.layer?.backgroundColor = NSColor.systemBlue.cgColor
        button.contentTintColor = .white
        button.font = .systemFont(ofSize: 14)
        return button
    }()
    
    private class GradientBackgroundView: NSView {
        override func draw(_ dirtyRect: NSRect) {
            let gradient = NSGradient(colors: [
                NSColor(red: 0.95, green: 0.95, blue: 1.0, alpha: 1.0),  // 浅蓝白色
                NSColor(red: 1.0, green: 0.95, blue: 0.95, alpha: 1.0)   // 浅粉白色
            ])
            
            let path = NSBezierPath(roundedRect: bounds, xRadius: 10, yRadius: 10)
            gradient?.draw(in: path, angle: 45)
        }
    }
    
    override init(contentRect: NSRect, styleMask style: NSWindow.StyleMask, backing backingStoreType: NSWindow.BackingStoreType, defer flag: Bool) {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 512, height: 354),
                  styleMask: [.borderless],
                  backing: .buffered,
                  defer: true)
        
        self.isMovableByWindowBackground = true
        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = true
        self.level = .floating
        
        // 设置窗口圆角和渐变背景
        self.contentView = GradientBackgroundView()
        self.contentView?.wantsLayer = true
        self.contentView?.layer?.cornerRadius = 10
        self.contentView?.layer?.masksToBounds = true
        
        setupUI()
    }
    
    private var completion: (() -> Void)?
    
    static func show(completion: @escaping () -> Void) {
        let panel = EnableFinderSyncGuidePanel(contentRect: NSRect(x: 0, y: 0, width: 512, height: 354),
                                             styleMask: [.borderless],
                                             backing: .buffered,
                                             defer: false)
        panel.completion = completion
        
        if let screen = NSScreen.main {
            let screenRect = screen.visibleFrame
            let x = (screenRect.width - panel.frame.width) / 2
            let y = (screenRect.height - panel.frame.height) / 2
            panel.setFrameOrigin(NSPoint(x: x, y: y))
        }
        
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        
        NSApp.runModal(for: panel)
    }
    
    private func setupUI() {
        // 创建一个容器视图来持有所有控件
        let containerView = NSView()
        containerView.translatesAutoresizingMaskIntoConstraints = false
        
        // 将容器视图添加到渐变背景视图上
        self.contentView?.addSubview(containerView)
        
        // 设置容器视图的约束
        NSLayoutConstraint.activate([
            containerView.leadingAnchor.constraint(equalTo: self.contentView!.leadingAnchor),
            containerView.trailingAnchor.constraint(equalTo: self.contentView!.trailingAnchor),
            containerView.topAnchor.constraint(equalTo: self.contentView!.topAnchor),
            containerView.bottomAnchor.constraint(equalTo: self.contentView!.bottomAnchor)
        ])
        
        // 添加所有子视图到容器视图
        containerView.addSubview(titleLabel)
        containerView.addSubview(descriptionLabel)
        containerView.addSubview(stepsLabel)
        containerView.addSubview(setupButton)
        
        // 设置约束
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        descriptionLabel.translatesAutoresizingMaskIntoConstraints = false
        stepsLabel.translatesAutoresizingMaskIntoConstraints = false
        setupButton.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            // 标题约束
            titleLabel.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 64),
            titleLabel.centerXAnchor.constraint(equalTo: containerView.centerXAnchor, constant: 0),
            
            // 描述文本约束
            descriptionLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 36),
            descriptionLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 40),
            descriptionLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -40),
            
            // 步骤1约束
            stepsLabel.topAnchor.constraint(equalTo: descriptionLabel.bottomAnchor, constant: 17),
            stepsLabel.widthAnchor.constraint(equalToConstant: 430),
            stepsLabel.centerXAnchor.constraint(equalTo: containerView.centerXAnchor),
//            stepsLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 40),
//            stepsLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -40),
            
            
            // 设置按钮约束
            setupButton.centerXAnchor.constraint(equalTo: containerView.centerXAnchor),
            setupButton.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -45),
            setupButton.widthAnchor.constraint(equalToConstant: 174),
            setupButton.heightAnchor.constraint(equalToConstant: 30)
        ])
    }
    
    @objc private func setupButtonTapped() {
        NSApp.stopModal()
        self.close()
        completion?()
    }
}
