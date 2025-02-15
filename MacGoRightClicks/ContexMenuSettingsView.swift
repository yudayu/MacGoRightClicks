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
        table.rowHeight = 28
        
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
        button.layer?.backgroundColor = NSColor(red: 0.399, green: 0.399, blue: 0.399, alpha: 1.0).cgColor
        button.layer?.cornerRadius = 4
        
        let font = NSFont.systemFont(ofSize: 8)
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
        button.isBordered = false
        
        let font = NSFont.systemFont(ofSize: 9)
        let color = NSColor.white
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .underlineStyle: NSUnderlineStyle.single.rawValue,
            .baselineOffset: 4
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
        
        let line = NSView(frame: NSRect(x: 0, y: 498, width: 252, height: 1))
        line.wantsLayer = true
        line.layer?.backgroundColor =  NSColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.2).cgColor
        addSubview(line)
        
        let line2 = NSView(frame: NSRect(x: 0, y: 39, width: 252, height: 1))
        line2.wantsLayer = true
        line2.layer?.backgroundColor =  NSColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.2).cgColor
        addSubview(line2)
        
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
            resetButton.bottomAnchor.constraint(equalTo: self.bottomAnchor, constant: -14),
            resetButton.widthAnchor.constraint(equalToConstant: 37),
            resetButton.heightAnchor.constraint(equalToConstant: 14),
            
            requestMoreButton.trailingAnchor.constraint(equalTo: self.trailingAnchor, constant: -17),
            requestMoreButton.bottomAnchor.constraint(equalTo: self.bottomAnchor, constant: -12),
            requestMoreButton.widthAnchor.constraint(equalToConstant: 54),
            requestMoreButton.heightAnchor.constraint(equalToConstant: 13)
        ])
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


