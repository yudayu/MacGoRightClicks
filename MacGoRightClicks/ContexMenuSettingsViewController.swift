//
//  ContexMenuSettingsViewController.swift
//  MacGo右键
//
//  Created by Yu Dayu on 2025/2/14.
//

import Cocoa

class ContexMenuSettingsViewController: NSViewController {
    
    // MARK: - Properties
    private var contexMenuSettingsView: ContexMenuSettingsView {
        return view as! ContexMenuSettingsView
    }
    
    // 数据源
    private var menuItems: [(icon: NSImage, title: String, isEnabled: Bool)] = [
        (NSImage(named: "rightclicksettings_icon_sendtodesktop")!, "发送快捷方式到桌面", true),
        (NSImage(named: "rightclicksettings_icon_airdrop")!, "隔空投送", true),
        (NSImage(named: "rightclicksettings_icon_fileinformation")!, "文件信息", true),
        (NSImage(named: "rightclicksettings_icon_copyname")!, "拷贝文件（夹）名称", true),
        (NSImage(named: "rightclicksettings_icon_createanewfolderbyname")!, "根据文件名新建文件夹", true),
        (NSImage(named: "rightclicksettings_icon_cut")!, "剪切", true),
        (NSImage(named: "rightclicksettings_icon_Authorize")!, "授予选择的文件写入权限", true),
        (NSImage(named: "rightclicksettings_icon_show")!, "取消隐藏所有文件", true),
        (NSImage(named: "rightclicksettings_icon_hide")!, "隐藏所有文件", true),
        (NSImage(named: "rightclicksettings_icon_enterterminal")!, "进入终端", true),
        (NSImage(named: "heic")!, "转为jpg格式图片", true),
        (NSImage(named: "heic")!, "转为heic格式图片", true),
        (NSImage(named: "heic")!, "转为png格式图片", true),
        (NSImage(named: "right_icon_convertformaticons")!, "转为icns格式", true),
        (NSImage(named: "right_icon_macicons")!, "转为Mac的图标集", true),
        (NSImage(named: "right_icon_macicons")!, "转为iOS的图标集", true),
        (NSImage(named: "转为 iOS的图标集")!, "转为iOS的图标集", true),
        (NSImage(named: "转为 iOS的图标集")!, "转为iOS的图标集", true),
        (NSImage(named: "压缩为7z")!, "压缩为7z", true),
        (NSImage(named: "压缩为 zip")!, "压缩为zip", true),
        (NSImage(named: "解压到当前文件夹")!, "解压到当前文件夹", true),
        (NSImage(named: "解压到当前文件夹")!, "解压到当前文件夹", true),
        (NSImage(named: "right_icon_Convertqr")!, "转成二维码", true),
    ]
    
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
    
    // MARK: - Lifecycle
    override func loadView() {
        self.view = ContexMenuSettingsView(frame: NSRect(x: 0, y: 0, width: 252, height: 548))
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
        view.addSubview(scrollView)
        view.addSubview(resetButton)
        view.addSubview(requestMoreButton)
        
        let line = NSView(frame: NSRect(x: 0, y: 498, width: 252, height: 1))
        line.wantsLayer = true
        line.layer?.backgroundColor = NSColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.2).cgColor
        view.addSubview(line)
        
        let line2 = NSView(frame: NSRect(x: 0, y: 39, width: 252, height: 1))
        line2.wantsLayer = true
        line2.layer?.backgroundColor = NSColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.2).cgColor
        view.addSubview(line2)
        
        setupConstraints()
    }
    
    private func setupConstraints() {
        enableSwitch.translatesAutoresizingMaskIntoConstraints = false
        showIconSwitch.translatesAutoresizingMaskIntoConstraints = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        resetButton.translatesAutoresizingMaskIntoConstraints = false
        requestMoreButton.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            enableSwitch.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 18),
            enableSwitch.topAnchor.constraint(equalTo: view.topAnchor, constant: 18),
            enableSwitch.widthAnchor.constraint(equalToConstant: 70),
            enableSwitch.heightAnchor.constraint(equalToConstant: 14),
            
            showIconSwitch.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            showIconSwitch.topAnchor.constraint(equalTo: view.topAnchor, constant: 18),
            showIconSwitch.widthAnchor.constraint(equalToConstant: 70),
            showIconSwitch.heightAnchor.constraint(equalToConstant: 14),
            
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 0),
            scrollView.topAnchor.constraint(equalTo: view.topAnchor, constant: 50),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -39),
            scrollView.widthAnchor.constraint(equalTo: view.widthAnchor),
            
            resetButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 18),
            resetButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -14),
            resetButton.widthAnchor.constraint(equalToConstant: 37),
            resetButton.heightAnchor.constraint(equalToConstant: 14),
            
            requestMoreButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -17),
            requestMoreButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -12),
            requestMoreButton.widthAnchor.constraint(equalToConstant: 54),
            requestMoreButton.heightAnchor.constraint(equalToConstant: 13)
        ])
    }
    
    // MARK: - Actions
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
extension ContexMenuSettingsViewController: NSTableViewDelegate, NSTableViewDataSource {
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
