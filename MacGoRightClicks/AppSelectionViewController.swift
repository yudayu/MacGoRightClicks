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
    
    // 修改初始化方法，添加UTI参数
    init(applications: [URL], fileUTI: String, completionHandler: @escaping (URL?) -> Void) {
        self.applications = applications
        self.fileUTI = fileUTI
        self.completionHandler = completionHandler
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
        containerView.frame = NSRect(x: 0, y: 0, width: 510, height: 400)
        
        // 创建滚动视图和表格视图
        let scrollView = NSScrollView(frame: NSRect(x: 20, y: 60, width: 360, height: 200))
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.drawsBackground = false
        scrollView.backgroundColor = .clear
        
        tableView = NSTableView()
        tableView.addTableColumn(NSTableColumn(identifier: NSUserInterfaceItemIdentifier("AppColumn")))
        tableView.headerView = nil
        tableView.delegate = self
        tableView.dataSource = self
        tableView.allowsMultipleSelection = false
        tableView.backgroundColor = .clear
        tableView.enclosingScrollView?.drawsBackground = false
        
        scrollView.documentView = tableView
        containerView.addSubview(scrollView)
        
        // 创建按钮
        let cancelButton = NSButton(frame: NSRect(x: containerView.frame.width - 180, y: 20, width: 70, height: 24))
        cancelButton.title = "取消"
        cancelButton.bezelStyle = .rounded
        cancelButton.target = self
        cancelButton.action = #selector(cancelAction)
        containerView.addSubview(cancelButton)
        
        let confirmButton = NSButton(frame: NSRect(x: containerView.frame.width - 90, y: 20, width: 70, height: 24))
        confirmButton.title = "确定"
        confirmButton.bezelStyle = .rounded
        confirmButton.target = self
        confirmButton.action = #selector(confirmAction)
        containerView.addSubview(confirmButton)
        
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
            completionHandler?(selectedAppURL)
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
            imageView.frame = NSRect(x: 0, y: 0, width: 32, height: 32)
            cell?.addSubview(imageView)
            
            let textField = NSTextField()
            textField.frame = NSRect(x: 40, y: 8, width: 300, height: 17)
            textField.isBezeled = false
            textField.drawsBackground = false
            textField.isEditable = false
            textField.isSelectable = false
            cell?.addSubview(textField)
            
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
        return 40
    }
} 
