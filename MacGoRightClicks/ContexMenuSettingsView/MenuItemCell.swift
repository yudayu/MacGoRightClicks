//
//  MenuItemCell.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/14.
//

import Cocoa

protocol MenuItemCellDelegate: AnyObject {
    func menuItemCell(_ cell: MenuItemCell, didChangeEnabled enabled: Bool)
    func menuItemCell(_ cell: MenuItemCell, didChangeDropdownSelect index: Int)
}

class MenuItemCell: NSTableCellView {
    weak var delegate: MenuItemCellDelegate?
    
    lazy var iconImageView: NSImageView = {
        let imageView = NSImageView()
        imageView.imageScaling = .scaleProportionallyUpOrDown
        return imageView
    }()
    
    lazy var titleLabel: NSTextField = {
        let label = NSTextField(labelWithString: "")
        label.font = NSFont.systemFont(ofSize: 12)
//        label.textColor = .black
        label.backgroundColor = .clear
        label.isBezeled = false
        label.isEditable = false
        return label
    }()
    
    lazy var enableSwitch: NSButton = {
        let button = NSButton(checkboxWithTitle: "", target: self, action: #selector(toggleEnabled))
        button.setButtonType(.switch)
//        button.image = NSImage(named: "SwitchOff")
//        button.alternateImage = NSImage(named: "SwitchOn")
        button.state = .on
        return button
    }()
    
    lazy var clickableArea: NSButton = {
        let button = NSButton(frame: .zero)
        button.isBordered = false
        button.isTransparent = true
        button.target = self
        button.action = #selector(clickableAreaClicked)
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
    
    func setupView() {
        addSubview(enableSwitch)
        addSubview(iconImageView)
        addSubview(titleLabel)
//        addSubview(clickableArea)
        
        // 设置约束
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        enableSwitch.translatesAutoresizingMaskIntoConstraints = false
        clickableArea.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            enableSwitch.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 4),
            enableSwitch.centerYAnchor.constraint(equalTo: self.centerYAnchor, constant: 0),
            enableSwitch.widthAnchor.constraint(equalToConstant: 16),
            enableSwitch.heightAnchor.constraint(equalToConstant: 16),
            
            iconImageView.leadingAnchor.constraint(equalTo: enableSwitch.trailingAnchor, constant: 15),
            iconImageView.centerYAnchor.constraint(equalTo: enableSwitch.centerYAnchor, constant: 0),
            iconImageView.widthAnchor.constraint(equalToConstant: 20),
            iconImageView.heightAnchor.constraint(equalToConstant: 20),
            
            titleLabel.leadingAnchor.constraint(equalTo: iconImageView.trailingAnchor, constant: 16),
            titleLabel.centerYAnchor.constraint(equalTo: iconImageView.centerYAnchor, constant: 0),
            titleLabel.widthAnchor.constraint(equalToConstant: 160),
            titleLabel.heightAnchor.constraint(equalToConstant: 14),
            
            // 扩大点击区域，覆盖 checkbox 和图标
//            clickableArea.leadingAnchor.constraint(equalTo: self.leadingAnchor),
//            clickableArea.trailingAnchor.constraint(equalTo: iconImageView.trailingAnchor, constant: 10),
//            clickableArea.topAnchor.constraint(equalTo: self.topAnchor),
//            clickableArea.bottomAnchor.constraint(equalTo: self.bottomAnchor)
        ])
    }
    
    @objc func clickableAreaClicked() {
        enableSwitch.state = enableSwitch.state == .on ? .off : .on
        toggleEnabled(enableSwitch)
    }
    
    func configure(_ item: MenuItem) {
        iconImageView.image = NSImage(named: item.icon)
        titleLabel.stringValue = NSLocalizedString(item.title, comment: item.comment)
        
        enableSwitch.state = item.isEnabled ? .on : .off
    }
    
    @objc func toggleEnabled(_ sender: NSButton) {
        delegate?.menuItemCell(self, didChangeEnabled: sender.state == .on)
    }
}
