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
    
    lazy var dropdownSelecter: CustomComboBox = {
        let comboBox = CustomComboBox()
        comboBox.delegate = self
        
        //comboBox.focusRingType = .none
        comboBox.isButtonBordered = false
        comboBox.wantsLayer = true
        comboBox.layer?.backgroundColor = NSColor(red: 0.4, green: 0.4, blue: 0.4, alpha: 1.0).cgColor
        comboBox.layer?.cornerRadius = 4
        
        comboBox.drawsBackground = true
        comboBox.textColor = .white
        comboBox.font = .systemFont(ofSize: 10)
        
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
            enableSwitch.widthAnchor.constraint(equalToConstant: 16),
            enableSwitch.heightAnchor.constraint(equalToConstant: 16),
            enableSwitch.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 2),
            enableSwitch.centerYAnchor.constraint(equalTo: self.centerYAnchor, constant: 0),
           
            iconImageView.leadingAnchor.constraint(equalTo: enableSwitch.trailingAnchor, constant: 15),
            iconImageView.centerYAnchor.constraint(equalTo: enableSwitch.centerYAnchor, constant: 0),
            iconImageView.widthAnchor.constraint(equalToConstant: 20),
            iconImageView.heightAnchor.constraint(equalToConstant: 20),
            
            titleLabel.leadingAnchor.constraint(equalTo: iconImageView.trailingAnchor, constant: 16),
            titleLabel.centerYAnchor.constraint(equalTo: iconImageView.centerYAnchor, constant: 0),
            titleLabel.widthAnchor.constraint(equalToConstant: 120),
            titleLabel.heightAnchor.constraint(equalToConstant: 14),
            
            dropdownSelecter.leadingAnchor.constraint(equalTo: iconImageView.trailingAnchor, constant: 154),
            dropdownSelecter.centerYAnchor.constraint(equalTo: iconImageView.centerYAnchor, constant: 0),
            dropdownSelecter.widthAnchor.constraint(equalToConstant: 160),
            dropdownSelecter.heightAnchor.constraint(equalToConstant: 18),
        ])
    }
    
    override func configure(_ item: MenuItem) {
        iconImageView.image = NSImage(named: item.icon)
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

class CustomComboBox: NSComboBox {
    override func mouseDown(with event: NSEvent) {
        // 1. 确保控件获得焦点
        self.window?.makeFirstResponder(self)
        
        // 2. 触发下拉列表的展开
        if let cell = self.cell as? NSComboBoxCell {
            _ = cell.trackMouse(
                with: event,
                in: self.bounds,
                of: self,
                untilMouseUp: true
            )
        }
    }
}
