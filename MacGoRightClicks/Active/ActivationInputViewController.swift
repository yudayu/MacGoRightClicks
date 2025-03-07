//
//  ActivationInputViewController.swift
//  MacGo右键
//
//  Created by Yu Dayu on 2025/3/7.
//

import Cocoa

class ActivationInputViewController: NSViewController {
    
    weak var delegate: ActivationDelegate?
    
    private lazy var titleLabel: NSTextField = {
        let label = NSTextField(labelWithString: "激活软件")
        label.font = .systemFont(ofSize: 14, weight: .regular)
        return label
    }()
    
    private lazy var subtitleLabel: NSTextField = {
        let label = NSTextField(labelWithString: "请输入激活码激活软件")
        label.font = .systemFont(ofSize: 20, weight: .medium)
        label.alignment = .center
        return label
    }()
    
    private lazy var emailLabel: NSTextField = {
        let label = NSTextField(labelWithString: "授权邮箱：")
        label.font = .systemFont(ofSize: 14, weight: .regular)
        return label
    }()
    
    private lazy var emailTextField: NSTextField = { //"请输入邮箱"
        let textField = NSTextField()
        textField.placeholderString = "请输入邮箱"
        textField.isBordered = true
        textField.bezelStyle = .roundedBezel
        textField.wantsLayer = true
        textField.layer?.cornerRadius = 15
        textField.layer?.borderWidth = 1
        textField.layer?.borderColor = NSColor.separatorColor.cgColor
        textField.layer?.backgroundColor = NSColor.white.cgColor
        textField.focusRingType = .none
        
        let paddingRect = NSRect(x: 10, y: 5, width: 0, height: 0)
        (textField.cell as? NSTextFieldCell)?.titleRect(forBounds: paddingRect)
        
        return textField
    }()
    
    private lazy var activationCodeLabel: NSTextField = {
        let label = NSTextField(labelWithString: "激活码：")
        label.font = .systemFont(ofSize: 14, weight: .regular)
        return label
    }()
    
    private lazy var activationCodeTextField: NSTextField = {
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
    
    @objc private func confirmButtonClicked() {
        // 处理确认按钮点击事件
        delegate?.activationDidSucceed()
    }
}

class PaddedTextFieldCell_: NSTextFieldCell {
    var textPadding = NSEdgeInsets(top: 8, left: 12, bottom: 8, right: 12)
    
    // 调整文本绘制区域
    override func titleRect(forBounds rect: NSRect) -> NSRect {
        var newRect = super.titleRect(forBounds: rect)
        newRect.origin.x += textPadding.left
        newRect.origin.y += textPadding.top
        newRect.size.width -= (textPadding.left + textPadding.right)
        newRect.size.height -= (textPadding.top + textPadding.bottom)
        return newRect
    }
    
    // 调整编辑区域
    override func drawingRect(forBounds rect: NSRect) -> NSRect {
        var newRect = super.drawingRect(forBounds: rect)
        newRect.origin.x += textPadding.left
        newRect.origin.y += textPadding.top
        newRect.size.width -= (textPadding.left + textPadding.right)
        newRect.size.height -= (textPadding.top + textPadding.bottom)
        return newRect
    }
    
    // 添加这个方法来处理编辑区域
//    override func editingRect(forBounds rect: NSRect) -> NSRect {
//        var newRect = super.editingRect(forBounds: rect)
//        newRect.origin.x += textPadding.left
//        newRect.origin.y += textPadding.top
//        newRect.size.width -= (textPadding.left + textPadding.right)
//        newRect.size.height -= (textPadding.top + textPadding.bottom)
//        return newRect
//    }
//    
//    // 确保选择区域正确
//    override func selectWithFrame(_ rect: NSRect, in controlView: NSView, editor textObj: NSText, delegate: Any?, start selStart: Int, length selLength: Int) {
//        let adjustedRect = self.adjustedFrame(rect)
//        super.selectWithFrame(adjustedRect, in: controlView, editor: textObj, delegate: delegate, start: selStart, length: selLength)
//    }
    
    private func adjustedFrame(_ rect: NSRect) -> NSRect {
        var newRect = rect
        newRect.origin.x += textPadding.left
        newRect.origin.y += textPadding.top
        newRect.size.width -= (textPadding.left + textPadding.right)
        newRect.size.height -= (textPadding.top + textPadding.bottom)
        return newRect
    }
}

//class PaddedTextField: NSTextField {
//    override init(frame frameRect: NSRect) {
//        super.init(frame: frameRect)
//        self.cell = CustomTextFieldCell()
//    }
//    
//    required init?(coder: NSCoder) {
//        super.init(coder: coder)
//        self.cell = CustomTextFieldCell()
//    }
//    
////    var textPadding: NSEdgeInsets {
////        get { return (cell as! CustomTextFieldCell).textPadding }
////        set { (cell as! CustomTextFieldCell).textPadding = newValue }
////    }
//}

class PaddingTextFieldCell: NSTextFieldCell {
    
    /// The paadding size. The default value is `CGSize(width:0, height: 0)`
    @IBInspectable var padding: CGSize = .init(width: 0, height: 0)
    
    override func cellSize(forBounds rect: NSRect) -> NSSize {
        var size = super.cellSize(forBounds: rect)
        size.height += padding.height * 2
        size.width += padding.width * 2
        return size
    }
    
    override func drawingRect(forBounds rect: NSRect) -> NSRect {
        let rect = super.drawingRect(forBounds: rect)
        return rect.insetBy(dx: padding.width, dy: padding.height)
    }
    
    override func titleRect(forBounds rect: NSRect) -> NSRect {
        let rect = super.titleRect(forBounds: rect)
        return rect.insetBy(dx: padding.width, dy: padding.height)
    }
    
    override func edit(withFrame rect: NSRect, in controlView: NSView, editor textObj: NSText, delegate: Any?, event: NSEvent?) {
        let insetRect = rect.insetBy(dx: padding.width, dy: padding.height)
        super.edit(withFrame: insetRect, in: controlView, editor: textObj, delegate: delegate, event: event)
    }
    
    override func select(withFrame rect: NSRect, in controlView: NSView, editor textObj: NSText, delegate: Any?, start selStart: Int, length selLength: Int) {
        let insetRect = rect.insetBy(dx: padding.width, dy: padding.height)
        super.select(withFrame: insetRect, in: controlView, editor: textObj, delegate: delegate, start: selStart, length: selLength)
    }
    
    override func drawInterior(withFrame cellFrame: NSRect, in controlView: NSView) {
        let insetRect = cellFrame.insetBy(dx: padding.width, dy: padding.height)
        super.drawInterior(withFrame: insetRect, in: controlView)
    }
    
}
