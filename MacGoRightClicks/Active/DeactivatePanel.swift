//
//  DeactivatePanel.swift
//  MacGo右键
//
//  Created by Yu Dayu on 2025/3/8.
//

import Cocoa
import Foundation

class DeactivatePanel: NSPanel {
    
    private lazy var titleLabel: NSTextField = {
        let label = NSTextField(labelWithString: "您是否确定解绑当前设备?")
        label.font = .systemFont(ofSize: 20, weight: .medium)
        label.alignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private lazy var messageLabel: NSTextField = {
        let label = NSTextField(labelWithString: "解除当前设备绑定后，您可以在新的设备上或重新在此设备上输入激活码进行激活绑定")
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
        let color = NSColor.white
        let attributes: [NSAttributedString.Key: Any] = [
            .font: button.font as Any,
            .foregroundColor: NSColor.white,
            //.paragraphStyle: paragraphStyle
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
        
        button.translatesAutoresizingMaskIntoConstraints = false
        
        return button
    }()
    
    private lazy var cancelButton: NSButton = {
        let button = NSButton(title: "取消", target: self, action: #selector(cancelButtonClicked))
        
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.cornerRadius = 13.5
        button.bezelStyle = .regularSquare
        button.layer?.backgroundColor = NSColor(red: 0.202, green: 0.202, blue: 0.202, alpha: 0.0).cgColor
        
        button.font = .systemFont(ofSize: 14)
        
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
    
    override init(contentRect: NSRect, 
                 styleMask style: NSWindow.StyleMask, 
                 backing backingStoreType: NSWindow.BackingStoreType, 
                 defer flag: Bool) {
        super.init(contentRect: contentRect, 
                  styleMask: [.titled, .closable], 
                  backing: .buffered, 
                  defer: false)
        
        self.isFloatingPanel = true
        self.level = .floating
        self.titlebarAppearsTransparent = true
        self.titleVisibility = .hidden
        
        setupUI()
    }
    
    private func setupUI() {
        let contentView = contentView!
        
        contentView.addSubview(titleLabel)
        contentView.addSubview(messageLabel)
        contentView.addSubview(confirmButton)
        contentView.addSubview(cancelButton)
        
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 20),
            titleLabel.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            
            messageLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 8),
            messageLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            messageLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            
            cancelButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -20),
            cancelButton.trailingAnchor.constraint(equalTo: contentView.centerXAnchor, constant: -10),
            cancelButton.widthAnchor.constraint(equalToConstant: 90),
            
            confirmButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -20),
            confirmButton.leadingAnchor.constraint(equalTo: contentView.centerXAnchor, constant: 10),
            confirmButton.widthAnchor.constraint(equalToConstant: 90)
        ])
    }
    
    @objc private func confirmButtonClicked() {
        // TODO: 处理确认解绑逻辑
        close()
    }
    
    @objc private func cancelButtonClicked() {
        close()
    }
}
