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
        let label = NSTextField(labelWithString: "激活软件")
        label.font = .systemFont(ofSize: 14, weight: .regular)
        return label
    }()
    
    private lazy var subtitleLabel: NSTextField = {
        var subtitle: String
        if activationState == .trial {
            subtitle = "请输入激活码激活软件"
        } else {
            subtitle = "您的使用权限已到期\n请输入激活码再次激活软件"
        }
        let label = NSTextField(labelWithString: subtitle)
        label.font = .systemFont(ofSize: 20, weight: .medium)
        label.alignment = .center
        return label
    }()
    
    private lazy var emailLabel: NSTextField = {
        let label = NSTextField(labelWithString: "授权邮箱：")
        label.font = .systemFont(ofSize: 14, weight: .regular)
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
        menu.addItem(NSMenuItem(title: "剪切", action: #selector(NSText.cut(_:)), keyEquivalent: "x"))
        menu.addItem(NSMenuItem(title: "复制", action: #selector(NSText.copy(_:)), keyEquivalent: "c"))
        menu.addItem(NSMenuItem(title: "粘贴", action: #selector(NSText.paste(_:)), keyEquivalent: "v"))
        menu.addItem(NSMenuItem(title: "全选", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a"))
        textView.menu = menu
        
        return textView
    }()
    
    private lazy var activationCodeLabel: NSTextField = {
        let label = NSTextField(labelWithString: "激活码：")
        label.font = .systemFont(ofSize: 14, weight: .regular)
        return label
    }()
    
    private lazy var activationCodeTextField1: NSTextField = {
        let textField = NSTextField()
        textField.placeholderString = "请输入激活码"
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
        menu.addItem(NSMenuItem(title: "剪切", action: #selector(NSText.cut(_:)), keyEquivalent: "x"))
        menu.addItem(NSMenuItem(title: "复制", action: #selector(NSText.copy(_:)), keyEquivalent: "c"))
        menu.addItem(NSMenuItem(title: "粘贴", action: #selector(NSText.paste(_:)), keyEquivalent: "v"))
        menu.addItem(NSMenuItem(title: "全选", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a"))
        textView.menu = menu
        
        return textView
    }()
    
    private lazy var purchaseHintLabel: NSTextField = {
        let label = NSTextField(labelWithString: "没有激活码？请点击下方链接前往购买")
        label.font = .systemFont(ofSize: 14, weight: .regular)
        label.textColor = .secondaryLabelColor
        label.alignment = .center
        return label
    }()
    
    private lazy var purchaseButton: NSButton = {
        let button = NSButton(title: "前往购买激活码", target: self, action: #selector(purchaseButtonClicked))
        button.bezelStyle = .inline
        button.isBordered = false
        button.font = .systemFont(ofSize: 12)
        button.contentTintColor = .systemBlue
        return button
    }()
    
    private lazy var confirmButton: NSButton = {
        let button = NSButton(title: "确定", target: self, action: #selector(confirmButtonClicked))
        
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.cornerRadius = 13.5
        button.bezelStyle = .regularSquare
        button.layer?.backgroundColor = NSColor(red: 0.202, green: 0.202, blue: 0.202, alpha: 1.0).cgColor
        
        button.font = .systemFont(ofSize: 14)
        let color = NSColor.white
        let attributes: [NSAttributedString.Key: Any] = [
            .font: button.font as Any,
            .foregroundColor: NSColor.white,
            //.paragraphStyle: paragraphStyle
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
        
        return button
    }()
    
    private lazy var versionLabel: NSTextField = {
        let label = NSTextField(labelWithString: "版本：试用版")
        label.font = .systemFont(ofSize: 12, weight: .regular)
        label.textColor = .secondaryLabelColor
        label.alignment = .center
        return label
    }()
    
    override func loadView() {
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 558, height: 660))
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
        // 处理购买按钮点击事件
    }
    
    // 获取MAC地址的方法
    private func getMacAddress() -> String? {
        let task = Process()
        task.launchPath = "/sbin/ifconfig"
        
        let pipe = Pipe()
        task.standardOutput = pipe
        task.launch()
        
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        if let output = String(data: data, encoding: .utf8) {
            let pattern = "ether\\s([0-9a-fA-F]{2}:[0-9a-fA-F]{2}:[0-9a-fA-F]{2}:[0-9a-fA-F]{2}:[0-9a-fA-F]{2}:[0-9a-fA-F]{2})"
            if let regex = try? NSRegularExpression(pattern: pattern) {
                if let match = regex.firstMatch(in: output, range: NSRange(output.startIndex..., in: output)) {
                    if let range = Range(match.range(at: 1), in: output) {
                        return String(output[range])
                    }
                }
            }
        }
        return nil
    }
    
    // 生成签名
    private func generateSign(appId: String, timestamp: String, appSecret: String) -> String {
        let input = appId + timestamp
        let key = appSecret
        
        let inputData = input.data(using: .utf8)!
        let keyData = key.data(using: .utf8)!
        
        var digest = [UInt8](repeating: 0, count: Int(CC_MD5_DIGEST_LENGTH))
        
        keyData.withUnsafeBytes { keyBytes in
            inputData.withUnsafeBytes { inputBytes in
                CCHmac(CCHmacAlgorithm(kCCHmacAlgMD5),
                       keyBytes.baseAddress,
                       keyData.count,
                       inputBytes.baseAddress,
                       inputData.count,
                       &digest)
            }
        }
        
        let hexBytes = digest.map { String(format: "%02x", $0) }
        return hexBytes.joined()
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
}

