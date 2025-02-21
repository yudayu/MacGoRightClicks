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
    private func defaultMenuItems() -> [MenuItem] {
        return [
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_sendtodesktop")!, title: "发送快捷方式到桌面", isEnabled: true, actionType: .sendToDesktop, selectedOption: nil, type: .regular, dropdownOptions: nil),
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_airdrop")!, title: "隔空投送", isEnabled: true, actionType: .airdrop, selectedOption: nil, type: .regular, dropdownOptions: nil),
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_fileinformation")!, title: "文件信息", isEnabled: true, actionType: .fileInfo, selectedOption: nil, type: .regular, dropdownOptions: nil),
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_copyname")!, title: "拷贝文件（夹）名称", isEnabled: true, actionType: .copyName, selectedOption: nil, type: .regular, dropdownOptions: nil),
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_createanewfolderbyname")!, title: "根据文件名新建文件夹", isEnabled: true, actionType: .createFolder, selectedOption: nil, type: .regular, dropdownOptions: nil),
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_cut")!, title: "剪切", isEnabled: true, actionType: .cut, selectedOption: nil, type: .withDropdown, dropdownOptions: ["剪切时不隐藏选中的文件", "剪切时隐藏选中的文件"], dropdownSeletedIndex: 1),
            MenuItem(icon: NSImage(named: "拷贝文件夹路径")!, title: "拷贝文件（夹）路径", isEnabled: true, actionType: .copyPath, selectedOption: nil, type: .regular, dropdownOptions: nil),
            MenuItem(icon: NSImage(named: "添加到快速访问")!, title: "添加到快速访问", isEnabled: true, actionType: .addToQuickAccess, selectedOption: nil, type: .regular, dropdownOptions: nil),
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_del")!, title: "彻底删除", isEnabled: true, actionType: .delete, selectedOption: nil, type: .withDropdown, dropdownOptions: ["需要再次确认", "不需要再次确认"], dropdownSeletedIndex: 0),
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_Authorize")!, title: "授予选择的文件写入权限", isEnabled: true, actionType: .authorize, selectedOption: nil, type: .regular, dropdownOptions: nil),
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_show")!, title: "取消隐藏所有文件", isEnabled: true, actionType: .showHiddenFiles, selectedOption: nil, type: .regular, dropdownOptions: nil),
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_hide")!, title: "隐藏所有文件", isEnabled: true, actionType: .hideFiles, selectedOption: nil, type: .regular, dropdownOptions: nil),
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_enterterminal")!, title: "进入终端", isEnabled: true, actionType: .openTerminal, selectedOption: nil, type: .regular, dropdownOptions: nil),
            MenuItem(icon: NSImage(named: "heic")!, title: "转为jpg格式图片", isEnabled: true, actionType: .convertToJPG, selectedOption: nil, type: .regular, dropdownOptions: nil),
            MenuItem(icon: NSImage(named: "heic")!, title: "转为heic格式图片", isEnabled: true, actionType: .convertToHEIC, selectedOption: nil, type: .regular, dropdownOptions: nil),
            MenuItem(icon: NSImage(named: "heic")!, title: "转为png格式图片", isEnabled: true, actionType: .convertToPNG, selectedOption: nil, type: .regular, dropdownOptions: nil),
            MenuItem(icon: NSImage(named: "right_icon_convertformaticons")!, title: "转为icns格式", isEnabled: true, actionType: .convertToICNS, selectedOption: nil, type: .regular, dropdownOptions: nil),
            MenuItem(icon: NSImage(named: "right_icon_macicons")!, title: "转为Mac的图标集", isEnabled: true, actionType: .convertToMacIconSet, selectedOption: nil, type: .regular, dropdownOptions: nil),
            MenuItem(icon: NSImage(named: "转为 iOS的图标集")!, title: "转为iOS的图标集", isEnabled: true, actionType: .convertToIOSIconSet, selectedOption: nil, type: .regular, dropdownOptions: nil),
            MenuItem(icon: NSImage(named: "压缩为7z")!, title: "压缩为7z", isEnabled: true, actionType: .compressTo7z, selectedOption: nil, type: .regular, dropdownOptions: nil),
            MenuItem(icon: NSImage(named: "压缩为 zip")!, title: "压缩为zip", isEnabled: true, actionType: .compressToZip, selectedOption: nil, type: .regular, dropdownOptions: nil),
            MenuItem(icon: NSImage(named: "解压到当前文件夹")!, title: "解压到当前文件夹", isEnabled: true, actionType: .extract, selectedOption: nil, type: .regular, dropdownOptions: nil),
            MenuItem(icon: NSImage(named: "right_icon_Convertqr")!, title: "转成二维码", isEnabled: true, actionType: .convertToQR, selectedOption: nil, type: .regular, dropdownOptions: nil)
        ]
    }
    
    var menuItems: [MenuItem] = []
    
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
        let button = NSButton(checkboxWithTitle: "全部启用", target: self, action: #selector(toggleAll))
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
    
    private lazy var resetButton: NSButton = {
        let button = NSButton(title: "重置", target: self, action: #selector(resetButtonClicked))
        button.bezelStyle = .texturedRounded
        button.isBordered = true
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
        let attributedTitle = NSAttributedString(string: "重置", attributes: attributes)
        button.attributedTitle = attributedTitle
        
        return button
    }()
    
    private lazy var requestMoreButton: NSButton = {
        let button = NSButton(title: "申请其他功能", target: self, action: #selector(requestMoreButtonClicked))
        button.isBordered = false
        
        let font = NSFont.systemFont(ofSize: 10.8, weight: .light)
        let color = NSColor.black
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
        self.view = ContexMenuSettingsView(frame: NSRect(x: 0, y: 0, width: 412, height: 660))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        menuItems = loadMenuItems()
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
        
        let menuItem = menuItems[row]
        
        if menuItem.type == .regular {
            if let cell = tableView.makeView(withIdentifier: NSUserInterfaceItemIdentifier("MenuItemCell"), owner: self) as? MenuItemCell {
                menuItemCell = cell
            } else {
                menuItemCell = MenuItemCell(frame: .zero)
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
extension ContexMenuSettingsViewController: MenuItemCellDelegate {
    private func saveMenuItems() {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(menuItems)
            // 使用 App Group 的 UserDefaults
            if let sharedDefaults = UserDefaults(suiteName: "group.com.macgo.rightclicks") {
                sharedDefaults.set(data, forKey: UserDefaultsKeys.menuItems)
                sharedDefaults.synchronize() // 确保立即写入
            }
        } catch {
            print("保存菜单项失败: \(error)")
        }
    }
    
    private func loadMenuItems() -> [MenuItem] {
        // 使用 App Group 的 UserDefaults
        guard let sharedDefaults = UserDefaults(suiteName: "group.com.macgo.rightclicks"),
              let data = sharedDefaults.data(forKey: UserDefaultsKeys.menuItems) else {
            return defaultMenuItems()  // 返回默认菜单项
        }
        
        do {
            let decoder = JSONDecoder()
            return try decoder.decode([MenuItem].self, from: data)
        } catch {
            print("加载菜单项失败: \(error)")
            return defaultMenuItems()
        }
    }
    
    // 修改现有的 toggleAll 方法
    @objc private func toggleAll(_ sender: NSButton) {
        let isEnabled = sender.state == .on
        menuItems = menuItems.map { item in
            var newItem = item
            newItem.isEnabled = isEnabled
            return newItem
        }
        saveMenuItems()
        tableView.reloadData()
    }
    
    // 修改 MenuItemCellDelegate 方法
    func menuItemCell(_ cell: MenuItemCell, didChangeEnabled enabled: Bool) {
        let indexPath = tableView.row(for: cell)
        menuItems[indexPath].isEnabled = enabled
        saveMenuItems()
    }
    
    func menuItemCell(_ cell: MenuItemCell, didChangeDropdownSelect index: Int) {
        let indexPath = tableView.row(for: cell)
        if indexPath >= 0 {
            menuItems[indexPath].dropdownSeletedIndex = index
            saveMenuItems()
        }
    }
}
