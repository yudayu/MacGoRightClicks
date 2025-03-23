//
//  MenuItemButtonCell.swift
//  MacGo右键
//
//  Created by Yu Dayu on 2025/2/26.
//


import Cocoa


protocol MenuItemButtonCellDelegate: AnyObject {
    func menuItemButtonCellButtonClicked(_ cell: MenuItemCell)
}

class MenuItemButtonCell: MenuItemCell, NSComboBoxDelegate {
    
    weak var delegate_: MenuItemButtonCellDelegate?
    
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        identifier = NSUserInterfaceItemIdentifier("MenuItemButtonCell")
        setupView()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        identifier = NSUserInterfaceItemIdentifier("MenuItemButtonCell")
        setupView()
    }
    
    lazy var button: NSButton = {
        let bt = NSButton()
        
        bt.bezelStyle = .regularSquare
        bt.isBordered = false
        bt.wantsLayer = true
        bt.layer?.backgroundColor = NSColor(red: 0.399, green: 0.399, blue: 0.399, alpha: 1.0).cgColor
        bt.layer?.cornerRadius = 4
        bt.font = .systemFont(ofSize: 10)
        bt.contentTintColor = .white
        
        bt.target = self
        bt.action = #selector(buttonClicked(_:))
        
        return bt
    }()
    
    internal override func setupView() {
        addSubview(enableSwitch)
        addSubview(iconImageView)
        addSubview(titleLabel)
        addSubview(button)
        
        // 设置约束
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        enableSwitch.translatesAutoresizingMaskIntoConstraints = false
        button.translatesAutoresizingMaskIntoConstraints = false
        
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
            
            button.leadingAnchor.constraint(equalTo: iconImageView.trailingAnchor, constant: 154),
            button.centerYAnchor.constraint(equalTo: iconImageView.centerYAnchor, constant: 0),
            button.widthAnchor.constraint(equalToConstant: 160),
            button.heightAnchor.constraint(equalToConstant: 18),
        ])
    }
    
    override func configure(_ item: MenuItem) {
        iconImageView.image = NSImage(named: item.icon)
        titleLabel.stringValue = NSLocalizedString(item.title, comment: item.comment)
        enableSwitch.state = item.isEnabled ? .on : .off
        
        button.title = NSLocalizedString("设置截屏存储路径", comment: "Click to set screen recording and screenshot storage path button title")
//        // 设置文字颜色
//           let attributes: [NSAttributedString.Key: Any] = [
//               .foregroundColor: NSColor.white, // 设置文字颜色为白色
//               .font: button.font as Any  // 使用按钮的字体
//           ]
//           let attributedString = NSAttributedString(string: button.title, attributes: attributes)
//           
//        button.attributedTitle = attributedString
    }

    @objc func buttonClicked(_ sender: NSButton) {
        let selectedItem = Int(sender.intValue)
        delegate_?.menuItemButtonCellButtonClicked(self)
    }
}
