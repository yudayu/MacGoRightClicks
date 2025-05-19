//
//  TrialReminderPanel.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/3/22.
//


import Cocoa

class TrialReminderPanel: NSPanel {
    var remainingTime: TimeInterval = 0
    
    private lazy var iconImageView: NSImageView = {
        let imageView = NSImageView()
        imageView.image = NSImage(named: "AppIcon")
        imageView.imageScaling = .scaleProportionallyUpOrDown
        return imageView
    }()
    
    private lazy var titleLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("感谢您下载并且使用MacGO右键!", comment: "Thank you for downloading and using MacGO Right Click!"))
        label.font = .systemFont(ofSize: 16, weight: .regular)
        label.textColor = NSColor(red: 0.208, green: 0.208, blue: 0.208, alpha: 1)
        return label
    }()
    
    private lazy var subtitleLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("成为 pro 用户可使用全部功能", comment: "Become a pro user to use all features"))
        label.font = .systemFont(ofSize: 12)
        label.textColor = NSColor(red: 0.208, green: 0.208, blue: 0.208, alpha: 1)
        return label
    }()
    
    private lazy var clockIcon: NSImageView = {
        let imageView = NSImageView(image: NSImage(named: "Clock")!)
        imageView.frame = CGRect(x: 0, y: 0, width: 14, height: 14)
        imageView.alphaValue = 0.4
        return imageView
    }()
    
    private lazy var timeLabel: NSTextField = {
        let label = NSTextField(labelWithString: "")
        label.font = .systemFont(ofSize: 10)
        label.textColor = NSColor(red: 0.463, green: 0.463, blue: 0.463, alpha: 1)
        return label
    }()
        
    var progressIndicators: [NSView] = (0..<7).map { _ in
        let view = NSView(frame: NSRect(x: 0, y: 0, width: 26, height: 3))
        view.wantsLayer = true
        view.layer?.cornerRadius = 1.5
        view.layer?.backgroundColor = NSColor.systemPink.cgColor
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }
    
    private lazy var continueButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("继续", comment: "Continue"), target: self, action: #selector(continueButtonTapped))
        button.bezelStyle = .rounded
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.cornerRadius = 3
        button.bezelStyle = .regularSquare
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
        button.bezelStyle = .regularSquare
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
        button.bezelStyle = .regularSquare
        button.layer?.backgroundColor = NSColor(red: 0.463, green: 0.463, blue: 0.463, alpha: 1.0).cgColor
        button.contentTintColor = .white
        button.font = .systemFont(ofSize: 10)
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
        super.init(contentRect: NSRect(x: 0, y: 0, width: 515, height: 236),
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
        let panel = TrialReminderPanel(contentRect: NSRect(x: 0, y: 0, width: 515, height: 236),
                                       styleMask: [.borderless],
                                       backing: .buffered,
                                       defer: false)
        panel.completion = completion
        panel.updateRemainingTime()
        
        if let screen = NSScreen.main {
            let screenRect = screen.visibleFrame
            let panelHeight = panel.frame.height
            let x = 60.0
            let y = screenRect.height -  panelHeight - 60.0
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
        
        // 设置容器视图的约束，使其填充整个渐变背景视图
        NSLayoutConstraint.activate([
            containerView.leadingAnchor.constraint(equalTo: self.contentView!.leadingAnchor),
            containerView.trailingAnchor.constraint(equalTo: self.contentView!.trailingAnchor),
            containerView.topAnchor.constraint(equalTo: self.contentView!.topAnchor),
            containerView.bottomAnchor.constraint(equalTo: self.contentView!.bottomAnchor)
        ])
        
        // 添加所有子视图到容器视图
        containerView.addSubview(iconImageView)
        containerView.addSubview(titleLabel)
        containerView.addSubview(subtitleLabel)
        containerView.addSubview(clockIcon)
        containerView.addSubview(timeLabel)
        containerView.addSubview(continueButton)
        containerView.addSubview(activateButton)
        containerView.addSubview(purchaseButton)
#if APP_STORE
        activateButton.isHidden = true
#endif
        
        for progressIndicator in progressIndicators {
            containerView.addSubview(progressIndicator)
        }
        
        // 设置约束
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        clockIcon.translatesAutoresizingMaskIntoConstraints = false
        timeLabel.translatesAutoresizingMaskIntoConstraints = false
        continueButton.translatesAutoresizingMaskIntoConstraints = false
        activateButton.translatesAutoresizingMaskIntoConstraints = false
        purchaseButton.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            // 图标约束
            iconImageView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 45),
            iconImageView.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 45),
            iconImageView.widthAnchor.constraint(equalToConstant: 73),
            iconImageView.heightAnchor.constraint(equalToConstant: 73),
            
            // 标题约束
            titleLabel.leadingAnchor.constraint(equalTo: iconImageView.trailingAnchor, constant: 15),
            titleLabel.topAnchor.constraint(equalTo: iconImageView.topAnchor, constant: 8),
            
            // 副标题约束
            subtitleLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 5),
            
            clockIcon.leadingAnchor.constraint(equalTo: subtitleLabel.leadingAnchor),
            clockIcon.topAnchor.constraint(equalTo: subtitleLabel.bottomAnchor, constant: 26),
            
            // 时间标签约束
            timeLabel.leadingAnchor.constraint(equalTo: subtitleLabel.leadingAnchor, constant: 0),
            timeLabel.topAnchor.constraint(equalTo: subtitleLabel.bottomAnchor, constant: 41),
            
            // 按钮约束
            continueButton.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 24),
            continueButton.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -27),
            continueButton.widthAnchor.constraint(equalToConstant: 103),
            continueButton.heightAnchor.constraint(equalToConstant: 16),
            
            activateButton.centerYAnchor.constraint(equalTo: continueButton.centerYAnchor),
            activateButton.leadingAnchor.constraint(equalTo: continueButton.trailingAnchor, constant: 153),
            activateButton.widthAnchor.constraint(equalToConstant: 103),
            activateButton.heightAnchor.constraint(equalToConstant: 16),
            
            purchaseButton.leadingAnchor.constraint(equalTo: activateButton.trailingAnchor, constant: 6),
            purchaseButton.centerYAnchor.constraint(equalTo: activateButton.centerYAnchor, constant: 0),
            purchaseButton.widthAnchor.constraint(equalToConstant: 103),
            purchaseButton.heightAnchor.constraint(equalToConstant: 16),
        ])
        
        //倒计时条约束
        for (index, progressIndicator) in progressIndicators.enumerated() {
            
            NSLayoutConstraint.activate([
                progressIndicator.centerYAnchor.constraint(equalTo: timeLabel.centerYAnchor),
                progressIndicator.widthAnchor.constraint(equalToConstant: 26),
                progressIndicator.heightAnchor.constraint(equalToConstant: 3),
            ])
            
            if index == 0 {
                progressIndicator.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -205).isActive = true
            } else {
                progressIndicator.leadingAnchor.constraint(equalTo: progressIndicators[index - 1].trailingAnchor, constant: 4).isActive = true
            }
        }
    }
    
    // MARK: - Button Actions
    @objc private func continueButtonTapped() {
        NSApp.stopModal()
        self.close()
        if remainingTime <= 0 {
            NSApp.terminate(nil)
        } else {
            completion?()
        }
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
        DispatchQueue.main.async{
            NSApp.stopModal()
            self.close()
        }
#if APP_STORE
        NotificationCenter.default.post(name: Notification.Name("OpenActiveView"), object: nil)
#else
        if let url = URL(string: "https://www.macgopro.com/rightflow/buy") {
            NSWorkspace.shared.open(url)
        }
#endif
    }
}

// MARK: - Public Interface
extension TrialReminderPanel {
    
    func updateRemainingTime() {
        let trialPeriod: TimeInterval = TimeInterval(ActivationManager.shared.trialDays * 24 * 60 * 60) // trialDays 天（秒）
        
        guard let firstLaunchDate = ActivationManager.shared.getFirstLaunchDate() else {
            timeLabel.stringValue = NSLocalizedString("无法获取试用开始时间", comment: "Unable to get trial start time")
            continueButton.title = NSLocalizedString("关闭", comment: "Close")
            return
        }
        
        let now = Date()
        let trialEndDate = firstLaunchDate.addingTimeInterval(trialPeriod)
        remainingTime = trialEndDate.timeIntervalSince(now)
        if now >= trialEndDate {
            timeLabel.stringValue = NSLocalizedString("您的试用期已过", comment: "Trial has expired")
            remainingTime = TimeInterval(0)
            continueButton.title = NSLocalizedString("关闭", comment: "Close")
        } else {
            
            let remainingDays = Int(remainingTime / (24 * 60 * 60))
            let remainingHours = Int((remainingTime.truncatingRemainder(dividingBy: 24 * 60 * 60)) / (60 * 60))
            
            if remainingHours == 0 {
                timeLabel.stringValue = String(format: NSLocalizedString("您的试用时长还剩 %d 天", comment: "Trial time remaining: %d days"), remainingDays)
            } else {
                timeLabel.stringValue = String(format: NSLocalizedString("您的试用时长还剩 %1$d 天 %2$d 小时", comment: "Trial time remaining: %d days %d hours"), remainingDays, remainingHours)
            }
            
            let remaining = remainingDays + (remainingHours >= 12 ? 1 : 0)
            for (index, progressIndicator) in progressIndicators.enumerated() {
                if index < remaining {
                    progressIndicator.layer?.backgroundColor = NSColor(red: 0.946, green: 0.477, blue: 0.477, alpha: 1).cgColor;
                } else {
                    progressIndicator.layer?.backgroundColor = NSColor(red: 0.463, green: 0.463, blue: 0.463, alpha: 1).cgColor;
                }
                
            }
        }
    }
}
