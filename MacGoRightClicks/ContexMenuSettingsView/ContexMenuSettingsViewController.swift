//
//  ContexMenuSettingsViewController.swift
//  MacGo右键
//
//  Created by Yu Dayu on 2025/2/14.
//

import Cocoa
import FinderSync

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
//        button.image = NSImage(named: "SwitchOff")
//        button.alternateImage = NSImage(named: "SwitchOn")
        button.state = .off
        button.font = .systemFont(ofSize: 12)
//        button.contentTintColor = .black

        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.firstLineHeadIndent = 6
        
        let attributes: [NSAttributedString.Key: Any] = [
            .paragraphStyle: paragraphStyle
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
        
        return button
    }()
    
    private lazy var showIconSwitch: NSButton = {
        let button = NSButton(checkboxWithTitle: NSLocalizedString("显示图标", comment: "Show icon switch title"), target: self, action: #selector(showIcon))
        button.setButtonType(.switch)
//        button.image = NSImage(named: "SwitchOff")
//        button.alternateImage = NSImage(named: "SwitchOn")
        button.state = .off
        button.imagePosition = .imageLeft
        button.font = .systemFont(ofSize: 12)
//        button.contentTintColor = .black
        
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.firstLineHeadIndent = 6
        
        let attributes: [NSAttributedString.Key: Any] = [
            .paragraphStyle: paragraphStyle
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
        
        return button
    }()
    
    private lazy var resetButton: NSButton = {
        let button = AccentColorButton(title: NSLocalizedString("重置", comment: "Reset button title"), target: self, action: #selector(resetButtonClicked))
        
        button.bezelStyle = .regularSquare
        button.contentTintColor = .white
        button.font = NSFont.systemFont(ofSize: 10)
        button.layer?.masksToBounds = true
        button.isBordered = false
        
        button.wantsLayer = true
        button.layer?.masksToBounds = true
        button.layer?.cornerRadius = 4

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
    
    override func viewDidAppear() {
        AppDelegate().showFinderSyncUnresponsiveAlert()
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        menuItems = ContexMenuItems.loadMenuItems()
        setupUI()
        
        // 初始化重置按钮状态
        updateResetButtonState()
    }
    
    // MARK: - UI Setup
    private func setupUI() {
        // 添加子视图
        view.addSubview(enableSwitch)
        view.addSubview(showIconSwitch)
        view.addSubview(scrollView)
        view.addSubview(resetButton)
        view.addSubview(requestMoreButton)
        
        //屏蔽这项功能
        requestMoreButton.isHidden = true
        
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
        
        let line2 = NSView(frame: NSRect(x: 7, y: 48, width: 412-14, height: 1))
        line2.wantsLayer = true
        line2.layer?.backgroundColor = NSColor(red: 0, green: 0, blue: 0, alpha: 0.15).cgColor
        view.addSubview(line2)
        
        setupConstraints()
    }
    
    private func setupConstraints() {
        enableSwitch.translatesAutoresizingMaskIntoConstraints = false
        showIconSwitch.translatesAutoresizingMaskIntoConstraints = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        resetButton.translatesAutoresizingMaskIntoConstraints = false
        requestMoreButton.translatesAutoresizingMaskIntoConstraints = false
        
//        resetButton.sizeToFit()
//        let naturalWidth = resetButton.frame.width
        
        NSLayoutConstraint.activate([
            enableSwitch.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 28),
            enableSwitch.topAnchor.constraint(equalTo: view.topAnchor, constant: 23),
            enableSwitch.widthAnchor.constraint(equalToConstant: 110),
            enableSwitch.heightAnchor.constraint(equalToConstant: 16),
            
            showIconSwitch.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 139),
            showIconSwitch.topAnchor.constraint(equalTo: view.topAnchor, constant: 23),
            showIconSwitch.widthAnchor.constraint(equalToConstant: 110),
            showIconSwitch.heightAnchor.constraint(equalToConstant: 16),
            
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 7),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -7),
            scrollView.topAnchor.constraint(equalTo: view.topAnchor, constant: 50),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -48),
            //scrollView.widthAnchor.constraint(equalTo: view.widthAnchor),
            
            resetButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 27),
            resetButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -15),
            resetButton.heightAnchor.constraint(equalToConstant: 22),
            //resetButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 50),
//            resetButton.widthAnchor.constraint(equalToConstant: naturalWidth + 20),
            
            requestMoreButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -27),
            requestMoreButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -8),
//            requestMoreButton.widthAnchor.constraint(equalToConstant: 65),
            requestMoreButton.heightAnchor.constraint(equalToConstant: 18)
        ])
    }
    
    @objc private func resetButtonClicked() {
        // 创建确认对话框
        let alert = NSAlert()
        alert.messageText = NSLocalizedString("确认重置", comment: "Reset confirmation title")
        alert.informativeText = NSLocalizedString("您确定要将所有配置恢复成初始状态吗？", comment: "Reset confirmation message")
        alert.alertStyle = .warning
        alert.addButton(withTitle: NSLocalizedString("重置", comment: "Reset button"))
        alert.addButton(withTitle: NSLocalizedString("取消", comment: "Cancel button"))
        
        // 显示对话框并处理响应
        alert.beginSheetModal(for: self.view.window!) { response in
            if response == .alertFirstButtonReturn {
                // 用户确认重置
                ContexMenuItems.resetContextMenu()
                self.menuItems = ContexMenuItems.loadMenuItems()
                self.tableView.reloadData()
                if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                    self.showIconSwitch.state =  (sharedDefaults.bool(forKey: UserDefaultsKeys.menuItemIconEnable)) == true ? .on : .off
                }
                self.enableSwitch.state = .on
                
                self.updateResetButtonState()
                
                // 显示成功提示
                let successAlert = NSAlert()
                successAlert.messageText = NSLocalizedString("重置成功", comment: "Reset success title")
                successAlert.informativeText = NSLocalizedString("已将所有配置恢复成初始状态。", comment: "Reset success message")
                successAlert.alertStyle = .informational
                successAlert.addButton(withTitle: NSLocalizedString("确定", comment: "OK button"))
                successAlert.beginSheetModal(for: self.view.window!, completionHandler: nil)
            }
            // 如果用户点击取消，则不执行任何操作
        }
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
        } else if menuItem.type == .withDropdown {
            if let cell = tableView.makeView(withIdentifier: NSUserInterfaceItemIdentifier("MenuItemDropdownCell"), owner: self) as? MenuItemDropdownCell {
                menuItemCell = cell
            } else {
                menuItemCell = MenuItemDropdownCell(frame: .zero)
            }
        } else {
            if let cell = tableView.makeView(withIdentifier: NSUserInterfaceItemIdentifier("MenuItemRadioButtonCell"), owner: self) as? MenuItemRadioButtonsCell {
                menuItemCell = cell
            } else {
                menuItemCell = MenuItemRadioButtonsCell(frame: .zero)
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
        
        // 对于带有单选按钮的单元格，需要计算文本高度
        if item.type == .withRadioButtons {
            // 获取文本内容
            let text = NSLocalizedString(item.title, comment: item.comment)
            
            // 创建属性字符串来计算高度
            let font = NSFont.systemFont(ofSize: 12)
            let attributes: [NSAttributedString.Key: Any] = [.font: font]
            let attributedString = NSAttributedString(string: text, attributes: attributes)
            
            // 计算文本在限定宽度内的高度
            let textRect = attributedString.boundingRect(
                with: NSSize(width: 100, height: CGFloat.greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin]
            )
            
            // 文本高度加上上下边距，确保有足够的空间
            let textHeight = textRect.height
            let minHeight: CGFloat = 30 // 最小高度
            
            // 返回计算出的高度，但不小于最小高度
            return max(textHeight + 16, minHeight)
        } else {
            // 其他类型的单元格使用固定高度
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
        
        // 更新重置按钮状态
        updateResetButtonState()
    }
    
    @objc private func showIcon(_ sender: NSButton) {
        let isEnabled = sender.state == .on
        if let  sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(isEnabled, forKey: UserDefaultsKeys.menuItemIconEnable)
        }
        updateResetButtonState()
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
        
        // 更新重置按钮状态
        updateResetButtonState()
    }
    
    func menuItemCell(_ cell: MenuItemCell, didChangeDropdownSelect index: Int) {
        let indexPath = tableView.row(for: cell)
        if indexPath >= 0 {
                            menuItems[indexPath].dropdownSelectedIndex = index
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
            
            // 更新重置按钮状态
            updateResetButtonState()
        }
    }
    
    //MARK: - 更新按钮可点击状态
    private func updateResetButtonState() {
        // 获取默认配置
//        let defaultItems = ContexMenuItems.loadMenuItems()
        
        // 比较当前配置与默认配置是否相同
        let isEqual = showIconSwitch.state == .on && enableSwitch.state == .on
//                      zip(menuItems, defaultItems).allSatisfy { currentItem, defaultItem in
//                          return currentItem.isEnabled == defaultItem.isEnabled &&
//                          currentItem.type == defaultItem.type && showIconSwitch.state != .on &&
//                          enableSwitch.state != .on
//                      }
        
        // 只有当配置不同时，重置按钮才可用
        resetButton.isEnabled = !isEqual
    }
}

extension ContexMenuSettingsViewController: MenuItemButtonCellDelegate {
    func menuItemButtonCellButtonClicked(_ cell: MenuItemCell) {
        let panel = FileSelectionPanel()
        panel.center()
        panel.begin { (response: NSApplication.ModalResponse, recordPath: String, screenPath: String) in
            if response == .OK {
                if let  sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                    sharedDefaults.set(screenPath, forKey: UserDefaultsKeys.screencapturePath)
                    sharedDefaults.set(recordPath, forKey: UserDefaultsKeys.screenRecordingPath)
                }
            }
        }
    }
}

