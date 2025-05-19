//
//  ActivationInputViewController.swift
//  MacGo右键
//
//  Created by Yu Dayu on 2025/3/7.
//

import Cocoa
import CommonCrypto

class ActivationInputViewController: NSViewController, URLSessionDelegate, NSTextViewDelegate {
    
    let activationState = ActivationManager.shared.currentState
    
    weak var delegate: ActivationDelegate?
    
    private lazy var titleLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("激活软件", comment: "Activate software title"))
        label.font = .systemFont(ofSize: 14, weight: .regular)
//        label.textColor = .black
        return label
    }()
    
    private lazy var subtitleLabel: NSTextField = {
        var subtitle: String
        if activationState == .trial {
            subtitle = NSLocalizedString("请输入激活码激活软件", comment: "Please enter activation code")
        } else {
            subtitle = NSLocalizedString("您的使用权限已到期\n请输入激活码再次激活软件", comment: "License expired, please enter activation code again")
        }
        let label = NSTextField(labelWithString: subtitle)
        label.font = .systemFont(ofSize: 20, weight: .medium)
//        label.textColor = .black
        label.alignment = .center
        return label
    }()
    
    private lazy var emailLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("授权邮箱:", comment: "License email label"))
        label.font = .systemFont(ofSize: 14, weight: .regular)
//        label.textColor = .black
        return label
    }()
    
    private lazy var emailTextField: NSTextView = {
        let textView = NSTextView()
        textView.string = ""
        if activationState == .subscriptionExpired {
            textView.string = ActivationManager.shared.getActivationEmail() ?? ""
        }
        textView.font = .systemFont(ofSize: 14)
        textView.isEditable = true
        textView.isSelectable = true
        textView.isRichText = false // 禁用富文本功能
        
        // 外观设置
        textView.wantsLayer = true
        textView.backgroundColor = .clear
        textView.layer?.cornerRadius = 15
        textView.layer?.borderWidth = 1
        textView.layer?.borderColor = NSColor.separatorColor.cgColor
        textView.layer?.backgroundColor = NSColor.white.cgColor
        
        // 禁用默认的滚动条
        textView.isHorizontallyResizable = false
        textView.isVerticallyResizable = false
        textView.textContainer?.containerSize = NSSize(width: textView.frame.width, height: .greatestFiniteMagnitude)
        textView.textContainer?.widthTracksTextView = true
        
        // 设置内边距
        textView.textContainerInset = NSSize(width: 10, height: 5)
        
        textView.delegate = self
        
        // 确保可以成为第一响应者
        textView.isSelectable = true
        textView.isEditable = true
        
        // 明确启用复制粘贴功能
        textView.allowsUndo = true
        textView.isFieldEditor = false  // 保持 false
        
        // 确保有标准编辑菜单
        textView.enabledTextCheckingTypes = 0
        
        // 添加标准编辑菜单
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: NSLocalizedString("剪切", comment: "Cut menu item"), action: #selector(NSText.cut(_:)), keyEquivalent: "x"))
        menu.addItem(NSMenuItem(title: NSLocalizedString("复制", comment: "Copy menu item"), action: #selector(NSText.copy(_:)), keyEquivalent: "c"))
        menu.addItem(NSMenuItem(title: NSLocalizedString("粘贴", comment: "Paste menu item"), action: #selector(NSText.paste(_:)), keyEquivalent: "v"))
        menu.addItem(NSMenuItem(title: NSLocalizedString("全选", comment: "Select all menu item"), action: #selector(NSText.selectAll(_:)), keyEquivalent: "a"))
        textView.menu = menu
        
        textView.alignment = .center
        
        return textView
    }()
    
    private lazy var activationCodeLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("激活码:", comment: "Activation code label"))
        label.font = .systemFont(ofSize: 14, weight: .regular)
//        label.textColor = .black
        return label
    }()
    
    private lazy var activationCodeTextField1: NSTextField = {
        let textField = NSTextField()
        textField.placeholderString = NSLocalizedString("请输入激活码", comment: "Enter activation code placeholder")
        textField.isBordered = true
        textField.bezelStyle = .roundedBezel
        textField.wantsLayer = true
        let textFieldLayer = CALayer()
        textField.layer = textFieldLayer
        textFieldLayer.cornerRadius = 15
        textFieldLayer.borderWidth = 1
        textFieldLayer.borderColor = NSColor.separatorColor.cgColor
        textFieldLayer.backgroundColor = NSColor.white.cgColor
        textField.focusRingType = .none
        
        
        return textField
    }()
    
    private lazy var activationCodeTextField: NSTextView = {
        let textView = NSTextView()
        textView.string = "" // 初始文本
        textView.font = .systemFont(ofSize: 14)
        textView.isEditable = true
        textView.isSelectable = true
        textView.isRichText = false // 禁用富文本功能
        
        // 外观设置
        textView.wantsLayer = true
        textView.backgroundColor = .clear
        textView.layer?.cornerRadius = 15
        textView.layer?.borderWidth = 1
        textView.layer?.borderColor = NSColor.separatorColor.cgColor
        textView.layer?.backgroundColor = NSColor.white.cgColor
        
        // 禁用默认的滚动条
        textView.isHorizontallyResizable = false
        textView.isVerticallyResizable = false
        textView.textContainer?.containerSize = NSSize(width: textView.frame.width, height: .greatestFiniteMagnitude)
        textView.textContainer?.widthTracksTextView = true
        
        // 设置内边距
        textView.textContainerInset = NSSize(width: 10, height: 5)
        
        textView.delegate = self
        
        // 确保有标准编辑菜单
        textView.allowsUndo = true
        textView.isFieldEditor = false  // 保持 false
        textView.enabledTextCheckingTypes = 0
        
        // 添加标准编辑菜单
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: NSLocalizedString("剪切", comment: "Cut menu item"), action: #selector(NSText.cut(_:)), keyEquivalent: "x"))
        menu.addItem(NSMenuItem(title: NSLocalizedString("复制", comment: "Copy menu item"), action: #selector(NSText.copy(_:)), keyEquivalent: "c"))
        menu.addItem(NSMenuItem(title: NSLocalizedString("粘贴", comment: "Paste menu item"), action: #selector(NSText.paste(_:)), keyEquivalent: "v"))
        menu.addItem(NSMenuItem(title: NSLocalizedString("全选", comment: "Select all menu item"), action: #selector(NSText.selectAll(_:)), keyEquivalent: "a"))
        textView.menu = menu
        
        textView.alignment = .center
        
        return textView
    }()
    
    private lazy var purchaseHintLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("没有激活码？请点击下方链接前往购买", comment: "No activation code hint"))
        label.font = .systemFont(ofSize: 14, weight: .regular)
        label.textColor = .secondaryLabelColor
        label.alignment = .center
        return label
    }()
    
    private lazy var purchaseButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("前往购买激活码", comment: "Purchase activation code button title"), target: self, action: #selector(purchaseButtonClicked))
        button.bezelStyle = .inline
        button.isBordered = false
        button.font = .systemFont(ofSize: 12) //english
        button.contentTintColor = .linkColor //english
        return button
    }()
    
    private lazy var confirmButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("确定", comment: "Confirm button title"), target: self, action: #selector(confirmButtonClicked))
        
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.cornerRadius = 13.5
        button.bezelStyle = .regularSquare
        button.layer?.backgroundColor = NSColor(red: 0.202, green: 0.202, blue: 0.202, alpha: 1.0).cgColor
        
        button.font = .systemFont(ofSize: 14)
        button.contentTintColor = NSColor.white
//        let color = NSColor.white
//        let attributes: [NSAttributedString.Key: Any] = [
//            .font: button.font as Any,
//            .foregroundColdfadsdsor: NSColor.white,
//            //.paragraphStyle: paragraphStyle
//        ]
//        let attributedTitle = NSAttributedString(string: NSLocalizedString("确定", comment: "Confirm button title"), attributes: attributes)
//        button.attributedTitle = attributedTitle
        
        return button
    }()
    
    private lazy var versionLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("版本:试用版", comment: "Trial version label"))
        label.font = .systemFont(ofSize: 12, weight: .regular)
        label.textColor = .secondaryLabelColor
        label.alignment = .center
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
        visualEffectView.state = .active              // 激活毛玻璃效果（可用 .inactive，或 .active）

        // 添加到当前视图
        self.view.addSubview(visualEffectView)

        // 设置毛玻璃视图层级，确保它在最上层
        self.view.layer?.insertSublayer(visualEffectView.layer!, at: 0)
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        
        // 添加键盘快捷键支持
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self else { return event }
            
            // 检查是否是复制、粘贴、剪切或全选的快捷键
            if event.modifierFlags.contains(.command) {
                let firstResponder = self.view.window?.firstResponder
                
                if let textView = firstResponder as? NSTextView,
                   (textView == self.emailTextField || textView == self.activationCodeTextField) {
                    
                    switch event.charactersIgnoringModifiers?.lowercased() {
                    case "c": // 复制
                        if textView.selectedRange().length > 0 {
                            NSApp.sendAction(#selector(NSText.copy(_:)), to: textView, from: self)
                            return nil // 事件已处理
                        }
                    case "v": // 粘贴
                        if NSPasteboard.general.string(forType: .string) != nil {
                            NSApp.sendAction(#selector(NSText.paste(_:)), to: textView, from: self)
                            return nil // 事件已处理
                        }
                    case "x": // 剪切
                        if textView.isEditable && textView.selectedRange().length > 0 {
                            NSApp.sendAction(#selector(NSText.cut(_:)), to: textView, from: self)
                            return nil // 事件已处理
                        }
                    case "a": // 全选
                        NSApp.sendAction(#selector(NSText.selectAll(_:)), to: textView, from: self)
                        return nil // 事件已处理
                    default:
                        break
                    }
                }
            }
            
            return event
        }
    }
    
    private func setupUI() {
        [titleLabel, subtitleLabel, emailLabel, emailTextField, 
         activationCodeLabel, activationCodeTextField, purchaseHintLabel, 
         purchaseButton, confirmButton, versionLabel].forEach { view.addSubview($0) }
        
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 16),
            titleLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            subtitleLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 106),
            subtitleLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            emailLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 173),
            emailLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor, constant: 0),
            
            emailTextField.topAnchor.constraint(equalTo: emailLabel.bottomAnchor, constant: 6),
            emailTextField.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emailTextField.widthAnchor.constraint(equalToConstant: 378),
            emailTextField.heightAnchor.constraint(equalToConstant: 30),
            
            activationCodeLabel.topAnchor.constraint(equalTo: emailTextField.bottomAnchor, constant: 37),
            activationCodeLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor, constant: 0),
            
            activationCodeTextField.topAnchor.constraint(equalTo: activationCodeLabel.bottomAnchor, constant: 6),
            activationCodeTextField.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            activationCodeTextField.widthAnchor.constraint(equalToConstant: 378),
            activationCodeTextField.heightAnchor.constraint(equalToConstant: 30),
            
            purchaseHintLabel.topAnchor.constraint(equalTo: activationCodeTextField.bottomAnchor, constant: 13),
            purchaseHintLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            purchaseButton.topAnchor.constraint(equalTo: purchaseHintLabel.bottomAnchor, constant: 6),
            purchaseButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            confirmButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -113),
            confirmButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            confirmButton.widthAnchor.constraint(equalToConstant: 260),
            confirmButton.heightAnchor.constraint(equalToConstant: 30),
            
            versionLabel.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -40),
            versionLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor)
        ])
        
        [titleLabel, subtitleLabel, emailLabel, emailTextField, 
         activationCodeLabel, activationCodeTextField, purchaseHintLabel, 
         purchaseButton, confirmButton, versionLabel].forEach { $0.translatesAutoresizingMaskIntoConstraints = false }
    }
    
    @objc private func purchaseButtonClicked() {
        if let url = URL(string: "https://www.macgopro.com/rightflow/buy") {
            NSWorkspace.shared.open(url)
        }
    }
    
    @objc private func confirmButtonClicked() {
        let activationCode = activationCodeTextField.string
        let email = emailTextField.string
        
//        self.delegate?.activationDidSucceed()
//        return
        
        NetworkService.shared.activateProduct(code: activationCode, email: email) { success, message in
            DispatchQueue.main.async {
                if success {
                    // 显示成功界面
                    self.delegate?.activationDidSucceed()
                    ActivationManager.shared.saveData(key: "activationEmail", value: email)
                } else {
                    // 显示错误提示
                    self.delegate?.showErrorAlert(message: message)
                }
            }
        }
    }
    
    // URLSessionDelegate 方法
    func urlSession(_ session: URLSession,
                   didReceive challenge: URLAuthenticationChallenge,
                   completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        if challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust {
            if let serverTrust = challenge.protectionSpace.serverTrust {
                // 创建一个凭证
                let credential = URLCredential(trust: serverTrust)
                // 使用该凭证
                completionHandler(.useCredential, credential)
                return
            }
        }
        // 如果不是服务器信任验证，使用默认处理
        completionHandler(.performDefaultHandling, nil)
    }
    
    // 修改代理方法，确保不会干扰复制粘贴
    func textView(_ textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        // 只处理换行，不干扰其他命令
        if commandSelector == #selector(NSStandardKeyBindingResponding.insertNewline(_:)) {
            // 阻止换行
            return true
        }
        return false
    }
    
    // 可选：限制粘贴的内容为单行
    func textView(_ textView: NSTextView, shouldChangeTextIn affectedCharRange: NSRange, replacementString: String?) -> Bool {
        guard let replacementString = replacementString else { return true }
        // 如果文本包含换行符，则过滤掉换行符后允许粘贴
        if replacementString.contains("\n") {
            let filteredString = replacementString.replacingOccurrences(of: "\n", with: "")
            DispatchQueue.main.async {
                textView.replaceCharacters(in: affectedCharRange, with: filteredString)
            }
            return false // 返回 false 因为我们已经手动处理了文本替换
        }
        return true
    }
}

