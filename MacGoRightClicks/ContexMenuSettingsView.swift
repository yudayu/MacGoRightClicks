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
    
    // 顶部的开关和标题
    private lazy var headerView: NSView = {
        let view = NSView()
        view.wantsLayer = true
        return view
    }()
    
    private lazy var enableSwitch: NSButton = {
        let button = NSButton(checkboxWithTitle: "全部启用", target: self, action: #selector(toggleAll))
        button.setButtonType(.switch)
        button.state = .on
        return button
    }()
    
    private lazy var titleLabel: NSTextField = {
        let label = NSTextField(labelWithString: "显示图标")
        label.textColor = .white
        label.alignment = .right
        return label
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
        addSubview(headerView)
        headerView.addSubview(enableSwitch)
        headerView.addSubview(titleLabel)
        addSubview(scrollView)
//        
//        // 设置约束
        headerView.frame = NSRect(x: 0, y: bounds.height - 44, width: bounds.width, height: 44)
        enableSwitch.frame = NSRect(x: 16, y: 12, width: 100, height: 20)
        titleLabel.frame = NSRect(x: bounds.width - 116, y: 12, width: 100, height: 20)
        scrollView.frame = NSRect(x: 0, y: 0, width: bounds.width, height: bounds.height - 44)
//        
    }
    
    @objc private func toggleAll(_ sender: NSButton) {
        // 处理全部启用/禁用的逻辑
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


