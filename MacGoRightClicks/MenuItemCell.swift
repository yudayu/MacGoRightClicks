//
//  MenuItemCell.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/14.
//

import Cocoa

class MenuItemCell: NSTableCellView {
    private lazy var iconImageView: NSImageView = {
        let imageView = NSImageView()
        imageView.imageScaling = .scaleProportionallyDown
        return imageView
    }()
    
    private lazy var titleLabel: NSTextField = {
        let label = NSTextField(labelWithString: "")
        label.textColor = .white
        label.backgroundColor = .clear
        label.isBezeled = false
        label.isEditable = false
        return label
    }()
    
    private lazy var enableSwitch: NSButton = {
        let button = NSButton(checkboxWithTitle: "", target: self, action: #selector(toggleEnabled))
        button.setButtonType(.switch)
        return button
    }()
    
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        identifier = NSUserInterfaceItemIdentifier("MenuItemCell")
        setupView()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        identifier = NSUserInterfaceItemIdentifier("MenuItemCell")
        setupView()
    }
    
    private func setupView() {
        addSubview(iconImageView)
        addSubview(titleLabel)
        addSubview(enableSwitch)
        
        // 设置约束
        iconImageView.frame = NSRect(x: 16, y: 12, width: 20, height: 20)
        titleLabel.frame = NSRect(x: 48, y: 12, width: 160, height: 20)
        enableSwitch.frame = NSRect(x: 220, y: 12, width: 20, height: 20)
    }
    
    func configure(icon: NSImage, title: String, isEnabled: Bool) {
        iconImageView.image = icon
        titleLabel.stringValue = title
        enableSwitch.state = isEnabled ? .on : .off
    }
    
    @objc private func toggleEnabled(_ sender: NSButton) {
        // 处理开关状态变化
    }
} 
