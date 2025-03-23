//
//  FileSelectionPanel.swift
//  MacGo右键
//
//  Created by Yu Dayu on 2025/2/26.
//



import Cocoa

class FileSelectionPanel: NSPanel {
    private let recordLabel = NSTextField(labelWithString: NSLocalizedString("录屏存储设置", comment: "Screen recording storage settings label"))
    private let screenLabel = NSTextField(labelWithString: NSLocalizedString("截屏存储设置", comment: "Screenshot storage settings label"))
    
    private let recordField = NSTextField()
    private let screenField = NSTextField()
    
    private let recordButton = NSButton(title: NSLocalizedString("选择文件夹", comment: "Choose folder button title"), target: nil, action: nil)
    private let screenButton = NSButton(title: NSLocalizedString("选择文件夹", comment: "Choose folder button title"), target: nil, action: nil)
    
    private let confirmButton = NSButton(title: NSLocalizedString("确定", comment: "Confirm button title"), target: nil, action: nil)
    private let cancelButton = NSButton(title: NSLocalizedString("取消", comment: "Cancel button title"), target: nil, action: nil)
    
    private var completion: ((NSApplication.ModalResponse, String, String) -> Void)?
    
    public convenience init() {
        let panelSize = NSSize(width: 515, height: 169)
        let panelOrigin = NSPoint(
            x: 0,
            y: 0
        )
        
        self.init(contentRect: NSRect(origin: panelOrigin, size: panelSize),
                  styleMask: [.titled, .closable, .miniaturizable],
                  backing: .buffered,
                  defer: false)
    }
    
    override init(contentRect: NSRect, 
                 styleMask style: NSWindow.StyleMask, 
                 backing backingStoreType: NSWindow.BackingStoreType, 
                 defer flag: Bool) {
        super.init(contentRect: contentRect, 
                  styleMask: [.borderless],
                  backing: .buffered,
                  defer: false)
        
        self.isMovableByWindowBackground = true
        self.backgroundColor = .clear
        self.hasShadow = true
        self.level = .modalPanel
        
        setupUI()
    }
    
    private func setupUI() {
        guard let contentView = self.contentView else { return }
        
        // 设置渐变背景
        contentView.wantsLayer = true
        if let layer = contentView.layer {
            layer.cornerRadius = 8
            
            let gradient = CAGradientLayer()
            gradient.frame = contentView.bounds
            gradient.cornerRadius = 8
            
            gradient.colors = [
                NSColor(white: 1.0, alpha: 0.95).cgColor,
                NSColor(white: 0.98, alpha: 0.95).cgColor
            ]
            gradient.locations = [0.0, 1.0]
            
            layer.addSublayer(gradient)
        }
        
        // 配置文本框和按钮的自动布局
        recordLabel.translatesAutoresizingMaskIntoConstraints = false
        screenLabel.translatesAutoresizingMaskIntoConstraints = false
        recordField.translatesAutoresizingMaskIntoConstraints = false
        screenField.translatesAutoresizingMaskIntoConstraints = false
        recordButton.translatesAutoresizingMaskIntoConstraints = false
        screenButton.translatesAutoresizingMaskIntoConstraints = false
        confirmButton.translatesAutoresizingMaskIntoConstraints = false
        cancelButton.translatesAutoresizingMaskIntoConstraints = false
        
        // 添加子视图
        contentView.addSubview(recordLabel)
        contentView.addSubview(screenLabel)
        contentView.addSubview(recordField)
        contentView.addSubview(screenField)
        contentView.addSubview(recordButton)
        contentView.addSubview(screenButton)
        contentView.addSubview(confirmButton)
        contentView.addSubview(cancelButton)
        
        recordField.isHidden = true
        recordLabel.isHidden = true
        recordButton.isHidden = true
        
        // 配置输入框样式
        [recordField, screenField].forEach { field in
            field.isEditable = true
            field.isSelectable = true
            field.isBordered = false
            field.font = .systemFont(ofSize: 12)
            field.wantsLayer = true
            field.layer?.cornerRadius = 4
            field.layer?.backgroundColor = NSColor.white.cgColor
            field.layer?.borderWidth = 1
            field.layer?.borderColor = NSColor(red: 0.255, green: 0.255, blue: 0.255, alpha: 1.0).cgColor
            field.focusRingType = .none
            field.cell?.setAccessibilityFrame(NSRect(x: 8, y: 0, width: 0, height: 0))
        }
        
        // 配置标签样式
        [recordLabel, screenLabel].forEach { label in
            label.font = .systemFont(ofSize: 12)
        }
        
        // 配置选择按钮样式
        [recordButton, screenButton].forEach { button in
            button.bezelStyle = .texturedRounded
            button.isBordered = false
            button.wantsLayer = true
            button.layer?.backgroundColor =  NSColor(red: 0.463, green: 0.463, blue: 0.463, alpha: 1.0).cgColor
            button.layer?.cornerRadius = 4
            button.font = .systemFont(ofSize: 10)
            button.contentTintColor = .white
            
//            let attributes: [NSAttributedString.Key: Any] = [
//                .foregroundColor: NSColor.white,
//                .font: NSFont.systemFont(ofSize: 10)
//            ]
//            button.attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        }
        
        recordButton.target = self
        recordButton.action = #selector(selectRecordFolder(_:))
        
        screenButton.target = self
        screenButton.action = #selector(selectScreenFolder(_:))
        
        if let  sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            recordField.stringValue =  sharedDefaults.string(forKey: UserDefaultsKeys.screenRecordingPath) ?? ""
            screenField.stringValue =  sharedDefaults.string(forKey: UserDefaultsKeys.screencapturePath) ??  ""
        }
        
        
        // 配置确认和取消按钮样式
        confirmButton.wantsLayer = true
        confirmButton.layer?.cornerRadius = 4
        confirmButton.bezelStyle = .regularSquare
        confirmButton.isBordered = false
        confirmButton.layer?.backgroundColor = NSColor.systemBlue.cgColor
        confirmButton.font = NSFont.systemFont(ofSize: 10)
        confirmButton.contentTintColor = .white
        
        cancelButton.wantsLayer = true
        cancelButton.layer?.cornerRadius = 4
        cancelButton.bezelStyle = .regularSquare
        cancelButton.isBordered = false
        cancelButton.layer?.backgroundColor =  NSColor(red: 0.463, green: 0.463, blue: 0.463, alpha: 1.0).cgColor
        cancelButton.font = NSFont.systemFont(ofSize: 10)
        cancelButton.contentTintColor = .white
        
        // 设置按钮文字颜色
//        let confirmAttributes: [NSAttributedString.Key: Any] = [
//            .foregroundColor: NSColor.white,
//            .font: NSFont.systemFont(ofSize: 10)
//        ]
//        confirmButton.attributedTitle = NSAttributedString(string: "确定", attributes: confirmAttributes)
        
//        let cancelAttributes: [NSAttributedString.Key: Any] = [
//            .foregroundColor: NSColor.white,
//            .font: NSFont.systemFont(ofSize: 10)
//        ]
//        cancelButton.attributedTitle = NSAttributedString(string: "取消", attributes: cancelAttributes)
        
        // 设置按钮动作
        confirmButton.target = self
        confirmButton.action = #selector(confirmButtonClicked)
        confirmButton.keyEquivalent = "\r"
        
        cancelButton.target = self
        cancelButton.action = #selector(cancelButtonClicked)
        cancelButton.keyEquivalent = "\u{1b}"
        
        // 设置布局约束
        NSLayoutConstraint.activate([
            // 录屏设置布局
            screenLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 20),
            screenLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 21),
            
            screenField.topAnchor.constraint(equalTo: screenLabel.bottomAnchor, constant: 10),
            screenField.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 21),
            screenField.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -21),
            screenField.heightAnchor.constraint(equalToConstant: 30),
            
            screenButton.centerYAnchor.constraint(equalTo: screenField.centerYAnchor),
            screenButton.trailingAnchor.constraint(equalTo: screenField.trailingAnchor, constant: -5),
            screenButton.widthAnchor.constraint(equalToConstant: 60),
            screenButton.heightAnchor.constraint(equalToConstant: 16),
            
            // 截屏设置布局
//            screenLabel.topAnchor.constraint(equalTo: recordField.bottomAnchor, constant: 10),
//            screenLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 21),
//            
//            screenField.topAnchor.constraint(equalTo: screenLabel.bottomAnchor, constant: 10),
//            screenField.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 21),
//            screenField.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -21),
//            screenField.heightAnchor.constraint(equalToConstant: 30),
//            
//            screenButton.centerYAnchor.constraint(equalTo: screenField.centerYAnchor),
//            screenButton.trailingAnchor.constraint(equalTo: screenField.trailingAnchor, constant: -5),
//            screenButton.widthAnchor.constraint(equalToConstant: 60),
//            screenButton.heightAnchor.constraint(equalToConstant: 16),
            
            // 确认取消按钮布局
            confirmButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -27),
            confirmButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -132),
            confirmButton.widthAnchor.constraint(equalToConstant: 103),
            confirmButton.heightAnchor.constraint(equalToConstant: 16),
            
            cancelButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -27),
            cancelButton.leadingAnchor.constraint(equalTo: confirmButton.trailingAnchor, constant: 6),
            cancelButton.widthAnchor.constraint(equalToConstant: 103),
            cancelButton.heightAnchor.constraint(equalToConstant: 16),
        ])
        
        // 添加窗口激活通知
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleBecomeKey),
            name: NSWindow.didBecomeKeyNotification,
            object: self
        )
    }
    
    @objc private func handleBecomeKey() {
        self.makeFirstResponder(recordField)
    }
    
    func begin(completion: @escaping (NSApplication.ModalResponse, String, String) -> Void) {
        self.completion = completion
        
        // 设置为面板的关键窗口并成为第一响应者
        NSApp.activate(ignoringOtherApps: true)
        self.makeKeyAndOrderFront(nil)
        self.makeFirstResponder(recordField)
        
        // 开始模态会话
        NSApp.runModal(for: self)
    }
    
    @objc private func confirmButtonClicked() {
        completion?(.OK, recordField.stringValue, screenField.stringValue)
        NSApp.stopModal()
        close()
    }
    
    @objc private func cancelButtonClicked() {
        completion?(.cancel, "", "")
        NSApp.stopModal()
        close()
    }
    
    override var canBecomeKey: Bool {
        return true
    }
    
    // 文件夹选择相关方法
    @objc private func selectRecordFolder(_ sender: NSButton) {
        openFolderSelection { [weak self] path in
            self?.recordField.stringValue = path
        }
    }
    
    @objc private func selectScreenFolder(_ sender: NSButton) {
        openFolderSelection { [weak self] path in
            self?.screenField.stringValue = path
        }
    }
    
    private func openFolderSelection(completion: @escaping (String) -> Void) {
        let openPanel = NSOpenPanel()
        openPanel.canChooseFiles = false
        openPanel.canChooseDirectories = true
        openPanel.allowsMultipleSelection = false
        openPanel.prompt = NSLocalizedString("选择", comment: "Choose button title")
        openPanel.message = NSLocalizedString("请选择保存目录", comment: "Choose save directory message")
        
        // 将 FileSelectionPanel 设置为非 key window
        self.resignKey()
        
        // 以 sheet 的形式显示 NSOpenPanel
        openPanel.beginSheetModal(for: self) { response in
            if response == .OK, let url = openPanel.url {
                completion(url.path)
            }
            // 操作完成后重新让 FileSelectionPanel 成为 key window
            self.makeKey()
        }
    }
    
    // TODO: ... 其他方法与WebLinkPanel类似 ...
}
