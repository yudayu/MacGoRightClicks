//
//  CopyAndMoveFilesViewController.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//


import Cocoa

class CopyAndMoveFilesViewController: NSViewController {
    
    private var copyAndMoveFilesView: CopyAndMoveFilesView {
        return view as! CopyAndMoveFilesView
    }
    
    // MARK: 数据源
    var menuItems: [CopyAndMoveItem] = []
    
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
        let button = NSButton(checkboxWithTitle: NSLocalizedString("全部启用", comment: "Enable quick move/copy to target folder switch title"), target: self, action: #selector(toggleAll))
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
        let button = NSButton(checkboxWithTitle: NSLocalizedString("显示图标", comment: "Show icon switch title"), target: self, action: #selector(toggleShowMenuIcon))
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
    
    private lazy var addFileButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("添加目标文件夹", comment: "Add target folder button title"), target: self, action: #selector(addFolderButtonClicked))
        button.image = NSImage(named: "AddIcon")
        button.imagePosition = .imageLeft
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor(red: 0, green: 0.478, blue: 1, alpha: 1).cgColor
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
        let button = NSButton(title: NSLocalizedString("重置", comment: "Reset button title"), target: self, action: #selector(resetButtonClicked))
        //button.bezelStyle = .texturedRounded
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor(red: 0, green: 0.478, blue: 1, alpha: 1).cgColor
        button.layer?.cornerRadius = 4
        button.contentTintColor = .white
        button.font = .systemFont(ofSize: 10)
        
        return button
    }()
    
    private lazy var deleteButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("删除", comment: "Delete button title"), target: self, action: #selector(deleteButtonClicked))
        button.image = NSImage(named: "DeleteIcon")
        button.imagePosition = .imageTrailing
        //button.bezelStyle = .texturedRounded
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor(red: 0, green: 0.478, blue: 1, alpha: 1).cgColor
        button.layer?.cornerRadius = 4
        button.contentTintColor = .white
        button.font = .systemFont(ofSize: 10)

        return button
    }()
    

    
    override func loadView() {
        self.view = CopyAndMoveFilesView(frame: NSRect(x: 0, y: 0, width: 558, height: 660))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        menuItems = ContexMenuItems.loadCopyAndMoveItems()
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
        view.addSubview(addFileButton)
        view.addSubview(resetButton)
        view.addSubview(deleteButton)
        
        enableSwitch.state = .off
        showIconSwitch.state = .off
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            enableSwitch.state = (sharedDefaults.bool(forKey: UserDefaultsKeys.copyAndMoveEnable)) == true ? .on : .off
            showIconSwitch.state = (sharedDefaults.bool(forKey: UserDefaultsKeys.copyAndMoveIconEnable)) == true ? .on : .off
        }
        
        let line = NSView(frame: NSRect(x: 7, y: 613, width: 412-14, height: 1))
        line.wantsLayer = true
        line.layer?.backgroundColor = NSColor(red: 0.255, green: 0.255, blue: 0.255, alpha: 0.15).cgColor
        view.addSubview(line)
        
        let line2 = NSView(frame: NSRect(x: 7, y: 48, width: 412-14, height: 1))
        line2.wantsLayer = true
        line2.layer?.backgroundColor = NSColor(red: 0.255, green: 0.255, blue: 0.255, alpha: 0.15).cgColor
        view.addSubview(line2)
        
        setupConstraints()
    }
    
    private func setupConstraints() {
        enableSwitch.translatesAutoresizingMaskIntoConstraints = false
        showIconSwitch.translatesAutoresizingMaskIntoConstraints = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        addFileButton.translatesAutoresizingMaskIntoConstraints = false
        resetButton.translatesAutoresizingMaskIntoConstraints = false
        deleteButton.translatesAutoresizingMaskIntoConstraints = false
        
        deleteButton.sizeToFit()
        let originalDeleteButtonWidth = deleteButton.frame.width
        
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
            
            addFileButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 27),
            addFileButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -15),
            addFileButton.widthAnchor.constraint(equalToConstant: 90),
            addFileButton.heightAnchor.constraint(equalToConstant: 22),
            
            resetButton.trailingAnchor.constraint(equalTo: deleteButton.leadingAnchor, constant: -10),
            resetButton.centerYAnchor.constraint(equalTo:addFileButton.centerYAnchor, constant: 0),
            resetButton.widthAnchor.constraint(equalToConstant: originalDeleteButtonWidth + 20),
            resetButton.heightAnchor.constraint(equalToConstant: 22),
            
            deleteButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -27),
            deleteButton.centerYAnchor.constraint(equalTo:addFileButton.centerYAnchor, constant: 0),
//            deleteButton.widthAnchor.constraint(equalToConstant: 150),
            deleteButton.heightAnchor.constraint(equalToConstant: 22),
        ])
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
                ContexMenuItems.saveCopyAndMoveItems(self.menuItems)
                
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
                self.menuItems = ContexMenuItems.defaultCopyAndMoveItems()
                ContexMenuItems.saveCopyAndMoveItems(self.menuItems)
                if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                    sharedDefaults.set(true, forKey: UserDefaultsKeys.copyAndMoveEnable)
                    sharedDefaults.set(true, forKey: UserDefaultsKeys.copyAndMoveIconEnable)
                }
                self.tableView.reloadData()
                if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                    self.enableSwitch.state = (sharedDefaults.bool(forKey: UserDefaultsKeys.copyAndMoveEnable)) == true ? .on : .off
                    self.showIconSwitch.state = (sharedDefaults.bool(forKey: UserDefaultsKeys.copyAndMoveIconEnable)) == true ? .on : .off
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
    
    @objc private func requestMoreButtonClicked() {
        // 处理申请其他功能按钮点击事件
    }
    
    @objc private func toggleAll(_ sender: NSButton) {
        let isEnabled = sender.state == .on
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(isEnabled, forKey: UserDefaultsKeys.copyAndMoveEnable)
        }
        updateResetButtonState()
    }
    
    @objc private func toggleShowMenuIcon(_ sender: NSButton) { 
        let isEnabled = sender.state == .on
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(isEnabled, forKey: UserDefaultsKeys.copyAndMoveIconEnable)
        }
        updateResetButtonState()
    }
    
    @objc private func addFolderButtonClicked() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.directoryURL = FileManager.default.homeDirectoryForCurrentUser // 默认路径为当前用户的home目录
        
        panel.begin { [weak self] response in
            guard response == .OK, let folderURL = panel.url else { return }
            
            // 获取选择的文件夹路径
            //let folderPath = folderURL.originalPath
            let folderPath = folderURL.path
            print("选择的文件夹路径: \(folderPath)")
            
            // 获取文件夹图标
            let _ = NSWorkspace.shared.icon(forFile: folderPath)
            
            // 获取文件夹的本地化名称
            let folderName = folderURL.lastPathComponent//originalLastPathComponent
            print("选择的文件夹名称: \(folderName)")

            var localizedName: String?
            var title: String?
            do {
                let resourceValues = try folderURL.resourceValues(forKeys: [.localizedNameKey])
                localizedName = resourceValues.localizedName
            } catch {
                print("Error: \(error)")
            }
            if let localizedName = localizedName {
                title = localizedName
            } else {
                title = folderURL.lastPathComponent//originalLastPathComponent
            }
            
            if let self = self {
                let newItem = CopyAndMoveItem(icon: "", title: title!, path: folderPath)
                self.menuItems.append(newItem)
                ContexMenuItems.saveCopyAndMoveItems(self.menuItems)
                self.tableView.reloadData()
            }
        }
    }
    
    private func updateResetButtonState() {
        // 获取默认配置
        let defaultItems = ContexMenuItems.defaultCopyAndMoveItems()
        
        // 比较当前配置与默认配置是否相同
        let isEqual = menuItems.count == defaultItems.count && enableSwitch.state == .on && showIconSwitch.state == .on &&
                      zip(menuItems, defaultItems).allSatisfy { currentItem, defaultItem in
                          return currentItem.title == defaultItem.title &&
                                 currentItem.path == defaultItem.path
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
        print("deinit CopyAndMoveFilesViewController")
    }
}

// MARK: - NSTableViewDelegate & NSTableViewDataSource
extension CopyAndMoveFilesViewController: NSTableViewDelegate, NSTableViewDataSource {
    func numberOfRows(in tableView: NSTableView) -> Int {
        return menuItems.count
    }
    
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        var menuItemCell: CopyAndMoveCell?
        
        if let cell = tableView.makeView(withIdentifier: NSUserInterfaceItemIdentifier("CopyAndMoveCell"), owner: self) as? CopyAndMoveCell {
            menuItemCell = cell
        } else {
            menuItemCell = CopyAndMoveCell(frame: .zero)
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
        ContexMenuItems.saveCopyAndMoveItems(menuItems)
        updateResetButtonState()
        
        return true
    }
    
    func tableViewSelectionDidChange(_ notification: Notification) {
        updateDeleteButtonState()
    }
}


