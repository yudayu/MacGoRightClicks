//
//  TutorialView.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//

import Cocoa

class TutorialView: NSView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupView()
        setupLayout()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
        setupLayout()
    }
    
    private let technicalsupportView: NSImageView = {
        let view = NSImageView(image: NSImage(named: "Tutorial_img_technicalsupport")!)
        
        let label = NSTextField(labelWithString: NSLocalizedString("技术支持", comment: "Technical support label"))
        label.font = NSFont.systemFont(ofSize: 21, weight: .thin) //systemFont(ofSize: 21)
        label.textColor = NSColor.white
        label.isEditable = false
        label.isBezeled = false
        label.backgroundColor = NSColor.clear
        label.alignment = .center
        
        view.addSubview(label)
        
        let toWeb = NSImageView(image: NSImage(named: "ToWeb")!)
        view.addSubview(toWeb)
        
        label.translatesAutoresizingMaskIntoConstraints = false
        toWeb.translatesAutoresizingMaskIntoConstraints = false
        
        // 设置约束
        NSLayoutConstraint.activate([
            // 图标约束
            label.widthAnchor.constraint(equalToConstant: 200),
            label.heightAnchor.constraint(equalToConstant: 29),
            label.centerXAnchor.constraint(equalTo: view.centerXAnchor, constant: 0),
            label.topAnchor.constraint(equalTo: view.topAnchor, constant: 48),
            
            toWeb.widthAnchor.constraint(equalToConstant: 20),
            toWeb.heightAnchor.constraint(equalToConstant: 20),
            toWeb.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 220),
            toWeb.topAnchor.constraint(equalTo: label.bottomAnchor, constant: 1),
        ])
        
        return view
    }()
    
    private let videotutorialView: NSImageView = {
        let view = NSImageView(image: NSImage(named: "Tutorial_img_videotutorial")!)
        
        
        let bili = NSImageView(image: NSImage(named: "bili")!)
        view.addSubview(bili)
        
        let label = NSTextField(labelWithString: NSLocalizedString("视频教程", comment: "Video tutorial label"))
        label.font = NSFont.systemFont(ofSize: 21, weight: .thin)
        label.textColor = NSColor.white
        label.isEditable = false
        label.isBezeled = false
        label.backgroundColor = NSColor.clear
        label.alignment = .center
        
        view.addSubview(label)
        
        let toWeb = NSImageView(image: NSImage(named: "ToWeb")!)
        view.addSubview(toWeb)
        
        bili.translatesAutoresizingMaskIntoConstraints = false
        label.translatesAutoresizingMaskIntoConstraints = false
        toWeb.translatesAutoresizingMaskIntoConstraints = false
        
        // 设置约束
        NSLayoutConstraint.activate([
            
            bili.widthAnchor.constraint(equalToConstant: 32),
            bili.heightAnchor.constraint(equalToConstant: 14.4),
            bili.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 214),
            bili.topAnchor.constraint(equalTo: view.topAnchor, constant: 39),
            
            // 图标约束
            label.widthAnchor.constraint(equalToConstant: 200),
            label.heightAnchor.constraint(equalToConstant: 29),
            label.centerXAnchor.constraint(equalTo: view.centerXAnchor, constant: 0),
            label.topAnchor.constraint(equalTo: bili.bottomAnchor, constant: 1.6),
            
            toWeb.widthAnchor.constraint(equalToConstant: 20),
            toWeb.heightAnchor.constraint(equalToConstant: 20),
            toWeb.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 220),
            toWeb.topAnchor.constraint(equalTo: label.bottomAnchor, constant: 1),
        ])
        
        
        return view
    }()
    
    private let qrcodeView: NSImageView = {
        let view = NSImageView(image: NSImage(named: "Tutorial_img_qrcode")!)
        
        let tiktok = NSImageView(image: NSImage(named: "TikTok_qrcode")!)
        view.addSubview(tiktok)
            
        let biliQR = NSImageView(image: NSImage(named: "Bili_qrcode")!)
        view.addSubview(biliQR)
        
        let tiktokLabel = NSTextField(labelWithString: NSLocalizedString("抖音官方号", comment: "TikTok official account label"))
        tiktokLabel.font = NSFont.systemFont(ofSize: 12, weight: .light)
        tiktokLabel.textColor = NSColor.white
        tiktokLabel.isEditable = false
        tiktokLabel.isBezeled = false
        tiktokLabel.backgroundColor = NSColor.clear
        tiktokLabel.alignment = .center
        view.addSubview(tiktokLabel)
        
        let biliLabel = NSTextField(labelWithString: NSLocalizedString("bilibili官方号", comment: "Bilibili official account label"))
        biliLabel.font = NSFont.systemFont(ofSize: 12, weight: .light)
        biliLabel.textColor = NSColor.white
        biliLabel.isEditable = false
        biliLabel.isBezeled = false
        biliLabel.backgroundColor = NSColor.clear
        biliLabel.alignment = .center
        view.addSubview(biliLabel)
        
        tiktok.translatesAutoresizingMaskIntoConstraints = false
        biliQR.translatesAutoresizingMaskIntoConstraints = false
        tiktokLabel.translatesAutoresizingMaskIntoConstraints = false
        biliLabel.translatesAutoresizingMaskIntoConstraints = false
        
        
        
        NSLayoutConstraint.activate([
            tiktok.widthAnchor.constraint(equalToConstant: 70),
            tiktok.heightAnchor.constraint(equalToConstant: 70),
            tiktok.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 135),
            tiktok.topAnchor.constraint(equalTo: view.topAnchor, constant: 25),
            
            biliQR.widthAnchor.constraint(equalToConstant: 70),
            biliQR.heightAnchor.constraint(equalToConstant: 70),
            biliQR.leadingAnchor.constraint(equalTo: tiktok.trailingAnchor, constant: 51),
            biliQR.topAnchor.constraint(equalTo: view.topAnchor, constant: 25),
            
            tiktokLabel.widthAnchor.constraint(equalToConstant: 100),
            tiktokLabel.heightAnchor.constraint(equalToConstant: 17),
            tiktokLabel.centerXAnchor.constraint(equalTo: tiktok.centerXAnchor, constant: 0),
            tiktokLabel.topAnchor.constraint(equalTo: tiktok.bottomAnchor, constant: 7),
            
            biliLabel.widthAnchor.constraint(equalToConstant: 100),
            biliLabel.heightAnchor.constraint(equalToConstant: 17),
            biliLabel.centerXAnchor.constraint(equalTo: biliQR.centerXAnchor, constant: 0),
            biliLabel.topAnchor.constraint(equalTo: biliQR.bottomAnchor, constant: 7),
        ])
        
        return view
    }()
    
    private func setupView() {
        self.wantsLayer = true
        self.layer?.cornerRadius = 10
        self.layer?.backgroundColor = NSColor(red: 0.965, green: 0.965, blue: 0.965, alpha: 0.84).cgColor
        
        // 创建 NSVisualEffectView
        let visualEffectView = NSVisualEffectView(frame: self.bounds)
        visualEffectView.wantsLayer = true

        // 设置模糊效果
        visualEffectView.blendingMode = .behindWindow  // 设定模糊效果类型
        visualEffectView.material = .titlebar     // 选择适当的材质效果，例如 .light, .dark, .titlebar, .fullScreenUI 等
        visualEffectView.state = .followsWindowActiveState              // 激活毛玻璃效果（可用 .inactive，或 .active）

        // 添加到当前视图
        self.addSubview(visualEffectView)

        // 设置毛玻璃视图层级，确保它在最上层
        self.layer?.insertSublayer(visualEffectView.layer!, at: 0)
        
        
        self.addSubview(technicalsupportView)
        self.addSubview(videotutorialView)
        self.addSubview(qrcodeView)
        
        let videotutorialClickGestureRecognizer = NSClickGestureRecognizer(target: self, action: #selector(videotutorialClicked))
        videotutorialView.addGestureRecognizer(videotutorialClickGestureRecognizer)
        
        let technicalsupportClickGestureRecognizer = NSClickGestureRecognizer(target: self, action: #selector(technicalsupportClicked))
        technicalsupportView.addGestureRecognizer(technicalsupportClickGestureRecognizer)
        
    }
    
    private func setupLayout() {
        technicalsupportView.translatesAutoresizingMaskIntoConstraints = false
        videotutorialView.translatesAutoresizingMaskIntoConstraints = false
        qrcodeView.translatesAutoresizingMaskIntoConstraints = false
        
        // 设置约束
        NSLayoutConstraint.activate([
            // 图标约束
            technicalsupportView.widthAnchor.constraint(equalToConstant: 460),
            technicalsupportView.heightAnchor.constraint(equalToConstant: 144),
            technicalsupportView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 49),
            technicalsupportView.topAnchor.constraint(equalTo: topAnchor, constant: 60),
            
            videotutorialView.widthAnchor.constraint(equalToConstant: 460),
            videotutorialView.heightAnchor.constraint(equalToConstant: 144),
            videotutorialView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 49),
            videotutorialView.topAnchor.constraint(equalTo: technicalsupportView.bottomAnchor, constant: 54),
            
            qrcodeView.widthAnchor.constraint(equalToConstant: 460),
            qrcodeView.heightAnchor.constraint(equalToConstant: 144),
            qrcodeView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 49),
            qrcodeView.topAnchor.constraint(equalTo: videotutorialView.bottomAnchor, constant: 54),
        ])
    }
    
    @objc func technicalsupportClicked() {
        // 打开网页
        if let url = URL(string: "http://www.macgo.cn/help") {
            NSWorkspace.shared.open(url)
        }
    }
    
    @objc func videotutorialClicked() {
        // 打开网页
        if let url = URL(string: "http://www.macgo.cn/video") {
            NSWorkspace.shared.open(url)
        }
    }
}

