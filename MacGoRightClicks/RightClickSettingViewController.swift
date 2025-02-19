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
        button.imageScaling = .scaleAxesIndependently
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
    private let rightClickSettingsLabel: NSTextField = {
        let label = NSTextField(labelWithString: "右键功能\n设置")
        label.font = .systemFont(ofSize: 13.2)
        label.textColor = NSColor(red: 0.399, green: 0.399, blue: 0.399, alpha: 1.0)
        label.isEditable = false
        label.isBordered = false
        label.backgroundColor = .clear
        label.alignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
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
    
    private let quicklyLaunchAppLabel: NSTextField = {
        let label = NSTextField(labelWithString: "快速启动应用程序\n设置")
        label.font = .systemFont(ofSize: 13.2)
        label.textColor = NSColor(red: 0.399, green: 0.399, blue: 0.399, alpha: 1.0)
        label.isEditable = false
        label.isBordered = false
        label.backgroundColor = .clear
        label.alignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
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
    
    private let quickAccessFoldersLabel: NSTextField = {
        let label = NSTextField(labelWithString: "快速访问文件夹\n设置")
        label.font = .systemFont(ofSize: 13.2)
        label.textColor = NSColor(red: 0.399, green: 0.399, blue: 0.399, alpha: 1.0)
        label.isEditable = false
        label.isBordered = false
        label.backgroundColor = .clear
        label.alignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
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
    
    private let copyAndMoveFilesLabel: NSTextField = {
        let label = NSTextField(labelWithString: "快速移动/复制\n设置")
        label.font = .systemFont(ofSize: 13.2)
        label.textColor = NSColor(red: 0.399, green: 0.399, blue: 0.399, alpha: 1.0)
        label.isEditable = false
        label.isBordered = false
        label.backgroundColor = .clear
        label.alignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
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
    
    private let newFileLabel: NSTextField = {
        let label = NSTextField(labelWithString: "新建空白文件\n设置")
        label.font = .systemFont(ofSize: 13.2)
        label.textColor = NSColor(red: 0.399, green: 0.399, blue: 0.399, alpha: 1.0)
        label.isEditable = false
        label.isBordered = false
        label.backgroundColor = .clear
        label.alignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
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
        view.addSubview(rightClickSettingsLabel)
        view.addSubview(quicklyLaunchAppButton)
        view.addSubview(quicklyLaunchAppLabel)
        view.addSubview(quickAccessFoldersButton)
        view.addSubview(quickAccessFoldersLabel)
        view.addSubview(copyAndMoveFilesButton)
        view.addSubview(copyAndMoveFilesLabel)
        view.addSubview(newFileButton)
        view.addSubview(newFileLabel)
        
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
            rightClickSettingsButton.widthAnchor.constraint(equalToConstant: 30),
            rightClickSettingsButton.heightAnchor.constraint(equalToConstant: 30),
            rightClickSettingsButton.centerXAnchor.constraint(equalTo: view.centerXAnchor, constant: 0),
            rightClickSettingsButton.topAnchor.constraint(equalTo: view.topAnchor, constant: 62),
            rightClickSettingsLabel.topAnchor.constraint(equalTo: rightClickSettingsButton.bottomAnchor, constant: 7),
            rightClickSettingsLabel.centerXAnchor.constraint(equalTo: rightClickSettingsButton.centerXAnchor),
            
            quicklyLaunchAppButton.widthAnchor.constraint(equalToConstant: 30),
            quicklyLaunchAppButton.heightAnchor.constraint(equalToConstant: 30),
            quicklyLaunchAppButton.centerXAnchor.constraint(equalTo: view.centerXAnchor, constant: 0),
            quicklyLaunchAppButton.topAnchor.constraint(equalTo: rightClickSettingsButton.bottomAnchor, constant: 91),
            quicklyLaunchAppLabel.topAnchor.constraint(equalTo: quicklyLaunchAppButton.bottomAnchor, constant: 7),
            quicklyLaunchAppLabel.centerXAnchor.constraint(equalTo: quicklyLaunchAppButton.centerXAnchor),
            
            quickAccessFoldersButton.widthAnchor.constraint(equalToConstant: 30),
            quickAccessFoldersButton.heightAnchor.constraint(equalToConstant: 30),
            quickAccessFoldersButton.centerXAnchor.constraint(equalTo: view.centerXAnchor, constant: 0),
            quickAccessFoldersButton.topAnchor.constraint(equalTo: quicklyLaunchAppButton.bottomAnchor, constant: 91),
            quickAccessFoldersLabel.topAnchor.constraint(equalTo: quickAccessFoldersButton.bottomAnchor, constant: 7),
            quickAccessFoldersLabel.centerXAnchor.constraint(equalTo: quickAccessFoldersButton.centerXAnchor),
            
            copyAndMoveFilesButton.widthAnchor.constraint(equalToConstant: 30),
            copyAndMoveFilesButton.heightAnchor.constraint(equalToConstant: 30),
            copyAndMoveFilesButton.centerXAnchor.constraint(equalTo: view.centerXAnchor, constant: 0),
            copyAndMoveFilesButton.topAnchor.constraint(equalTo: quickAccessFoldersButton.bottomAnchor, constant: 91),
            copyAndMoveFilesLabel.topAnchor.constraint(equalTo: copyAndMoveFilesButton.bottomAnchor, constant: 7),
            copyAndMoveFilesLabel.centerXAnchor.constraint(equalTo: copyAndMoveFilesButton.centerXAnchor),
            
            newFileButton.widthAnchor.constraint(equalToConstant: 30),
            newFileButton.heightAnchor.constraint(equalToConstant: 30),
            newFileButton.centerXAnchor.constraint(equalTo: view.centerXAnchor, constant: 0),
            newFileButton.topAnchor.constraint(equalTo: copyAndMoveFilesButton.bottomAnchor, constant: 91),
            newFileLabel.topAnchor.constraint(equalTo: newFileButton.bottomAnchor, constant: 7),
            newFileLabel.centerXAnchor.constraint(equalTo: newFileButton.centerXAnchor),
        ])
    }
    
    @objc func rightClickSettingsClicked(sender: NSButton) {
        // 处理右键设置按钮点击事件
        if currentViewController is ContexMenuSettingsViewController {
            showViewController(NSViewController(), width: 0) // 隐藏当前视图
        } else {
            let viewController = ContexMenuSettingsViewController()
            showViewController(viewController, width: 412)
        }

        toggleButtonClicked(sender: sender)
    }
    
    @objc func quicklyLaunchAppClicked(sender: NSButton) {
        // 处理快速启动应用程序按钮点击事件
        toggleButtonClicked(sender: sender)
    }
    
    @objc func quickAccessFoldersClicked(sender: NSButton) {
        // 处理快速访问文件夹按钮点击事件
        toggleButtonClicked(sender: sender)
    }
    
    @objc func copyAndMoveFilesClicked(sender: NSButton) {
        // 处理快速移动/复制按钮点击事件
        toggleButtonClicked(sender: sender)
    }
    
    @objc func newFileClicked(sender: NSButton) {
        // 处理新建空白文件按钮点击事件
        toggleButtonClicked(sender: sender)
    }
    
    private func showViewController(_ viewController: NSViewController, width: CGFloat) {
        // 移除当前视图控制器
        if let currentVC = currentViewController {
            currentVC.view.removeFromSuperview()
            currentVC.removeFromParent()
        }
        
        let customContentView = AppDelegate.getCustomContentView()!
        
        // 更新窗口大小
        if let window = self.view.window {
            let oldWidth = customContentView.bounds.size.width
            let newWidth = width == 0 ? oldWidth - width - 8.0 : oldWidth + width + 8.0
            window.setContentSize(NSSize(width: newWidth, height: window.frame.height))
        }
        
        if width == 0 {
            currentViewController = nil
            return
        }
        
        // 添加新的视图控制器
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
