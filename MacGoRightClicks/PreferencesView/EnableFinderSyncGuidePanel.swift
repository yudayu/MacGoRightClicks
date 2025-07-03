//
//  EnableFinderSyncGuidePanel.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/4/3.
//


import Cocoa

class EnableFinderSyncGuidePanel: NSPanel {
    
    var currentVersion: OperatingSystemVersion = {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return version
    }()
    
    private lazy var titleLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("设置Finder扩展", comment: "Set up Finder Extension"))
        label.font = .systemFont(ofSize: 18, weight: .regular)
        label.textColor = .black
        return label
    }()
    
    private lazy var descriptionLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("您使用的系统需要命令来启动访达扩展，请按以下步骤操作：", comment: "Instruction text for enabling Finder extension"))
        label.font = .systemFont(ofSize: 14)
        label.lineBreakMode = .byWordWrapping
        label.textColor = .black
        return label
    }()
    
    private lazy var stepsLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("1、点下面\"立即设置\"按钮\n2、在自动弹出的终端窗口，按\"Command+V\"粘贴，然后按\"回车键\"就成功打开访达扩展了。", comment: "Steps for enabling Finder extension"))
        label.font = .systemFont(ofSize: 14)
        label.lineBreakMode = .byWordWrapping
        label.textColor = .black
        return label
    }()
    
    private lazy var countdownBackgroundView: NSView = {
        let view = NSView()
        view.wantsLayer = true
        view.layer?.backgroundColor = NSColor.white.cgColor
        view.layer?.cornerRadius = 15
        return view
    }()
    
    private lazy var countdownLabel: NSTextField = {
        let label = NSTextField(labelWithString: "5")
        label.font = .systemFont(ofSize: 14)
        label.textColor = .black
        label.alignment = .center
        label.isEditable = false
        label.isBordered = false
        label.backgroundColor = .clear
        return label
    }()
    
    private lazy var setupButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("立即设置", comment: "Set up now button"), target: self, action: #selector(setupButtonTapped))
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
    
    private var countdownTimer: Timer?
    private var countdown = 6
    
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
        
        if currentVersion.majorVersion < 15 || (currentVersion.majorVersion == 15 && currentVersion.minorVersion > 2) {
            descriptionLabel.stringValue = NSLocalizedString("要启用完整功能，请在系统设置中启用 Finder 扩展", comment: "Instruction for enabling Finder extension in system settings")
            stepsLabel.stringValue = NSLocalizedString("1. 打开\"系统设置\"\n2. 点击\"隐私与安全性\"\n3. 选择\"扩展\" > \"Finder 扩展\"\n4. 勾选\"MacGO右键\"\n您也可以稍后在设置中手动启用。", comment: "Steps for enabling Finder extension in system settings")
            countdownBackgroundView.isHidden = true
            countdownLabel.isHidden = true
        }
        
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
        containerView.addSubview(countdownBackgroundView)
        containerView.addSubview(countdownLabel)
        containerView.addSubview(setupButton)
        
        // 设置约束
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        descriptionLabel.translatesAutoresizingMaskIntoConstraints = false
        stepsLabel.translatesAutoresizingMaskIntoConstraints = false
        countdownBackgroundView.translatesAutoresizingMaskIntoConstraints = false
        countdownLabel.translatesAutoresizingMaskIntoConstraints = false
        setupButton.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            // 标题约束
            titleLabel.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 64),
            titleLabel.centerXAnchor.constraint(equalTo: containerView.centerXAnchor, constant: 0),
            
            // 描述文本约束
            descriptionLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 36),
            descriptionLabel.widthAnchor.constraint(equalToConstant: 430),
            descriptionLabel.centerXAnchor.constraint(equalTo: containerView.centerXAnchor),
//            descriptionLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 40),
//            descriptionLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -40),
//            
            // 步骤1约束
            stepsLabel.topAnchor.constraint(equalTo: descriptionLabel.bottomAnchor, constant: 17),
            stepsLabel.widthAnchor.constraint(equalToConstant: 430),
            stepsLabel.centerXAnchor.constraint(equalTo: containerView.centerXAnchor),
//            stepsLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 40),
//            stepsLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -40),
            
            // 倒计时背景约束
            countdownBackgroundView.centerXAnchor.constraint(equalTo: containerView.centerXAnchor),
            countdownBackgroundView.topAnchor.constraint(equalTo: stepsLabel.bottomAnchor, constant: 20),
            countdownBackgroundView.widthAnchor.constraint(equalToConstant: 30),
            countdownBackgroundView.heightAnchor.constraint(equalToConstant: 30),
            
            // 倒计时标签约束
            countdownLabel.centerXAnchor.constraint(equalTo: countdownBackgroundView.centerXAnchor),
            countdownLabel.centerYAnchor.constraint(equalTo: countdownBackgroundView.centerYAnchor, constant: 6),
            countdownLabel.widthAnchor.constraint(equalToConstant: 30),
            countdownLabel.heightAnchor.constraint(equalToConstant: 30),
            
            // 设置按钮约束
            setupButton.centerXAnchor.constraint(equalTo: containerView.centerXAnchor),
            setupButton.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -45),
            setupButton.widthAnchor.constraint(equalToConstant: 174),
            setupButton.heightAnchor.constraint(equalToConstant: 30)
        ])
        
        if currentVersion.majorVersion == 15 && currentVersion.minorVersion < 2  {
            setupButton.isEnabled = false
            startCountdown()
        }
    }
    
    private func startCountdown() {
        countdownTimer = Timer(timeInterval: 1.0, target: self, selector: #selector(updateCountdown), userInfo: nil, repeats: true)
        RunLoop.main.add(countdownTimer!, forMode: .common)
    }
    
    @objc private func updateCountdown() {
        countdown -= 1
        countdownLabel.stringValue = "\(countdown - 1)"
        
        if countdown <= 0 {
            countdownTimer?.invalidate()
            countdownTimer = nil
            
            // 倒计时结束后1秒隐藏倒计时标签和背景并启用按钮
            self.countdownBackgroundView.isHidden = true
            self.countdownLabel.isHidden = true
            self.setupButton.isEnabled = true
        }
    }
    
    deinit {
        countdownTimer?.invalidate()
        countdownTimer = nil
    }
    
    @objc private func setupButtonTapped() {
        NSApp.stopModal()
        self.close()
        completion?()
    }
}
