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
        
        let label = NSTextField(labelWithString: "技术支持")
        label.font = NSFont.systemFont(ofSize: 18)
        label.textColor = NSColor.white
        label.isEditable = false
        label.isBezeled = false
        label.backgroundColor = NSColor.clear
        
        view.addSubview(label)
        
        let toWeb = NSImageView(image: NSImage(named: "ToWeb")!)
        view.addSubview(toWeb)
        
        label.translatesAutoresizingMaskIntoConstraints = false
        toWeb.translatesAutoresizingMaskIntoConstraints = false
        
        // 设置约束
        NSLayoutConstraint.activate([
            // 图标约束
            label.widthAnchor.constraint(equalToConstant: 72),
            label.heightAnchor.constraint(equalToConstant: 25),
            label.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 160),
            label.topAnchor.constraint(equalTo: view.topAnchor, constant: 40),
            
            toWeb.widthAnchor.constraint(equalToConstant: 16),
            toWeb.heightAnchor.constraint(equalToConstant: 16),
            toWeb.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 188),
            toWeb.topAnchor.constraint(equalTo: label.bottomAnchor, constant: 0),
        ])
        
        return view
    }()
    
    private let videotutorialView: NSImageView = {
        let view = NSImageView(image: NSImage(named: "Tutorial_img_videotutorial")!)
        
        
        let bili = NSImageView(image: NSImage(named: "bili")!)
        view.addSubview(bili)
        
        let label = NSTextField(labelWithString: "视频教程")
        label.font = NSFont.systemFont(ofSize: 18)
        label.textColor = NSColor.white
        label.isEditable = false
        label.isBezeled = false
        label.backgroundColor = NSColor.clear
        
        view.addSubview(label)
        
        let toWeb = NSImageView(image: NSImage(named: "ToWeb")!)
        view.addSubview(toWeb)
        
        bili.translatesAutoresizingMaskIntoConstraints = false
        label.translatesAutoresizingMaskIntoConstraints = false
        toWeb.translatesAutoresizingMaskIntoConstraints = false
        
        // 设置约束
        NSLayoutConstraint.activate([
            
            bili.widthAnchor.constraint(equalToConstant: 27),
            bili.heightAnchor.constraint(equalToConstant: 12),
            bili.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 182),
            bili.topAnchor.constraint(equalTo: view.topAnchor, constant: 38),
            
            // 图标约束
            label.widthAnchor.constraint(equalToConstant: 72),
            label.heightAnchor.constraint(equalToConstant: 25),
            label.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 160),
            label.topAnchor.constraint(equalTo: bili.bottomAnchor, constant: 2),
            
            toWeb.widthAnchor.constraint(equalToConstant: 16),
            toWeb.heightAnchor.constraint(equalToConstant: 16),
            toWeb.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 188),
            toWeb.topAnchor.constraint(equalTo: label.bottomAnchor, constant: 1),
        ])
        
        
        return view
    }()
    
    private let qrcodeView: NSImageView = {
        let view = NSImageView(image: NSImage(named: "Tutorial_img_qrcode")!)
        
        let tiktok = NSImageView(image: NSImage(named: "TikTok_qrcode")!)
        view.addSubview(tiktok)
        
        let biliView = NSView(frame: NSRect(x: 0, y: 0, width: 60, height: 60))
    
        biliView.wantsLayer = true
        biliView.layer?.backgroundColor = NSColor.white.cgColor
        biliView.layer?.cornerRadius = 12
        view.addSubview(biliView)
        
        let biliQR = NSImageView(image: NSImage(named: "Bili_qrcode")!)
        view.addSubview(biliQR)
        
        let tiktokLabel = NSTextField(labelWithString: "抖音官方号")
        tiktokLabel.font = NSFont.systemFont(ofSize: 10)
        tiktokLabel.textColor = NSColor.white
        tiktokLabel.isEditable = false
        tiktokLabel.isBezeled = false
        tiktokLabel.backgroundColor = NSColor.clear
        view.addSubview(tiktokLabel)
        
        let biliLabel = NSTextField(labelWithString: "bilibili官方号")
        biliLabel.font = NSFont.systemFont(ofSize: 10)
        biliLabel.textColor = NSColor.white
        biliLabel.isEditable = false
        biliLabel.isBezeled = false
        biliLabel.backgroundColor = NSColor.clear
        view.addSubview(biliLabel)
        
        tiktok.translatesAutoresizingMaskIntoConstraints = false
        biliView.translatesAutoresizingMaskIntoConstraints = false
        biliQR.translatesAutoresizingMaskIntoConstraints = false
        tiktokLabel.translatesAutoresizingMaskIntoConstraints = false
        biliLabel.translatesAutoresizingMaskIntoConstraints = false
        
        
        
        NSLayoutConstraint.activate([
            tiktok.widthAnchor.constraint(equalToConstant: 60),
            tiktok.heightAnchor.constraint(equalToConstant: 60),
            tiktok.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 116),
            tiktok.topAnchor.constraint(equalTo: view.topAnchor, constant: 26),
            
            biliView.widthAnchor.constraint(equalToConstant: 60),
            biliView.heightAnchor.constraint(equalToConstant: 60),
            biliView.leadingAnchor.constraint(equalTo: tiktok.trailingAnchor, constant: 42),
            biliView.topAnchor.constraint(equalTo: view.topAnchor, constant: 26),
            
            biliQR.widthAnchor.constraint(equalToConstant: 47),
            biliQR.heightAnchor.constraint(equalToConstant: 47),
            biliQR.leadingAnchor.constraint(equalTo: biliView.leadingAnchor, constant: 7),
            biliQR.topAnchor.constraint(equalTo: biliView.topAnchor, constant: 7),
            
            tiktokLabel.widthAnchor.constraint(equalToConstant: 50),
            tiktokLabel.heightAnchor.constraint(equalToConstant: 14),
            tiktokLabel.centerXAnchor.constraint(equalTo: tiktok.centerXAnchor, constant: 0),
            tiktokLabel.topAnchor.constraint(equalTo: tiktok.bottomAnchor, constant: 5),
            
            biliLabel.widthAnchor.constraint(equalToConstant: 56),
            biliLabel.heightAnchor.constraint(equalToConstant: 14),
            biliLabel.centerXAnchor.constraint(equalTo: biliQR.centerXAnchor, constant: 0),
            biliLabel.topAnchor.constraint(equalTo: biliView.bottomAnchor, constant: 5),
        ])
        
        return view
    }()
    
    private func setupView() {
        self.wantsLayer = true
        
        // 设置圆角
        self.layer?.cornerRadius = 8
        
        // 设置渐变背景
        let gradientLayer = CAGradientLayer()
        gradientLayer.frame = CGRect(x: 0, y: 0, width: 463, height: 548)
        gradientLayer.cornerRadius = 8  // 渐变层也需要圆角
        gradientLayer.colors = [
            NSColor(red: 0.065, green: 0.065, blue: 0.065, alpha: 1).cgColor,
            NSColor(red: 0.263, green: 0.263, blue: 0.263, alpha: 1).cgColor
        ]
        gradientLayer.startPoint = CGPoint(x: 0.5, y: 0)
        gradientLayer.endPoint = CGPoint(x: 0.5, y: 1)
        self.layer?.addSublayer(gradientLayer)
        
        self.isHidden = true
        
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
            technicalsupportView.widthAnchor.constraint(equalToConstant: 392),
            technicalsupportView.heightAnchor.constraint(equalToConstant: 121),
            technicalsupportView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 36),
            technicalsupportView.topAnchor.constraint(equalTo: topAnchor, constant: 74),
            
            videotutorialView.widthAnchor.constraint(equalToConstant: 392),
            videotutorialView.heightAnchor.constraint(equalToConstant: 121),
            videotutorialView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 36),
            videotutorialView.topAnchor.constraint(equalTo: technicalsupportView.bottomAnchor, constant: 19),
            
            qrcodeView.widthAnchor.constraint(equalToConstant: 392),
            qrcodeView.heightAnchor.constraint(equalToConstant: 121),
            qrcodeView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 36),
            qrcodeView.topAnchor.constraint(equalTo: videotutorialView.bottomAnchor, constant: 19),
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

