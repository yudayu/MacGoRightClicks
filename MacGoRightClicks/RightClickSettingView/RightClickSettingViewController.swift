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
    
    private weak var currentViewController: NSViewController?
    
    // 添加 UI 元素属性
    private let rightClickSettingsButton: NSButton = {
        let button = NSButton()
        button.setButtonType(.toggle)
        button.image = NSImage(named: "navibar_icon_rightclicksettings_norma")
        button.alternateImage = NSImage(named: "navibar_icon_rightclicksettings_pressed")
        button.isBordered = false
        button.imageScaling = .scaleNone
        button.imagePosition = .imageAbove
        button.title = "右键功能设置"
        button.font = .systemFont(ofSize: 12)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: button.font!,
            .foregroundColor: NSColor(red: 0.399, green: 0.399, blue: 0.399, alpha: 1),
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
        
        let attributedAlternate: [NSAttributedString.Key: Any] = [
            .font: button.font!,
            .foregroundColor: NSColor.black,
        ]
        let attributedAlternateTitle = NSAttributedString(string: button.title, attributes: attributedAlternate)
        button.attributedAlternateTitle = attributedAlternateTitle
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
        button.title = "快速启动应用程序设置"
        button.font = .systemFont(ofSize: 12)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: button.font!,
            .foregroundColor: NSColor(red: 0.399, green: 0.399, blue: 0.399, alpha: 1),
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
        
        let attributedAlternate: [NSAttributedString.Key: Any] = [
            .font: button.font!,
            .foregroundColor: NSColor.black,
        ]
        let attributedAlternateTitle = NSAttributedString(string: button.title, attributes: attributedAlternate)
        button.attributedAlternateTitle = attributedAlternateTitle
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
        button.title = "快速访问文件夹设置"
        button.font = .systemFont(ofSize: 12)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: button.font!,
            .foregroundColor: NSColor(red: 0.399, green: 0.399, blue: 0.399, alpha: 1),
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
        
        let attributedAlternate: [NSAttributedString.Key: Any] = [
            .font: button.font!,
            .foregroundColor: NSColor.black,
        ]
        let attributedAlternateTitle = NSAttributedString(string: button.title, attributes: attributedAlternate)
        button.attributedAlternateTitle = attributedAlternateTitle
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
        button.title = "快速移动/复制设置"
        button.font = .systemFont(ofSize: 12)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: button.font!,
            .foregroundColor: NSColor(red: 0.399, green: 0.399, blue: 0.399, alpha: 1),
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
        
        let attributedAlternate: [NSAttributedString.Key: Any] = [
            .font: button.font!,
            .foregroundColor: NSColor.black,
        ]
        let attributedAlternateTitle = NSAttributedString(string: button.title, attributes: attributedAlternate)
        button.attributedAlternateTitle = attributedAlternateTitle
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
        button.title = "新建空白文件设置"
        button.font = .systemFont(ofSize: 12)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: button.font!,
            .foregroundColor: NSColor(red: 0.399, green: 0.399, blue: 0.399, alpha: 1),
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
        
        let attributedAlternate: [NSAttributedString.Key: Any] = [
            .font: button.font!,
            .foregroundColor: NSColor.black,
        ]
        let attributedAlternateTitle = NSAttributedString(string: button.title, attributes: attributedAlternate)
        button.attributedAlternateTitle = attributedAlternateTitle
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
    private var toggleButtons: [NSButton] = []

    // 添加属性
    private var isTransitioning: Bool = false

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
    
    @objc func rightClickSettingsClicked(sender: NSButton) {
        // 如果当前已经显示了这个视图控制器，并且按钮状态为on，则关闭视图
        if currentViewController is ContexMenuSettingsViewController {//&& sender.state == .on {
            //sender.state = .off  // 手动设置状态为off
            showViewController(NSViewController(), width: 0)
            return
        }
        
        // 否则显示新的视图控制器
        let viewController = ContexMenuSettingsViewController()
        showViewController(viewController, width: 412)
        toggleButtonClicked(sender: sender)
    }
    
    @objc func quicklyLaunchAppClicked(sender: NSButton) {
        // 处理快速启动应用程序按钮点击事件
        if currentViewController is QuickLaunchAppViewController {
            showViewController(NSViewController(), width: 0) // 隐藏当前视图
        } else {
            let viewController = QuickLaunchAppViewController()
            showViewController(viewController, width: 412)
        }
        toggleButtonClicked(sender: sender)
    }
    
    @objc func quickAccessFoldersClicked(sender: NSButton) {
        // 处理快速访问文件夹按钮点击事件
        if currentViewController is QuickAccessFoldersViewController {
            showViewController(NSViewController(), width: 0) // 隐藏当前视图
        } else {
            let viewController = QuickAccessFoldersViewController()
            showViewController(viewController, width: 412)
        }
        toggleButtonClicked(sender: sender)
    }
    
    @objc func copyAndMoveFilesClicked(sender: NSButton) {
        // 处理快速移动/复制按钮点击事件
        if currentViewController is CopyAndMoveFilesViewController {
            showViewController(NSViewController(), width: 0) // 隐藏当前视图
        } else {
            let viewController = CopyAndMoveFilesViewController()
            showViewController(viewController, width: 412)
        }
        toggleButtonClicked(sender: sender)
    }
    
    @objc func newFileClicked(sender: NSButton) {
        // 处理新建空白文件按钮点击事件
        if currentViewController is NewFileViewController {
            showViewController(NSViewController(), width: 0) // 隐藏当前视图
        } else {
            let viewController = NewFileViewController()
            showViewController(viewController, width: 412)
        }
        toggleButtonClicked(sender: sender)
    }
    
    private func showViewController(_ viewController: NSViewController, width: CGFloat) {
        // 防止重复操作，添加状态锁
        guard !isTransitioning else { return }
        isTransitioning = true
        
        // 移除当前视图控制器
        if let currentVC = currentViewController {
            // 增加动画时间，确保动画有足够时间完成
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = 0.2  // 增加到0.2秒
                currentVC.view.animator().alphaValue = 0
            }) { [weak self] in
                guard let self = self else { return }
                
                // 确保在主线程中执行UI操作
                DispatchQueue.main.async {
                    currentVC.view.removeFromSuperview()
                    currentVC.removeFromParent()
                    self.finishTransition(viewController: viewController, width: width)
                }
            }
        } else {
            finishTransition(viewController: viewController, width: width)
        }
    }
    
    private func finishTransition(viewController: NSViewController, width: CGFloat) {
        let customContentView = AppDelegate.getCustomContentView()
        
        // 确保customContentView存在
        guard let customContentView = customContentView else {
            isTransitioning = false
            return
        }
        
        // 更新窗口大小
        if let window = self.view.window {
            let oldWidth = customContentView.bounds.size.width
            let newWidth = width == 0 ? oldWidth - 420.0 : oldWidth + 420.0
            
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = 0.2  // 增加动画时间
                window.animator().setContentSize(NSSize(width: newWidth, height: window.frame.height))
            })
        }
        
        if width == 0 {
            currentViewController = nil
            isTransitioning = false
            return
        }
        
        // 添加新的视图控制器
        viewController.view.alphaValue = 0
        customContentView.addSubview(viewController.view)
        if let contentViewController = AppDelegate.getContentViewController() {
            contentViewController.addChild(viewController)
        }

        viewController.view.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            viewController.view.leadingAnchor.constraint(equalTo: self.view.trailingAnchor, constant: 8),
            viewController.view.topAnchor.constraint(equalTo: self.view.topAnchor),
            viewController.view.widthAnchor.constraint(equalToConstant: width),
            viewController.view.heightAnchor.constraint(equalToConstant: 660)
        ])
        
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.2  // 增加动画时间
            viewController.view.animator().alphaValue = 1
        }) { [weak self] in
            self?.isTransitioning = false
        }
        
        currentViewController = viewController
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
    }
}
