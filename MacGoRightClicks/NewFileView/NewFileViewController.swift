//
//  NewFileViewController.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//


import Cocoa

class NewFileViewController: NSViewController {
    private var newFileView: NewFileView {
        return view as! NewFileView
    }
    
    // MARK: 数据源
    var menuItems: [NewFileItem] = []
    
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
        let button = NSButton(checkboxWithTitle: NSLocalizedString("全部启用", comment: "Enable all switch title"), target: self, action: #selector(toggleAll))
        button.setButtonType(.switch)
        button.image = NSImage(named: "SwitchOff")
        button.alternateImage = NSImage(named: "SwitchOn")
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
        button.image = NSImage(named: "SwitchOff")
        button.alternateImage = NSImage(named: "SwitchOn")
        button.state = .on
        button.imagePosition = .imageLeft
        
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
    
    private lazy var autoOpenSwitch: NSButton = {
        let button = NSButton(checkboxWithTitle: NSLocalizedString("新建文件后自动打开", comment: "Auto open new file switch title"), target: self, action: #selector(toggleAutoOpen))
        button.setButtonType(.switch)
        button.image = NSImage(named: "SwitchOff")
        button.alternateImage = NSImage(named: "SwitchOn")
        
        button.imagePosition = .imageLeft
        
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
    
    private lazy var addFileButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("添加文件模版", comment: "Add file template button title"), target: self, action: #selector(newButtonClicked))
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
        let attributedTitle = NSAttributedString(string: NSLocalizedString("添加文件模版", comment: "Add file template button title"), attributes: attributes)
        button.attributedTitle = attributedTitle
        
        return button
    }()
    
    private lazy var resetButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("重置", comment: "Reset button title"), target: self, action: #selector(resetButtonClicked))
        //button.bezelStyle = .texturedRounded
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor(red: 0.399, green: 0.399, blue: 0.399, alpha: 1.0).cgColor
        button.layer?.cornerRadius = 4
        button.contentTintColor = .white
        button.font = .systemFont(ofSize: 10)
        return button
    }()
    
    private lazy var deleteButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("移除", comment: "Remove button title"), target: self, action: #selector(deleteButtonClicked))
        button.image = NSImage(named: "DeleteIcon")
        button.imagePosition = .imageRight
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor(red: 0.399, green: 0.399, blue: 0.399, alpha: 1.0).cgColor
        button.layer?.cornerRadius = 4
        button.contentTintColor = .white
        button.font = .systemFont(ofSize: 10)

        return button
    }()
    

    
    override func loadView() {
        self.view = QuickAccessFoldersView(frame: NSRect(x: 0, y: 0, width: 558, height: 660))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        menuItems = ContexMenuItems.loadNewFileItems()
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
        view.addSubview(autoOpenSwitch)
        view.addSubview(scrollView)
        view.addSubview(addFileButton)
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
        
        enableSwitch.state = menuItems.allSatisfy { $0.isEnabled} ? .on : .off
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            autoOpenSwitch.state = sharedDefaults.bool( forKey: UserDefaultsKeys.newFileAutoOpenEnable) == true ? .on : .off
        }
        
        
        setupConstraints()
    }
    
    private func setupConstraints() {
        enableSwitch.translatesAutoresizingMaskIntoConstraints = false
        showIconSwitch.translatesAutoresizingMaskIntoConstraints = false
        autoOpenSwitch.translatesAutoresizingMaskIntoConstraints = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        addFileButton.translatesAutoresizingMaskIntoConstraints = false
        resetButton.translatesAutoresizingMaskIntoConstraints = false
        deleteButton.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            enableSwitch.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 28),
            enableSwitch.topAnchor.constraint(equalTo: view.topAnchor, constant: 23),
            enableSwitch.widthAnchor.constraint(equalToConstant: 110),
            enableSwitch.heightAnchor.constraint(equalToConstant: 16),
            
            showIconSwitch.leadingAnchor.constraint(equalTo: view.trailingAnchor, constant: 139),
            showIconSwitch.topAnchor.constraint(equalTo: view.topAnchor, constant: 23),
            showIconSwitch.widthAnchor.constraint(equalToConstant: 110),
            showIconSwitch.heightAnchor.constraint(equalToConstant: 16),
            
            autoOpenSwitch.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 252),
            autoOpenSwitch.topAnchor.constraint(equalTo: view.topAnchor, constant: 23),
            autoOpenSwitch.widthAnchor.constraint(equalToConstant: 110),
            autoOpenSwitch.heightAnchor.constraint(equalToConstant: 16),
            
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 7),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -7),
            scrollView.topAnchor.constraint(equalTo: view.topAnchor, constant: 50),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -39),
        
            addFileButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 27),
            addFileButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -15),
            addFileButton.widthAnchor.constraint(equalToConstant: 90),
            addFileButton.heightAnchor.constraint(equalToConstant: 16),
            
            resetButton.trailingAnchor.constraint(equalTo: deleteButton.leadingAnchor, constant: -10),
            resetButton.centerYAnchor.constraint(equalTo:addFileButton.centerYAnchor, constant: 0),
            resetButton.widthAnchor.constraint(equalToConstant: 40),
            resetButton.heightAnchor.constraint(equalToConstant: 16),
            
            deleteButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -27),
            deleteButton.centerYAnchor.constraint(equalTo:addFileButton.centerYAnchor, constant: 0),
            //deleteButton.widthAnchor.constraint(equalToConstant: 40),
            deleteButton.heightAnchor.constraint(equalToConstant: 16),
        ])
    }
    
    @objc private func newButtonClicked() {
        let panel = TemplateFileSelectionPanel()
        panel.center()
        panel.begin { (response: NSApplication.ModalResponse, filePath: String, title: String) in
            if response == .OK {
                //将 filePath所对应的文件保存到自己的沙盒文档
                if let containerURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: UserDefaultsKeys.appGroup) {
                    let templatesURL = containerURL.appendingPathComponent("Templates", isDirectory: true)
                    
                    do {
                        // 确保Templates目录存在
                        try FileManager.default.createDirectory(at: templatesURL, withIntermediateDirectories: true)
                        
                        // 获取源文件URL
                        let sourceURL = URL(fileURLWithPath: filePath)
                        
                        // 构造目标文件路径，使用原始文件名
                        let fileName = sourceURL.lastPathComponent
                        let destinationURL = templatesURL.appendingPathComponent(fileName)
                        
                        // 如果目标文件已存在，先删除
                        if FileManager.default.fileExists(atPath: destinationURL.path) {
                            try FileManager.default.removeItem(at: destinationURL)
                        }
                        
                        // 复制文件
                        try FileManager.default.copyItem(at: sourceURL, to: destinationURL)
                        
                        //构造 NewFileItem
                        let newItem = NewFileItem(fileType: .Custom, title: title, templatePath: destinationURL.path)
                        self.menuItems.append(newItem)
                        ContexMenuItems.saveNewFileItems(self.menuItems);

                        DispatchQueue.main.async {
                            self.tableView.reloadData()
                            self.updateResetButtonState()
                        }
                    } catch {
                        print("Error copying template file: \(error)")
                        // TODO: 显示错误提示
                    }
                }
            }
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
                self.menuItems = ContexMenuItems.defaultNewFileItems()
                ContexMenuItems.saveNewFileItems(self.menuItems)
                if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                    sharedDefaults.set(false, forKey: UserDefaultsKeys.newFileAutoOpenEnable)
                    sharedDefaults.synchronize()
                }
                self.tableView.reloadData()
                if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                    self.autoOpenSwitch.state = sharedDefaults.bool(forKey: UserDefaultsKeys.newFileAutoOpenEnable) ? .on : .off
                }
                self.enableSwitch.state = .on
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
    
    @objc private func toggleIcon(_ sender: NSButton) {
        let isEnabled = sender.state == .on
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(isEnabled, forKey: UserDefaultsKeys.newFileIconEnable)
            updateResetButtonState()
        }
    }
    
    @objc private func toggleAutoOpen(_ sender: NSButton) {
        let isEnabled = sender.state == .on
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(isEnabled, forKey: UserDefaultsKeys.newFileAutoOpenEnable)
            updateResetButtonState()
        }
    }
    
    @objc private func toggleAll(_ sender: NSButton) {
        let isEnabled = sender.state == .on
        menuItems = menuItems.map { item in
            var newItem = item
            newItem.isEnabled = isEnabled
            return newItem
        }
        ContexMenuItems.saveNewFileItems(menuItems)
        tableView.reloadData()
        
        updateResetButtonState()
    }
    
    @objc private func deleteButtonClicked(_ sender: NSButton) {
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
                ContexMenuItems.saveNewFileItems(self.menuItems)
                
                // 刷新表格
                self.tableView.removeRows(at: IndexSet(integer: selectedRow), withAnimation: .slideUp)
                self.updateDeleteButtonState()
                self.updateResetButtonState()
            }
            // 如果用户点击取消，则不执行任何操作
        }
    }
    
    private func updateResetButtonState() {
            // 获取默认配置
            let defaultItems = ContexMenuItems.defaultNewFileItems()
            
            // 比较当前配置与默认配置是否相同
        let isEqual = menuItems.count == defaultItems.count && enableSwitch.state == .on && autoOpenSwitch.state == .off
        &&
                          zip(menuItems, defaultItems).allSatisfy { currentItem, defaultItem in
                              return currentItem.title == defaultItem.title &&
                                     currentItem.templatePath == defaultItem.templatePath &&
                                     currentItem.fileType == defaultItem.fileType &&
                                     currentItem.isEnabled == defaultItem.isEnabled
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
        print("deinit NewFileViewController")
    }
    
}

// MARK: - NSTableViewDelegate & NSTableViewDataSource
extension NewFileViewController: NSTableViewDelegate, NSTableViewDataSource {
    func numberOfRows(in tableView: NSTableView) -> Int {
        return menuItems.count
    }
    
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        var menuItemCell: NewFileCell?
        
        let _ = menuItems[row]
        
        if let cell = tableView.makeView(withIdentifier: NSUserInterfaceItemIdentifier("NewFileCell"), owner: self) as? NewFileCell {
            menuItemCell = cell
        } else {
            menuItemCell = NewFileCell(frame: .zero)
        }
        
        menuItemCell!.delegate = self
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
        ContexMenuItems.saveNewFileItems(menuItems)
        updateResetButtonState()
        
        return true
    }
    
    func tableViewSelectionDidChange(_ notification: Notification) {
        updateDeleteButtonState()
    }
}

//NewFileCellDelegate
extension NewFileViewController: NewFileCellDelegate {
    func newFileCell(_ cell: NewFileCell, didChangeEnabled enabled: Bool) {
        let indexPath = tableView.row(for: cell)
        menuItems[indexPath].isEnabled = enabled
        ContexMenuItems.saveNewFileItems(menuItems)
    
        // 更新"全部启用"按钮状态
        if !enabled {
            // 如果有任何一项被禁用，"全部启用"按钮就设置为off
            enableSwitch.state = .off
        } else {
            // 检查是否所有项目都已启用
            let allEnabled = menuItems.allSatisfy { $0.isEnabled }
            enableSwitch.state = allEnabled ? .on : .off
        }
        
        updateResetButtonState()
    }

    
}


