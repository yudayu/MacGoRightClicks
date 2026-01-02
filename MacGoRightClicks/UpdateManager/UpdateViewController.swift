import Cocoa

class UpdateViewController: NSViewController {
    
    private let updateManager = UpdateManager.shared
    private var downloadURL: URL?
    private var updateFileURL: URL?
    private var updateRemark: String?
    private var appStoreURL: URL?
    
    // 添加关闭按钮
    private lazy var closeButton: NSButton = {
        let button = NSButton(frame: NSRect(x: 0, y: 0, width: 20, height: 20))
        button.bezelStyle = .circular
        button.title = "✕"
        button.font = NSFont.systemFont(ofSize: 10)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.target = self
        button.action = #selector(closeWindow)
        return button
    }()
    
    private lazy var titleLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("软件更新", comment: "Software update window title"))
        label.translatesAutoresizingMaskIntoConstraints = false
        label.alignment = .center
        label.font = NSFont.boldSystemFont(ofSize: 16)
        return label
    }()
    
    private lazy var statusLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("检查更新...", comment: "Checking for updates status"))
        label.translatesAutoresizingMaskIntoConstraints = false
        label.alignment = .center
        return label
    }()
    
    private lazy var remarkLabel: NSTextField = {
        let label = NSTextField(wrappingLabelWithString: "")
        label.translatesAutoresizingMaskIntoConstraints = false
        label.alignment = .left
        label.isHidden = true
        return label
    }()
    
    private lazy var progressBar: NSProgressIndicator = {
        let progress = NSProgressIndicator()
        progress.translatesAutoresizingMaskIntoConstraints = false
        progress.isIndeterminate = true
        progress.style = .bar
        progress.isHidden = false
        progress.startAnimation(nil)
        return progress
    }()
    
    private lazy var actionButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("检查更新", comment: "Check for updates button"), target: self, action: #selector(actionButtonClicked))
        button.translatesAutoresizingMaskIntoConstraints = false
        button.bezelStyle = .rounded
        button.isHidden = true
        return button
    }()
    
    private lazy var cancelButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("取消", comment: "Cancel button"), target: self, action: #selector(cancelButtonClicked))
        button.translatesAutoresizingMaskIntoConstraints = false
        button.bezelStyle = .rounded
        button.isHidden = true
        return button
    }()
    
    // 在 UpdateViewController 类中添加一个闭包属性
    var onCloseRequest: (() -> Void)?
    
    override func loadView() {
        // 创建自定义视图
        let customView = NSView(frame: NSRect(x: 0, y: 0, width: 300, height: 200))
        customView.wantsLayer = true
        customView.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
        customView.layer?.cornerRadius = 10
        
        // 添加拖动功能
        let dragArea = DraggableView(frame: NSRect(x: 0, y: 0, width: 300, height: 30))
        dragArea.translatesAutoresizingMaskIntoConstraints = false
        customView.addSubview(dragArea)
        
        self.view = customView
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupUI()
        setupUpdateManager()
        
        // 自动检查更新
        updateManager.checkForUpdates()
    }
    
    private func setupUI() {
        // 添加所有控件
        view.addSubview(closeButton)
        view.addSubview(titleLabel)
        view.addSubview(statusLabel)
        view.addSubview(remarkLabel)
        view.addSubview(progressBar)
        view.addSubview(actionButton)
        view.addSubview(cancelButton)
        
        closeButton.isHidden = true
        
        NSLayoutConstraint.activate([
            // 关闭按钮位于右上角
            closeButton.topAnchor.constraint(equalTo: view.topAnchor, constant: 10),
            closeButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -10),
            closeButton.widthAnchor.constraint(equalToConstant: 20),
            closeButton.heightAnchor.constraint(equalToConstant: 20),
            
            // 标题标签位于顶部中央
            titleLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 10),
            titleLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            // 状态标签
            statusLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 20),
            statusLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            statusLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            
            // 更新说明
            remarkLabel.topAnchor.constraint(equalTo: statusLabel.bottomAnchor, constant: 10),
            remarkLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            remarkLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            
            // 进度条
            progressBar.topAnchor.constraint(equalTo: remarkLabel.bottomAnchor, constant: 15),
            progressBar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 30),
            progressBar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -30),
            progressBar.heightAnchor.constraint(equalToConstant: 20),
            
            // 操作按钮
            actionButton.topAnchor.constraint(equalTo: progressBar.bottomAnchor, constant: 20),
            actionButton.centerXAnchor.constraint(equalTo: view.centerXAnchor, constant: -60),
            actionButton.widthAnchor.constraint(equalToConstant: 100),
            
            // 取消按钮
            cancelButton.topAnchor.constraint(equalTo: progressBar.bottomAnchor, constant: 20),
            cancelButton.centerXAnchor.constraint(equalTo: view.centerXAnchor, constant: 60),
            cancelButton.widthAnchor.constraint(equalToConstant: 100)
        ])
    }
    
    private func setupUpdateManager() {
        updateManager.onStatusChanged = { [weak self] status in
            guard let self = self else { return }
            
            switch status {
            case .checking:
                self.statusLabel.stringValue = NSLocalizedString("正在检查更新...", comment: "Checking for updates status")
                self.remarkLabel.isHidden = true
                self.progressBar.isIndeterminate = true
                self.progressBar.startAnimation(nil)
                self.progressBar.isHidden = false
                self.actionButton.isHidden = true
                self.cancelButton.isHidden = false
                
            case .available(let version, let url, let remark):
                self.downloadURL = url
                self.updateRemark = remark
                self.statusLabel.stringValue = NSLocalizedString("发现新版本: %@", comment: "New version found status").replacingOccurrences(of: "%@", with: version)
                
                if let remark = remark, !remark.isEmpty {
                    self.remarkLabel.stringValue = NSLocalizedString("更新说明: %@", comment: "Update notes").replacingOccurrences(of: "%@", with: remark)
                    self.remarkLabel.isHidden = false
                } else {
                    self.remarkLabel.isHidden = true
                }
                
                self.progressBar.isIndeterminate = false
                self.progressBar.doubleValue = 0
                self.progressBar.isHidden = false
                self.actionButton.title = NSLocalizedString("下载更新", comment: "Download update button")
                self.actionButton.isHidden = false
                self.cancelButton.isHidden = false
                
            case .appStoreAvailable(let version, let url, let releaseNotes):
                self.appStoreURL = url
                self.statusLabel.stringValue = NSLocalizedString("发现新版本: %@", comment: "New version found status").replacingOccurrences(of: "%@", with: version)
                
                if let releaseNotes = releaseNotes, !releaseNotes.isEmpty {
                    self.remarkLabel.stringValue = NSLocalizedString("更新说明: %@", comment: "Update notes").replacingOccurrences(of: "%@", with: releaseNotes)
                    self.remarkLabel.isHidden = false
                } else {
                    self.remarkLabel.isHidden = true
                }
                
                self.progressBar.isHidden = true
                self.progressBar.stopAnimation(nil)
                self.actionButton.title = NSLocalizedString("前往 App Store", comment: "Go to App Store button")
                self.actionButton.isHidden = false
                self.cancelButton.isHidden = false
                
            case .notAvailable:
                self.statusLabel.stringValue = NSLocalizedString("您的应用已是最新版本", comment: "App is up to date status")
                self.remarkLabel.isHidden = true
                self.progressBar.isHidden = true
                self.progressBar.stopAnimation(nil)
                self.actionButton.title = NSLocalizedString("关闭", comment: "Close button")
                self.actionButton.isHidden = false
                self.cancelButton.isHidden = false
                
            case .error(let message):
                self.statusLabel.stringValue = NSLocalizedString("错误: %@", comment: "Error status").replacingOccurrences(of: "%@", with: message)
                self.remarkLabel.isHidden = true
                self.progressBar.isHidden = true
                self.progressBar.stopAnimation(nil)
                self.actionButton.title = NSLocalizedString("重试", comment: "Retry button")
                self.actionButton.isHidden = false
                self.cancelButton.isHidden = false
                
            case .downloading(let progress):
                let percentage = Int(progress * 100)
                self.statusLabel.stringValue = NSLocalizedString("正在下载更新... %d%%", comment: "Downloading update status").replacingOccurrences(of: "%d", with: "\(percentage)")
                self.remarkLabel.isHidden = true
                self.progressBar.isIndeterminate = false
                self.progressBar.doubleValue = Double(progress * 100)
                self.progressBar.isHidden = false
                self.actionButton.isHidden = true
                self.cancelButton.isHidden = false
                
            case .readyToInstall(let fileURL):
                self.updateFileURL = fileURL
                self.statusLabel.stringValue = NSLocalizedString("更新已下载，准备安装", comment: "Update ready to install status")
                self.remarkLabel.isHidden = true
                self.progressBar.isHidden = true
                self.actionButton.title = NSLocalizedString("立即安装", comment: "Install now button")
                self.actionButton.isHidden = false
                self.cancelButton.isHidden = false
            }
        }
    }
    
    @objc private func actionButtonClicked() {
        switch actionButton.title {
        case NSLocalizedString("下载更新", comment: "Download update button"):
            if let url = downloadURL {
                updateManager.downloadUpdate(from: url)
            }
            
        case NSLocalizedString("前往 App Store", comment: "Go to App Store button"):
            if let url = appStoreURL {
                NSWorkspace.shared.open(url)
                closeWindow()
            }
            
        case NSLocalizedString("立即安装", comment: "Install now button"):
            if let fileURL = updateFileURL {
                // 显示确认对话框
                let alert = NSAlert()
                alert.messageText = NSLocalizedString("安装更新", comment: "Install update alert title")
                alert.informativeText = NSLocalizedString("应用将关闭并安装更新。安装完成后，应用将自动重启。", comment: "Install update alert message")
                alert.alertStyle = .informational
                alert.addButton(withTitle: NSLocalizedString("安装", comment: "Install button"))
                alert.addButton(withTitle: NSLocalizedString("取消", comment: "Cancel button"))
                
                if alert.runModal() == .alertFirstButtonReturn {
                    updateManager.installUpdate(from: fileURL)
                }
            }
            
        case NSLocalizedString("重新检查", comment: "Check again button"), NSLocalizedString("重试", comment: "Retry button"):
            updateManager.checkForUpdates()
            
        case NSLocalizedString("关闭", comment: "Close button"):
            closeWindow()
            
        default:
            break
        }
    }
    
    @objc private func cancelButtonClicked() {
        // 如果正在下载，则取消下载
        if statusLabel.stringValue.contains(NSLocalizedString("正在下载", comment: "Downloading text")) {
            let alert = NSAlert()
            alert.messageText = NSLocalizedString("取消下载", comment: "Cancel download alert title")
            alert.informativeText = NSLocalizedString("确定要取消当前的下载吗？", comment: "Cancel download alert message")
            alert.alertStyle = .warning
            alert.addButton(withTitle: NSLocalizedString("确定", comment: "Confirm button"))
            alert.addButton(withTitle: NSLocalizedString("继续下载", comment: "Continue downloading button"))
            
            if alert.runModal() == .alertFirstButtonReturn {
                // 用户确认取消
                updateManager.cancelDownload()
                closeWindow()
            }
        } else {
            // 如果不是在下载状态，直接关闭窗口
            let alert = NSAlert()
            alert.messageText = NSLocalizedString("关闭窗口", comment: "Close window alert title")
            alert.informativeText = NSLocalizedString("确定要关闭更新窗口吗？", comment: "Close window alert message")
            alert.alertStyle = .informational
            alert.addButton(withTitle: NSLocalizedString("确定", comment: "Confirm button"))
            alert.addButton(withTitle: NSLocalizedString("取消", comment: "Cancel button"))
            
            if alert.runModal() == .alertFirstButtonReturn {
                closeWindow()
            }
        }
    }
    
    @objc private func closeWindow() {
        // 调用关闭请求回调
        onCloseRequest?()
    }
}

// 可拖动的视图类，用于实现窗口拖动
class DraggableView: NSView {
    override func mouseDown(with event: NSEvent) {
        if let window = self.window {
            window.performDrag(with: event)
        }
    }
} 
