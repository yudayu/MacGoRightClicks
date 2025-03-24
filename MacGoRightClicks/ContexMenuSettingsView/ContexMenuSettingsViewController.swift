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
    var menuItems: [MenuItem] = []
    
    // MARK: - UI Elements
    private lazy var tableView: NSTableView = {
        let table = NSTableView()
        table.backgroundColor = .clear
        table.headerView = nil
        table.selectionHighlightStyle = .none
        table.rowHeight = 30
        
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("MenuItemColumn"))
        column.width = 252
        table.addTableColumn(column)
        
        table.delegate = self
        table.dataSource = self
        table.usesAlternatingRowBackgroundColors = false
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
        let button = NSButton(checkboxWithTitle: NSLocalizedString("全部启用", comment: "Enable all switch title"), target: self, action: #selector(toggleAll))
        button.setButtonType(.switch)
        button.image = NSImage(named: "SwitchOff")
        button.alternateImage = NSImage(named: "SwitchOn")
        button.state = .off
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .right
        let font = NSFont.systemFont(ofSize: 12)
        let color = NSColor.black
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            //.paragraphStyle: paragraphStyle
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
        
        return button
    }()
    
    private lazy var showIconSwitch: NSButton = {
        let button = NSButton(checkboxWithTitle: NSLocalizedString("显示图标", comment: "Show icon switch title"), target: self, action: #selector(showIcon))
        button.setButtonType(.switch)
        button.image = NSImage(named: "SwitchOff")
        button.alternateImage = NSImage(named: "SwitchOn")
        button.state = .off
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
    
    private lazy var resetButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("重置", comment: "Reset button title"), target: self, action: #selector(resetButtonClicked))
        button.bezelStyle = .texturedRounded
        button.isBordered = true
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor(red: 0.399, green: 0.399, blue: 0.399, alpha: 1.0).cgColor
        button.layer?.cornerRadius = 4
        
        button.contentTintColor = .white
        button.font = NSFont.systemFont(ofSize: 10)
        
//        let paragraphStyle = NSMutableParagraphStyle()
//        paragraphStyle.alignment = .right
//        let font = NSFont.systemFont(ofSize: 10)
//        let color = NSColor.white
//        let attributes: [NSAttributedString.Key: Any] = [
//            .font: font,
//            .foregroundColor: color,
//        ]
//        let attributedTitle = NSAttributedString(string: NSLocalizedString("重置", comment: "Reset button title"), attributes: attributes)
//        button.attributedTitle = attributedTitle
        
        return button
    }()
    
    private lazy var requestMoreButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("申请其他功能", comment: "Request more features button title"), target: self, action: #selector(requestMoreButtonClicked))
        button.isBordered = false
        
        let font = NSFont.systemFont(ofSize: 10.8, weight: .light)
        let color = NSColor.black
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .underlineStyle: NSUnderlineStyle.single.rawValue,
            .baselineOffset: 4
        ]
        let attributedTitle = NSAttributedString(string: NSLocalizedString("申请其他功能", comment: "Request more features button title"), attributes: attributes)
        button.attributedTitle = attributedTitle
        
        return button
    }()
    
    // MARK: - Lifecycle
    override func loadView() {
        self.view = ContexMenuSettingsView(frame: NSRect(x: 0, y: 0, width: 412, height: 660))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        menuItems = ContexMenuItems.loadMenuItems()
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
        
        let allEnabled = menuItems.allSatisfy { $0.isEnabled }
        enableSwitch.state = allEnabled ? .on : .off
        
        showIconSwitch.state = .off
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            showIconSwitch.state =  (sharedDefaults.bool(forKey: UserDefaultsKeys.menuItemIconEnable)) == true ? .on : .off
        }
        
        let line = NSView(frame: NSRect(x: 7, y: 613, width: 412-14, height: 1))
        line.wantsLayer = true
        line.layer?.backgroundColor = NSColor(red: 0.255, green: 0.255, blue: 0.255, alpha: 0.15).cgColor
        view.addSubview(line)
        
        let line2 = NSView(frame: NSRect(x: 7, y: 39, width: 412-14, height: 1))
        line2.wantsLayer = true
        line2.layer?.backgroundColor = NSColor(red: 0.255, green: 0.255, blue: 0.255, alpha: 0.15).cgColor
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
            enableSwitch.topAnchor.constraint(equalTo: view.topAnchor, constant: 23),
            enableSwitch.widthAnchor.constraint(equalToConstant: 70),
            enableSwitch.heightAnchor.constraint(equalToConstant: 16),
            
            showIconSwitch.leadingAnchor.constraint(equalTo: enableSwitch.trailingAnchor, constant: 42),
            showIconSwitch.topAnchor.constraint(equalTo: view.topAnchor, constant: 23),
            showIconSwitch.widthAnchor.constraint(equalToConstant: 70),
            showIconSwitch.heightAnchor.constraint(equalToConstant: 16),
            
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 7),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -7),
            scrollView.topAnchor.constraint(equalTo: view.topAnchor, constant: 50),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -39),
            //scrollView.widthAnchor.constraint(equalTo: view.widthAnchor),
            
            resetButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 27),
            resetButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -15),
            resetButton.widthAnchor.constraint(equalToConstant: 40),
            resetButton.heightAnchor.constraint(equalToConstant: 16),
            
            requestMoreButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -27),
            requestMoreButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -8),
            requestMoreButton.widthAnchor.constraint(equalToConstant: 65),
            requestMoreButton.heightAnchor.constraint(equalToConstant: 18)
        ])
    }
    
    @objc private func resetButtonClicked() {
        ContexMenuItems.createDefaultMenuItems()
        menuItems = ContexMenuItems.loadMenuItems()
        tableView.reloadData()
    }
    
    @objc private func requestMoreButtonClicked() {
        // 处理申请其他功能按钮点击事件
    }
    
    deinit {
        print("deinit ContexMenuSettingsViewController")
    }
}

// MARK: - NSTableViewDelegate & NSTableViewDataSource
extension ContexMenuSettingsViewController: NSTableViewDelegate, NSTableViewDataSource {
    func numberOfRows(in tableView: NSTableView) -> Int {
        return menuItems.count
    }
    
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        var menuItemCell: MenuItemCell?
        
        let menuItem = menuItems[row]
        
        if menuItem.type == .regular || menuItem.type == .withSubMenu {
            if let cell = tableView.makeView(withIdentifier: NSUserInterfaceItemIdentifier("MenuItemCell"), owner: self) as? MenuItemCell {
                menuItemCell = cell
            } else {
                menuItemCell = MenuItemCell(frame: .zero)
            }
        } else if menuItem.type == .withButton {
            if let cell = tableView.makeView(withIdentifier: NSUserInterfaceItemIdentifier("MenuItemButtonCell"), owner: self) as? MenuItemButtonCell {
                cell.delegate_ = self
                menuItemCell = cell
            } else {
                let cell  = MenuItemButtonCell(frame: .zero)
                cell.delegate_ = self
                menuItemCell = cell
            }
        } else {
            if let cell = tableView.makeView(withIdentifier: NSUserInterfaceItemIdentifier("MenuItemDropdownCell"), owner: self) as? MenuItemDropdownCell {
                menuItemCell = cell
            } else {
                menuItemCell = MenuItemDropdownCell(frame: .zero)
            }
        }
        
        
        menuItemCell!.delegate = self
        let item = menuItems[row]
        menuItemCell!.configure(item)
        return menuItemCell!
    }
    
    func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> CGFloat {
        // 根据行索引返回不同的高度
        let item = menuItems[row]
        if item.type == .regular{
            return 30
        } else {
            return 30
        }
    }
    
    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        let rowView = CustomRowView()
        rowView.row = row 
        return rowView
    }
}

class CustomRowView: NSTableRowView {
    var row: Int = 0
    
    override var isSelected: Bool {
        didSet {
            self.needsDisplay = true // 触发重绘
        }
    }
    
    override func drawBackground(in dirtyRect: NSRect) {
        if self.isSelected {
            NSColor.selectedControlColor.setFill()
        } else if self.row % 2 == 0 {
            NSColor.systemGray.withAlphaComponent(0.1).setFill() // 设定偶数行颜色
        } else {
            NSColor.clear.setFill() // 设定奇数行颜色
        }
        dirtyRect.fill()
    }
}

// 在 ContexMenuSettingsViewController 中添加持久化相关方法
extension ContexMenuSettingsViewController: MenuItemCellDelegate { //MenuItemButtonCellDelegate

    
    
    @objc private func toggleAll(_ sender: NSButton) {
        let isEnabled = sender.state == .on
        menuItems = menuItems.map { item in
            var newItem = item
            newItem.isEnabled = isEnabled
            return newItem
        }
        ContexMenuItems.saveMenuItems(menuItems)
        tableView.reloadData()
    }
    
    @objc private func showIcon(_ sender: NSButton) {
        let isEnabled = sender.state == .on
        if let  sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(isEnabled, forKey: UserDefaultsKeys.menuItemIconEnable)
        }
    }
    
    
    func menuItemCell(_ cell: MenuItemCell, didChangeEnabled enabled: Bool) {
        let indexPath = tableView.row(for: cell)
        menuItems[indexPath].isEnabled = enabled
        ContexMenuItems.saveMenuItems(menuItems)
    
        // 更新"全部启用"按钮状态
        if !enabled {
            // 如果有任何一项被禁用，"全部启用"按钮就设置为off
            enableSwitch.state = .off
        } else {
            // 检查是否所有项目都已启用
            let allEnabled = menuItems.allSatisfy { $0.isEnabled }
            enableSwitch.state = allEnabled ? .on : .off
        }
    }
    
    func menuItemCell(_ cell: MenuItemCell, didChangeDropdownSelect index: Int) {
        let indexPath = tableView.row(for: cell)
        if indexPath >= 0 {
            menuItems[indexPath].dropdownSeletedIndex = index
            ContexMenuItems.saveMenuItems(menuItems)
            let menuItem = menuItems[indexPath]
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                if menuItem.actionType == .cut {
                    sharedDefaults.set(index, forKey: UserDefaultsKeys.cutOption)
                    sharedDefaults.synchronize()
                } else if  menuItem.actionType == .delete {
                    sharedDefaults.set(index, forKey: UserDefaultsKeys.deleteOption)
                    sharedDefaults.synchronize()
                }
            }
        }
    }
}

extension ContexMenuSettingsViewController: MenuItemButtonCellDelegate {
    func menuItemButtonCellButtonClicked(_ cell: MenuItemCell) {
        let panel = FileSelectionPanel()
        panel.center()
        panel.begin { [weak self] (response: NSApplication.ModalResponse, recordPath: String, screenPath: String) in
            if response == .OK {
                if let  sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                    sharedDefaults.set(screenPath, forKey: UserDefaultsKeys.screencapturePath)
                    sharedDefaults.set(recordPath, forKey: UserDefaultsKeys.screenRecordingPath)
                }
            }
        }
    }
}
