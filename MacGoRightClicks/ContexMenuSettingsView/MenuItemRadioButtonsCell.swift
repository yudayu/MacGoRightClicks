//
//  MenuItemRadioButtonsCell.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/2/14.
//

import Cocoa

class MenuItemRadioButtonsCell: MenuItemCell {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        identifier = NSUserInterfaceItemIdentifier("MenuItemRadioButtonCell")
        setupView()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        identifier = NSUserInterfaceItemIdentifier("MenuItemRadioButtonCell")
        setupView()
    }
    
    lazy var radioButton1: NSButton = {
        let button = NSButton(radioButtonWithTitle: "", target: self, action: #selector(radioButton1Clicked))
        button.setButtonType(.radio)
        button.state = .on
        return button
    }()
    
    lazy var radioButton2: NSButton = {
        let button = NSButton(radioButtonWithTitle: "", target: self, action: #selector(radioButton2Clicked))
        button.setButtonType(.radio)
        button.state = .off
        return button
    }()
    
    lazy var radioLabel1: NSTextField = {
        let label = NSTextField(labelWithString: "")
        label.font = NSFont.systemFont(ofSize: 10)
//        label.textColor = .black
        label.backgroundColor = .clear
        label.isBezeled = false
        label.isEditable = false
        label.lineBreakMode = .byWordWrapping
        return label
    }()
    
    lazy var radioLabel2: NSTextField = {
        let label = NSTextField(labelWithString: "")
        label.font = NSFont.systemFont(ofSize: 10)
//        label.textColor = .black
        label.backgroundColor = .clear
        label.isBezeled = false
        label.isEditable = false
        label.lineBreakMode = .byWordWrapping
        return label
    }()
    
    internal override func setupView() {
        addSubview(enableSwitch)
        addSubview(iconImageView)
        addSubview(titleLabel)
        addSubview(radioButton1)
        addSubview(radioLabel1)
        addSubview(radioButton2)
        addSubview(radioLabel2)
        
        titleLabel.lineBreakMode = .byWordWrapping
        
        // 设置约束
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        enableSwitch.translatesAutoresizingMaskIntoConstraints = false
        radioButton1.translatesAutoresizingMaskIntoConstraints = false
        radioLabel1.translatesAutoresizingMaskIntoConstraints = false
        radioButton2.translatesAutoresizingMaskIntoConstraints = false
        radioLabel2.translatesAutoresizingMaskIntoConstraints = false
        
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
            titleLabel.widthAnchor.constraint(equalToConstant: 100),
            titleLabel.heightAnchor.constraint(greaterThanOrEqualToConstant: 14),
            
            // 第一个单选按钮
            radioButton1.trailingAnchor.constraint(equalTo: radioLabel1.leadingAnchor, constant: -2),
            radioButton1.centerYAnchor.constraint(equalTo: iconImageView.centerYAnchor, constant: 0),
            radioButton1.widthAnchor.constraint(equalToConstant: 16),
            radioButton1.heightAnchor.constraint(equalToConstant: 16),
            
            // 第一个单选按钮标签
            radioLabel1.trailingAnchor.constraint(equalTo: radioButton2.leadingAnchor, constant: -10),
            radioLabel1.centerYAnchor.constraint(equalTo: radioButton1.centerYAnchor, constant: 0),
            radioLabel1.widthAnchor.constraint(equalToConstant: 70),
            radioLabel1.heightAnchor.constraint(greaterThanOrEqualToConstant: 14),
            
            // 第二个单选按钮
            radioButton2.trailingAnchor.constraint(equalTo: radioLabel2.leadingAnchor, constant: -2),
            radioButton2.centerYAnchor.constraint(equalTo: iconImageView.centerYAnchor, constant: 0),
            radioButton2.widthAnchor.constraint(equalToConstant: 16),
            radioButton2.heightAnchor.constraint(equalToConstant: 16),
            
            // 第二个单选按钮标签
            radioLabel2.trailingAnchor.constraint(equalTo: trailingAnchor, constant: 0),
            radioLabel2.centerYAnchor.constraint(equalTo: radioButton2.centerYAnchor, constant: 0),
            radioLabel2.widthAnchor.constraint(equalToConstant: 70),
            radioLabel2.heightAnchor.constraint(greaterThanOrEqualToConstant: 14),
        ])
    }
    
    override func configure(_ item: MenuItem) {
        iconImageView.image = NSImage(named: item.icon)
        titleLabel.stringValue = NSLocalizedString(item.title, comment: item.comment)
        enableSwitch.state = item.isEnabled ? .on : .off
        
        // 设置单选按钮标签
        if let options = item.dropdownOptions {
            radioLabel1.stringValue = NSLocalizedString(options[0], comment: "")
            radioLabel2.stringValue = NSLocalizedString(options[1], comment: "")
            
            // 设置选中状态
            if let selectedIndex = item.dropdownSelectedIndex {
                radioButton1.state = selectedIndex == 0 ? .on : .off
                radioButton2.state = selectedIndex == 1 ? .on : .off
            } else {
                radioButton1.state = .on
                radioButton2.state = .off
            }
        }
    }
    
    @objc func radioButton1Clicked(_ sender: NSButton) {
        if sender.state == .on {
            radioButton2.state = .off
            delegate?.menuItemCell(self, didChangeDropdownSelect: 0)
        } else {
            // 确保至少有一个按钮被选中
            sender.state = .on
        }
    }
    
    @objc func radioButton2Clicked(_ sender: NSButton) {
        if sender.state == .on {
            radioButton1.state = .off
            delegate?.menuItemCell(self, didChangeDropdownSelect: 1)
        } else {
            // 确保至少有一个按钮被选中
            sender.state = .on
        }
    }
}
