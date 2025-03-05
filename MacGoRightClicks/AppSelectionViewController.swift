//
//  AppSelectionViewController.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/3/5.
//

import Cocoa

// 自定义视图类，用于绘制渐变背景和圆角
class GradientBackgroundView: NSView {
    override func draw(_ dirtyRect: NSRect) {
        let gradient = NSGradient(colors: [
            NSColor(red: 0.95, green: 0.95, blue: 0.95, alpha: 1.0),
            NSColor(red: 0.90, green: 0.90, blue: 0.90, alpha: 1.0)
        ])
        
        let bezierPath = NSBezierPath(roundedRect: bounds, xRadius: 8, yRadius: 8)
        gradient?.draw(in: bezierPath, angle: 90)
        
        // 绘制边框
        NSColor.lightGray.withAlphaComponent(0.3).setStroke()
        bezierPath.lineWidth = 1
        bezierPath.stroke()
    }
}

class AppSelectionViewController: NSViewController {
    private var tableView: NSTableView!
    private var applications: [URL] = []
    private var selectedAppURL: URL?
    private var completionHandler: ((URL?) -> Void)?
    private var fileUTI: String
    private var defaultAppCheckbox: NSButton!
    private var currentFile: URL
    
    
    // 修改初始化方法，添加UTI参数
    init(file: URL, applications: [URL], fileUTI: String, completionHandler: @escaping (URL?) -> Void) {
        self.applications = applications
        self.fileUTI = fileUTI
        self.completionHandler = completionHandler
        self.currentFile = file
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // 获取当前默认应用程序的 Bundle ID
        if let defaultHandler = LSCopyDefaultRoleHandlerForContentType(fileUTI as CFString, LSRolesMask.all)?.takeRetainedValue() as? String {
            // 在应用程序列表中查找匹配的应用程序
            if let index = applications.firstIndex(where: { url in
                if let bundle = Bundle(url: url), let bundleId = bundle.bundleIdentifier {
                    return bundleId == defaultHandler
                }
                return false
            }) {
                // 设置选中状态
                DispatchQueue.main.async {
                    self.tableView.selectRowIndexes(IndexSet(integer: index), byExtendingSelection: false)
                    // 滚动到选中行
                    self.tableView.scrollRowToVisible(index)
                }
            }
        }
    }
    
    override func loadView() {
        // 创建主视图
        let containerView = GradientBackgroundView()
        containerView.translatesAutoresizingMaskIntoConstraints = false
        
        
        let fileLabel =  NSTextField(labelWithString: "选取一个应用程序来打开文稿 \(currentFile.lastPathComponent)")
        fileLabel.translatesAutoresizingMaskIntoConstraints = false
        fileLabel.font = .systemFont(ofSize: 12)
        fileLabel.alignment = .center
        fileLabel.isEditable = false
        containerView.addSubview(fileLabel)
        
        // 创建滚动视图和表格视图
        let scrollView = NSScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.drawsBackground = false
        scrollView.backgroundColor = .clear
        containerView.addSubview(scrollView)
        
        tableView = NSTableView()
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("AppColumn"))
        column.width = 360
        tableView.addTableColumn(column)
        tableView.headerView = nil
        tableView.delegate = self
        tableView.dataSource = self
        tableView.allowsMultipleSelection = false
        tableView.backgroundColor = .clear
        tableView.enclosingScrollView?.drawsBackground = false
        
        scrollView.documentView = tableView
        
        // 创建默认应用程序复选框
        let checkbox = NSButton(checkboxWithTitle: "使用此应用程序打开所有这种类型的文稿", target: self, action: nil)
        checkbox.translatesAutoresizingMaskIntoConstraints = false
        checkbox.font = .systemFont(ofSize: 10)
        checkbox.state = .on // 默认选中
        defaultAppCheckbox = checkbox
        containerView.addSubview(checkbox)
        
        // 创建按钮
        let cancelButton = NSButton()
        cancelButton.translatesAutoresizingMaskIntoConstraints = false
        cancelButton.title = "取消"
        cancelButton.font = .systemFont(ofSize: 10)
        
        cancelButton.isBordered = false
        cancelButton.wantsLayer = true
        cancelButton.layer?.cornerRadius = 4
        cancelButton.bezelStyle = .regularSquare
        cancelButton.isBordered = false
        cancelButton.layer?.backgroundColor =  NSColor(red: 0.463, green: 0.463, blue: 0.463, alpha: 1.0).cgColor
        
        cancelButton.target = self
        cancelButton.action = #selector(cancelAction)
        containerView.addSubview(cancelButton)
        
        let confirmButton = NSButton()
        confirmButton.translatesAutoresizingMaskIntoConstraints = false
        confirmButton.title = "打开"
        confirmButton.font = .systemFont(ofSize: 10)
        
        confirmButton.isBordered = false
        confirmButton.wantsLayer = true
        confirmButton.layer?.cornerRadius = 4
        confirmButton.bezelStyle = .regularSquare
        confirmButton.isBordered = false
        confirmButton.layer?.backgroundColor =  NSColor.systemBlue.cgColor
        
        confirmButton.target = self
        confirmButton.action = #selector(confirmAction)
        
        containerView.addSubview(confirmButton)
        
        // 设置约束
        NSLayoutConstraint.activate([
            // 容器视图约束
            containerView.widthAnchor.constraint(equalToConstant: 510),
            containerView.heightAnchor.constraint(equalToConstant: 400),
            
            fileLabel.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 12),
            fileLabel.widthAnchor.constraint(equalTo: containerView.widthAnchor, constant: 0),
        
            // 滚动视图约束
            scrollView.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 43),
            scrollView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 15),
            scrollView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -15),
            scrollView.bottomAnchor.constraint(equalTo: checkbox.topAnchor, constant: -20),
            
            // checkbox约束
            checkbox.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 15),
            checkbox.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -22),
            
            // 取消按钮约束
            cancelButton.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -22),
            cancelButton.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -15),
            cancelButton.widthAnchor.constraint(equalToConstant: 103),
            cancelButton.heightAnchor.constraint(equalToConstant: 16),
            
            // 确定按钮约束
            // 打开
            confirmButton.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -22),
            confirmButton.trailingAnchor.constraint(equalTo: cancelButton.leadingAnchor, constant: -6),
            confirmButton.widthAnchor.constraint(equalToConstant: 103),
            confirmButton.heightAnchor.constraint(equalToConstant: 16)
        ])
        
        self.view = containerView
    }
    
    @objc private func cancelAction() {
        completionHandler?(nil)
        dismiss(nil)
    }
    
    @objc private func confirmAction() {
        let selectedRow = tableView.selectedRow
        if selectedRow >= 0 {
            selectedAppURL = applications[selectedRow]
            if defaultAppCheckbox.state == .on {
                completionHandler?(selectedAppURL)
            } else {
                dismiss(nil)
            }
        }
        dismiss(nil)
    }
}

// MARK: - NSTableViewDelegate & NSTableViewDataSource
extension AppSelectionViewController: NSTableViewDelegate, NSTableViewDataSource {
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
            
            // 设置单元格内部约束
            if let cell = cell {
                NSLayoutConstraint.activate([
                    // 图标约束
                    imageView.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 17),
                    imageView.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
                    imageView.widthAnchor.constraint(equalToConstant: 20),
                    imageView.heightAnchor.constraint(equalToConstant: 20),
                    
                    // 文本约束
                    textField.leadingAnchor.constraint(equalTo: imageView.trailingAnchor, constant: 16),
                    textField.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -8),
                    textField.centerYAnchor.constraint(equalTo: cell.centerYAnchor)
                ])
            }
            
            cell?.imageView = imageView
            cell?.textField = textField
        }
        
        // 设置应用程序图标和名称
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
