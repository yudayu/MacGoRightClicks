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
            let view = InnerFrame()
            view.wantsLayer = true
//            view.layer?.backgroundColor = NSColor.white.withAlphaComponent(0.6).cgColor
//            view.layer?.borderColor = NSColor.white.cgColor
//            view.layer?.borderWidth = 1
            view.layer?.cornerRadius = 10
            return view
        }()
    
    private let titleLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("用户支持", comment: "User Support"))
        label.font = .systemFont(ofSize: 16, weight: .medium)
        label.textColor = .labelColor
        return label
    }()
    
    private let supportLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("官网用户支持：", comment: "Official website user support:"))
        label.font = .systemFont(ofSize: 14, weight: .light)
        label.textColor = .labelColor  //NSColor(red: 0.102, green: 0.102, blue: 0.102, alpha: 1)
        return label
    }()
    
    private let supportLink: NSButton = {
        let button = NSButton(title: NSLocalizedString("人工支持 >>", comment: "Manual support >>"), target: nil, action: nil)
        button.bezelStyle = .inline
        button.isBordered = false
        button.font = .systemFont(ofSize: 14, weight: .medium)
        button.contentTintColor = .linkColor
        
        // 添加下划线
        let attributedTitle = NSMutableAttributedString(string: NSLocalizedString("人工支持 >>", comment: "Manual support >>"))
        attributedTitle.addAttribute(.underlineStyle, 
                                   value: NSUnderlineStyle.single.rawValue, 
                                   range: NSRange(location: 0, length: attributedTitle.length))
        button.attributedTitle = attributedTitle
        
        return button
    }()
    
    private let emailLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("邮箱：", comment: "Email:"))
        label.font = .systemFont(ofSize: 14, weight: .light)
        label.textColor = .labelColor //NSColor(red: 0.102, green: 0.102, blue: 0.102, alpha: 1)
        return label
    }()
    
    private let emailValueLabel: NSButton = {
        let button = NSButton(title: "Serve@macgo.cn", target: nil, action: nil)
        button.bezelStyle = .inline
        button.isBordered = false
        button.font = .systemFont(ofSize: 14, weight: .medium)
        button.contentTintColor = .linkColor
        
        // 添加下划线
        let attributedTitle = NSMutableAttributedString(string: "Serve@macgo.cn")
        attributedTitle.addAttribute(.underlineStyle, 
                                   value: NSUnderlineStyle.single.rawValue, 
                                   range: NSRange(location: 0, length: attributedTitle.length))
        button.attributedTitle = attributedTitle
        
        return button
    }()
    
    // 用户支持图标
    private let supportIconView: NSImageView = {
        let imageView = NSImageView()
        imageView.image = NSImage(named: "support")
        imageView.imageScaling = .scaleProportionallyUpOrDown
        return imageView
    }()
    
    // 用户交流部分
    private let qqSupportIconView: NSImageView = {
        let imageView = NSImageView()
        imageView.image = NSImage(named: "QQSupport")
        imageView.imageScaling = .scaleProportionallyUpOrDown
        return imageView
    }()
    
    private let qqTitleLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("用户交流", comment: "User Communication"))
        label.font = .systemFont(ofSize: 16, weight: .medium)
        label.textColor = .labelColor
        return label
    }()
    
    private let qqDescLabel: NSTextField = {
        let label = NSTextField(wrappingLabelWithString: NSLocalizedString("在QQ群内与其他Mac用户或者官方人员直接交流", comment: "Communicate directly with other Mac users or official staff in QQ group"))
        label.isSelectable = false
        label.font = .systemFont(ofSize: 13, weight: .light)
        label.textColor = .labelColor //NSColor(red: 0.102, green: 0.102, blue: 0.102, alpha: 1)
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
        let label = NSTextField(labelWithString: NSLocalizedString("资讯通知", comment: "Information Notification"))
        label.font = .systemFont(ofSize: 16, weight: .medium)
        label.textColor = .labelColor
        return label
    }()
    
    private let wechatDescLabel: NSTextField = {
        let label = NSTextField(wrappingLabelWithString: NSLocalizedString("关注微信公众号第一时间获取最新资讯\n或者通过微信公众号给我们留言", comment: "Follow the WeChat official account to get the latest information immediately\nor leave us a message through the WeChat official account"))
        label.isSelectable = false 
        label.font = .systemFont(ofSize: 14, weight: .light)
        label.textColor = .labelColor //NSColor(red: 0.102, green: 0.102, blue: 0.102, alpha: 1)
        return label
    }()
    
    // QQ群二维码
    private let qq1ImageView: NSImageView = {
        let imageView = NSImageView()
        imageView.image = NSImage(named: "QQ1")
        imageView.imageScaling = .scaleProportionallyUpOrDown
        return imageView
    }()
    
    private let qq2ImageView: NSImageView = {
        let imageView = NSImageView()
        imageView.image = NSImage(named: "QQ2")
        imageView.imageScaling = .scaleProportionallyUpOrDown
        return imageView
    }()
    
    // 微信二维码
    private let wechatQRImageView: NSImageView = {
        let imageView = NSImageView()
        imageView.image = NSImage(named: "WeChat")
        imageView.imageScaling = .scaleProportionallyUpOrDown
        return imageView
    }()
    
    override func loadView() {
        self.view = ContactUsView(frame: NSRect(x: 0, y: 0, width: 558, height: 660))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupActions()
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
            
            // 支持图标约束
            supportIconView.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 30),
            supportIconView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 43),
            supportIconView.widthAnchor.constraint(equalToConstant: 20),
            supportIconView.heightAnchor.constraint(equalToConstant: 20),
            
            // 标题约束
            titleLabel.centerYAnchor.constraint(equalTo: supportIconView.centerYAnchor, constant: 0),
            titleLabel.leadingAnchor.constraint(equalTo: supportIconView.trailingAnchor, constant: 10),
            titleLabel.heightAnchor.constraint(equalToConstant: 22),
            titleLabel.widthAnchor.constraint(equalToConstant: 200),
            
            // 支持文本约束
            supportLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 40),
            supportLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor, constant: 0),
            
            // 支持链接约束
            supportLink.centerYAnchor.constraint(equalTo: supportLabel.centerYAnchor),
            supportLink.leadingAnchor.constraint(equalTo: supportLabel.trailingAnchor, constant: 6),
            
            // 邮箱标签约束
            emailLabel.topAnchor.constraint(equalTo: supportLabel.bottomAnchor, constant: 5),
            emailLabel.leadingAnchor.constraint(equalTo: supportLabel.leadingAnchor, constant: 0),
            
            // 邮箱值约束
            emailValueLabel.centerYAnchor.constraint(equalTo: emailLabel.centerYAnchor),
            emailValueLabel.leadingAnchor.constraint(equalTo: emailLabel.trailingAnchor, constant: 6),
            
            
            // QQ支持部分约束
            qqSupportIconView.topAnchor.constraint(equalTo: supportIconView.bottomAnchor, constant: 123),
            qqSupportIconView.leadingAnchor.constraint(equalTo: supportIconView.leadingAnchor, constant: 0),
            qqSupportIconView.widthAnchor.constraint(equalToConstant: 20),
            qqSupportIconView.heightAnchor.constraint(equalToConstant: 20),
            
            qqTitleLabel.centerYAnchor.constraint(equalTo: qqSupportIconView.centerYAnchor),
            qqTitleLabel.leadingAnchor.constraint(equalTo: qqSupportIconView.trailingAnchor, constant: 10),
            
            qqDescLabel.topAnchor.constraint(equalTo: qqTitleLabel.bottomAnchor, constant: 13),
            qqDescLabel.leadingAnchor.constraint(equalTo: qqTitleLabel.leadingAnchor, constant: 0),
            qqDescLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -24),
            
            // QQ群二维码约束
            qq1ImageView.topAnchor.constraint(equalTo: qqDescLabel.bottomAnchor, constant: 22),
            qq1ImageView.leadingAnchor.constraint(equalTo: qqTitleLabel.leadingAnchor, constant: 0),
            qq1ImageView.widthAnchor.constraint(equalToConstant: 80),
            qq1ImageView.heightAnchor.constraint(equalToConstant: 80),
            
            qq2ImageView.topAnchor.constraint(equalTo: qq1ImageView.topAnchor, constant: 0),
            qq2ImageView.leadingAnchor.constraint(equalTo: qq1ImageView.trailingAnchor, constant: 39),
            qq2ImageView.widthAnchor.constraint(equalToConstant: 80),
            qq2ImageView.heightAnchor.constraint(equalToConstant: 80),
            
            // 微信部分约束
            wechatIconView.topAnchor.constraint(equalTo: qqSupportIconView.bottomAnchor, constant: 222),
            wechatIconView.leadingAnchor.constraint(equalTo: qqSupportIconView.leadingAnchor, constant: 0),
            wechatIconView.widthAnchor.constraint(equalToConstant: 20),
            wechatIconView.heightAnchor.constraint(equalToConstant: 20),
            
            wechatTitleLabel.centerYAnchor.constraint(equalTo: wechatIconView.centerYAnchor),
            wechatTitleLabel.leadingAnchor.constraint(equalTo: wechatIconView.trailingAnchor, constant: 10),
            
            wechatDescLabel.topAnchor.constraint(equalTo: wechatTitleLabel.bottomAnchor, constant: 15),
            wechatDescLabel.leadingAnchor.constraint(equalTo: wechatTitleLabel.leadingAnchor, constant: 0),
            wechatDescLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -24),
            
            // 微信二维码约束
            wechatQRImageView.topAnchor.constraint(equalTo: wechatDescLabel.bottomAnchor, constant: 15),
            wechatQRImageView.leadingAnchor.constraint(equalTo: wechatDescLabel.leadingAnchor, constant: 0),
            wechatQRImageView.widthAnchor.constraint(equalToConstant: 80),
            wechatQRImageView.heightAnchor.constraint(equalToConstant: 80),
        ])
    }
    
    private func setupActions() {
        // 设置人工支持链接点击事件
        supportLink.target = self
        supportLink.action = #selector(handleSupportLinkClick)
        
        // 设置邮件链接点击事件
        emailValueLabel.target = self
        emailValueLabel.action = #selector(handleEmailClick)
    }
    
    @objc private func handleSupportLinkClick() {
        if let url = URL(string: "http://www.macgo.cn/contact") {
            NSWorkspace.shared.open(url)
        }
    }
    
    @objc private func handleEmailClick() {
        if let url = URL(string: "mailto:Serve@macgo.cn") {
            NSWorkspace.shared.open(url)
        }
    }
}
