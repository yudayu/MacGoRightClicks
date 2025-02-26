//
//  QuickLaunchAppCell.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/14.
//

import Cocoa

protocol QuickLaunchAppDelegate: AnyObject {
    func cell(_ cell: QuickLaunchAppCell, didChangeEnabled enabled: Bool)
    func cell(_ cell: QuickLaunchAppCell, didChangeShowInMainMenu enabled: Bool)
}

class QuickLaunchAppCell: NSTableCellView {
    weak var delegate: QuickLaunchAppDelegate?
    
    lazy var iconImageView: NSImageView = {
        let imageView = NSImageView()
        imageView.imageScaling = .scaleProportionallyUpOrDown
        return imageView
    }()
    
    lazy var titleLabel: NSTextField = {
        let label = NSTextField(labelWithString: "")
        label.font = NSFont.systemFont(ofSize: 12)
        label.textColor = .black
        label.backgroundColor = .clear
        label.isBezeled = false
        label.isEditable = false
        return label
    }()
    
    lazy var enableSwitch: NSButton = {
        let button = NSButton(checkboxWithTitle: "", target: self, action: #selector(toggleEnabled))
        button.setButtonType(.switch)
        button.image = NSImage(named: "SwitchOff")
        button.alternateImage = NSImage(named: "SwitchOn")
        button.state = .on
        return button
    }()
    
    lazy var showInMainMenuSwitch: NSButton = {
        let button = NSButton(checkboxWithTitle: "", target: self, action: #selector(toggleShowInMainMenu))
        button.setButtonType(.switch)
        button.image = NSImage(named: "SwitchOff")
        button.alternateImage = NSImage(named: "SwitchOn")
        button.state = .on
        return button
    }()
    
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        identifier = NSUserInterfaceItemIdentifier("QuickLaunchItemCell")
        setupView()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        identifier = NSUserInterfaceItemIdentifier("QuickLaunchItemCell")
        setupView()
    }
    
    func setupView() {
        addSubview(enableSwitch)
        addSubview(showInMainMenuSwitch)
        addSubview(iconImageView)
        addSubview(titleLabel)
        
        // 设置约束
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        enableSwitch.translatesAutoresizingMaskIntoConstraints = false
        showInMainMenuSwitch.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            enableSwitch.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 4),
            enableSwitch.centerYAnchor.constraint(equalTo: self.centerYAnchor, constant: 0),
            enableSwitch.widthAnchor.constraint(equalToConstant: 16),
            enableSwitch.heightAnchor.constraint(equalToConstant: 16),
            
            showInMainMenuSwitch.leadingAnchor.constraint(equalTo: enableSwitch.trailingAnchor, constant: 70),
            showInMainMenuSwitch.centerYAnchor.constraint(equalTo: self.centerYAnchor, constant: 0),
            showInMainMenuSwitch.widthAnchor.constraint(equalToConstant: 16),
            showInMainMenuSwitch.heightAnchor.constraint(equalToConstant: 16),
            
            iconImageView.leadingAnchor.constraint(equalTo: showInMainMenuSwitch.trailingAnchor, constant: 58),
            iconImageView.centerYAnchor.constraint(equalTo: enableSwitch.centerYAnchor, constant: 0),
            iconImageView.widthAnchor.constraint(equalToConstant: 20),
            iconImageView.heightAnchor.constraint(equalToConstant: 20),
            
            titleLabel.leadingAnchor.constraint(equalTo: iconImageView.trailingAnchor, constant: 16),
            titleLabel.centerYAnchor.constraint(equalTo: enableSwitch.centerYAnchor, constant: 0),
            titleLabel.widthAnchor.constraint(equalToConstant: 140),
            titleLabel.heightAnchor.constraint(equalToConstant: 17),
        ])
    }
    
    func configure(_ item: QuickLaunchItem) {
        if let image = NSImage(named: item.icon) {
            iconImageView.image = image
        } else {
            iconImageView.image = NSImage(contentsOfFile: item.icon) 
        }
        titleLabel.stringValue = item.title
        enableSwitch.state = item.isEnabled ? .on : .off
        showInMainMenuSwitch.state = item.isShowInMainMenu ? .on : .off
    }
    
    @objc func toggleEnabled(_ sender: NSButton) {
        delegate?.cell(self, didChangeEnabled: sender.state == .on)
    }
    
    @objc func toggleShowInMainMenu(_ sender: NSButton) {
        delegate?.cell(self, didChangeShowInMainMenu: sender.state == .on)
    }
    
}
