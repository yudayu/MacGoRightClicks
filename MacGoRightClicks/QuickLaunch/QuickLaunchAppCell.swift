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
//        label.backgroundColor = .clear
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
    
    lazy var showInMainMenuSwitch: NSButton = {
        let button = NSButton(checkboxWithTitle: "", target: self, action: #selector(toggleShowInMainMenu))
        button.setButtonType(.switch)
//        button.image = NSImage(named: "SwitchOff")
//        button.alternateImage = NSImage(named: "SwitchOn")
        button.state = .on
        return button
    }()
    
    lazy var enableSwitchClickableArea: NSButton = {
        let button = NSButton(frame: .zero)
        button.isBordered = false
        button.isTransparent = true
        button.target = self
        button.action = #selector(enableSwitchAreaClicked)
        return button
    }()
    
    lazy var showInMainMenuClickableArea: NSButton = {
        let button = NSButton(frame: .zero)
        button.isBordered = false
        button.isTransparent = true
        button.target = self
        button.action = #selector(showInMainMenuAreaClicked)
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
//        addSubview(enableSwitchClickableArea)
//        addSubview(showInMainMenuClickableArea)
        
        // 设置约束
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        enableSwitch.translatesAutoresizingMaskIntoConstraints = false
        showInMainMenuSwitch.translatesAutoresizingMaskIntoConstraints = false
        enableSwitchClickableArea.translatesAutoresizingMaskIntoConstraints = false
        showInMainMenuClickableArea.translatesAutoresizingMaskIntoConstraints = false
        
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
            
//            // 扩大 enableSwitch 的点击区域
//            enableSwitchClickableArea.leadingAnchor.constraint(equalTo: self.leadingAnchor),
//            enableSwitchClickableArea.trailingAnchor.constraint(equalTo: showInMainMenuSwitch.leadingAnchor),
//            enableSwitchClickableArea.topAnchor.constraint(equalTo: self.topAnchor),
//            enableSwitchClickableArea.bottomAnchor.constraint(equalTo: self.bottomAnchor),
//            
//            // 扩大 showInMainMenuSwitch 的点击区域
//            showInMainMenuClickableArea.leadingAnchor.constraint(equalTo: showInMainMenuSwitch.leadingAnchor),
//            showInMainMenuClickableArea.trailingAnchor.constraint(equalTo: iconImageView.leadingAnchor),
//            showInMainMenuClickableArea.topAnchor.constraint(equalTo: self.topAnchor),
//            showInMainMenuClickableArea.bottomAnchor.constraint(equalTo: self.bottomAnchor),
        ])
    }
    
    func configure(_ item: QuickLaunchItem) {
        if let image = NSImage(named: item.icon) {
            iconImageView.image = image
        } else {
            iconImageView.image = NSImage(contentsOfFile: item.icon) 
        }
        
        // 尝试获取应用程序的本地化名称
        if item.path.hasSuffix(".app") {
            // 将带波浪号的路径转换为绝对路径
            let path = item.path
            let absolutePath: String
            
            if path.hasPrefix("~/") {
                // 使用 getpwuid 获取真实的用户主目录
                if let pw = getpwuid(getuid()) {
                    let homeDir = String(cString: pw.pointee.pw_dir)
                    let relativePath = String(path.dropFirst(2)) // 移除 "~/"
                    absolutePath = (homeDir as NSString).appendingPathComponent(relativePath)
                } else {
                    absolutePath = path
                    print("无法获取用户主目录")
                }
            } else {
                absolutePath = path
            }
            
            // 获取应用程序的本地化名称
            let url = URL(fileURLWithPath: absolutePath)
            var localizedName: String?
            do {
                let resourceValues = try url.resourceValues(forKeys: [.localizedNameKey])
                localizedName = resourceValues.localizedName
            } catch {
                print("Error: \(error)")
            }
            
            if let localizedName = localizedName {
                titleLabel.stringValue = localizedName
            } else {
                titleLabel.stringValue = item.title
            }
        } else {
            titleLabel.stringValue = item.title
        }
        
        enableSwitch.state = item.isEnabled ? .on : .off
        showInMainMenuSwitch.state = item.isShowInMainMenu ? .on : .off
    }
    
    @objc func toggleEnabled(_ sender: NSButton) {
        delegate?.cell(self, didChangeEnabled: sender.state == .on)
    }
    
    @objc func toggleShowInMainMenu(_ sender: NSButton) {
        delegate?.cell(self, didChangeShowInMainMenu: sender.state == .on)
    }
    
    @objc func enableSwitchAreaClicked() {
        enableSwitch.state = enableSwitch.state == .on ? .off : .on
        toggleEnabled(enableSwitch)
    }
    
    @objc func showInMainMenuAreaClicked() {
        showInMainMenuSwitch.state = showInMainMenuSwitch.state == .on ? .off : .on
        toggleShowInMainMenu(showInMainMenuSwitch)
    }
}
