//
//  QuicklyLaunchAppViewController.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//


import Cocoa

class QuicklyLaunchAppViewController: NSViewController {
    private var quicklyLaunchAppView: QuicklyLaunchAppView {
        return view as! QuicklyLaunchAppView
    }
    
    // MARK: 数据源
    var menuItems: [QuickLaunchItem] = []
    
    
    // MARK: - UI Elements
    private lazy var tableView: NSTableView = {
        let table = NSTableView()
        table.backgroundColor = .clear
        table.headerView = nil
        table.selectionHighlightStyle = .none
        table.rowHeight = 28
        
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("MenuItemColumn"))
        column.width = 252
        table.addTableColumn(column)
        
        table.delegate = self
        table.dataSource = self
        table.usesAlternatingRowBackgroundColors = true
        return table
    }()
    
    private lazy var scrollView: NSScrollView = {
        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.hasHorizontalScroller = false
        scroll.autohidesScrollers = true
        scroll.documentView = tableView
        scroll.drawsBackground = false
        return scroll
    }()
    
    private lazy var enableSwitch: NSButton = {
        let button = NSButton(checkboxWithTitle: "启用快速启动应用", target: self, action: #selector(toggleAll))
        button.setButtonType(.switch)
        button.image = NSImage(named: "SwitchOff")
        button.alternateImage = NSImage(named: "SwitchOn")
        button.state = .on
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .right
        let font = NSFont.systemFont(ofSize: 12)
        let color = NSColor.black
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: paragraphStyle
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
        
        return button
    }()
    
    private lazy var showIconSwitch: NSButton = {
        let button = NSButton(checkboxWithTitle: "显示图标", target: self, action: #selector(toggleAll))
        button.setButtonType(.switch)
        button.image = NSImage(named: "SwitchOff")
        button.alternateImage = NSImage(named: "SwitchOn")
        button.state = .on
        button.imagePosition = .imageLeft
        
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .right
        let font = NSFont.systemFont(ofSize: 12)
        let color = NSColor.black
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: paragraphStyle
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
        
        return button
    }()
    
    private lazy var enableLabel: NSTextField = {
        let label = NSTextField(labelWithString: "启动")
        label.font = .systemFont(ofSize: 12, weight: .regular)
        return label
    }()
    
    private lazy var enableInMainMenuLabel: NSTextField = {
        let label = NSTextField(labelWithString: "在主菜单显示")
        label.font = .systemFont(ofSize: 12, weight: .regular)
        return label
    }()
    
    private lazy var addAppButton: NSButton = {
        let button = NSButton(title: "添加应用程序", target: self, action: #selector(addAppClicked))
        button.image = NSImage(named: "AddIcon")
        button.imagePosition = .imageLeft
//        button.bezelStyle = .texturedRounded
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor(red: 0.399, green: 0.399, blue: 0.399, alpha: 1.0).cgColor
        button.layer?.cornerRadius = 4
        
        
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center
        let font = NSFont.systemFont(ofSize: 10)
        let color = NSColor.white
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: paragraphStyle
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
        
        return button
    }()
    
    private lazy var resetButton: NSButton = {
        let button = NSButton(title: "重置", target: self, action: #selector(resetButtonClicked))
        //button.bezelStyle = .texturedRounded
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor(red: 0.399, green: 0.399, blue: 0.399, alpha: 1.0).cgColor
        button.layer?.cornerRadius = 4
        
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .right
        let font = NSFont.systemFont(ofSize: 10)
        let color = NSColor.white
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
        
        return button
    }()
    
    private lazy var deleteButton: NSButton = {
        let button = NSButton(title: "删除", target: self, action: #selector(resetButtonClicked))
        button.image = NSImage(named: "DeleteIcon")
        button.imagePosition = .imageRight
        //button.bezelStyle = .texturedRounded
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor(red: 0.399, green: 0.399, blue: 0.399, alpha: 1.0).cgColor
        button.layer?.cornerRadius = 4
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .left
        let font = NSFont.systemFont(ofSize: 10)
        let color = NSColor.white
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            //.paragraphStyle: paragraphStyle
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
        
        return button
    }()
    

    
    override func loadView() {
        self.view = QuicklyLaunchAppView(frame: NSRect(x: 0, y: 0, width: 558, height: 660))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }
    
    // MARK: - UI Setup
    private func setupUI() {
        // 添加子视图
        view.addSubview(enableSwitch)
        view.addSubview(showIconSwitch)
        view.addSubview(enableInMainMenuLabel)
        view.addSubview(enableLabel)
        view.addSubview(scrollView)
        view.addSubview(addAppButton)
        view.addSubview(resetButton)
        view.addSubview(deleteButton)
        
        let line = NSView(frame: NSRect(x: 7, y: 613, width: 412-14, height: 1))
        line.wantsLayer = true
        line.layer?.backgroundColor = NSColor(red: 0.255, green: 0.255, blue: 0.255, alpha: 0.15).cgColor
        view.addSubview(line)
        
        let line2 = NSView(frame: NSRect(x: 7, y: 39, width: 412-14, height: 1))
        line2.wantsLayer = true
        line2.layer?.backgroundColor = NSColor(red: 0.255, green: 0.255, blue: 0.255, alpha: 0.15).cgColor
        view.addSubview(line2)
        
        let line3 = NSView(frame: NSRect(x: 7, y: 581, width: 412-14, height: 1))
        line3.wantsLayer = true
        line3.layer?.backgroundColor = NSColor(red: 0.255, green: 0.255, blue: 0.255, alpha: 0.15).cgColor
        view.addSubview(line3)
        
        setupConstraints()
    }
    
    private func setupConstraints() {
        enableSwitch.translatesAutoresizingMaskIntoConstraints = false
        showIconSwitch.translatesAutoresizingMaskIntoConstraints = false
        enableInMainMenuLabel.translatesAutoresizingMaskIntoConstraints = false
        enableLabel.translatesAutoresizingMaskIntoConstraints = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        addAppButton.translatesAutoresizingMaskIntoConstraints = false
        resetButton.translatesAutoresizingMaskIntoConstraints = false
        deleteButton.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            enableSwitch.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 18),
            enableSwitch.topAnchor.constraint(equalTo: view.topAnchor, constant: 23),
            enableSwitch.widthAnchor.constraint(equalToConstant: 16+6+96),
            enableSwitch.heightAnchor.constraint(equalToConstant: 16),
            
            showIconSwitch.leadingAnchor.constraint(equalTo: enableSwitch.trailingAnchor, constant: 42),
            showIconSwitch.topAnchor.constraint(equalTo: view.topAnchor, constant: 23),
            showIconSwitch.widthAnchor.constraint(equalToConstant: 70),
            showIconSwitch.heightAnchor.constraint(equalToConstant: 16),
            
            enableLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 27),
            enableLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 56),
            enableLabel.widthAnchor.constraint(equalToConstant: 24),
            enableLabel.heightAnchor.constraint(equalToConstant: 17),
            
            enableInMainMenuLabel.leadingAnchor.constraint(equalTo: enableLabel.trailingAnchor, constant: 42),
            enableInMainMenuLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 56),
            enableInMainMenuLabel.widthAnchor.constraint(equalToConstant: 72),
            enableInMainMenuLabel.heightAnchor.constraint(equalToConstant: 17),
            
            showIconSwitch.leadingAnchor.constraint(equalTo: enableSwitch.trailingAnchor, constant: 42),
            showIconSwitch.topAnchor.constraint(equalTo: view.topAnchor, constant: 23),
            showIconSwitch.widthAnchor.constraint(equalToConstant: 70),
            showIconSwitch.heightAnchor.constraint(equalToConstant: 16),
            
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 7),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -7),
            scrollView.topAnchor.constraint(equalTo: view.topAnchor, constant: 69),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -39),
            
            
            addAppButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 27),
            addAppButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -15),
            addAppButton.widthAnchor.constraint(equalToConstant: 90),
            addAppButton.heightAnchor.constraint(equalToConstant: 16),
            
            resetButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -79),
            resetButton.centerYAnchor.constraint(equalTo:addAppButton.centerYAnchor, constant: 0),
            resetButton.widthAnchor.constraint(equalToConstant: 40),
            resetButton.heightAnchor.constraint(equalToConstant: 16),
            
            deleteButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -27),
            deleteButton.centerYAnchor.constraint(equalTo:addAppButton.centerYAnchor, constant: 0),
            deleteButton.widthAnchor.constraint(equalToConstant: 40),
            deleteButton.heightAnchor.constraint(equalToConstant: 16),
        ])
    }
    
    @objc private func addAppClicked() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedFileTypes = ["app"]
        panel.directoryURL = URL(fileURLWithPath: NSString(string: "~/Applications").expandingTildeInPath)
        
        panel.begin { [weak self] response in
            guard response == .OK,
                  let appURL = panel.url else { return }
            
            // 获取应用程序信息
            if let bundle = Bundle(url: appURL) {
                let appPath = appURL.path
                let appName = bundle.localizedInfoDictionary?["CFBundleDisplayName"] as? String 
                    ?? bundle.infoDictionary?["CFBundleDisplayName"] as? String 
                    ?? bundle.infoDictionary?["CFBundleName"] as? String 
                    ?? appURL.deletingPathExtension().lastPathComponent
                
                let appIcon = NSWorkspace.shared.icon(forFile: appPath)
                
                // 在这里可以使用获取到的应用信息
                print("App Path: \(appPath)")
                print("App Name: \(appName)")
                print("App Icon: \(appIcon)")
                // TODO:
                // 1 将appIcon 20*20尺寸到保存到自己沙盒
                // 2 生成 一个  QuickLaunchItem，并保存在 ContexMenuItems.addLaunchItems
                // 3 更新TableView
            }
        }
    }
    
    @objc private func resetButtonClicked() { //addAppClicked
        // 处理重置按钮点击事件
    }
    
    @objc private func requestMoreButtonClicked() {
        // 处理申请其他功能按钮点击事件
    }
    
    @objc private func toggleAll(_ sender: NSButton) {
//        let isEnabled = sender.state == .on
//        menuItems = menuItems.map { item in
//            var newItem = item
//            newItem.isEnabled = isEnabled
//            return newItem
//        }
//        saveMenuItems()
//        tableView.reloadData()
    }
}

// MARK: - NSTableViewDelegate & NSTableViewDataSource
extension QuicklyLaunchAppViewController: NSTableViewDelegate, NSTableViewDataSource , QuickLaunchAppDelegate {
    func cell(_ cell: QuickLaunchAppCell, didChangeEnabled enabled: Bool) {
        
    }
    
    func cell(_ cell: QuickLaunchAppCell, didChangeShowInMainMenu enabled: Bool) {
        
    }
    
    func numberOfRows(in tableView: NSTableView) -> Int {
        return menuItems.count
    }
    
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let identifier = NSUserInterfaceItemIdentifier("QuickLaunchItemCell")
        
        var quickLaunchItemCell: QuickLaunchAppCell?
        if let cell = tableView.makeView(withIdentifier: identifier, owner: self) as? QuickLaunchAppCell {
            quickLaunchItemCell = cell
        } else {
            quickLaunchItemCell = QuickLaunchAppCell(frame: NSRect.zero)
        }

//        quickLaunchItemCell.delegate = self
//        quickLaunchItemCell.configure(menuItems[row])
        return quickLaunchItemCell
    }
    
    func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> CGFloat {
        // 根据行索引返回不同的高度
        return 30
    }
    
    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        let rowView = CustomRowView()
        rowView.row = row
        return rowView
    }
}

