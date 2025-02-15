//
//  ContexMenuSettingsView.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/14.
//

import Cocoa

class ContexMenuSettingsView: NSView {
    // TableView 和 ScrollView
    private lazy var tableView: NSTableView = {
        let table = NSTableView()
        table.backgroundColor = .clear
        table.headerView = nil
        table.selectionHighlightStyle = .none
        table.rowHeight = 44
        
        // 添加列
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("MenuItemColumn"))
        column.width = 252
        table.addTableColumn(column)
        
        table.delegate = self
        table.dataSource = self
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
        let button = NSButton(checkboxWithTitle: "全部启用", target: self, action: #selector(toggleAll))
        button.setButtonType(.switch)
        button.image = NSImage(named: "SwitchOff")
        button.alternateImage = NSImage(named: "SwitchOn")
        button.state = .on
        
        let font = NSFont.systemFont(ofSize: 10)
        let color = NSColor.white
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color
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
        
        let font = NSFont.systemFont(ofSize: 10)
        let color = NSColor.white
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
        
        return button
    }()
    
    private lazy var resetButton: NSButton = {
        let button = NSButton(title: "重置", target: self, action: #selector(resetButtonClicked))
        button.bezelStyle = .texturedRounded
        button.isBordered = true
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor(red: 0.2, green: 0.2, blue: 0.2, alpha: 1.0).cgColor
        button.layer?.cornerRadius = 4
        
        let font = NSFont.systemFont(ofSize: 12)
        let color = NSColor.white
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color
        ]
        let attributedTitle = NSAttributedString(string: "重置", attributes: attributes)
        button.attributedTitle = attributedTitle
        
        return button
    }()
    
    private lazy var requestMoreButton: NSButton = {
        let button = NSButton(title: "申请其他功能", target: self, action: #selector(requestMoreButtonClicked))
        button.bezelStyle = .texturedRounded
        button.isBordered = true
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor(red: 0.2, green: 0.2, blue: 0.2, alpha: 1.0).cgColor
        button.layer?.cornerRadius = 4
        
        let font = NSFont.systemFont(ofSize: 12)
        let color = NSColor.white
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color
        ]
        let attributedTitle = NSAttributedString(string: "申请其他功能", attributes: attributes)
        button.attributedTitle = attributedTitle
        
        return button
    }()
    
    // 数据源
    private var menuItems: [(icon: NSImage, title: String, isEnabled: Bool)] = [
        (NSImage(named: "navibar_icon_newfile_norma")!, "发送快捷方式到桌面", true),
        (NSImage(named: "navibar_icon_newfile_norma")!, "隔空投送", true),
        (NSImage(named: "navibar_icon_newfile_norma")!, "文件信息", true),
        // ... 添加更多菜单项
    ]
    
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupView()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
    }
    
    private func setupView() {
        self.wantsLayer = true
        
        // 设置渐变背景
        let gradientLayer = CAGradientLayer()
        gradientLayer.frame = bounds
        gradientLayer.cornerRadius = 8
        gradientLayer.colors = [
            NSColor(red: 0.065, green: 0.065, blue: 0.065, alpha: 1).cgColor,
            NSColor(red: 0.263, green: 0.263, blue: 0.263, alpha: 1).cgColor
        ]
        gradientLayer.startPoint = CGPoint(x: 0.5, y: 0)
        gradientLayer.endPoint = CGPoint(x: 0.5, y: 1)
        self.layer?.addSublayer(gradientLayer)
        
        // 添加子视图
        addSubview(enableSwitch)
        addSubview(showIconSwitch)
        addSubview(scrollView)
        addSubview(resetButton)
        addSubview(requestMoreButton)
        
        // 设置约束
        enableSwitch.translatesAutoresizingMaskIntoConstraints = false
        showIconSwitch.translatesAutoresizingMaskIntoConstraints = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        resetButton.translatesAutoresizingMaskIntoConstraints = false
        requestMoreButton.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            enableSwitch.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 18),
            enableSwitch.topAnchor.constraint(equalTo: self.topAnchor, constant: 18),
            enableSwitch.widthAnchor.constraint(equalToConstant: 70),
            enableSwitch.heightAnchor.constraint(equalToConstant: 14),
            
            showIconSwitch.trailingAnchor.constraint(equalTo: self.trailingAnchor, constant: -20),
            showIconSwitch.topAnchor.constraint(equalTo: self.topAnchor, constant: 18),
            showIconSwitch.widthAnchor.constraint(equalToConstant: 70),
            showIconSwitch.heightAnchor.constraint(equalToConstant: 14),
            
            scrollView.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 0),
            scrollView.topAnchor.constraint(equalTo: self.topAnchor, constant: 50),
            scrollView.bottomAnchor.constraint(equalTo: self.bottomAnchor, constant: -39),
            scrollView.widthAnchor.constraint(equalTo: self.widthAnchor),
            
            resetButton.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 18),
            resetButton.bottomAnchor.constraint(equalTo: self.bottomAnchor, constant: -10),
            resetButton.widthAnchor.constraint(equalToConstant: 50),
            resetButton.heightAnchor.constraint(equalToConstant: 22),
            
            requestMoreButton.trailingAnchor.constraint(equalTo: self.trailingAnchor, constant: -18),
            requestMoreButton.bottomAnchor.constraint(equalTo: self.bottomAnchor, constant: -10),
            requestMoreButton.widthAnchor.constraint(equalToConstant: 100),
            requestMoreButton.heightAnchor.constraint(equalToConstant: 22)
        ])
        
        //headerView.frame = NSRect(x: 0, y: bounds.height - 44, width: bounds.width, height: 44)
//        enableSwitch.frame = NSRect(x: 16, y: 12, width: 100, height: 20)
//        showIconSwitch.frame = NSRect(x: bounds.width - 116, y: 12, width: 100, height: 20)
//        scrollView.frame = NSRect(x: 0, y: 0, width: bounds.width, height: bounds.height - 44)
//        
    }
    
    @objc private func toggleAll(_ sender: NSButton) {
        // 处理全部启用/禁用的逻辑
    }
    
    @objc private func resetButtonClicked() {
        // 处理重置按钮点击事件
    }
    
    @objc private func requestMoreButtonClicked() {
        // 处理申请其他功能按钮点击事件
    }
}

// MARK: - NSTableViewDelegate & NSTableViewDataSource
extension ContexMenuSettingsView: NSTableViewDelegate, NSTableViewDataSource {
    func numberOfRows(in tableView: NSTableView) -> Int {
        return menuItems.count
    }
    
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        var menuItemCell: MenuItemCell?
        
        if let cell = tableView.makeView(withIdentifier: NSUserInterfaceItemIdentifier("MenuItemCell"), owner: self) as? MenuItemCell {
            menuItemCell = cell
        } else {
            menuItemCell = MenuItemCell(frame: .zero)
        }
        
        let item = menuItems[row]
        menuItemCell!.configure(icon: item.icon, title: item.title, isEnabled: item.isEnabled)
        return menuItemCell!
    }
}


