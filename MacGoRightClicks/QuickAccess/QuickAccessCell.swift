//
//  QuickAccessCell.swift
//  MacGo右键
//
//  Created by Yu Dayu on 2025/2/26.
//

import Foundation
import Cocoa

class QuickAccessCell: NSTableCellView {
    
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
    
    lazy var pathLabel: NSTextField = {
        let label = NSTextField(labelWithString: "")
        label.font = NSFont.systemFont(ofSize: 12)
        label.textColor = .black
        label.backgroundColor = .clear
        label.isBezeled = false
        label.isEditable = false
        
        // 省略中间部分
        label.lineBreakMode = .byTruncatingMiddle
        label.preferredMaxLayoutWidth = 80
        
        return label
    }()
    
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        identifier = NSUserInterfaceItemIdentifier("QuickAccessCell")
        setupView()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        identifier = NSUserInterfaceItemIdentifier("QuickAccessCell")
        setupView()
    }
    
    func setupView() {
        addSubview(iconImageView)
        addSubview(titleLabel)
        addSubview(pathLabel)
        
        // 设置约束
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        pathLabel.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            iconImageView.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 2),
            iconImageView.centerYAnchor.constraint(equalTo: self.centerYAnchor, constant: 0),
            iconImageView.widthAnchor.constraint(equalToConstant: 20),
            iconImageView.heightAnchor.constraint(equalToConstant: 20),
            
            titleLabel.leadingAnchor.constraint(equalTo: iconImageView.trailingAnchor, constant: 16),
            titleLabel.centerYAnchor.constraint(equalTo: iconImageView.centerYAnchor, constant: 0),
            titleLabel.widthAnchor.constraint(equalToConstant: 100),
            titleLabel.heightAnchor.constraint(equalToConstant: 17),
            
            pathLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor, constant: 186),
            pathLabel.centerYAnchor.constraint(equalTo: titleLabel.centerYAnchor, constant: 0),
            pathLabel.widthAnchor.constraint(equalToConstant: 140),
            pathLabel.heightAnchor.constraint(equalToConstant: 17),
        ])
    }
    
    func configure(_ item: QuickAccessItem) {
        
        if item.type == .folder {
            let url = URL(fileURLWithPath: NSString(string: item.path).expandingTildeInPath)
            //let folderPath = url.originalPath
            let folderPath = url.path
            
            // 获取文件夹图标
            let folderIcon = NSWorkspace.shared.icon(forFile: folderPath)
            iconImageView.image = folderIcon
            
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
            iconImageView.image = NSImage(named: "WebLink")
            titleLabel.stringValue = item.title
        }
        pathLabel.stringValue = item.path
    }
}
