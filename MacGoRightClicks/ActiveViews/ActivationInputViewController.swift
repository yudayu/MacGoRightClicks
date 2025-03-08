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
        
        delegate?.activationDidSucceed()
        return
        
        let email = "yudayu@me.com"//emailTextField.stringValue
        let activationCode = "FVDNV-ZT5JA-9J3DY-8193H" //activationCodeTextField.stringValue
//        let email = emailTextField.stringValue
//        let activationCode = activationCodeTextField.stringValue
        let macAddress = getMacAddress()
        
        let appId = "114538025189"
        let appSecret = "si1DBXTs8vMpBYIN5rpPTvAQlRcJmQms"
        let timestamp = String(Int(Date().timeIntervalSince1970))
        let sign = generateSign(appId: appId, timestamp: timestamp, appSecret: appSecret)
        
        // 准备请求
        guard let url = URL(string: "http://open.macgo.cn/api/product/active") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        
        // 设置请求头
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(appId, forHTTPHeaderField: "appId")
        request.setValue(timestamp, forHTTPHeaderField: "timestamp")
        request.setValue(sign, forHTTPHeaderField: "sign")
        
        // 准备请求体
        let body: [String: Any] = [
            "code": activationCode,
            "email": email,
            "deviceNo": macAddress
        ]
        
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        // 创建自定义的 URLSession
        let session = URLSession(configuration: .default,
                               delegate: self,  // 使用 self 作为代理
                               delegateQueue: nil)
        
        let task = session.dataTask(with: request) { [weak self] data, response, error in
            DispatchQueue.main.async {
                if let error = error {
                    print("激活失败：\(error.localizedDescription)")
                    print("详细错误：\(error)")
                    return
                }
                
                if let httpResponse = response as? HTTPURLResponse {
                    print("HTTP状态码：\(httpResponse.statusCode)")
                    print("响应头：\(httpResponse.allHeaderFields)")
                }
                
                if let data = data {
                    if let responseString = String(data: data, encoding: .utf8) {
                        print("响应内容：\(responseString)")
                    }
                    
                    if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                        // 处理响应
                        if let success = json["success"] as? Bool, success {
                            self?.delegate?.activationDidSucceed()
                        } else {
                            print("激活失败：\(json["msg"] as? String ?? "未知错误")")
                        }
                    }
                }
            }
        }
        
        task.resume()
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
    
    // 添加代理方法来限制换行
        func textView(_ textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
            if commandSelector == #selector(NSStandardKeyBindingResponding.insertNewline(_:)) {
                // 阻止换行，可以选择让输入框失去焦点
                //view.window?.makeFirstResponder(nil)
                return true
            }
            return false
        }
        
        // 可选：限制粘贴的内容为单行
        func textView(_ textView: NSTextView, shouldChangeTextIn affectedCharRange: NSRange, replacementString: String?) -> Bool {
            guard let replacementString = replacementString else { return true }
            return !replacementString.contains("\n")
        }
}

