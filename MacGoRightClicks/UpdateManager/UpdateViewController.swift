import Cocoa

class UpdateViewController: NSViewController {
    
    private let updateManager = UpdateManager.shared
    private var downloadURL: URL?
    private var updateFileURL: URL?
    private var updateRemark: String?
    
    private lazy var statusLabel: NSTextField = {
        let label = NSTextField(labelWithString: "检查更新...")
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
        let button = NSButton(title: "检查更新", target: self, action: #selector(actionButtonClicked))
        button.translatesAutoresizingMaskIntoConstraints = false
        button.bezelStyle = .rounded
        button.isHidden = true
        return button
    }()
    
    private lazy var cancelButton: NSButton = {
        let button = NSButton(title: "取消", target: self, action: #selector(cancelButtonClicked))
        button.translatesAutoresizingMaskIntoConstraints = false
        button.bezelStyle = .rounded
        button.isHidden = true
        return button
    }()
    
    override func loadView() {
        view = NSView(frame: NSRect(x: 0, y: 0, width: 400, height: 250))
        view.wantsLayer = true
        view.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupUI()
        setupUpdateManager()
        
        // 自动检查更新
        updateManager.checkForUpdates()
    }
    
    private func setupUI() {
        view.addSubview(statusLabel)
        view.addSubview(remarkLabel)
        view.addSubview(progressBar)
        view.addSubview(actionButton)
        view.addSubview(cancelButton)
        
        NSLayoutConstraint.activate([
            statusLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 30),
            statusLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            statusLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            
            remarkLabel.topAnchor.constraint(equalTo: statusLabel.bottomAnchor, constant: 15),
            remarkLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 30),
            remarkLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -30),
            
            progressBar.topAnchor.constraint(equalTo: remarkLabel.bottomAnchor, constant: 20),
            progressBar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 40),
            progressBar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -40),
            progressBar.heightAnchor.constraint(equalToConstant: 20),
            
            actionButton.topAnchor.constraint(equalTo: progressBar.bottomAnchor, constant: 30),
            actionButton.centerXAnchor.constraint(equalTo: view.centerXAnchor, constant: -60),
            actionButton.widthAnchor.constraint(equalToConstant: 100),
            
            cancelButton.topAnchor.constraint(equalTo: progressBar.bottomAnchor, constant: 30),
            cancelButton.centerXAnchor.constraint(equalTo: view.centerXAnchor, constant: 60),
            cancelButton.widthAnchor.constraint(equalToConstant: 100)
        ])
    }
    
    private func setupUpdateManager() {
        updateManager.onStatusChanged = { [weak self] status in
            guard let self = self else { return }
            
            switch status {
            case .checking:
                self.statusLabel.stringValue = "正在检查更新..."
                self.remarkLabel.isHidden = true
                self.progressBar.isIndeterminate = true
                self.progressBar.startAnimation(nil)
                self.progressBar.isHidden = false
                self.actionButton.isHidden = true
                self.cancelButton.isHidden = true
                
            case .available(let version, let url, let remark):
                self.downloadURL = url
                self.updateRemark = remark
                self.statusLabel.stringValue = "发现新版本: \(version)"
                
                if let remark = remark, !remark.isEmpty {
                    self.remarkLabel.stringValue = "更新说明: \(remark)"
                    self.remarkLabel.isHidden = false
                } else {
                    self.remarkLabel.isHidden = true
                }
                
                self.progressBar.isIndeterminate = false
                self.progressBar.doubleValue = 0
                self.progressBar.isHidden = false
                self.actionButton.title = "下载更新"
                self.actionButton.isHidden = false
                self.cancelButton.isHidden = true
                
            case .notAvailable:
                self.statusLabel.stringValue = "您的应用已是最新版本"
                self.remarkLabel.isHidden = true
                self.progressBar.isHidden = true
                self.progressBar.stopAnimation(nil)
                self.actionButton.title = "重新检查"
                self.actionButton.isHidden = false
                self.cancelButton.isHidden = true
                
            case .error(let message):
                self.statusLabel.stringValue = "错误: \(message)"
                self.remarkLabel.isHidden = true
                self.progressBar.isHidden = true
                self.progressBar.stopAnimation(nil)
                self.actionButton.title = "重试"
                self.actionButton.isHidden = false
                self.cancelButton.isHidden = true
                
            case .downloading(let progress):
                self.statusLabel.stringValue = "正在下载更新... \(Int(progress * 100))%"
                self.remarkLabel.isHidden = true
                self.progressBar.isIndeterminate = false
                self.progressBar.doubleValue = Double(progress * 100)
                self.progressBar.isHidden = false
                self.actionButton.isHidden = true
                self.cancelButton.isHidden = false
                
            case .readyToInstall(let fileURL):
                self.updateFileURL = fileURL
                self.statusLabel.stringValue = "更新已下载，准备安装"
                self.remarkLabel.isHidden = true
                self.progressBar.isHidden = true
                self.actionButton.title = "立即安装"
                self.actionButton.isHidden = false
                self.cancelButton.isHidden = true
            }
        }
    }
    
    @objc private func actionButtonClicked() {
        switch actionButton.title {
        case "下载更新":
            if let url = downloadURL {
                updateManager.downloadUpdate(from: url)
            }
            
        case "立即安装":
            if let fileURL = updateFileURL {
                // 显示确认对话框
                let alert = NSAlert()
                alert.messageText = "安装更新"
                alert.informativeText = "应用将关闭并安装更新。安装完成后，应用将自动重启。"
                alert.alertStyle = .informational
                alert.addButton(withTitle: "安装")
                alert.addButton(withTitle: "取消")
                
                if alert.runModal() == .alertFirstButtonReturn {
                    updateManager.installUpdate(from: fileURL)
                }
            }
            
        case "重新检查", "重试":
            updateManager.checkForUpdates()
            
        default:
            break
        }
    }
    
    @objc private func cancelButtonClicked() {
        updateManager.cancelDownload()
        statusLabel.stringValue = "下载已取消"
        remarkLabel.isHidden = true
        progressBar.isHidden = true
        actionButton.title = "重新检查"
        actionButton.isHidden = false
        cancelButton.isHidden = true
    }
} 