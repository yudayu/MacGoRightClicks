import Cocoa

class EnableFinderSyncGuidePanel: NSPanel {
    
    private lazy var titleLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("设置Finder扩展", comment: "Set up Finder Extension"))
        label.font = .systemFont(ofSize: 16, weight: .regular)
        label.textColor = NSColor(red: 0.208, green: 0.208, blue: 0.208, alpha: 1)
        return label
    }()
    
    private lazy var descriptionLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("您使用的系统需要命令来启动访达扩展，请按以下步骤操作：", comment: "Your system needs commands to start the Finder extension, please follow these steps:"))
        label.font = .systemFont(ofSize: 12)
        label.textColor = NSColor(red: 0.208, green: 0.208, blue: 0.208, alpha: 1)
        return label
    }()
    
    private lazy var step1Label: NSTextField = {
        let label = NSTextField(labelWithString: "1、点下面\"立即设置\"按钮")
        label.font = .systemFont(ofSize: 12)
        label.textColor = NSColor(red: 0.208, green: 0.208, blue: 0.208, alpha: 1)
        return label
    }()
    
    private lazy var step2Label: NSTextField = {
        let label = NSTextField(labelWithString: "2、在自动弹出的终端窗口，按\"Command+V\"粘贴，然后按\"回车键\"")
        label.font = .systemFont(ofSize: 12)
        label.textColor = NSColor(red: 0.208, green: 0.208, blue: 0.208, alpha: 1)
        return label
    }()
    
    private lazy var laterButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("稍后", comment: "Later"), target: self, action: #selector(laterButtonTapped))
        button.bezelStyle = .rounded
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.cornerRadius = 8
        button.bezelStyle = .regularSquare
        button.layer?.backgroundColor = NSColor(red: 18/255.0, green: 18/255.0, blue: 18/255.0, alpha: 0.08).cgColor
        button.contentTintColor = NSColor(red: 18/255.0, green: 18/255.0, blue: 18/255.0, alpha: 1.0)
        button.font = .systemFont(ofSize: 13)
        return button
    }()
    
    private lazy var setupButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("立即设置", comment: "Set up now"), target: self, action: #selector(setupButtonTapped))
        button.bezelStyle = .rounded
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.cornerRadius = 8
        button.bezelStyle = .regularSquare
        button.layer?.backgroundColor = NSColor(red: 0x0c/255.0, green: 0xd2/255.0, blue: 0x65/255.0, alpha: 1.0).cgColor
        button.contentTintColor = .white
        button.font = .systemFont(ofSize: 13)
        return button
    }()
    
    private class GradientBackgroundView: NSView {
        override func draw(_ dirtyRect: NSRect) {
            let gradient = NSGradient(colors: [
                NSColor(red: 0.95, green: 0.95, blue: 1.0, alpha: 1.0),  // 浅蓝白色
                NSColor(red: 1.0, green: 0.95, blue: 0.95, alpha: 1.0)   // 浅粉白色
            ])
            
            let path = NSBezierPath(roundedRect: bounds, xRadius: 10, yRadius: 10)
            gradient?.draw(in: path, angle: 45)
        }
    }
    
    override init(contentRect: NSRect, styleMask style: NSWindow.StyleMask, backing backingStoreType: NSWindow.BackingStoreType, defer flag: Bool) {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 400, height: 354),
                  styleMask: [.borderless],
                  backing: .buffered,
                  defer: true)
        
        self.isMovableByWindowBackground = true
        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = true
        self.level = .floating
        
        // 设置窗口圆角和渐变背景
        self.contentView = GradientBackgroundView()
        self.contentView?.wantsLayer = true
        self.contentView?.layer?.cornerRadius = 10
        self.contentView?.layer?.masksToBounds = true
        
        setupUI()
    }
    
    private var completion: (() -> Void)?
    
    static func show(completion: @escaping () -> Void) {
        let panel = EnableFinderSyncGuidePanel(contentRect: NSRect(x: 0, y: 0, width: 400, height: 354),
                                             styleMask: [.borderless],
                                             backing: .buffered,
                                             defer: false)
        panel.completion = completion
        
        if let screen = NSScreen.main {
            let screenRect = screen.visibleFrame
            let x = (screenRect.width - panel.frame.width) / 2
            let y = (screenRect.height - panel.frame.height) / 2
            panel.setFrameOrigin(NSPoint(x: x, y: y))
        }
        
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        
        NSApp.runModal(for: panel)
    }
    
    private func setupUI() {
        // 创建一个容器视图来持有所有控件
        let containerView = NSView()
        containerView.translatesAutoresizingMaskIntoConstraints = false
        
        // 将容器视图添加到渐变背景视图上
        self.contentView?.addSubview(containerView)
        
        // 设置容器视图的约束
        NSLayoutConstraint.activate([
            containerView.leadingAnchor.constraint(equalTo: self.contentView!.leadingAnchor),
            containerView.trailingAnchor.constraint(equalTo: self.contentView!.trailingAnchor),
            containerView.topAnchor.constraint(equalTo: self.contentView!.topAnchor),
            containerView.bottomAnchor.constraint(equalTo: self.contentView!.bottomAnchor)
        ])
        
        // 添加所有子视图到容器视图
        containerView.addSubview(titleLabel)
        containerView.addSubview(descriptionLabel)
        containerView.addSubview(step1Label)
        containerView.addSubview(step2Label)
        containerView.addSubview(laterButton)
        containerView.addSubview(setupButton)
        
        // 设置约束
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        descriptionLabel.translatesAutoresizingMaskIntoConstraints = false
        step1Label.translatesAutoresizingMaskIntoConstraints = false
        step2Label.translatesAutoresizingMaskIntoConstraints = false
        laterButton.translatesAutoresizingMaskIntoConstraints = false
        setupButton.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            // 标题约束
            titleLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 45),
            titleLabel.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 45),
            
            // 描述文本约束
            descriptionLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            descriptionLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 20),
            
            // 步骤1约束
            step1Label.leadingAnchor.constraint(equalTo: descriptionLabel.leadingAnchor),
            step1Label.topAnchor.constraint(equalTo: descriptionLabel.bottomAnchor, constant: 20),
            
            // 步骤2约束
            step2Label.leadingAnchor.constraint(equalTo: step1Label.leadingAnchor),
            step2Label.topAnchor.constraint(equalTo: step1Label.bottomAnchor, constant: 15),
            
            // 按钮容器约束 - 创建按钮容器视图
            laterButton.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 32),
            laterButton.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -32),
            laterButton.widthAnchor.constraint(equalToConstant: 164),
            laterButton.heightAnchor.constraint(equalToConstant: 36),
            
            setupButton.leadingAnchor.constraint(equalTo: laterButton.trailingAnchor, constant: 8),
            setupButton.bottomAnchor.constraint(equalTo: laterButton.bottomAnchor),
            setupButton.widthAnchor.constraint(equalToConstant: 164),
            setupButton.heightAnchor.constraint(equalToConstant: 36)
        ])
    }
    
    @objc private func laterButtonTapped() {
        NSApp.stopModal()
        self.close()
    }
    
    @objc private func setupButtonTapped() {
        NSApp.stopModal()
        self.close()
        completion?()
    }
}