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
        let button = NSButton(checkboxWithTitle: NSLocalizedString("启用快速访问", comment: "Enable quick access switch title"), target: self, action: #selector(toggleAll))
        button.setButtonType(.switch)
        button.image = NSImage(named: "SwitchOff")
        button.alternateImage = NSImage(named: "SwitchOn")
        button.state = .off
        button.font = .systemFont(ofSize: 12)
        button.contentTintColor = .black
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .right
//        let font = NSFont.systemFont(ofSize: 12)
//        let color = NSColor.black
        let attributes: [NSAttributedString.Key: Any] = [
//            .font: font,
//            .foregroundColor: color,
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
        button.state = .off
        button.imagePosition = .imageLeft
        button.font = .systemFont(ofSize: 12)
        button.contentTintColor = .black
        
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .right
//        let font = NSFont.systemFont(ofSize: 12)
//        let color = NSColor.black
        let attributes: [NSAttributedString.Key: Any] = [
//            .font: font,
//            .foregroundColor: color,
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
//        button.bezelStyle = .texturedRounded
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor(red: 0.399, green: 0.399, blue: 0.399, alpha: 1.0).cgColor
        button.layer?.cornerRadius = 4
        button.contentTintColor = .white
        button.font = .systemFont(ofSize: 10)
        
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
    
    private lazy var addWebButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("添加目标网页", comment: "Add target webpage button title"), target: self, action: #selector(addWebButtonClicked))
        button.image = NSImage(named: "AddIcon")
        button.imagePosition = .imageLeft
//        button.bezelStyle = .texturedRounded
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor(red: 0.399, green: 0.399, blue: 0.399, alpha: 1.0).cgColor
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
        button.layer?.backgroundColor = NSColor(red: 0.399, green: 0.399, blue: 0.399, alpha: 1.0).cgColor
        button.layer?.cornerRadius = 4
        button.font = .systemFont(ofSize: 10)
        button.contentTintColor = .white
        
        
//        let paragraphStyle = NSMutableParagraphStyle()
//        paragraphStyle.alignment = .right
//        let font = NSFont.systemFont(ofSize: 10)
//        let color = NSColor.white
//        let attributes: [NSAttributedString.Key: Any] = [
//            .font: font,
//            .foregroundColor: color,
//        ]
//        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
//        button.attributedTitle = attributedTitle
        
        return button
    }()
    
    private lazy var deleteButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("删除", comment: "Delete button title"), target: self, action: #selector(deleteButtonClicked))
        button.image = NSImage(named: "DeleteIcon")
        button.imagePosition = .imageRight
        //button.bezelStyle = .texturedRounded
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor(red: 0.399, green: 0.399, blue: 0.399, alpha: 1.0).cgColor
        button.layer?.cornerRadius = 4
        button.font = .systemFont(ofSize: 10)
        button.contentTintColor = .white
        
//        let paragraphStyle = NSMutableParagraphStyle()
//        paragraphStyle.alignment = .left
//        let font = NSFont.systemFont(ofSize: 10)
//        let color = NSColor.white
//        let attributes: [NSAttributedString.Key: Any] = [
//            .font: font,
//            .foregroundColor: color,
//            //.paragraphStyle: paragraphStyle
//        ]
//        let attributedTitle = NSAttributedString(string: button.title, attributes: attributes)
//        button.attributedTitle = attributedTitle
        
        return button
    }()
    

    
    override func loadView() {
        self.view = QuickAccessFoldersView(frame: NSRect(x: 0, y: 0, width: 558, height: 660))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        menuItems = ContexMenuItems.loadQuickAccessItems()
        setupUI()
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
        addFolderButton.translatesAutoresizingMaskIntoConstraints = false
        addWebButton.translatesAutoresizingMaskIntoConstraints = false
        resetButton.translatesAutoresizingMaskIntoConstraints = false
        deleteButton.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            enableSwitch.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 27),
            enableSwitch.topAnchor.constraint(equalTo: view.topAnchor, constant: 23),
            enableSwitch.widthAnchor.constraint(equalToConstant: 16+6+72),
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
            
            addFolderButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 27),
            addFolderButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -15),
            addFolderButton.widthAnchor.constraint(equalToConstant: 90),
            addFolderButton.heightAnchor.constraint(equalToConstant: 16),
            
            addWebButton.leadingAnchor.constraint(equalTo: addFolderButton.trailingAnchor, constant: 12),
            addWebButton.centerYAnchor.constraint(equalTo:addFolderButton.centerYAnchor, constant: 0),
            addWebButton.widthAnchor.constraint(equalToConstant: 90),
            addWebButton.heightAnchor.constraint(equalToConstant: 16),
            
            resetButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -79),
            resetButton.centerYAnchor.constraint(equalTo:addFolderButton.centerYAnchor, constant: 0),
            resetButton.widthAnchor.constraint(equalToConstant: 40),
            resetButton.heightAnchor.constraint(equalToConstant: 16),
            
            deleteButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -27),
            deleteButton.centerYAnchor.constraint(equalTo:addFolderButton.centerYAnchor, constant: 0),
            deleteButton.widthAnchor.constraint(equalToConstant: 40),
            deleteButton.heightAnchor.constraint(equalToConstant: 16),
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
            
            //            if #available(macOS 13.0, *) {
            //                if let localizedName = FileManager.default.displayName(atPath: folderURL.path) {
            //                    print("本地化名称：\(localizedName)")
            //                } else {
            //                    print("未找到本地化名称")
            //                }
            //            } else {
            //                // Fallback on earlier versions
            //            }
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
            }
        }
    }
    
    @objc private func toggleAll(_ sender: NSButton) {
        let isEnabled = sender.state == .on
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(isEnabled, forKey: UserDefaultsKeys.quickAccessEnable)
        }
    }
    
    @objc private func toggleIcon(_ sender: NSButton) {
        let isEnabled = sender.state == .on
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(isEnabled, forKey: UserDefaultsKeys.quickAccessIconEnable)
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
                }
            }
            NSApp.stopModal()
        }
    }
    
    @objc private func deleteButtonClicked() {
        let selectedRow = tableView.selectedRow
        guard selectedRow >= 0 else { return }
        
        menuItems.remove(at: selectedRow)
        ContexMenuItems.saveQuickAccessItems(menuItems)
        
        tableView.removeRows(at: IndexSet(integer: selectedRow), withAnimation: .slideUp)
    }
    
    @objc private func resetButtonClicked() {
        menuItems =  ContexMenuItems.defaultQuickAccessItems()
        ContexMenuItems.saveQuickAccessItems(menuItems)
        tableView.reloadData()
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
    
//    func tableViewSelectionDidChange(_ notification: Notification) {
//        guard let tableView = notification.object as? NSTableView else { return }
//            
//        tableView.enumerateAvailableRowViews { rowView, row in
//            if let cell = rowView.view(atColumn: 0) as? QuickAccessCell {
//                let isSelected = tableView.selectedRowIndexes.contains(row)
//                cell.configure(menuItems[row], isSelected: isSelected)
//            }
//        }
//    }
}

