//
//  AppTableCellView.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/3/21.
//

import Cocoa


class AppTableCellView: NSTableCellView {
    private let iconImageView: NSImageView = {
        let imageView = NSImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.imageScaling = .scaleProportionallyUpOrDown
        return imageView
    }()
    
    private let titleLabel: NSTextField = {
        let label = NSTextField(labelWithString: "")
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 14)
//        label.textColor = .black
        label.lineBreakMode = .byTruncatingTail
        return label
    }()
    
    private let subtitleLabel: NSTextField = {
        let label = NSTextField(labelWithString: "")
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 10)
//        label.textColor = .black
        label.lineBreakMode = .byWordWrapping
        label.cell?.wraps = true // 允许多行
        label.cell?.usesSingleLineMode = false
        return label
    }()
    
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    private func setupUI() {
        addSubview(iconImageView)
        addSubview(titleLabel)
        addSubview(subtitleLabel)
        
        NSLayoutConstraint.activate([
            // 图标约束
            iconImageView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            iconImageView.topAnchor.constraint(equalTo: topAnchor, constant: 23),
            iconImageView.widthAnchor.constraint(equalToConstant: 30),
            iconImageView.heightAnchor.constraint(equalToConstant: 30),
            
            // 标题约束
            titleLabel.leadingAnchor.constraint(equalTo: iconImageView.trailingAnchor, constant: 17),
            titleLabel.topAnchor.constraint(equalTo: iconImageView.topAnchor, constant: 0),
            titleLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            
            // 副标题约束
            subtitleLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 0),
            subtitleLabel.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor, constant: -20),
            subtitleLabel.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor, constant: 0)
        ])
    }
    
    func configure(with appInfo: LinkAppInfo) {
        // 加载 logo 图片（异步）
        iconImageView.image = nil
        ImageCacheManager.shared.loadImage(from: appInfo.logo) { [weak self] image in
            self?.iconImageView.image = image
        }
        // 获取当前语言
        let langCode: String = {
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
               let userLanguage = sharedDefaults.string(forKey: "selectedLanguage"), !userLanguage.isEmpty {
                return userLanguage
            } else if let preferred = Locale.preferredLanguages.first {
                // 只取主语言
                return preferred.components(separatedBy: CharacterSet(charactersIn: "-_ ")).first ?? preferred
            }
            return "en"
        }()
        // 设置标题
        if let nameLan = appInfo.appNameLan, let name = nameLan[langCode] {
            titleLabel.stringValue = name
        } else {
            titleLabel.stringValue = appInfo.appName
        }
        // 设置副标题
        if let titleLan = appInfo.titleLan, let sub = titleLan[langCode] {
            subtitleLabel.stringValue = sub
        } else {
            subtitleLabel.stringValue = appInfo.title
        }
    }
} 
