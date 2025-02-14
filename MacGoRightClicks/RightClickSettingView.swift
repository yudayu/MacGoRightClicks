//
//  RightClickSettingView.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//

import Cocoa

class RightClickSettingView: NSView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupView()
        setupButtons()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
        setupButtons()
    }
    
    // 当前显示的视图控制器
    private var currentViewController: NSViewController?
    
    // 添加 rightClickSettingsButton
    private let rightClickSettingsButton: NSButton = {
        let button = NSButton()
        //let normalImage = NSImage(named: "navibar_icon_rightclicksettings_norma")
        button.setButtonType(.toggle)
        button.image = NSImage(named: "navibar_icon_rightclicksettings_norma")
        button.alternateImage = NSImage(named: "navibar_icon_rightclicksettings_pressed")
        //button.bezelStyle = .plain
        button.isBordered = false
        button.imageScaling = .scaleAxesIndependently
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
        
    private let quicklyLaunchAppButton: NSButton = {
        let button = NSButton()
        button.setButtonType(.toggle)
        button.image = NSImage(named: "navibar_icon_quicklylaunchtheapp_norma")
        button.alternateImage = NSImage(named: "navibar_icon_quicklylaunchtheapp_pressed")
        button.isBordered = false
        button.imageScaling = .scaleAxesIndependently
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
    private let quickAccessFoldersButton: NSButton = {
        let button = NSButton()
        button.setButtonType(.toggle)
        button.image = NSImage(named: "navibar_icon_quickaccesstofolders_norma")
        button.alternateImage = NSImage(named: "navibar_icon_quickaccesstofolders_pressed")
        
        button.isBordered = false
        button.imageScaling = .scaleAxesIndependently
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
    private let copyAndMoveFilesButton: NSButton = {
        let button = NSButton()
        button.setButtonType(.toggle)
        button.image = NSImage(named: "navibar_icon_copyandmovefiles_norma")
        button.alternateImage = NSImage(named: "navibar_icon_copyandmovefiles_pressed")
        button.isBordered = false
        button.imageScaling = .scaleAxesIndependently
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
    private let newFileButton: NSButton = {
        let button = NSButton()
        button.setButtonType(.toggle)
        button.image = NSImage(named: "navibar_icon_newfile_norma")
        button.alternateImage = NSImage(named: "navibar_icon_newfile_pressed")
        button.isBordered = false
        button.imageScaling = .scaleAxesIndependently
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
    private var toggleButtons: [NSButton] = []
    
    private func setupButtons() {
        toggleButtons = [rightClickSettingsButton, quicklyLaunchAppButton, quickAccessFoldersButton, copyAndMoveFilesButton, newFileButton]
        
        addSubview(rightClickSettingsButton)
        rightClickSettingsButton.target = self
        rightClickSettingsButton.action = #selector(rightClickSettingsClicked(sender:))
        let rightClickSettingsLabel: NSTextField = {
            let label = NSTextField(labelWithString: "右键功能\n设置")
            label.font = .systemFont(ofSize: 11)
            label.textColor = .white
            label.isEditable = false
            label.isBordered = false
            label.backgroundColor = .clear
            label.alignment = .center
            label.translatesAutoresizingMaskIntoConstraints = false
            return label
        }()
        addSubview(rightClickSettingsLabel)
        
        addSubview(quicklyLaunchAppButton)
        quicklyLaunchAppButton.target = self
        quicklyLaunchAppButton.action =  #selector(quicklyLaunchAppClicked(sender:))
        let quicklyLaunchAppLabel: NSTextField = {
            let label = NSTextField(labelWithString: "快速启动应用程序\n设置")
            label.font = .systemFont(ofSize: 11)
            label.textColor = .white
            label.isEditable = false
            label.isBordered = false
            label.backgroundColor = .clear
            label.alignment = .center
            label.translatesAutoresizingMaskIntoConstraints = false
            return label
        }()
        addSubview(quicklyLaunchAppLabel)
        
        addSubview(quickAccessFoldersButton)
        quickAccessFoldersButton.target = self
        quickAccessFoldersButton.action =  #selector(quickAccessFoldersClicked(sender:))
        let quickAccessFoldersLabel: NSTextField = {
            let label = NSTextField(labelWithString: "快速访问文件夹\n设置")
            label.font = .systemFont(ofSize: 11)
            label.textColor = .white
            label.isEditable = false
            label.isBordered = false
            label.backgroundColor = .clear
            label.alignment = .center
            label.translatesAutoresizingMaskIntoConstraints = false
            return label
        }()
        addSubview(quickAccessFoldersLabel)
        
        addSubview(copyAndMoveFilesButton)
        copyAndMoveFilesButton.target = self
        copyAndMoveFilesButton.action =  #selector(copyAndMoveFilesClicked(sender:))
        let copyAndMoveFilesLabel: NSTextField = {
            let label = NSTextField(labelWithString: "快速移动/复制\n设置")
            label.font = .systemFont(ofSize: 11)
            label.textColor = .white
            label.isEditable = false
            label.isBordered = false
            label.backgroundColor = .clear
            label.alignment = .center
            label.translatesAutoresizingMaskIntoConstraints = false
            return label
        }()
        addSubview(copyAndMoveFilesLabel)
        
        addSubview(newFileButton)
        newFileButton.target = self
        newFileButton.action =  #selector(newFileClicked(sender:))
        let newFileLabel: NSTextField = {
            let label = NSTextField(labelWithString: "新建空白文件\n设置")
            label.font = .systemFont(ofSize: 11)
            label.textColor = .white
            label.isEditable = false
            label.isBordered = false
            label.backgroundColor = .clear
            label.alignment = .center
            label.translatesAutoresizingMaskIntoConstraints = false
            return label
        }()
        addSubview(newFileLabel)
        
        // 设置 Auto Layout 约束
        NSLayoutConstraint.activate([
            rightClickSettingsButton.widthAnchor.constraint(equalToConstant: 26),
            rightClickSettingsButton.heightAnchor.constraint(equalToConstant: 26),
            rightClickSettingsButton.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 45),
            rightClickSettingsButton.topAnchor.constraint(equalTo: self.topAnchor, constant: 45),
            rightClickSettingsLabel.topAnchor.constraint(equalTo: rightClickSettingsButton.bottomAnchor, constant: 4),
            rightClickSettingsLabel.centerXAnchor.constraint(equalTo: rightClickSettingsButton.centerXAnchor),
            
            quicklyLaunchAppButton.widthAnchor.constraint(equalToConstant: 26),
            quicklyLaunchAppButton.heightAnchor.constraint(equalToConstant: 26),
            quicklyLaunchAppButton.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 45),
            quicklyLaunchAppButton.topAnchor.constraint(equalTo: rightClickSettingsButton.bottomAnchor, constant: 73),
            quicklyLaunchAppLabel.topAnchor.constraint(equalTo: quicklyLaunchAppButton.bottomAnchor, constant: 4),
            quicklyLaunchAppLabel.centerXAnchor.constraint(equalTo: quicklyLaunchAppButton.centerXAnchor),
            
            quickAccessFoldersButton.widthAnchor.constraint(equalToConstant: 26),
            quickAccessFoldersButton.heightAnchor.constraint(equalToConstant: 26),
            quickAccessFoldersButton.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 45),
            quickAccessFoldersButton.topAnchor.constraint(equalTo: quicklyLaunchAppButton.bottomAnchor, constant: 73),
            quickAccessFoldersLabel.topAnchor.constraint(equalTo: quickAccessFoldersButton.bottomAnchor, constant: 4),
            quickAccessFoldersLabel.centerXAnchor.constraint(equalTo: quickAccessFoldersButton.centerXAnchor),
            
            copyAndMoveFilesButton.widthAnchor.constraint(equalToConstant: 26),
            copyAndMoveFilesButton.heightAnchor.constraint(equalToConstant: 26),
            copyAndMoveFilesButton.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 45),
            copyAndMoveFilesButton.topAnchor.constraint(equalTo: quickAccessFoldersButton.bottomAnchor, constant: 73),
            copyAndMoveFilesLabel.topAnchor.constraint(equalTo: copyAndMoveFilesButton.bottomAnchor, constant: 4),
            copyAndMoveFilesLabel.centerXAnchor.constraint(equalTo: copyAndMoveFilesButton.centerXAnchor),
            
            newFileButton.widthAnchor.constraint(equalToConstant: 26),
            newFileButton.heightAnchor.constraint(equalToConstant: 26),
            newFileButton.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 45),
            newFileButton.topAnchor.constraint(equalTo: copyAndMoveFilesButton.bottomAnchor, constant: 73),
            newFileLabel.topAnchor.constraint(equalTo: newFileButton.bottomAnchor, constant: 4),
            newFileLabel.centerXAnchor.constraint(equalTo: newFileButton.centerXAnchor),
        ])
    }

    private func setupView() {
        self.wantsLayer = true
        
        // 设置圆角
        self.layer?.cornerRadius = 8
        
        // 设置渐变背景
        let gradientLayer = CAGradientLayer()
        gradientLayer.frame = CGRect(x: 0, y: 0, width: 116, height: 548)
        gradientLayer.cornerRadius = 8  // 渐变层也需要圆角
        gradientLayer.colors = [
            NSColor(red: 0.065, green: 0.065, blue: 0.065, alpha: 1).cgColor,
            NSColor(red: 0.263, green: 0.263, blue: 0.263, alpha: 1).cgColor
        ]
        gradientLayer.startPoint = CGPoint(x: 0.5, y: 0)
        gradientLayer.endPoint = CGPoint(x: 0.5, y: 1)
        self.layer?.addSublayer(gradientLayer)
    }
    
    // 响应按钮点击事件
    @objc func rightClickSettingsClicked(sender: NSButton) {
        toggleButtonClicked(sender: sender)
        showContextMenuSettingsView()
    }
    
    @objc func quicklyLaunchAppClicked(sender: NSButton) {
        toggleButtonClicked(sender: sender)
    }
    
    @objc func quickAccessFoldersClicked(sender: NSButton) {
        toggleButtonClicked(sender: sender)
    }
    
    @objc func copyAndMoveFilesClicked(sender: NSButton) {
        toggleButtonClicked(sender: sender)
    }
    
    @objc func newFileClicked(sender: NSButton) {
        toggleButtonClicked(sender: sender)
    }
    
    private func showContextMenuSettingsView() {
        let contextMenuSettingsViewController = ContexMenuSettingsViewController() // 创建 ContexMenuSettingsViewController 实例
        let contextMenuSettingsView = contextMenuSettingsViewController.view // 获取其视图
        contextMenuSettingsView.translatesAutoresizingMaskIntoConstraints = false
        
        NSApp.mainWindow?.contentViewController?.view.addSubview(contextMenuSettingsView)
        
        currentViewController = contextMenuSettingsViewController
        
        // 设置 ContextMenuSettingsView 的约束
        NSLayoutConstraint.activate([
            contextMenuSettingsView.leadingAnchor.constraint(equalTo: self.trailingAnchor, constant: 8), // 右侧间距 8pt
            contextMenuSettingsView.topAnchor.constraint(equalTo: self.topAnchor),
            contextMenuSettingsView.bottomAnchor.constraint(equalTo: self.bottomAnchor),
            contextMenuSettingsView.widthAnchor.constraint(equalToConstant: 252) // 设置宽度
        ])
        
        // 修改窗口的 ContentSize
        if let window = self.window {
            let windowSize = window.frame.size
            let newSize = NSSize(width: windowSize.width + 252 + 8, height: windowSize.height) // 计算新的 ContentSize
            window.setContentSize(newSize) // 设置新的 ContentSize
        }
    }
    
    private func toggleButtonClicked(sender: NSButton) {
            
            // 将所有按钮的状态设置为 off
            for button in toggleButtons {
                if button != sender {
                    button.state = .off
                }
            }
        }
}
