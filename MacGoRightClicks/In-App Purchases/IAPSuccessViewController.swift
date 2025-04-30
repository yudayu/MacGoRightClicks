//
//  IAPSuccessViewController.swift
//  MacGo右键
//
//  Created by Yu Dayu on 2025/3/10.
//

import Cocoa

class IAPSuccessViewController: NSViewController {
    
    // MARK: - 属性
    
    // 回调
    var dismissHandler: (() -> Void)?
    
    // 是否显示终身使用权信息
    public var isLifetimeAccess: Bool = true
    public var isOneYearAccess: Bool = false
    
    // MARK: - 初始化
    
    init(isLifetimeAccess: Bool = true) {
        self.isLifetimeAccess = isLifetimeAccess
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
    
    // MARK: - 生命周期
    
    override func loadView() {
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 558, height: 660))
        self.view.wantsLayer = true
        self.view.layer?.cornerRadius = 10
        self.view.layer?.backgroundColor = NSColor(red: 0.965, green: 0.965, blue: 0.965, alpha: 0.84).cgColor
        // 创建 NSVisualEffectView
        let visualEffectView = NSVisualEffectView(frame: self.view.bounds)
        visualEffectView.wantsLayer = true

        // 设置模糊效果
        visualEffectView.blendingMode = .behindWindow  // 设定模糊效果类型
        visualEffectView.material = .fullScreenUI     // 选择适当的材质效果，例如 .light, .dark, .titlebar, .fullScreenUI 等
        visualEffectView.state = .active              // 激活毛玻璃效果（可用 .inactive，或 .active）

        // 添加到当前视图
        self.view.addSubview(visualEffectView)

        // 设置毛玻璃视图层级，确保它在最上层
        self.view.layer?.insertSublayer(visualEffectView.layer!, at: 0)
    }
    
//    override func viewWillAppear() {
//        super.viewWillAppear()
//        self.view.alphaValue = 0.9
//        
//        self.view.wantsLayer = true
//        
//        self.view.layer?.cornerRadius = 10
//        self.view.layer?.backgroundColor = NSColor(red: 0.965, green: 0.965, blue: 0.965, alpha: 0.84).cgColor
//        // 创建 NSVisualEffectView
//        let visualEffectView = NSVisualEffectView(frame: self.view.bounds)
//        visualEffectView.wantsLayer = true
//
//        // 设置模糊效果
//        visualEffectView.blendingMode = .behindWindow  // 设定模糊效果类型
//        visualEffectView.material = .fullScreenUI     // 选择适当的材质效果，例如 .light, .dark, .titlebar, .fullScreenUI 等
//        visualEffectView.state = .active              // 激活毛玻璃效果（可用 .inactive，或 .active）
//
//        // 添加到当前视图
//        self.view.addSubview(visualEffectView)
//
//        // 设置毛玻璃视图层级，确保它在最上层
//        self.view.layer?.insertSublayer(visualEffectView.layer!, at: 0)
//    }
    
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }
    
    // MARK: - UI设置
    
    private func setupUI() {
        // 标题
        let titleLabel = NSTextField(labelWithString: NSLocalizedString("订购", comment: "Purchase title"))
        titleLabel.font = NSFont.systemFont(ofSize: 14, weight: .bold)
        titleLabel.alignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(titleLabel)
        
        // 成功信息
        let messageLabel = NSTextField(labelWithString: isLifetimeAccess ? 
                                      NSLocalizedString("您已经购买该软件终身使用权", comment: "Lifetime access message") :
                                      NSLocalizedString("您已经成功订阅该软件", comment: "Subscription message"))
        messageLabel.font = NSFont.systemFont(ofSize: 20, weight: .medium)
        messageLabel.textColor = .black
        messageLabel.alignment = .center
        messageLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(messageLabel)
        
        // 附加信息
        let additionalInfoLabel = NSTextField(labelWithString: isLifetimeAccess ?
                                             NSLocalizedString("无需再次购买", comment: "No need to purchase again") :
                                             NSLocalizedString("订阅将自动续费", comment: "Subscription will auto-renew"))
        if isOneYearAccess {
            additionalInfoLabel.stringValue =  NSLocalizedString("过期不自动续费", comment: "Subscription will not auto-renew")
        }
        additionalInfoLabel.font = NSFont.systemFont(ofSize: 20, weight: .medium)
        additionalInfoLabel.textColor = .black
        additionalInfoLabel.alignment = .center
        additionalInfoLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(additionalInfoLabel)
        
        // 隐私政策和使用条款按钮
        let privacyPolicyButton = NSButton(title: NSLocalizedString("隐私政策", comment: "Privacy Policy button"), target: self, action: #selector(privacyPolicyButtonClicked))
        privacyPolicyButton.bezelStyle = .inline
        privacyPolicyButton.isBordered = false
        privacyPolicyButton.font = NSFont.systemFont(ofSize: 12)
        privacyPolicyButton.contentTintColor = NSColor.darkGray
        privacyPolicyButton.translatesAutoresizingMaskIntoConstraints = false
        privacyPolicyButton.alignment = .right
        view.addSubview(privacyPolicyButton)
        
        let termsButton = NSButton(title: NSLocalizedString("使用条款", comment: "Terms button"), target: self, action: #selector(termsButtonClicked))
        termsButton.bezelStyle = .inline
        termsButton.isBordered = false
        termsButton.font = NSFont.systemFont(ofSize: 12)
        termsButton.contentTintColor = NSColor.darkGray
        termsButton.translatesAutoresizingMaskIntoConstraints = false
        termsButton.alignment = .left
        view.addSubview(termsButton)
        
        // 信息图标
        let infoImageView = NSImageView()
        infoImageView.image = NSImage(named: "info")
//        infoImageView.contentTintColor = NSColor.secondaryLabelColor
        infoImageView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(infoImageView)
        
        // 布局约束
        NSLayoutConstraint.activate([
            // 标题
            titleLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 16),
            titleLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            // 成功信息
            messageLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor, constant: 0),
            messageLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 118),
            messageLabel.widthAnchor.constraint(equalToConstant: 300),
            messageLabel.heightAnchor.constraint(equalToConstant: 28),
            
            // 附加信息
            additionalInfoLabel.topAnchor.constraint(equalTo: messageLabel.bottomAnchor, constant: 0),
            additionalInfoLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor, constant: 0),
            messageLabel.widthAnchor.constraint(equalToConstant: 300),
            messageLabel.heightAnchor.constraint(equalToConstant: 28),
            
            // 信息图标
            infoImageView.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -71.6),
            infoImageView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            infoImageView.widthAnchor.constraint(equalToConstant: 14.41),
            infoImageView.heightAnchor.constraint(equalToConstant: 14.4),
            
            // 隐私政策和使用条款按钮
            privacyPolicyButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -47),
            privacyPolicyButton.trailingAnchor.constraint(equalTo: view.centerXAnchor, constant: -5),
            
            termsButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -47),
            termsButton.leadingAnchor.constraint(equalTo: view.centerXAnchor, constant: 5),
        ])
        
        // 添加点击手势以关闭视图
        let clickGesture = NSClickGestureRecognizer(target: self, action: #selector(viewClicked))
        view.addGestureRecognizer(clickGesture)
    }
    
    // MARK: - 事件处理
    
    @objc private func viewClicked() {
        dismiss(nil)
        dismissHandler?()
    }
    
    @objc private func privacyPolicyButtonClicked() {
        // 打开隐私政策和使用条款页面
        if let url = URL(string: "https://www.macgopro.com/protocol?key=privacy_policy") {
            NSWorkspace.shared.open(url)
        }
    }
    
    @objc private func termsButtonClicked() {
        // Handle privacy policy button click
        //https://www.macgopro.com/protocol?key=license_agreement
        if let url = URL(string: "https://www.macgopro.com/protocol?key=license_agreement") {
            NSWorkspace.shared.open(url)
        }
    }
}
