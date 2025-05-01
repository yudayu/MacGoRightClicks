//
//  QuickAccessFoldersViewController.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//


import Cocoa

class QuickAccessFoldersViewController: NSViewController {
    
    private var quickAccessFoldersView: QuickAccessFoldersView {
        return view as! QuickAccessFoldersView
    }
    
    // MARK: 数据源
    var menuItems: [QuickAccessItem] = []
    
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
        
        // 启用拖拽功能
        table.registerForDraggedTypes([.string])
        table.draggingDestinationFeedbackStyle = .gap
        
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
        let button = NSButton(checkboxWithTitle: NSLocalizedString("全部启用", comment: "Enable quick access switch title"), target: self, action: #selector(toggleAll))
        button.setButtonType(.switch)
//        button.image = NSImage(named: "SwitchOff")
//        button.alternateImage = NSImage(named: "SwitchOn")
        button.state = .off
        button.font = .systemFont(ofSize: 12)
        button.contentTintColor = .black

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
        let button = NSButton(checkboxWithTitle: NSLocalizedString("显示图标", comment: "Show icon switch title"), target: self, action: #selector(toggleIcon))
        button.setButtonType(.switch)
//        button.image = NSImage(named: "SwitchOff")
//        button.alternateImage = NSImage(named: "SwitchOn")
        button.state = .off
        button.font = .systemFont(ofSize: 12)
        button.contentTintColor = .black

        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.firstLineHeadIndent = 6
        let attributes: [NSAttributedString.Key: Any] = [
            .paragraphStyle: paragraphStyle
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
        
        return button
    }()
    
    private lazy var addFolderButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("添加目标文件夹", comment: "Add target folder button title"), target: self, action: #selector(addFolderClicked))
        button.image = NSImage(named: "AddIcon")
        button.imagePosition = .imageLeft

        button.isBordered = false
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor(red: 0, green: 0.478, blue: 1, alpha: 1).cgColor
        button.layer?.cornerRadius = 4
        button.contentTintColor = .white
        button.font = .systemFont(ofSize: 10)
        
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center
        let attributes: [NSAttributedString.Key: Any] = [
            .paragraphStyle: paragraphStyle
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
        
        return button
    }()
    
    private lazy var addWebButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("添加目标网页", comment: "Add target webpage button title"), target: self, action: #selector(addWebButtonClicked))
        button.image = NSImage(named: "AddIcon")
        button.imagePosition = .imageLeft
//        button.bezelStyle = .texturedRounded
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor(red: 0, green: 0.478, blue: 1, alpha: 1).cgColor
        button.layer?.cornerRadius = 4
        button.font = .systemFont(ofSize: 10)
        button.contentTintColor = .white
        
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center
//        let font = NSFont.systemFont(ofSize: 10)
//        let color = NSColor.white
        let attributes: [NSAttributedString.Key: Any] = [
//            .font: font,
//            .foregroundColor: color,
            .paragraphStyle: paragraphStyle
        ]
        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
        button.attributedTitle = attributedTitle
        
        return button
    }()
    
    private lazy var resetButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("重置", comment: "Reset button title"), target: self, action: #selector(resetButtonClicked))
        //button.bezelStyle = .texturedRounded
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor(red: 0, green: 0.478, blue: 1, alpha: 1).cgColor
        button.layer?.cornerRadius = 4
        button.font = .systemFont(ofSize: 10)
        button.contentTintColor = .white
                
        return button
    }()
    
    private lazy var deleteButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("删除", comment: "Delete button title"), target: self, action: #selector(deleteButtonClicked))
        button.image = NSImage(named: "DeleteIcon")
        button.imagePosition = .imageRight
        //button.bezelStyle = .texturedRounded
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor(red: 0, green: 0.478, blue: 1, alpha: 1).cgColor
        button.layer?.cornerRadius = 4
        button.font = .systemFont(ofSize: 10)
        button.contentTintColor = .white
        
        return button
    }()
    

    
    override func loadView() {
        self.view = QuickAccessFoldersView(frame: NSRect(x: 0, y: 0, width: 558, height: 660))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        menuItems = ContexMenuItems.loadQuickAccessItems()
        setupUI()
        
        // 初始化按钮状态
        updateDeleteButtonState()
        updateResetButtonState()
    }
    
    // MARK: - UI Setup
    private func setupUI() {
        // 添加子视图
        view.addSubview(enableSwitch)
        view.addSubview(showIconSwitch)
        view.addSubview(scrollView)
        view.addSubview(addFolderButton)
        view.addSubview(addWebButton)
        view.addSubview(resetButton)
        view.addSubview(deleteButton)
        
        enableSwitch.state = .off
        showIconSwitch.state = .off
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            enableSwitch.state = (sharedDefaults.bool(forKey: UserDefaultsKeys.quickAccessEnable)) == true ? .on : .off
            showIconSwitch.state = (sharedDefaults.bool(forKey: UserDefaultsKeys.quickAccessIconEnable)) == true ? .on : .off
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
        addFolderButton.translatesAutoresizingMaskIntoConstraints = false
        addWebButton.translatesAutoresizingMaskIntoConstraints = false
        resetButton.translatesAutoresizingMaskIntoConstraints = false
        deleteButton.translatesAutoresizingMaskIntoConstraints = false
        
        deleteButton.sizeToFit()
        let naturalDeleteButtonWidth =  deleteButton.frame.width
        
        resetButton.sizeToFit()
        let naturalResetButtonWidth =  resetButton.frame.width
        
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
            
            addFolderButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 27),
            addFolderButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -15),
            addFolderButton.widthAnchor.constraint(equalToConstant: 90),
            addFolderButton.heightAnchor.constraint(equalToConstant: 22),
            
            addWebButton.leadingAnchor.constraint(equalTo: addFolderButton.trailingAnchor, constant: 12),
            addWebButton.centerYAnchor.constraint(equalTo:addFolderButton.centerYAnchor, constant: 0),
            addWebButton.widthAnchor.constraint(equalToConstant: 90),
            addWebButton.heightAnchor.constraint(equalToConstant: 22),
            
            resetButton.trailingAnchor.constraint(equalTo: deleteButton.leadingAnchor, constant: -10),
            resetButton.centerYAnchor.constraint(equalTo:addFolderButton.centerYAnchor, constant: 0),
            resetButton.widthAnchor.constraint(equalToConstant: naturalResetButtonWidth + 20),
            resetButton.heightAnchor.constraint(equalToConstant: 22),
            
            deleteButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -27),
            deleteButton.centerYAnchor.constraint(equalTo:addFolderButton.centerYAnchor, constant: 0),
            deleteButton.widthAnchor.constraint(equalToConstant: naturalDeleteButtonWidth + 20),
            deleteButton.heightAnchor.constraint(equalToConstant: 22),
        ])
    }
    
    @objc private func addFolderClicked() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.directoryURL = FileManager.default.homeDirectoryForCurrentUser // 默认路径为当前用户的home目录
        
        panel.begin { [weak self] response in
            guard response == .OK, let folderURL = panel.url else { return }
            
            // 获取选择的文件夹路径
            let folderPath = folderURL.path
            print("选择的文件夹路径: \(folderPath)")
            
            // 获取文件夹图标
            let folderIcon = NSWorkspace.shared.icon(forFile: folderPath)
            
            // 获取文件夹的本地化名称
            let folderName = folderURL.lastPathComponent
            print("选择的文件夹名称: \(folderName)")
            
            var localizedName: String?
            do {
                let resourceValues = try folderURL.resourceValues(forKeys: [.localizedNameKey])
                localizedName = resourceValues.localizedName
            } catch {
                print("Error: \(error)")
            }
            if let localizedName = localizedName {
                print("localizedName: \(localizedName)")
            }
            
            
            // 这里可以将选择的文件夹路径、图标和名称进行处理
            print("选择的文件夹图标: \(folderIcon)")
            
            if let self = self {
                let newItem = QuickAccessItem(path: folderPath)
                
                // 找到第一个类型为 .webLink 的项的索引
                if let webLinkIndex = self.menuItems.firstIndex(where: { $0.type == .webLink }) {
                    // 在该索引之前插入 newItem
                    self.menuItems.insert(newItem, at: webLinkIndex)
                } else {
                    // 如果没有找到 .webLink 类型的项，则直接添加到末尾
                    self.menuItems.append(newItem)
                }
                
                ContexMenuItems.saveQuickAccessItems(self.menuItems)
                self.tableView.reloadData()
                self.updateResetButtonState()
            }
        }
    }
    
    @objc private func toggleAll(_ sender: NSButton) {
        let isEnabled = sender.state == .on
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(isEnabled, forKey: UserDefaultsKeys.quickAccessEnable)
            
            updateResetButtonState()
        }
        
    }
    
    @objc private func toggleIcon(_ sender: NSButton) {
        let isEnabled = sender.state == .on
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(isEnabled, forKey: UserDefaultsKeys.quickAccessIconEnable)
            
            updateResetButtonState()
        }
    }
    
    @objc private func addWebButtonClicked() {
        let panel = WebLinkPanel()
    
        panel.center()
        
        panel.begin { [weak self] response, url, name in
            if response == .OK {
                let newItem = QuickAccessItem(
                    icon: "",
                    title: name,
                    path: url,
                    type: .webLink
                )
                if let self = self {
                    self.menuItems.append(newItem)
                    ContexMenuItems.saveQuickAccessItems(menuItems)
                    self.tableView.reloadData()
                    self.updateResetButtonState()
                }
            }
            NSApp.stopModal()
        }
        
        updateResetButtonState()
    }
    
    @objc private func deleteButtonClicked() {
        let selectedRow = tableView.selectedRow
        guard selectedRow >= 0 else { return }
        
        // 创建确认对话框
        let alert = NSAlert()
        alert.messageText = NSLocalizedString("确认删除", comment: "Delete confirmation title")
        alert.informativeText = NSLocalizedString("您确定要删除这个项目吗？", comment: "Delete confirmation message")
        alert.alertStyle = .warning
        alert.addButton(withTitle: NSLocalizedString("删除", comment: "Delete button"))
        alert.addButton(withTitle: NSLocalizedString("取消", comment: "Cancel button"))
        
        // 显示对话框并处理响应
        alert.beginSheetModal(for: self.view.window!) { response in
            if response == .alertFirstButtonReturn {
                // 用户确认删除
                self.menuItems.remove(at: selectedRow)
                ContexMenuItems.saveQuickAccessItems(self.menuItems)
                
                // 刷新表格
                self.tableView.removeRows(at: IndexSet(integer: selectedRow), withAnimation: .slideUp)
                self.updateDeleteButtonState()
                self.updateResetButtonState()
            }
            // 如果用户点击取消，则不执行任何操作
        }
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
                self.menuItems = ContexMenuItems.defaultQuickAccessItems()
                ContexMenuItems.saveQuickAccessItems(self.menuItems)
                if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                    sharedDefaults.set(true, forKey: UserDefaultsKeys.quickAccessEnable)
                    sharedDefaults.set(true, forKey: UserDefaultsKeys.quickAccessIconEnable)
                }
                self.tableView.reloadData()
                if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                    self.enableSwitch.state = (sharedDefaults.bool(forKey: UserDefaultsKeys.quickAccessEnable)) == true ? .on : .off
                    self.showIconSwitch.state = (sharedDefaults.bool(forKey: UserDefaultsKeys.quickAccessIconEnable)) == true ? .on : .off
                }
                self.updateDeleteButtonState()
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
    
    private func updateResetButtonState() {
        // 获取默认配置
        let defaultItems = ContexMenuItems.defaultQuickAccessItems()
        
        // 比较当前配置与默认配置是否相同
        let isEqual = menuItems.count == defaultItems.count && enableSwitch.state == .on && showIconSwitch.state == .on &&
                      zip(menuItems, defaultItems).allSatisfy { currentItem, defaultItem in
                          return currentItem.title == defaultItem.title &&
                                 currentItem.path == defaultItem.path &&
                                 currentItem.type == defaultItem.type
                      }
        
        // 只有当配置不同时，重置按钮才可用
        resetButton.isEnabled = !isEqual
    }
    
    private func updateDeleteButtonState() {
        // 根据是否有选中行来设置删除按钮的可用状态
        let selectedRow = tableView.selectedRow
        deleteButton.isEnabled = selectedRow >= 0
    }
    
    deinit {
        print("deinit QuickAccessFoldersViewController")
    }
}

// MARK: - NSTableViewDelegate & NSTableViewDataSource
extension QuickAccessFoldersViewController: NSTableViewDelegate, NSTableViewDataSource {
    func numberOfRows(in tableView: NSTableView) -> Int {
        return menuItems.count
    }
    
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        
        var menuItemCell: QuickAccessCell?
        
        if let cell = tableView.makeView(withIdentifier: NSUserInterfaceItemIdentifier("QuickAccessCell"), owner: self) as? QuickAccessCell {
            menuItemCell = cell
        } else {
            menuItemCell = QuickAccessCell(frame: .zero)
        }
        
        let item = menuItems[row]
        menuItemCell!.configure(item)
        return menuItemCell!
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
    
    // 处理拖拽源
    func tableView(_ tableView: NSTableView, pasteboardWriterForRow row: Int) -> NSPasteboardWriting? {
        let item = String(row)
        let pasteboardItem = NSPasteboardItem()
        pasteboardItem.setString(item, forType: .string)
        return pasteboardItem
    }
    
    // 验证拖拽操作
    func tableView(_ tableView: NSTableView, validateDrop info: NSDraggingInfo, proposedRow row: Int, proposedDropOperation dropOperation: NSTableView.DropOperation) -> NSDragOperation {
        tableView.setDropRow(row, dropOperation: .above)
        return .move
    }
    
    // 处理拖拽结果
    func tableView(_ tableView: NSTableView, acceptDrop info: NSDraggingInfo, row: Int, dropOperation: NSTableView.DropOperation) -> Bool {
        guard let item = info.draggingPasteboard.string(forType: .string),
              let sourceRow = Int(item) else { return false }
        
        let targetRow = row > sourceRow ? row - 1 : row
        
        // 更新数据源
        let movedItem = menuItems.remove(at: sourceRow)
        menuItems.insert(movedItem, at: targetRow)
        
        // 更新表格视图
        tableView.beginUpdates()
        tableView.moveRow(at: sourceRow, to: targetRow)
        tableView.endUpdates()
        
        // 保存更新后的顺序
        ContexMenuItems.saveQuickAccessItems(menuItems)
        
        return true
    }
    
    func tableViewSelectionDidChange(_ notification: Notification) {
        updateDeleteButtonState()
    }
}

