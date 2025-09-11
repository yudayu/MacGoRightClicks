//
//  MenuItemDropdownCell.swift
//  MacGo右键
//
//  Created by Yu Dayu on 2025/2/15.
//


//
//  MenuItemCell.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/14.
//

import Cocoa

class MenuItemDropdownCell: MenuItemCell {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        identifier = NSUserInterfaceItemIdentifier("MenuItemDropdownCell")
        setupView()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        identifier = NSUserInterfaceItemIdentifier("MenuItemDropdownCell")
        setupView()
    }
    
    lazy var dropdownSelecter: NSPopUpButton = {
        let popupButton = NSPopUpButton(frame: .zero, pullsDown: false)
        
        // 设置外观，使其看起来类似于之前的NSComboBox
        popupButton.wantsLayer = true
        popupButton.layer?.backgroundColor = NSColor(red: 0.4, green: 0.4, blue: 0.4, alpha: 1.0).cgColor
        popupButton.layer?.cornerRadius = 4
        
        // 设置文本颜色和字体
//        popupButton.contentTintColor = .white
        
        // 移除边框
        popupButton.isBordered = false
        
        // 设置字体
        let font = NSFont.systemFont(ofSize: 10)
        popupButton.font = font
        
        // 添加动作
        popupButton.target = self
        popupButton.action = #selector(popupButtonChanged(_:))
        
        return popupButton
    }()
    
    internal override func setupView() {
        addSubview(enableSwitch)
        addSubview(iconImageView)
        addSubview(titleLabel)
        addSubview(dropdownSelecter)
        
        // 设置约束
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        enableSwitch.translatesAutoresizingMaskIntoConstraints = false
        dropdownSelecter.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            enableSwitch.widthAnchor.constraint(equalToConstant: 16),
            enableSwitch.heightAnchor.constraint(equalToConstant: 16),
            enableSwitch.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 4),
            enableSwitch.centerYAnchor.constraint(equalTo: self.centerYAnchor, constant: 0),
           
            iconImageView.leadingAnchor.constraint(equalTo: enableSwitch.trailingAnchor, constant: 15),
            iconImageView.centerYAnchor.constraint(equalTo: enableSwitch.centerYAnchor, constant: 0),
            iconImageView.widthAnchor.constraint(equalToConstant: 20),
            iconImageView.heightAnchor.constraint(equalToConstant: 20),
            
            titleLabel.leadingAnchor.constraint(equalTo: iconImageView.trailingAnchor, constant: 16),
            titleLabel.centerYAnchor.constraint(equalTo: iconImageView.centerYAnchor, constant: 0),
            titleLabel.widthAnchor.constraint(equalToConstant: 160),
            titleLabel.heightAnchor.constraint(equalToConstant: 14),
            
            dropdownSelecter.trailingAnchor.constraint(equalTo: trailingAnchor, constant: 0),
            dropdownSelecter.centerYAnchor.constraint(equalTo: iconImageView.centerYAnchor, constant: 0),
            dropdownSelecter.widthAnchor.constraint(equalToConstant: 120),
            dropdownSelecter.heightAnchor.constraint(equalToConstant: 18),
        ])
    }
    
    override func configure(_ item: MenuItem) {
        iconImageView.image = NSImage(named: item.icon)
        titleLabel.stringValue = NSLocalizedString(item.title, comment: item.comment)
        enableSwitch.state = item.isEnabled ? .on : .off
        
        // 清除现有选项
        dropdownSelecter.removeAllItems()
        
        // 添加新选项
        if let options = item.dropdownOptions {
            let localizedOptions = options.map { NSLocalizedString($0, comment: "") }
            dropdownSelecter.addItems(withTitles: localizedOptions)
            
            // 设置选中项
            if let selectedIndex = item.dropdownSelectedIndex {
                dropdownSelecter.selectItem(at: selectedIndex)
            } else {
                dropdownSelecter.selectItem(at: 0)
            }
        }
    }

    @objc func popupButtonChanged(_ sender: NSPopUpButton) {
        let selectedIndex = sender.indexOfSelectedItem
        delegate?.menuItemCell(self, didChangeDropdownSelect: selectedIndex)
    }
}
