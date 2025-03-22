//
//  TrialReminderPanel.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/3/22.
//


import Cocoa

import Cocoa

class TrialReminderPanel: NSPanel {
    private lazy var iconImageView: NSImageView = {
        let imageView = NSImageView()
        imageView.image = NSImage(named: "AppIcon")
        imageView.imageScaling = .scaleProportionallyUpOrDown
        return imageView
    }()
    
    private lazy var titleLabel: NSTextField = {
        let label = NSTextField(labelWithString: "感谢您下载并且使用MacGO右键!")
        label.font = .systemFont(ofSize: 16, weight: .medium)
        return label
    }()
    
    private lazy var subtitleLabel: NSTextField = {
        let label = NSTextField(labelWithString: "成为 pro 用户可使用全部功能")
        label.font = .systemFont(ofSize: 14)
        label.textColor = .secondaryLabelColor
        return label
    }()
    
    private lazy var timeLabel: NSTextField = {
        let label = NSTextField(labelWithString: "您的试用时长还剩 6 天 12小时")
        label.font = .systemFont(ofSize: 14)
        label.textColor = .secondaryLabelColor
        return label
    }()
    
    private lazy var progressView: NSView = {
        let view = NSView()
        view.wantsLayer = true
        view.layer?.cornerRadius = 2
        view.layer?.backgroundColor = NSColor.tertiaryLabelColor.cgColor
        return view
    }()
    
    private lazy var progressIndicator: NSView = {
        let view = NSView()
        view.wantsLayer = true
        view.layer?.cornerRadius = 2
        view.layer?.backgroundColor = NSColor.systemPink.cgColor
        return view
    }()
    
    private lazy var continueButton: NSButton = {
        let button = NSButton(title: "继续", target: self, action: #selector(continueButtonTapped))
        button.bezelStyle = .rounded
        return button
    }()
    
    private lazy var activateButton: NSButton = {
        let button = NSButton(title: "激活软件", target: self, action: #selector(activateButtonTapped))
        button.bezelStyle = .rounded
        button.contentTintColor = .white
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor.systemBlue.cgColor
        return button
    }()
    
    private lazy var purchaseButton: NSButton = {
        let button = NSButton(title: "前往购买", target: self, action: #selector(purchaseButtonTapped))
        button.bezelStyle = .rounded
        return button
    }()
    
    override init(contentRect: NSRect, styleMask style: NSWindow.StyleMask, backing backingStoreType: NSWindow.BackingStoreType, defer flag: Bool) {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 515, height: 236),
                  styleMask: [.borderless],
                  backing: .buffered,
                  defer: true)
        
        self.isMovableByWindowBackground = true
        self.backgroundColor = .windowBackgroundColor
        self.hasShadow = true
        self.level = .floating
        
        setupUI()
    }
    
    private func setupUI() {
        let contentView = self.contentView!
        
        // 添加所有子视图
        contentView.addSubview(iconImageView)
        contentView.addSubview(titleLabel)
        contentView.addSubview(subtitleLabel)
        contentView.addSubview(timeLabel)
        contentView.addSubview(progressView)
        progressView.addSubview(progressIndicator)
        contentView.addSubview(continueButton)
        contentView.addSubview(activateButton)
        contentView.addSubview(purchaseButton)
        
        // 设置约束
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        timeLabel.translatesAutoresizingMaskIntoConstraints = false
        progressView.translatesAutoresizingMaskIntoConstraints = false
        progressIndicator.translatesAutoresizingMaskIntoConstraints = false
        continueButton.translatesAutoresizingMaskIntoConstraints = false
        activateButton.translatesAutoresizingMaskIntoConstraints = false
        purchaseButton.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            // 图标约束
            iconImageView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            iconImageView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 20),
            iconImageView.widthAnchor.constraint(equalToConstant: 60),
            iconImageView.heightAnchor.constraint(equalToConstant: 60),
            
            // 标题约束
            titleLabel.leadingAnchor.constraint(equalTo: iconImageView.trailingAnchor, constant: 15),
            titleLabel.topAnchor.constraint(equalTo: iconImageView.topAnchor, constant: 5),
            
            // 副标题约束
            subtitleLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 8),
            
            // 时间标签约束
            timeLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            timeLabel.topAnchor.constraint(equalTo: iconImageView.bottomAnchor, constant: 20),
            
            // 进度条背景约束
            progressView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            progressView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            progressView.topAnchor.constraint(equalTo: timeLabel.bottomAnchor, constant: 10),
            progressView.heightAnchor.constraint(equalToConstant: 4),
            
            // 进度条指示器约束
            progressIndicator.leadingAnchor.constraint(equalTo: progressView.leadingAnchor),
            progressIndicator.widthAnchor.constraint(equalTo: progressView.widthAnchor, multiplier: 0.85),
            progressIndicator.topAnchor.constraint(equalTo: progressView.topAnchor),
            progressIndicator.bottomAnchor.constraint(equalTo: progressView.bottomAnchor),
            
            // 按钮约束
            continueButton.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            continueButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -20),
            continueButton.widthAnchor.constraint(equalToConstant: 80),
            
            activateButton.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            activateButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -20),
            activateButton.widthAnchor.constraint(equalToConstant: 100),
            
            purchaseButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            purchaseButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -20),
            purchaseButton.widthAnchor.constraint(equalToConstant: 80)
        ])
    }
    
    // MARK: - Button Actions
    @objc private func continueButtonTapped() {
        self.close()
    }
    
    @objc private func activateButtonTapped() {
        // 实现激活逻辑
    }
    
    @objc private func purchaseButtonTapped() {
        // 实现购买逻辑
    }
}

// MARK: - Public Interface
extension TrialReminderPanel {
    static func show() {
        let panel = TrialReminderPanel(contentRect: NSRect(x: 0, y: 0, width: 515, height: 236),
                                     styleMask: [.borderless],
                                     backing: .buffered,
                                     defer: false)
        panel.center()
        panel.makeKeyAndOrderFront(nil)
    }
    
    func updateRemainingTime(days: Int, hours: Int) {
        timeLabel.stringValue = "您的试用时长还剩 \(days) 天 \(hours)小时"
        let progress = Float(days * 24 + hours) / Float(7 * 24) // 假设总试用期为7天
        progressIndicator.widthAnchor.constraint(equalTo: progressView.widthAnchor, multiplier: CGFloat(progress))
    }
} 
