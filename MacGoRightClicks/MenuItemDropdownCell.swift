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

class MenuItemDropdownCell: MenuItemCell, NSComboBoxDelegate {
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
    
    lazy var dropdownSelecter: NSComboBox = {
        let comboBox = NSComboBox()
        comboBox.target = self  // 设置 target 为当前 ViewController
        comboBox.action = #selector(comboBoxChanged(_:))  // 设置 action 为响应方法
        comboBox.delegate = self
        
        comboBox.focusRingType = .none
        comboBox.isButtonBordered = false
        comboBox.wantsLayer = true
        comboBox.layer?.backgroundColor = NSColor(red: 1, green: 1, blue: 1, alpha: 0.2).cgColor
        comboBox.layer?.cornerRadius = 4
        
        comboBox.drawsBackground = true
        comboBox.backgroundColor = NSColor(red: 1, green: 1, blue: 1, alpha: 0.0)
        comboBox.textColor = .white
        comboBox.font = .systemFont(ofSize: 8)
        
        comboBox.isEditable = false
        
        return comboBox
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
            enableSwitch.widthAnchor.constraint(equalToConstant: 12),
            enableSwitch.heightAnchor.constraint(equalToConstant: 12),
            enableSwitch.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 18),
            enableSwitch.topAnchor.constraint(equalTo: self.topAnchor, constant: 8),
            
            iconImageView.leadingAnchor.constraint(equalTo: enableSwitch.trailingAnchor, constant: 26),
            iconImageView.centerYAnchor.constraint(equalTo: enableSwitch.centerYAnchor, constant: 0),
            iconImageView.widthAnchor.constraint(equalToConstant: 16),
            iconImageView.heightAnchor.constraint(equalToConstant: 16),
            
            titleLabel.leadingAnchor.constraint(equalTo: iconImageView.trailingAnchor, constant: 26),
            titleLabel.centerYAnchor.constraint(equalTo: iconImageView.centerYAnchor, constant: 0),
            titleLabel.widthAnchor.constraint(equalToConstant: 100),
            titleLabel.heightAnchor.constraint(equalToConstant: 14),
            
            dropdownSelecter.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 56),
            dropdownSelecter.topAnchor.constraint(equalTo: iconImageView.bottomAnchor, constant: 7),
            dropdownSelecter.widthAnchor.constraint(equalToConstant: 142),
            dropdownSelecter.heightAnchor.constraint(equalToConstant: 16),
        ])
    }
    
    override func configure(_ item: MenuItem) {
        iconImageView.image = item.icon
        titleLabel.stringValue = item.title
        enableSwitch.state = item.isEnabled ? .on : .off
        
        dropdownSelecter.removeAllItems()
        dropdownSelecter.addItems(withObjectValues: item.dropdownOptions!)
        if let dropdownSeletedIndex = item.dropdownSeletedIndex {
            dropdownSelecter.selectItem(at: dropdownSeletedIndex)
        } else {
            dropdownSelecter.selectItem(at: 0)
        }
    }
    
    
    @objc func comboBoxChanged(_ sender: NSComboBox) {
        let selectedItem = Int(sender.intValue)
        delegate?.menuItemCell(self, didChangeDropdownSelect: selectedItem)
    }
    
    func comboBoxSelectionDidChange(_ notification: Notification) {
        if let comboBox = notification.object as? NSComboBox {
            let selectedItem = comboBox.indexOfSelectedItem
            delegate?.menuItemCell(self, didChangeDropdownSelect: selectedItem)
        }
    }

}
