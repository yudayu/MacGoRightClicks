//
//  ContactUsViewController.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//


import Cocoa

class ContactUsViewController: NSViewController {
    
    private var contactUsView: ContactUsView {
        return view as! ContactUsView
    }
    
    private let containerView: NSView = {
            let view = NSView()
            view.wantsLayer = true
            view.layer?.backgroundColor = NSColor.white.withAlphaComponent(0.6).cgColor
            view.layer?.borderColor = NSColor.white.cgColor
            view.layer?.borderWidth = 1
            view.layer?.cornerRadius = 8
            return view
        }()
    
    private let titleLabel: NSTextField = {
        let label = NSTextField(labelWithString: "用户支持")
        label.font = .systemFont(ofSize: 16, weight: .medium)
        label.textColor = .black
        return label
    }()
    
    private let supportLabel: NSTextField = {
        let label = NSTextField(labelWithString: "官网用户支持：")
        label.font = .systemFont(ofSize: 14)
        label.textColor = .black
        return label
    }()
    
    private let supportLink: NSButton = {
        let button = NSButton(title: "人工支持 >>", target: nil, action: nil)
        button.bezelStyle = .inline
        button.isBordered = false
        button.font = .systemFont(ofSize: 14)
        button.contentTintColor = NSColor(red: 0.2, green: 0.6, blue: 1.0, alpha: 1.0)
        return button
    }()
    
    private let emailLabel: NSTextField = {
        let label = NSTextField(labelWithString: "邮箱：")
        label.font = .systemFont(ofSize: 14)
        label.textColor = .black
        return label
    }()
    
    private let emailValueLabel: NSTextField = {
        let label = NSTextField(labelWithString: "Serve@macgo.cn")
        label.font = .systemFont(ofSize: 14)
        label.textColor = .black
        return label
    }()
    
    // 用户支持图标
    private let supportIconView: NSImageView = {
        let imageView = NSImageView()
        imageView.image = NSImage(named: "support")
        imageView.imageScaling = .scaleProportionallyDown
        return imageView
    }()
    
    // 用户交流部分
    private let qqSupportIconView: NSImageView = {
        let imageView = NSImageView()
        imageView.image = NSImage(named: "QQSupport")
        imageView.imageScaling = .scaleProportionallyDown
        return imageView
    }()
    
    private let qqTitleLabel: NSTextField = {
        let label = NSTextField(labelWithString: "用户交流")
        label.font = .systemFont(ofSize: 16, weight: .medium)
        label.textColor = .black
        return label
    }()
    
    private let qqDescLabel: NSTextField = {
        let label = NSTextField(wrappingLabelWithString: "在QQ群内与其他Mac用户或者官方人员直接交流")
        label.font = .systemFont(ofSize: 14)
        label.textColor = .black
        return label
    }()
    
    // 资讯通知部分
    private let wechatIconView: NSImageView = {
        let imageView = NSImageView()
        imageView.image = NSImage(named: "WeChatSuppot")
        imageView.imageScaling = .scaleProportionallyDown
        return imageView
    }()
    
    private let wechatTitleLabel: NSTextField = {
        let label = NSTextField(labelWithString: "资讯通知")
        label.font = .systemFont(ofSize: 16, weight: .medium)
        label.textColor = .black
        return label
    }()
    
    private let wechatDescLabel: NSTextField = {
        let label = NSTextField(wrappingLabelWithString: "关注微信公众号第一时间获取最新资讯\n或者通过微信公众号给我们留言")
        label.font = .systemFont(ofSize: 14)
        label.textColor = .black
        return label
    }()
    
    // QQ群二维码
    private let qq1ImageView: NSImageView = {
        let imageView = NSImageView()
        imageView.image = NSImage(named: "QQ1")
        imageView.imageScaling = .scaleProportionallyDown
        return imageView
    }()
    
    private let qq2ImageView: NSImageView = {
        let imageView = NSImageView()
        imageView.image = NSImage(named: "QQ2")
        imageView.imageScaling = .scaleProportionallyDown
        return imageView
    }()
    
    // 微信二维码
    private let wechatQRImageView: NSImageView = {
        let imageView = NSImageView()
        imageView.image = NSImage(named: "WeChat")
        imageView.imageScaling = .scaleProportionallyDown
        return imageView
    }()
    
    override func loadView() {
        self.view = ContactUsView(frame: NSRect(x: 0, y: 0, width: 558, height: 660))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }
    
    private func setupUI() {
        view.addSubview(containerView)
        containerView.frame = NSRect(x: 24, y: 24, width: 510, height: 612)
        
        // 添加所有子视图
        containerView.addSubview(titleLabel)
        containerView.addSubview(supportLabel)
        containerView.addSubview(supportLink)
        containerView.addSubview(emailLabel)
        containerView.addSubview(emailValueLabel)
        containerView.addSubview(supportIconView)
        containerView.addSubview(qqSupportIconView)
        containerView.addSubview(qqTitleLabel)
        containerView.addSubview(qqDescLabel)
        containerView.addSubview(wechatIconView)
        containerView.addSubview(wechatTitleLabel)
        containerView.addSubview(wechatDescLabel)
        containerView.addSubview(qq1ImageView)
        containerView.addSubview(qq2ImageView)
        containerView.addSubview(wechatQRImageView)
        
        // 设置约束
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        supportLabel.translatesAutoresizingMaskIntoConstraints = false
        supportLink.translatesAutoresizingMaskIntoConstraints = false
        emailLabel.translatesAutoresizingMaskIntoConstraints = false
        emailValueLabel.translatesAutoresizingMaskIntoConstraints = false
        supportIconView.translatesAutoresizingMaskIntoConstraints = false
        qqSupportIconView.translatesAutoresizingMaskIntoConstraints = false
        qqTitleLabel.translatesAutoresizingMaskIntoConstraints = false
        qqDescLabel.translatesAutoresizingMaskIntoConstraints = false
        wechatIconView.translatesAutoresizingMaskIntoConstraints = false
        wechatTitleLabel.translatesAutoresizingMaskIntoConstraints = false
        wechatDescLabel.translatesAutoresizingMaskIntoConstraints = false
        qq1ImageView.translatesAutoresizingMaskIntoConstraints = false
        qq2ImageView.translatesAutoresizingMaskIntoConstraints = false
        wechatQRImageView.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            // 标题约束
            titleLabel.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 24),
            titleLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 24),
            
            // 支持文本约束
            supportLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 16),
            supportLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 24),
            
            // 支持链接约束
            supportLink.centerYAnchor.constraint(equalTo: supportLabel.centerYAnchor),
            supportLink.leadingAnchor.constraint(equalTo: supportLabel.trailingAnchor, constant: 8),
            
            // 邮箱标签约束
            emailLabel.centerYAnchor.constraint(equalTo: supportLabel.centerYAnchor),
            emailLabel.leadingAnchor.constraint(equalTo: supportLink.trailingAnchor, constant: 24),
            
            // 邮箱值约束
            emailValueLabel.centerYAnchor.constraint(equalTo: emailLabel.centerYAnchor),
            emailValueLabel.leadingAnchor.constraint(equalTo: emailLabel.trailingAnchor, constant: 4),
            
            // 支持图标约束
            supportIconView.centerYAnchor.constraint(equalTo: titleLabel.centerYAnchor),
            supportIconView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 24),
            supportIconView.widthAnchor.constraint(equalToConstant: 24),
            supportIconView.heightAnchor.constraint(equalToConstant: 24),
            
            // 更新titleLabel的约束
            titleLabel.leadingAnchor.constraint(equalTo: supportIconView.trailingAnchor, constant: 8),
            
            // QQ支持部分约束
            qqSupportIconView.topAnchor.constraint(equalTo: emailValueLabel.bottomAnchor, constant: 40),
            qqSupportIconView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 24),
            qqSupportIconView.widthAnchor.constraint(equalToConstant: 24),
            qqSupportIconView.heightAnchor.constraint(equalToConstant: 24),
            
            qqTitleLabel.centerYAnchor.constraint(equalTo: qqSupportIconView.centerYAnchor),
            qqTitleLabel.leadingAnchor.constraint(equalTo: qqSupportIconView.trailingAnchor, constant: 8),
            
            qqDescLabel.topAnchor.constraint(equalTo: qqTitleLabel.bottomAnchor, constant: 16),
            qqDescLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 24),
            qqDescLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -24),
            
            // 微信部分约束
            wechatIconView.topAnchor.constraint(equalTo: qqDescLabel.bottomAnchor, constant: 40),
            wechatIconView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 24),
            wechatIconView.widthAnchor.constraint(equalToConstant: 24),
            wechatIconView.heightAnchor.constraint(equalToConstant: 24),
            
            wechatTitleLabel.centerYAnchor.constraint(equalTo: wechatIconView.centerYAnchor),
            wechatTitleLabel.leadingAnchor.constraint(equalTo: wechatIconView.trailingAnchor, constant: 8),
            
            wechatDescLabel.topAnchor.constraint(equalTo: wechatTitleLabel.bottomAnchor, constant: 16),
            wechatDescLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 24),
            wechatDescLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -24),
            
            // QQ群二维码约束
            qq1ImageView.topAnchor.constraint(equalTo: qqDescLabel.bottomAnchor, constant: 16),
            qq1ImageView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 24),
            qq1ImageView.widthAnchor.constraint(equalToConstant: 80),
            qq1ImageView.heightAnchor.constraint(equalToConstant: 80),
            
            qq2ImageView.topAnchor.constraint(equalTo: qqDescLabel.bottomAnchor, constant: 16),
            qq2ImageView.leadingAnchor.constraint(equalTo: qq1ImageView.trailingAnchor, constant: 16),
            qq2ImageView.widthAnchor.constraint(equalToConstant: 80),
            qq2ImageView.heightAnchor.constraint(equalToConstant: 80),
            
            // 微信二维码约束
            wechatQRImageView.topAnchor.constraint(equalTo: wechatDescLabel.bottomAnchor, constant: 16),
            wechatQRImageView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 24),
            wechatQRImageView.widthAnchor.constraint(equalToConstant: 80),
            wechatQRImageView.heightAnchor.constraint(equalToConstant: 80),
        ])
    }
}
