//
//  RightClickSettingViewController.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//



import Cocoa

class RightClickSettingViewController: NSViewController {
    
    private var rightClickSettingView: RightClickSettingView {
        return view as! RightClickSettingView
    }
    
    private var currentViewController: NSViewController?
    
    // 添加 UI 元素属性
    private let rightClickSettingsButton: NSButton = {
        let button = NSButton()
        button.setButtonType(.toggle)
        button.image = NSImage(named: "navibar_icon_rightclicksettings_norma")
        button.alternateImage = NSImage(named: "navibar_icon_rightclicksettings_pressed")
        button.isBordered = false
        button.imageScaling = .scaleNone
        button.imagePosition = .imageAbove
        button.title = NSLocalizedString("右键功能设置", comment: "Right-click settings button title")
        button.font = .systemFont(ofSize: 12, weight: .medium)
//        let attributes: [NSAttributedString.Key: Any] = [
//            .font: button.font!,
//            .foregroundColor: NSColor.black,
//        ]
//        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
//        button.attributedTitle = attributedTitle
//        
//        let attributedAlternate: [NSAttributedString.Key: Any] = [
//            .font: button.font!,
//            .foregroundColor: NSColor.black,
//        ]
//        let attributedAlternateTitle = NSAttributedString(string: button.title, attributes: attributedAlternate)
//        button.attributedAlternateTitle = attributedAlternateTitle
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
        
    private let quicklyLaunchAppButton: NSButton = {
        let button = NSButton()
        button.setButtonType(.toggle)
        button.image = NSImage(named: "navibar_icon_quicklylaunchtheapp_norma")
        button.alternateImage = NSImage(named: "navibar_icon_quicklylaunchtheapp_pressed")
        button.isBordered = false
        button.imageScaling = .scaleNone
        button.imagePosition = .imageAbove
        button.title = NSLocalizedString("快速启动应用程序设置", comment: "Quick launch app settings button title")
        button.font = .systemFont(ofSize: 12, weight: .medium)
//        let attributes: [NSAttributedString.Key: Any] = [
//            .font: button.font!,
//            .foregroundColor: NSColor.black,
//        ]
//        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
//        button.attributedTitle = attributedTitle
//        
//        let attributedAlternate: [NSAttributedString.Key: Any] = [
//            .font: button.font!,
//            .foregroundColor: NSColor.black,
//        ]
//        let attributedAlternateTitle = NSAttributedString(string: button.title, attributes: attributedAlternate)
//        button.attributedAlternateTitle = attributedAlternateTitle
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
        
    private let quickAccessFoldersButton: NSButton = {
        let button = NSButton()
        button.setButtonType(.toggle)
        button.image = NSImage(named: "navibar_icon_quickaccesstofolders_norma")
        button.alternateImage = NSImage(named: "navibar_icon_quickaccesstofolders_pressed")
        button.isBordered = false
        button.imageScaling = .scaleNone
        button.imagePosition = .imageAbove
        button.title = NSLocalizedString("快速访问文件夹设置", comment: "Quick access folders settings button title")
        button.font = .systemFont(ofSize: 12, weight: .medium)
//        let attributes: [NSAttributedString.Key: Any] = [
//            .font: button.font!,
//            .foregroundColor: NSColor.black,
//        ]
//        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
//        button.attributedTitle = attributedTitle
//        
//        let attributedAlternate: [NSAttributedString.Key: Any] = [
//            .font: button.font!,
//            .foregroundColor: NSColor.black,
//        ]
//        let attributedAlternateTitle = NSAttributedString(string: button.title, attributes: attributedAlternate)
//        button.attributedAlternateTitle = attributedAlternateTitle
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
        
    private let copyAndMoveFilesButton: NSButton = {
        let button = NSButton()
        button.setButtonType(.toggle)
        button.image = NSImage(named: "navibar_icon_copyandmovefiles_norma")
        button.alternateImage = NSImage(named: "navibar_icon_copyandmovefiles_pressed")
        button.isBordered = false
        button.imageScaling = .scaleNone
        button.imagePosition = .imageAbove
        button.title = NSLocalizedString("快速移动/复制设置", comment: "Copy and move files settings button title")
        button.font = .systemFont(ofSize: 12, weight: .medium)
//        let attributes: [NSAttributedString.Key: Any] = [
//            .font: button.font!,
////            .foregroundColor: NSColor.black,
//        ]
//        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
//        button.attributedTitle = attributedTitle
//        
//        let attributedAlternate: [NSAttributedString.Key: Any] = [
//            .font: button.font!,
////            .foregroundColor: NSColor.black,
//        ]
//        let attributedAlternateTitle = NSAttributedString(string: button.title, attributes: attributedAlternate)
//        button.attributedAlternateTitle = attributedAlternateTitle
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
        button.imageScaling = .scaleNone
        button.imagePosition = .imageAbove
        button.title = NSLocalizedString("新建空白文件设置", comment: "New file settings button title")
        button.font = .systemFont(ofSize: 12, weight: .medium)
//        let attributes: [NSAttributedString.Key: Any] = [
//            .font: button.font!,
//            .foregroundColor: NSColor.black,
//        ]
//        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
//        button.attributedTitle = attributedTitle
//        
//        let attributedAlternate: [NSAttributedString.Key: Any] = [
//            .font: button.font!,
//            .foregroundColor: NSColor.black,
//        ]
//        let attributedAlternateTitle = NSAttributedString(string: button.title, attributes: attributedAlternate)
//        button.attributedAlternateTitle = attributedAlternateTitle
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
    private var toggleButtons: [NSButton] = []

    override func loadView() {
        self.view = RightClickSettingView(frame: NSRect(x: 0, y: 0, width: 140, height: 660))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupButtons() // 调用设置按钮的方法
    }
    
    private func setupButtons() {
        // 将按钮和标签添加到视图
        view.addSubview(rightClickSettingsButton)
        view.addSubview(quicklyLaunchAppButton)
        view.addSubview(quickAccessFoldersButton)
        view.addSubview(copyAndMoveFilesButton)
        view.addSubview(newFileButton)
        
        toggleButtons = [rightClickSettingsButton, quicklyLaunchAppButton, quickAccessFoldersButton, copyAndMoveFilesButton, newFileButton]
        
        // 设置按钮的目标和动作
        rightClickSettingsButton.target = self
        rightClickSettingsButton.action = #selector(rightClickSettingsClicked(sender:))
        
        quicklyLaunchAppButton.target = self
        quicklyLaunchAppButton.action = #selector(quicklyLaunchAppClicked(sender:))
        
        quickAccessFoldersButton.target = self
        quickAccessFoldersButton.action = #selector(quickAccessFoldersClicked(sender:))
        
        copyAndMoveFilesButton.target = self
        copyAndMoveFilesButton.action = #selector(copyAndMoveFilesClicked(sender:))
        
        newFileButton.target = self
        newFileButton.action = #selector(newFileClicked(sender:))
        
        // 设置 Auto Layout 约束
        NSLayoutConstraint.activate([
            rightClickSettingsButton.widthAnchor.constraint(equalToConstant: 130),
            rightClickSettingsButton.heightAnchor.constraint(equalToConstant: 56),
            rightClickSettingsButton.centerXAnchor.constraint(equalTo: view.centerXAnchor, constant: 0),
            rightClickSettingsButton.topAnchor.constraint(equalTo: view.topAnchor, constant: 62),
//            rightClickSettingsLabel.topAnchor.constraint(equalTo: rightClickSettingsButton.bottomAnchor, constant: 7),
//            rightClickSettingsLabel.centerXAnchor.constraint(equalTo: rightClickSettingsButton.centerXAnchor),
            
            quicklyLaunchAppButton.widthAnchor.constraint(equalToConstant: 130),
            quicklyLaunchAppButton.heightAnchor.constraint(equalToConstant: 56),
            quicklyLaunchAppButton.centerXAnchor.constraint(equalTo: view.centerXAnchor, constant: 0),
            quicklyLaunchAppButton.topAnchor.constraint(equalTo: rightClickSettingsButton.bottomAnchor, constant: 66),
//            quicklyLaunchAppLabel.topAnchor.constraint(equalTo: quicklyLaunchAppButton.bottomAnchor, constant: 7),
//            quicklyLaunchAppLabel.centerXAnchor.constraint(equalTo: quicklyLaunchAppButton.centerXAnchor),
            
            quickAccessFoldersButton.widthAnchor.constraint(equalToConstant: 130),
            quickAccessFoldersButton.heightAnchor.constraint(equalToConstant: 56),
            quickAccessFoldersButton.centerXAnchor.constraint(equalTo: view.centerXAnchor, constant: 0),
            quickAccessFoldersButton.topAnchor.constraint(equalTo: quicklyLaunchAppButton.bottomAnchor, constant: 66),
//            quickAccessFoldersLabel.topAnchor.constraint(equalTo: quickAccessFoldersButton.bottomAnchor, constant: 7),
//            quickAccessFoldersLabel.centerXAnchor.constraint(equalTo: quickAccessFoldersButton.centerXAnchor),
            
            copyAndMoveFilesButton.widthAnchor.constraint(equalToConstant: 130),
            copyAndMoveFilesButton.heightAnchor.constraint(equalToConstant: 56),
            copyAndMoveFilesButton.centerXAnchor.constraint(equalTo: view.centerXAnchor, constant: 0),
            copyAndMoveFilesButton.topAnchor.constraint(equalTo: quickAccessFoldersButton.bottomAnchor, constant: 66),
//            copyAndMoveFilesLabel.topAnchor.constraint(equalTo: copyAndMoveFilesButton.bottomAnchor, constant: 7),
//            copyAndMoveFilesLabel.centerXAnchor.constraint(equalTo: copyAndMoveFilesButton.centerXAnchor),
            
            newFileButton.widthAnchor.constraint(equalToConstant: 130),
            newFileButton.heightAnchor.constraint(equalToConstant: 56),
            newFileButton.centerXAnchor.constraint(equalTo: view.centerXAnchor, constant: 0),
            newFileButton.topAnchor.constraint(equalTo: copyAndMoveFilesButton.bottomAnchor, constant: 66),
//            newFileLabel.topAnchor.constraint(equalTo: newFileButton.bottomAnchor, constant: 7),
//            newFileLabel.centerXAnchor.constraint(equalTo: newFileButton.centerXAnchor),
        ])
    }
    
    private func showViewController(_ viewController: NSViewController, width: CGFloat) {
        // 移除当前视图控制器
        if let currentVC = currentViewController {
            currentVC.view.removeFromSuperview()
            currentVC.removeFromParent()
        }
        
        // 如果宽度为0，表示要隐藏视图，不需要添加新的视图控制器
        if width == 0 {
            // 更新窗口大小
            if let window = self.view.window, let customContentView = AppDelegate.getCustomContentView() {
                let oldWidth = customContentView.bounds.size.width
                let newWidth = oldWidth - 412 - 8.0 //缩小窗口，实际上三级窗口都是宽度都是412
                window.setContentSize(NSSize(width: newWidth, height: window.frame.height))
            }
            self.currentViewController = nil
            return
        }
        
        // 获取自定义内容视图
        guard let customContentView = AppDelegate.getCustomContentView() else {
            NSLog("无法获取自定义内容视图")
            return
        }
        
        // 更新窗口大小
        if  currentViewController == nil,
            let window = self.view.window {
            let oldWidth = customContentView.bounds.size.width
            let newWidth = oldWidth + width + 8.0 // 导航栏宽度 + 内容宽度 + 间距
            window.setContentSize(NSSize(width: newWidth, height: window.frame.height))
        }
        
        // 添加新的视图控制器
        customContentView.addSubview(viewController.view)
        if let contentViewController = AppDelegate.getContentViewController() {
            contentViewController.addChild(viewController)
        }

        viewController.view.translatesAutoresizingMaskIntoConstraints = false
        
        // 清除可能存在的旧约束
        //NSLayoutConstraint.deactivate(viewController.view.constraints)
        
        // 设置新约束
        NSLayoutConstraint.activate([
            viewController.view.leadingAnchor.constraint(equalTo: self.view.trailingAnchor, constant: 8),
            viewController.view.topAnchor.constraint(equalTo: customContentView.topAnchor),
            viewController.view.widthAnchor.constraint(equalToConstant: width),
//            viewController.view.heightAnchor.constraint(equalTo: customContentView.heightAnchor)
            viewController.view.heightAnchor.constraint(equalToConstant: 660)
        ])
        
        self.currentViewController = viewController
    }
    
    @objc func rightClickSettingsClicked(sender: NSButton) {
        handleButtonClick(sender, viewControllerType: ContexMenuSettingsViewController.self)
    }
    
    @objc func quicklyLaunchAppClicked(sender: NSButton) {
        handleButtonClick(sender, viewControllerType: QuickLaunchAppViewController.self)
    }
    
    @objc func quickAccessFoldersClicked(sender: NSButton) {
        handleButtonClick(sender, viewControllerType: QuickAccessFoldersViewController.self)
    }
    
    @objc func copyAndMoveFilesClicked(sender: NSButton) {
        handleButtonClick(sender, viewControllerType: CopyAndMoveFilesViewController.self)
    }
    
    @objc func newFileClicked(sender: NSButton) {
        handleButtonClick(sender, viewControllerType: NewFileViewController.self)
    }
    
    private func handleButtonClick<T: NSViewController>(_ sender: NSButton, viewControllerType: T.Type) {
        // 如果当前按钮已经是选中状态，则取消选中并隐藏视图

        if sender.state == .off && currentViewController is T {
            showViewController(NSViewController(), width: 0)
            
            toggleButtonClicked(sender: sender)
            
            return
        }
        
        // 如果当前按钮未选中，则选中并显示对应视图
        toggleButtonClicked(sender: sender)
        
        // 创建并显示新的视图控制器
        let viewController = T()
        showViewController(viewController, width: 412)
    }
    
    private func toggleButtonClicked(sender: NSButton) {
        // 将所有按钮的状态设置为 off
        for button in toggleButtons {
            if button != sender {
                button.state = .off
            }
        }
    }
    
    deinit {
        children.forEach { $0.removeFromParent() }
        if let currentViewController = currentViewController {
            currentViewController.view.removeFromSuperview()
            currentViewController.removeFromParent()
        }
        
        NSLog("RightClickSettingViewController deinit")
    }

}
