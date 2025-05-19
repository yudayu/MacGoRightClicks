//
//  TrialExpiredPanel.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/3/22.
//

import Cocoa

class TrialExpiredPanel: NSPanel {
    
    private lazy var iconImageView: NSImageView = {
        let imageView = NSImageView()
        imageView.image = NSImage(named: "AppIcon")
        imageView.imageScaling = .scaleProportionallyUpOrDown
        return imageView
    }()
    
    private lazy var messageLabel: NSTextField = {
        let label = NSTextField(wrappingLabelWithString: NSLocalizedString("软件试用期已过或未正确激活，请激活后继续使用！", comment: ""))
        label.isSelectable = false
        label.font = .systemFont(ofSize: 16)
        label.maximumNumberOfLines = 0
        label.textColor = .black
        label.alignment = .left
        return label
    }()
    
    private lazy var closeButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("关闭", comment: "Close"), target: self, action: #selector(closeButtonTapped))
        button.bezelStyle = .rounded
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.cornerRadius = 3
        button.layer?.backgroundColor = NSColor(red: 0.463, green: 0.463, blue: 0.463, alpha: 1.0).cgColor
        button.contentTintColor = .white
        button.font = .systemFont(ofSize: 10)
        return button
    }()
    
    private lazy var activateButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("激活软件", comment: "Activate Software"), target: self, action: #selector(activateButtonTapped))
        button.bezelStyle = .rounded
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.cornerRadius = 3
        button.layer?.backgroundColor = NSColor(red: 0.008, green: 0.337, blue: 1, alpha: 1.0).cgColor
        button.contentTintColor = .white
        button.font = .systemFont(ofSize: 10)
        return button
    }()
    
    private lazy var purchaseButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("前往购买", comment: "Go to Purchase"), target: self, action: #selector(purchaseButtonTapped))
        button.bezelStyle = .rounded
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.cornerRadius = 3
        button.layer?.backgroundColor = NSColor(red: 0.463, green: 0.463, blue: 0.463, alpha: 1.0).cgColor
        button.contentTintColor = .white
        button.font = .systemFont(ofSize: 10)
        return button
    }()
    
    private class GradientBackgroundView: NSView {
        override func draw(_ dirtyRect: NSRect) {
            let gradient = NSGradient(colors: [
                NSColor(red: 0.95, green: 0.95, blue: 1.0, alpha: 1.0),
                NSColor(red: 1.0, green: 0.95, blue: 0.95, alpha: 1.0)
            ])
            
            let path = NSBezierPath(roundedRect: bounds, xRadius: 10, yRadius: 10)
            gradient?.draw(in: path, angle: 45)
        }
    }
    
    override init(contentRect: NSRect, styleMask style: NSWindow.StyleMask, backing backingStoreType: NSWindow.BackingStoreType, defer flag: Bool) {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 400, height: 160),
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
    
    private func setupUI() {
        // 创建一个容器视图来持有所有控件
        let containerView = NSView()
        containerView.translatesAutoresizingMaskIntoConstraints = false
        
        // 将容器视图添加到渐变背景视图上
        self.contentView?.addSubview(containerView)
        
        // 设置容器视图的约束，使其填充整个渐变背景视图
        NSLayoutConstraint.activate([
            containerView.leadingAnchor.constraint(equalTo: self.contentView!.leadingAnchor),
            containerView.trailingAnchor.constraint(equalTo: self.contentView!.trailingAnchor),
            containerView.topAnchor.constraint(equalTo: self.contentView!.topAnchor),
            containerView.bottomAnchor.constraint(equalTo: self.contentView!.bottomAnchor)
        ])
        
        // 添加所有子视图到容器视图
        containerView.addSubview(iconImageView)
        containerView.addSubview(messageLabel)
        containerView.addSubview(closeButton)
        containerView.addSubview(activateButton)
        containerView.addSubview(purchaseButton)
        
        // 设置约束
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        messageLabel.translatesAutoresizingMaskIntoConstraints = false
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        activateButton.translatesAutoresizingMaskIntoConstraints = false
        purchaseButton.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            // 图标约束
            iconImageView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 20),
            iconImageView.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 20),
            iconImageView.widthAnchor.constraint(equalToConstant: 73),
            iconImageView.heightAnchor.constraint(equalToConstant: 73),
            
            // 消息标签约束
            messageLabel.leadingAnchor.constraint(equalTo: iconImageView.trailingAnchor, constant: 20),
            messageLabel.topAnchor.constraint(equalTo: iconImageView.topAnchor, constant: 10),
            messageLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -20),
            messageLabel.heightAnchor.constraint(equalToConstant:40),
            
            // 按钮约束
            closeButton.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 20),
            closeButton.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -20),
            closeButton.widthAnchor.constraint(equalToConstant: 100),
            closeButton.heightAnchor.constraint(equalToConstant: 16),
            
            activateButton.centerYAnchor.constraint(equalTo: closeButton.centerYAnchor),
            activateButton.centerXAnchor.constraint(equalTo: containerView.centerXAnchor, constant: 0),
            activateButton.widthAnchor.constraint(equalToConstant: 100),
            activateButton.heightAnchor.constraint(equalToConstant: 16),
            
            purchaseButton.centerYAnchor.constraint(equalTo: activateButton.centerYAnchor),
            purchaseButton.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -20),
            purchaseButton.widthAnchor.constraint(equalToConstant: 100),
            purchaseButton.heightAnchor.constraint(equalToConstant: 16),
        ])
        
        #if APP_STORE
        activateButton.isHidden = true
        #endif
    }
    
    // MARK: - Button Actions
    @objc private func closeButtonTapped() {
        NSApp.stopModal()
        NSApp.terminate(nil)
    }
    
    @objc private func activateButtonTapped() {
#if APP_STORE
        NotificationCenter.default.post(name: Notification.Name("OpenActiveView"), object: nil)
#else
        NotificationCenter.default.post(name: Notification.Name("OpenActiveView"), object: nil)
#endif
        NSApp.stopModal()
        self.close()
    }
    
    @objc private func purchaseButtonTapped() {
#if APP_STORE
        NotificationCenter.default.post(name: Notification.Name("OpenActiveView"), object: nil)
#else
        if let url = URL(string: "https://www.macgopro.com/rightflow/buy") {
            NSWorkspace.shared.open(url)
        }
#endif
        NSApp.stopModal()
        self.close()
    }
}

// MARK: - Public Interface
extension TrialExpiredPanel {
    
    static func show() {
        let panel = TrialExpiredPanel(contentRect: NSRect(x: 0, y: 0, width: 400, height: 200),
                                      styleMask: [.borderless],
                                      backing: .buffered,
                                      defer: false)
        
        if let screen = NSScreen.main {
            let screenRect = screen.visibleFrame
            let panelHeight = panel.frame.height
            let x = (screenRect.width - panel.frame.width) / 2
            let y = (screenRect.height - panelHeight) / 2
            panel.setFrameOrigin(NSPoint(x: x, y: y))
        }
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        
        NSApp.runModal(for: panel)
    }
} 
