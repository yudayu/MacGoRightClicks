//
//  AppSelectionPanel.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/3/5.
//


import Cocoa

// 添加一个自定义的圆角滚动视图类
class RoundedCornerScrollView: NSScrollView {
    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds, xRadius: 5, yRadius: 5)
        NSColor.white.setFill()
        path.fill()
    }
}

class AppSelectionPanel: NSPanel {
    private var tableView: NSTableView!
    private var applications: [URL] = []
    private var selectedAppURL: URL?
    private var fileUTI: String
    private var currentFile: URL
    private var defaultAppCheckbox: NSButton!
    private var completion: ((URL?) -> Void)?
    
    public convenience init(file: URL, applications: [URL], fileUTI: String) {
        let panelSize = NSSize(width: 510, height: 400)
        let panelOrigin = NSPoint(x: 0, y: 0)
        
        self.init(contentRect: NSRect(origin: panelOrigin, size: panelSize),
                 styleMask: [.titled, .closable, .miniaturizable],
                 backing: .buffered,
                 defer: false)
        
        self.applications = applications
        self.fileUTI = fileUTI
        self.currentFile = file
        
        setupUI()
    }
    
    override init(contentRect: NSRect,
                 styleMask style: NSWindow.StyleMask,
                 backing backingStoreType: NSWindow.BackingStoreType,
                 defer flag: Bool) {
        self.fileUTI = ""
        self.currentFile = URL(fileURLWithPath: "")
        
        super.init(contentRect: contentRect,
                  styleMask: [.borderless],
                  backing: .buffered,
                  defer: false)
        
        self.isMovableByWindowBackground = true
        self.backgroundColor = .clear
        self.hasShadow = true
        self.level = .modalPanel
    }
    
    private func setupUI() {
        guard let contentView = self.contentView else { return }
        
        // 设置渐变背景
        contentView.wantsLayer = true
        if let layer = contentView.layer {
            layer.cornerRadius = 8
            
            let gradient = CAGradientLayer()
            gradient.frame = contentView.bounds
            gradient.cornerRadius = 8
            
            gradient.colors = [
                NSColor(white: 1.0, alpha: 0.95).cgColor,
                NSColor(white: 0.98, alpha: 0.95).cgColor
            ]
            gradient.locations = [0.0, 1.0]
            
            layer.addSublayer(gradient)
        }
        
        // 创建文件标签
        let fileLabel = NSTextField(labelWithString: String(format: NSLocalizedString("选取一个应用程序来打开文稿 %@", comment: "App selection panel title with document name"), currentFile.lastPathComponent))
        fileLabel.translatesAutoresizingMaskIntoConstraints = false
        fileLabel.font = .systemFont(ofSize: 12)
        fileLabel.alignment = .center
        fileLabel.isEditable = false
        contentView.addSubview(fileLabel)
        
        // 创建表格视图
        let scrollView = RoundedCornerScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.drawsBackground = true
        scrollView.backgroundColor = .white
        scrollView.wantsLayer = true
        scrollView.layer?.cornerRadius = 5
        scrollView.layer?.masksToBounds = true
        contentView.addSubview(scrollView)
        
        tableView = NSTableView()
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("AppColumn"))
        column.width = 360
        tableView.addTableColumn(column)
        tableView.headerView = nil
        tableView.delegate = self
        tableView.dataSource = self
        tableView.allowsMultipleSelection = false
        tableView.backgroundColor = .white
        tableView.enclosingScrollView?.drawsBackground = true
        
        scrollView.documentView = tableView
        
        // 在设置完tableView后立即选择默认应用
        if let defaultHandler = LSCopyDefaultRoleHandlerForContentType(fileUTI as CFString, LSRolesMask.all)?.takeRetainedValue() as? String {
            if let index = applications.firstIndex(where: { url in
                if let bundle = Bundle(url: url), let bundleId = bundle.bundleIdentifier {
                    return bundleId == defaultHandler
                }
                return false
            }) {
                tableView.selectRowIndexes(IndexSet(integer: index), byExtendingSelection: false)
                tableView.scrollRowToVisible(index)
            }
        }
        
        // 创建复选框
        let checkbox = NSButton(checkboxWithTitle: NSLocalizedString("使用此应用程序打开所有这种类型的文稿", comment: "App selection panel checkbox title"), target: nil, action: nil)
        checkbox.translatesAutoresizingMaskIntoConstraints = false
        checkbox.font = .systemFont(ofSize: 10)
        checkbox.state = .on
        checkbox.isHidden = true
        defaultAppCheckbox = checkbox
        contentView.addSubview(checkbox)
        
        
        // 创建按钮
        let cancelButton = NSButton()
        cancelButton.translatesAutoresizingMaskIntoConstraints = false
        cancelButton.title = NSLocalizedString("取消", comment: "Cancel button title")
        cancelButton.font = .systemFont(ofSize: 10)
        cancelButton.contentTintColor = .white
//        let titleColor = NSColor.white  // 你可以修改颜色
//        let attributedCancelButtonTitle = NSAttributedString(
//            string: cancelButton.title,
//            attributes: [
//                .foregroundColor: titleColor,
//                .font: cancelButton.font as Any
//            ]
//        )
//        cancelButton.attributedTitle = attributedCancelButtonTitle
        
        cancelButton.isBordered = false
        cancelButton.wantsLayer = true
        cancelButton.layer?.cornerRadius = 4
        cancelButton.bezelStyle = .regularSquare
        cancelButton.layer?.backgroundColor = NSColor(red: 0.463, green: 0.463, blue: 0.463, alpha: 1.0).cgColor
        cancelButton.target = self
        cancelButton.action = #selector(cancelButtonClicked)
        contentView.addSubview(cancelButton)
        
        let confirmButton = NSButton()
        confirmButton.translatesAutoresizingMaskIntoConstraints = false
        confirmButton.title = NSLocalizedString("打开", comment: "Open button title")
        confirmButton.font = .systemFont(ofSize: 10)
        confirmButton.contentTintColor = .white
        //let titleColor = NSColor.white  // 你可以修改颜色
//        let attributedConfirmButtonTitle = NSAttributedString(
//            string: confirmButton.title,
//            attributes: [
//                .foregroundColor: titleColor,
//                .font: cancelButton.font as Any
//            ]
//        )
//        confirmButton.attributedTitle = attributedConfirmButtonTitle
        confirmButton.isBordered = false
        confirmButton.wantsLayer = true
        confirmButton.layer?.cornerRadius = 4
        confirmButton.bezelStyle = .regularSquare
        confirmButton.layer?.backgroundColor = NSColor.systemBlue.cgColor
        confirmButton.target = self
        confirmButton.action = #selector(confirmButtonClicked)
        contentView.addSubview(confirmButton)
        
        // 设置约束
        NSLayoutConstraint.activate([
            fileLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            fileLabel.widthAnchor.constraint(equalTo: contentView.widthAnchor),
            
            scrollView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 43),
            scrollView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 15),
            scrollView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -15),
            scrollView.bottomAnchor.constraint(equalTo: checkbox.topAnchor, constant: -20),
            
            checkbox.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 15),
            checkbox.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -22),
            
            cancelButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -22),
            cancelButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -15),
            cancelButton.widthAnchor.constraint(equalToConstant: 103),
            cancelButton.heightAnchor.constraint(equalToConstant: 16),
            
            confirmButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -22),
            confirmButton.trailingAnchor.constraint(equalTo: cancelButton.leadingAnchor, constant: -6),
            confirmButton.widthAnchor.constraint(equalToConstant: 103),
            confirmButton.heightAnchor.constraint(equalToConstant: 16)
        ])
    }
    
    private func selectDefaultApplication() {
        // 这个方法现在可以删除，因为我们已经在setupUI中处理了默认选择
    }
    
    func begin(completion: @escaping (URL?) -> Void) {
        self.completion = completion
        
        NSApp.activate(ignoringOtherApps: true)
        self.makeKeyAndOrderFront(nil)
        
        NSApp.runModal(for: self)
    }
    
    @objc private func confirmButtonClicked() {
        let selectedRow = tableView.selectedRow
        if selectedRow >= 0 {
            selectedAppURL = applications[selectedRow]
            
            // 使用选中的应用打开文档
            NSWorkspace.shared.open([currentFile], withApplicationAt: selectedAppURL!, configuration: NSWorkspace.OpenConfiguration())
            
            // 根据复选框状态决定是否设置为默认应用
            if defaultAppCheckbox.state == .on {
                completion?(selectedAppURL)
            } else {
                completion?(nil)
            }
        }
        NSApp.stopModal()
        close()
    }
    
    @objc private func cancelButtonClicked() {
        completion?(nil)
        NSApp.stopModal()
        close()
    }
    
    override var canBecomeKey: Bool {
        return true
    }
}

// MARK: - NSTableViewDelegate & NSTableViewDataSource
extension AppSelectionPanel: NSTableViewDelegate, NSTableViewDataSource {
    func numberOfRows(in tableView: NSTableView) -> Int {
        return applications.count
    }
    
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let appURL = applications[row]
        
        let cellIdentifier = NSUserInterfaceItemIdentifier("AppCell")
        var cell = tableView.makeView(withIdentifier: cellIdentifier, owner: nil) as? NSTableCellView
        
        if cell == nil {
            cell = NSTableCellView()
            cell?.identifier = cellIdentifier
            
            let imageView = NSImageView()
            imageView.translatesAutoresizingMaskIntoConstraints = false
            cell?.addSubview(imageView)
            
            let textField = NSTextField()
            textField.translatesAutoresizingMaskIntoConstraints = false
            textField.font = .systemFont(ofSize: 12)
            textField.isBezeled = false
            textField.drawsBackground = false
            textField.isEditable = false
            textField.isSelectable = false
            cell?.addSubview(textField)
            
            if let cell = cell {
                NSLayoutConstraint.activate([
                    imageView.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 17),
                    imageView.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
                    imageView.widthAnchor.constraint(equalToConstant: 20),
                    imageView.heightAnchor.constraint(equalToConstant: 20),
                    
                    textField.leadingAnchor.constraint(equalTo: imageView.trailingAnchor, constant: 16),
                    textField.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -8),
                    textField.centerYAnchor.constraint(equalTo: cell.centerYAnchor)
                ])
            }
            
            cell?.imageView = imageView
            cell?.textField = textField
        }
        
        if let workspace = NSWorkspace.shared as NSWorkspace? {
            let icon = workspace.icon(forFile: appURL.path)
            cell?.imageView?.image = icon
        }
        
        cell?.textField?.stringValue = appURL.lastPathComponent.replacingOccurrences(of: ".app", with: "")
        
        return cell
    }
    
    func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> CGFloat {
        return 30
    }
} 
