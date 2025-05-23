//
//  TutorialViewController.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//


import Cocoa

class TutorialViewController: NSViewController {
    
    private var tutorialView: TutorialView {
        return view as! TutorialView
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
        bili.isHidden = true
        
        let label = NSTextField(labelWithString: NSLocalizedString("教程", comment: "Video tutorial label"))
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
    
    override func loadView() {
        self.view = TutorialView(frame: NSRect(x: 0, y: 0, width: 558, height: 660))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }
    
    private func setupUI() {
        // 设置视图背景
        tutorialView.wantsLayer = true
        tutorialView.layer?.cornerRadius = 10
        tutorialView.layer?.backgroundColor = NSColor(red: 0.965, green: 0.965, blue: 0.965, alpha: 0.84).cgColor
        
        // 创建 NSVisualEffectView
        let visualEffectView = NSVisualEffectView(frame: tutorialView.bounds)
        visualEffectView.wantsLayer = true

        // 设置模糊效果
        visualEffectView.blendingMode = .behindWindow
        visualEffectView.material = .titlebar
        visualEffectView.state = .followsWindowActiveState

        // 添加到当前视图
        tutorialView.addSubview(visualEffectView)

        // 设置毛玻璃视图层级
        tutorialView.layer?.insertSublayer(visualEffectView.layer!, at: 0)
        
        // 添加控件
        tutorialView.addSubview(technicalsupportView)
        tutorialView.addSubview(videotutorialView)
        tutorialView.addSubview(qrcodeView)
        
        // 添加手势识别
        let videotutorialClickGestureRecognizer = NSClickGestureRecognizer(target: self, action: #selector(videotutorialClicked))
        videotutorialView.addGestureRecognizer(videotutorialClickGestureRecognizer)
        
        let technicalsupportClickGestureRecognizer = NSClickGestureRecognizer(target: self, action: #selector(technicalsupportClicked))
        technicalsupportView.addGestureRecognizer(technicalsupportClickGestureRecognizer)
        
        // 设置布局
        setupLayout()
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
            technicalsupportView.leadingAnchor.constraint(equalTo: tutorialView.leadingAnchor, constant: 49),
            technicalsupportView.topAnchor.constraint(equalTo: tutorialView.topAnchor, constant: 60),
            
            videotutorialView.widthAnchor.constraint(equalToConstant: 460),
            videotutorialView.heightAnchor.constraint(equalToConstant: 144),
            videotutorialView.leadingAnchor.constraint(equalTo: tutorialView.leadingAnchor, constant: 49),
            videotutorialView.topAnchor.constraint(equalTo: technicalsupportView.bottomAnchor, constant: 54),
            
            qrcodeView.widthAnchor.constraint(equalToConstant: 460),
            qrcodeView.heightAnchor.constraint(equalToConstant: 144),
            qrcodeView.leadingAnchor.constraint(equalTo: tutorialView.leadingAnchor, constant: 49),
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
        if let url = URL(string: "https://www.macgopro.com/graphic/tutorial?linkKey=rightflow") {
            NSWorkspace.shared.open(url)
        }
    }
} 
