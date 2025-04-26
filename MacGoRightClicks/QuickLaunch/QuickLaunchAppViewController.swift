//
//  QuickLaunchAppViewController.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//


import Cocoa

class QuickLaunchAppViewController: NSViewController {
    private var quickLaunchAppView: QuickLaunchAppView {
        return view as! QuickLaunchAppView
    }
    
    // MARK: 数据源
    var menuItems: [QuickLaunchItem] = []
    
    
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
        let button = NSButton(checkboxWithTitle: NSLocalizedString("全部启用", comment: "Enable quick launch switch title"), target: self, action: #selector(toggleAll))
        button.setButtonType(.switch)
        button.image = NSImage(named: "SwitchOff")
        button.alternateImage = NSImage(named: "SwitchOn")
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
        let button = NSButton(checkboxWithTitle: NSLocalizedString("显示图标", comment: "Show icon switch title"), target: self, action: #selector(toggleShowQuickLaunchIcon))
        button.setButtonType(.switch)
        button.image = NSImage(named: "SwitchOff")
        button.alternateImage = NSImage(named: "SwitchOn")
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
    
    private lazy var enableLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("启动", comment: "Launch label"))
        label.font = .systemFont(ofSize: 12, weight: .regular)
        label.textColor = .black
        return label
    }()
    
    private lazy var enableInMainMenuLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("在主菜单显示", comment: "Show in main menu label"))
        label.font = .systemFont(ofSize: 12, weight: .regular)
        label.textColor = .black
        return label
    }()
    
    private lazy var addAppButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("添加应用程序", comment: "Add application button title"), target: self, action: #selector(addAppClicked))
        button.image = NSImage(named: "AddIcon")
        button.imagePosition = .imageLeft
//        button.bezelStyle = .texturedRounded
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor(red: 0.399, green: 0.399, blue: 0.399, alpha: 1.0).cgColor
        button.layer?.cornerRadius = 4
        button.font = .systemFont(ofSize: 10)
        button.contentTintColor = .white
//        
        
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center
        let font = NSFont.systemFont(ofSize: 10)
        let color = NSColor.white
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

        return button
    }()
    
    private lazy var deleteButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("删除", comment: "Delete button title"), target: self, action: #selector(deletetButtonClicked))
        button.image = NSImage(named: "DeleteIcon")
        button.imagePosition = .imageRight
        //button.bezelStyle = .texturedRounded
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor(red: 0.399, green: 0.399, blue: 0.399, alpha: 1.0).cgColor
        button.layer?.cornerRadius = 4
        button.font = .systemFont(ofSize: 10)
        button.contentTintColor = .white
        return button
    }()
    

    
    override func loadView() {
        self.view = QuickLaunchAppView(frame: NSRect(x: 0, y: 0, width: 558, height: 660))
    }
    
    private func updateDeleteButtonState() {
        // 根据是否有选中行来设置删除按钮的可用状态
        let selectedRow = tableView.selectedRow
        deleteButton.isEnabled = selectedRow >= 0
    }
    
    private func updateResetButtonState() {
        // 获取默认配置
        let defaultItems = ContexMenuItems.defaultQuickLaunchItems()
        
        // 比较当前配置与默认配置是否相同
        let isEqual = menuItems.count == defaultItems.count && 
                      zip(menuItems, defaultItems).allSatisfy { currentItem, defaultItem in
                          return currentItem.title == defaultItem.title &&
                                 currentItem.path == defaultItem.path &&
                                 currentItem.isEnabled == defaultItem.isEnabled &&
                                 currentItem.isShowInMainMenu == defaultItem.isShowInMainMenu
                      }
        
        // 只有当配置不同时，重置按钮才可用
        resetButton.isEnabled = !isEqual
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        menuItems = ContexMenuItems.loadQuickLaunchItems()
        setupUI()
        
        // 初始化时更新按钮状态
        updateDeleteButtonState()
        updateResetButtonState()
    }
    
    // MARK: - UI Setup
    private func setupUI() {
        // 添加子视图
        view.addSubview(enableSwitch)
        view.addSubview(showIconSwitch)
        view.addSubview(enableInMainMenuLabel)
        view.addSubview(enableLabel)
        view.addSubview(scrollView)
        view.addSubview(addAppButton)
        view.addSubview(resetButton)
        view.addSubview(deleteButton)
        
        enableSwitch.state = .on
        showIconSwitch.state = .off
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
//            enableSwitch.state = (sharedDefaults.bool(forKey: UserDefaultsKeys.quickLauchEnable)) == true ? .on : .off
            showIconSwitch.state = (sharedDefaults.bool(forKey: UserDefaultsKeys.quickLauchIconEnable)) == true ? .on : .off
        }
        
        for menuItem in menuItems {
            if menuItem.isEnabled == false {
                enableSwitch.state = .off
                break
            }
        }
        
        let line = NSView(frame: NSRect(x: 7, y: 613, width: 412-14, height: 1))
        line.wantsLayer = true
        line.layer?.backgroundColor = NSColor(red: 0.255, green: 0.255, blue: 0.255, alpha: 0.15).cgColor
        view.addSubview(line)
        
        let line2 = NSView(frame: NSRect(x: 7, y: 39, width: 412-14, height: 1))
        line2.wantsLayer = true
        line2.layer?.backgroundColor = NSColor(red: 0.255, green: 0.255, blue: 0.255, alpha: 0.15).cgColor
        view.addSubview(line2)
        
        let line3 = NSView(frame: NSRect(x: 7, y: 581, width: 412-14, height: 1))
        line3.wantsLayer = true
        line3.layer?.backgroundColor = NSColor(red: 0.255, green: 0.255, blue: 0.255, alpha: 0.15).cgColor
        view.addSubview(line3)
        
        setupConstraints()
    }
    
    private func setupConstraints() {
        enableSwitch.translatesAutoresizingMaskIntoConstraints = false
        showIconSwitch.translatesAutoresizingMaskIntoConstraints = false
        enableInMainMenuLabel.translatesAutoresizingMaskIntoConstraints = false
        enableLabel.translatesAutoresizingMaskIntoConstraints = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        addAppButton.translatesAutoresizingMaskIntoConstraints = false
        resetButton.translatesAutoresizingMaskIntoConstraints = false
        deleteButton.translatesAutoresizingMaskIntoConstraints = false
        tableView.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            enableSwitch.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 28),
            enableSwitch.topAnchor.constraint(equalTo: view.topAnchor, constant: 23),
//            enableSwitch.widthAnchor.constraint(equalToConstant: 110),
            enableSwitch.heightAnchor.constraint(equalToConstant: 16),
            
            showIconSwitch.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 139),
            showIconSwitch.topAnchor.constraint(equalTo: view.topAnchor, constant: 23),
            showIconSwitch.widthAnchor.constraint(equalToConstant: 110),
            showIconSwitch.heightAnchor.constraint(equalToConstant: 16),
            
            enableLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 27),
            enableLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 56),
            enableLabel.widthAnchor.constraint(equalToConstant: 44),
            enableLabel.heightAnchor.constraint(equalToConstant: 17),
            
            enableInMainMenuLabel.leadingAnchor.constraint(equalTo: enableLabel.trailingAnchor, constant: 42),
            enableInMainMenuLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 56),
            enableInMainMenuLabel.widthAnchor.constraint(equalToConstant: 72),
            enableInMainMenuLabel.heightAnchor.constraint(equalToConstant: 17),
            
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 7),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -7),
            scrollView.topAnchor.constraint(equalTo: view.topAnchor, constant: 69),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -39),
            
            tableView.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor, constant: 0),
            tableView.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor, constant: 0),
            tableView.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 0),
            tableView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: 0),
            
            addAppButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 27),
            addAppButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -15),
            addAppButton.widthAnchor.constraint(equalToConstant: 90),
            addAppButton.heightAnchor.constraint(equalToConstant: 16),
            
            resetButton.trailingAnchor.constraint(equalTo: deleteButton.leadingAnchor, constant: -10),
            resetButton.centerYAnchor.constraint(equalTo:addAppButton.centerYAnchor, constant: 0),
//            resetButton.widthAnchor.constraint(equalToConstant: 40),
            resetButton.heightAnchor.constraint(equalToConstant: 16),
            
            deleteButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -27),
            deleteButton.centerYAnchor.constraint(equalTo:addAppButton.centerYAnchor, constant: 0),
            deleteButton.heightAnchor.constraint(equalToConstant: 16),
        ])
    }
    
    @objc private func addAppClicked() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedFileTypes = ["app"]
        panel.directoryURL = URL(fileURLWithPath: NSString(string: "/Applications").expandingTildeInPath)
        
        panel.begin { [weak self] response in
            guard let self = self,
                  response == .OK,
                  let appURL = panel.url else { return }
            
            // 获取应用程序信息
            if let bundle = Bundle(url: appURL) {
                let appPath = appURL.path
                let appName = bundle.localizedInfoDictionary?["CFBundleDisplayName"] as? String 
                    ?? bundle.infoDictionary?["CFBundleDisplayName"] as? String 
                    ?? bundle.infoDictionary?["CFBundleName"] as? String 
                    ?? appURL.deletingPathExtension().lastPathComponent
                
                let appIcon = NSWorkspace.shared.icon(forFile: appPath)
                
                // 1. 缩放图标并保存到沙盒
                let resizedIcon = AppHelper.resizeIcon(appIcon, to: NSSize(width: 20, height: 20))
                let iconPath = AppHelper.saveIconToSandbox(resizedIcon, withName: appName)
                
                // 2. 创建新的QuickLaunchItem
                let newItem = QuickLaunchItem(
                    icon: iconPath,
                    title: appName,
                    path: appPath,
                    isEnabled: true,
                    isShowInMainMenu: true
                )
                
                // 3. 添加到数据源
                //ContexMenuItems.addLaunchItems(item: newItem)
                menuItems.append(newItem)
                ContexMenuItems.saveQuickLaunchItems(menuItems);
                self.updateQuickLaunchMapping()
                
                // 4. 更新UI
                DispatchQueue.main.async {
                    self.tableView.reloadData()
                    self.updateDeleteButtonState()
                    self.updateResetButtonState()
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
                self.menuItems = ContexMenuItems.defaultQuickLaunchItems()
                ContexMenuItems.saveQuickLaunchItems(self.menuItems)
                
                self.tableView.reloadData()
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
    
    @objc private func deletetButtonClicked() {
        // 获取选中的行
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
                // 从数据源删除
                self.menuItems.remove(at: selectedRow)
                
                // 保存更新后的设置
                ContexMenuItems.saveQuickLaunchItems(self.menuItems)
                
                // 刷新表格
                self.tableView.removeRows(at: IndexSet(integer: selectedRow), withAnimation: .slideUp)
                self.updateResetButtonState()
            }
            // 如果用户点击取消，则不执行任何操作
        }
    }
    
    @objc private func toggleAll(_ sender: NSButton) {
        let isEnabled = sender.state == .on
        menuItems = menuItems.map { item in
            var newItem = item
            newItem.isEnabled = isEnabled
            return newItem
        }
        ContexMenuItems.saveQuickLaunchItems(menuItems)
        tableView.reloadData()
        updateResetButtonState()
        
//        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
//            sharedDefaults.set(isEnabled, forKey: UserDefaultsKeys.quickLauchEnable)
//        }
    }
    
    @objc private func toggleShowQuickLaunchIcon(_ sender: NSButton) {
        let isEnabled = sender.state == .on
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(isEnabled, forKey: UserDefaultsKeys.quickLauchIconEnable)
        }
    }
    
    deinit {
        print("deinit QuickLaunchAppViewController")
    }

}

// MARK: - NSTableViewDelegate & NSTableViewDataSource
extension QuickLaunchAppViewController: NSTableViewDelegate, NSTableViewDataSource , QuickLaunchAppDelegate {
    func cell(_ cell: QuickLaunchAppCell, didChangeEnabled enabled: Bool) {
        let indexPath = tableView.row(for: cell)
        menuItems[indexPath].isEnabled = enabled
        ContexMenuItems.saveQuickLaunchItems(menuItems)
        if !enabled {
            self.enableSwitch.state = .off
        } else {
            self.enableSwitch.state = menuItems.allSatisfy { $0.isEnabled } ? .on : .off
        }
        updateResetButtonState()
    }
    
    func cell(_ cell: QuickLaunchAppCell, didChangeShowInMainMenu enabled: Bool) {
        let indexPath = tableView.row(for: cell)
        menuItems[indexPath].isShowInMainMenu = enabled
        ContexMenuItems.saveQuickLaunchItems(menuItems)
        updateResetButtonState()
    }
    
    func numberOfRows(in tableView: NSTableView) -> Int {
        return menuItems.count
    }
    
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let identifier = NSUserInterfaceItemIdentifier("QuickLaunchAppCell")
        
        let quickLaunchItemCell: QuickLaunchAppCell
        if let cell = tableView.makeView(withIdentifier: identifier, owner: self) as? QuickLaunchAppCell {
            quickLaunchItemCell = cell
        } else {
            quickLaunchItemCell = QuickLaunchAppCell(frame: NSRect.zero)
        }

        quickLaunchItemCell.delegate = self
        quickLaunchItemCell.configure(menuItems[row])
        return quickLaunchItemCell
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
        ContexMenuItems.saveQuickLaunchItems(menuItems)
        
        return true
    }
    
    
    // 更新快速启动应用程序的本地化名称映射
    private func updateQuickLaunchMapping() {
        let quickLaunchItems = ContexMenuItems.loadQuickLaunchItems()
        var appMapping: [String: String] = [:]
        
        for item in quickLaunchItems {
            if item.path.hasSuffix(".app") {
                // 获取应用程序的绝对路径
                let absolutePath: String
                if item.path.hasPrefix("~/") {
                    if let pw = getpwuid(getuid()) {
                        let homeDir = String(cString: pw.pointee.pw_dir)
                        let relativePath = String(item.path.dropFirst(2))
                        absolutePath = (homeDir as NSString).appendingPathComponent(relativePath)
                    } else {
                        absolutePath = item.path
                        print("无法获取用户主目录")
                        continue
                    }
                } else {
                    absolutePath = item.path
                }
                
                // 获取应用程序的本地化名称
                let url = URL(fileURLWithPath: absolutePath)
                do {
                    let resourceValues = try url.resourceValues(forKeys: [.localizedNameKey])
                    if let localizedName = resourceValues.localizedName {
                        appMapping[item.path] = localizedName
                    }
                } catch {
                    print("Error getting localized name: \(error)")
                }
            }
        }
        
        // 保存映射到 shared defaults
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(appMapping, forKey: UserDefaultsKeys.appsLocalizedTitle)
        }
    }
    
    func tableViewSelectionDidChange(_ notification: Notification) {
        updateDeleteButtonState()
    }
}
