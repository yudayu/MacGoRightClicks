import Cocoa

class WebLinkInputViewController: NSViewController {
    private let urlLabel = NSTextField(labelWithString: "链接地址")
    private let nameLabel = NSTextField(labelWithString: "菜单名称")
    
    private let urlField = NSTextField()
    private let nameField = NSTextField()
    
    private let confirmButton = NSButton(title: "确定", target: nil, action: nil)
    private let cancelButton = NSButton(title: "取消", target: nil, action: nil)
    
    private var completion: ((NSApplication.ModalResponse, String, String) -> Void)?
    
    override func loadView() {
        view = NSView(frame: NSRect(x: 0, y: 0, width: 515, height: 236))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }
    
    private func setupUI() {
        // 配置文本框
        urlField.isEditable = true
        urlField.isSelectable = true
        urlField.font = .systemFont(ofSize: 12)
        
        nameField.isEditable = true
        nameField.isSelectable = true
        nameField.font = .systemFont(ofSize: 12)
        
        // 配置输入框
        urlField.translatesAutoresizingMaskIntoConstraints = false
        nameField.translatesAutoresizingMaskIntoConstraints = false
        urlLabel.translatesAutoresizingMaskIntoConstraints = false
        nameLabel.translatesAutoresizingMaskIntoConstraints = false
        confirmButton.translatesAutoresizingMaskIntoConstraints = false
        cancelButton.translatesAutoresizingMaskIntoConstraints = false
        
        view.addSubview(urlLabel)
        view.addSubview(nameLabel)
        view.addSubview(urlField)
        view.addSubview(nameField)
        view.addSubview(confirmButton)
        view.addSubview(cancelButton)
        
        // 设置按钮动作
        confirmButton.target = self
        confirmButton.action = #selector(confirmButtonClicked)
        confirmButton.bezelStyle = .rounded
        confirmButton.keyEquivalent = "\r"
        
        cancelButton.target = self
        cancelButton.action = #selector(cancelButtonClicked)
        cancelButton.bezelStyle = .rounded
        cancelButton.keyEquivalent = "\u{1b}"
        
        NSLayoutConstraint.activate([
            urlLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 20),
            urlLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 21),
            
            urlField.topAnchor.constraint(equalTo: urlLabel.bottomAnchor, constant: 10),
            urlField.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 21),
            urlField.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -21),
            urlField.heightAnchor.constraint(equalToConstant: 30),
            
            nameLabel.topAnchor.constraint(equalTo: urlField.bottomAnchor, constant: 10),
            nameLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 21),
            
            nameField.topAnchor.constraint(equalTo: nameLabel.bottomAnchor, constant: 10),
            nameField.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 21),
            nameField.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -21),
            nameField.heightAnchor.constraint(equalToConstant: 30),
            
            confirmButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -27),
            confirmButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -132),
            confirmButton.widthAnchor.constraint(equalToConstant: 103),
            confirmButton.heightAnchor.constraint(equalToConstant: 16),
            
            cancelButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -27),
            cancelButton.leadingAnchor.constraint(equalTo: confirmButton.trailingAnchor, constant: 6),
            cancelButton.widthAnchor.constraint(equalToConstant: 103),
            cancelButton.heightAnchor.constraint(equalToConstant: 16)
        ])
    }
    
    @objc private func confirmButtonClicked() {
        completion?(.OK, urlField.stringValue, nameField.stringValue)
        NSApp.stopModal()
        view.window?.close()
    }
    
    @objc private func cancelButtonClicked() {
        completion?(.cancel, "", "")
        NSApp.stopModal()
        view.window?.close()
    }
    
    override func viewDidAppear() {
        super.viewDidAppear()
        view.window?.makeFirstResponder(urlField)
    }
    
    func begin(completion: @escaping (NSApplication.ModalResponse, String, String) -> Void) {
        self.completion = completion
        
        let window = NSWindow(
            contentRect: view.frame,
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.contentViewController = self
        window.title = "添加网页链接"
        window.center()
        
        NSApp.runModal(for: window)
    }
} 
