//
//  DeactivatePanel.swift
//  MacGo右键
//
//  Created by Yu Dayu on 2025/3/8.
//

import Cocoa
import Foundation

class DeactivatePanel: NSPanel {
    
    private lazy var backgroundView: NSView = {
        let view = NSView()
        view.wantsLayer = true
        
        // 创建渐变背景
        let gradient = CAGradientLayer()
        gradient.frame = NSRect(x: 0, y: 0, width: 383, height: 259)
        gradient.colors = [
            NSColor(red: 1, green: 1, blue: 1, alpha: 1).cgColor,
            NSColor(red: 0.98, green: 0.98, blue: 0.98, alpha: 1).cgColor
        ]
        gradient.startPoint = CGPoint(x: 0.5, y: 1.0)
        gradient.endPoint = CGPoint(x: 0.5, y: 0.0)
        
        view.layer?.addSublayer(gradient)
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    private lazy var titleLabel: NSTextField = {
        let label = NSTextField(labelWithString: "您是否确定解绑当前设备?")
        label.font = .systemFont(ofSize: 20, weight: .medium)
        label.alignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private lazy var messageLabel: NSTextField = {
        let label = NSTextField(labelWithString: "解除当前设备绑定后，您可以在新的设备上或重新在此设备\n上输入激活码进行激活绑定")
        label.font = .systemFont(ofSize: 12, weight: .regular)
        label.textColor = .secondaryLabelColor
        label.alignment = .center
        label.lineBreakMode = .byWordWrapping
        label.usesSingleLineMode = false
        label.cell?.wraps = true
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private lazy var confirmButton: NSButton = {
        let button = NSButton(title: "确定", target: self, action: #selector(confirmButtonClicked))
        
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
//            .foregroundColor: NSColor.white,
//            //.paragraphStyle: paragraphStyle
//        ]
//        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
//        button.attributedTitle = attributedTitle
        
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
    private lazy var cancelButton: NSButton = {
        let button = NSButton(title: "取消", target: self, action: #selector(cancelButtonClicked))
        
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.cornerRadius = 13.5
        button.layer?.borderColor =  NSColor(red: 0.202, green: 0.202, blue: 0.202, alpha: 1.0).cgColor
        button.layer?.borderWidth = 1
        button.bezelStyle = .regularSquare
        button.layer?.backgroundColor = NSColor(red: 0.202, green: 0.202, blue: 0.202, alpha: 0.0).cgColor
        
        button.font = .systemFont(ofSize: 14)
        button.contentTintColor = NSColor.black
        
//        let attributes: [NSAttributedString.Key: Any] = [
//            .font: button.font as Any,
//            .foregroundColor: NSColor.black,
//            //.paragraphStyle: paragraphStyle
//        ]
//        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
//        button.attributedTitle = attributedTitle
        
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
    var completion: ((Bool) -> Void)?
    
    override init(contentRect: NSRect,
                  styleMask style: NSWindow.StyleMask,
                  backing backingStoreType: NSWindow.BackingStoreType,
                  defer flag: Bool) {
        super.init(contentRect: contentRect,
                   styleMask: [.borderless],
                   backing: .buffered,
                   defer: false)
        
        self.isFloatingPanel = true
        self.level = .floating
        self.backgroundColor = .clear
        self.isOpaque = false
        self.hasShadow = true
        
        // 隐藏所有标准窗口按钮
        self.standardWindowButton(.closeButton)?.isHidden = true
        self.standardWindowButton(.miniaturizeButton)?.isHidden = true
        self.standardWindowButton(.zoomButton)?.isHidden = true
        
        // 设置圆角
        self.contentView?.wantsLayer = true
        self.contentView?.layer?.cornerRadius = 12
        self.contentView?.layer?.masksToBounds = true
        
        setupUI()
    }
    
    private func setupUI() {
        guard let contentView = contentView else { return }
        
        contentView.addSubview(backgroundView)
        contentView.addSubview(titleLabel)
        contentView.addSubview(messageLabel)
        contentView.addSubview(confirmButton)
        contentView.addSubview(cancelButton)
        
        NSLayoutConstraint.activate([
            backgroundView.topAnchor.constraint(equalTo: contentView.topAnchor),
            backgroundView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            backgroundView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            backgroundView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            
            titleLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 37),
            titleLabel.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            
            messageLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 12),
            messageLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 35),
            messageLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -35),
            messageLabel.heightAnchor.constraint(equalToConstant: 34),
            
            cancelButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -36),
            cancelButton.centerXAnchor.constraint(equalTo: contentView.centerXAnchor, constant: 0),
            cancelButton.widthAnchor.constraint(equalToConstant: 174),
            cancelButton.heightAnchor.constraint(equalToConstant: 30),
            
            confirmButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -86),
            confirmButton.centerXAnchor.constraint(equalTo: contentView.centerXAnchor, constant: 0),
            confirmButton.widthAnchor.constraint(equalToConstant: 174),
            confirmButton.heightAnchor.constraint(equalToConstant: 30),
        ])
    }
    
    @objc private func confirmButtonClicked() {
        completion?(true)
        NSApp.stopModal()
        close()
    }
    
    @objc private func cancelButtonClicked() {
        completion?(false)
        NSApp.stopModal()
        close()
    }
    
    override var canBecomeKey: Bool {
        return true
    }
    
    override var canBecomeMain: Bool {
        return true
    }
    
}
