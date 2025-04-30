//
//  ActivationSuccessViewController.swift
//  MacGo右键
//
//  Created by Yu Dayu on 2025/3/7.
//

import Cocoa

class ActivationSuccessViewController: NSViewController {

    let  activationState = ActivationManager.shared.currentState
    
    weak var delegate: ActivationDelegate?
    
    private lazy var titleLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("激活软件", comment: "Activate software title"))
        label.font = .systemFont(ofSize: 14, weight: .regular)
        label.textColor = .black
        label.alignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private lazy var successLabel: NSTextField = {
        var successTitle = NSLocalizedString("您已经激活软件", comment: "Software activated message")
        if activationState == .activeLifetime {
            successTitle = NSLocalizedString("您已经激活该软件终身使用权\n 无需再次激活", comment: "Lifetime license activated message")
        }
        let label = NSTextField(labelWithString: successTitle)
        label.font = .systemFont(ofSize: 20, weight: .regular)
        label.textColor = .black
        label.alignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private lazy var emailTitleLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("授权邮箱：", comment: "License email label"))
        label.font = .systemFont(ofSize: 16, weight: .regular)
        label.textColor = .black
        label.alignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private lazy var emailLabel: NSTextField = {
        let email = ActivationManager.shared.getActivationEmail() ?? "yudayu@me.com"
        let label = NSTextField(labelWithString: email)
        label.font = .systemFont(ofSize: 16, weight: .regular)
        label.textColor = .black
        label.alignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private lazy var expirationLabel: NSTextField = {
        let label = NSTextField(labelWithString: " ")
    
        if let expirationDate = ActivationManager.shared.getExpirationDate() {
            let dateFormatter = DateFormatter()
            dateFormatter.dateStyle = .long
            dateFormatter.timeStyle = .none
            label.stringValue = NSLocalizedString("到期时间：", comment: "Expiration date label") + dateFormatter.string(from: expirationDate)
            label.isHidden = false
        } else {
            label.isHidden = true
        }
        label.font = .systemFont(ofSize: 14, weight: .regular)
        label.alignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private lazy var deactivateButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("取消激活", comment: "Deactivate button title"), target: self, action: #selector(deactivateButtonClicked))
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.cornerRadius = 13.5
        button.bezelStyle = .regularSquare
        button.layer?.backgroundColor = NSColor(red: 0.202, green: 0.202, blue: 0.202, alpha: 1.0).cgColor
        
        button.font = .systemFont(ofSize: 14)
        button.contentTintColor = .white
        button.translatesAutoresizingMaskIntoConstraints = false
        
        return button
    }()
    
    private lazy var tipLabel: NSTextField = {
        let label = NSTextField(wrappingLabelWithString: NSLocalizedString("如果需要更换设备请点击上方更换设备按钮解绑当前设备，\n并在在新的设备上输入激活码进行激活绑定", comment: "Device change tip"))
        label.font = .systemFont(ofSize: 14, weight: .regular)
        label.textColor = .darkGray
        label.alignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private lazy var versionLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("版本：专业版", comment: "Pro version label"))
        label.font = .systemFont(ofSize: 12, weight: .regular)
        label.textColor = .darkGray
        label.alignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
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
        visualEffectView.material = .titlebar     // 选择适当的材质效果，例如 .light, .dark, .titlebar, .fullScreenUI 等
        visualEffectView.state = .followsWindowActiveState              // 激活毛玻璃效果（可用 .inactive，或 .active）

        // 添加到当前视图
        self.view.addSubview(visualEffectView)

        // 设置毛玻璃视图层级，确保它在最上层
        self.view.layer?.insertSublayer(visualEffectView.layer!, at: 0)
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }
    
    private func setupUI() {
        view.addSubview(titleLabel)
        view.addSubview(successLabel)
        view.addSubview(emailTitleLabel)
        view.addSubview(emailLabel)
        view.addSubview(expirationLabel)
        view.addSubview(deactivateButton)
        view.addSubview(tipLabel)
        view.addSubview(versionLabel)
        
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 16),
            titleLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            successLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 106),
            successLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            successLabel.heightAnchor.constraint(equalToConstant: 28),
            
            emailTitleLabel.topAnchor.constraint(equalTo: successLabel.bottomAnchor, constant: 39),
            emailTitleLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emailTitleLabel.heightAnchor.constraint(equalToConstant: 22),
            
            emailLabel.topAnchor.constraint(equalTo: emailTitleLabel.bottomAnchor, constant: 0),
            emailLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emailLabel.heightAnchor.constraint(equalToConstant: 22),
            
            expirationLabel.topAnchor.constraint(equalTo: emailLabel.bottomAnchor, constant: 57),
            expirationLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            expirationLabel.heightAnchor.constraint(equalToConstant: 30),
            
            deactivateButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -179),
            deactivateButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            deactivateButton.widthAnchor.constraint(equalToConstant: 260),
            deactivateButton.heightAnchor.constraint(equalToConstant: 30),
            
            tipLabel.topAnchor.constraint(equalTo: view.bottomAnchor, constant: -127),
            tipLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            tipLabel.widthAnchor.constraint(equalToConstant: 312),
            tipLabel.heightAnchor.constraint(equalToConstant: 34),
            
            versionLabel.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -40),
            versionLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor)
        ])
    }
    
    @objc private func deactivateButtonClicked() {
        let panel = DeactivatePanel(contentRect: NSRect(x: 0, y: 0, width: 383, height: 259),
                                   styleMask: .borderless,
                                   backing: .buffered,
                                   defer: false)
        
        panel.completion = { [weak self] confirmed in
            if confirmed {
                // 处理解绑逻辑
                if let activationCode = ActivationManager.shared.getActivationCode() {
                    NetworkService.shared.cancelActivation(code: activationCode) { success, message in
                        DispatchQueue.main.async {
                            if success {
                                self?.delegate?.cancelActivationDidSucceed()
                            } else {
                                self?.delegate?.showErrorAlert(message: message)
                            }
                        }
                    }
                }
                // 关闭当前窗口
//                self?.view.window?.close()
            }
        }
        
        if let window = view.window {
            // 将面板设置为主窗口的子窗口
            window.addChildWindow(panel, ordered: .above)
            
            // 获取视图在窗口中的位置
            let viewFrameInWindow = view.convert(view.bounds, to: nil)
            
            // 将窗口坐标转换为屏幕坐标
            let screenFrame = window.convertToScreen(viewFrameInWindow)
            
            // 计算面板应该显示的位置（居中）
            let panelX = screenFrame.midX - panel.frame.width / 2
            let panelY = screenFrame.midY + panel.frame.height / 2
            
            panel.setFrameTopLeftPoint(NSPoint(x: panelX, y: panelY))
        }
        
        NSApp.runModal(for: panel)
    }
}

