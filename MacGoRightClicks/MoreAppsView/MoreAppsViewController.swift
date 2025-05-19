//
//  MoreAppsViewController.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//


import Cocoa

class MoreAppsViewController: NSViewController {
    
    private var moreAppsView: MoreAppsView {
        return view as! MoreAppsView
    }
    
    private var appsInfo: [LinkAppInfo] = []
    
    private let containerView: NSView = {
            let view = InnerFrame() //InnerFrame
            view.wantsLayer = true
//            view.layer?.backgroundColor = NSColor.white.withAlphaComponent(0.6).cgColor
            view.layer?.cornerRadius = 10
            return view
        }()
    
    private let appsIcon: NSImageView = {
        let view = NSImageView(frame: CGRectMake(0, 0, 20, 20))
        view.image =  NSImage(named: "apps")
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    private let titleLabel: NSTextField = {
        let label = NSTextField(wrappingLabelWithString: NSLocalizedString("强大易用的Mac软件，装机必备", comment: "Powerful and easy-to-use Mac software, essential for your computer"))
        label.font = .systemFont(ofSize: 16)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private lazy var tableView: NSTableView = {
        let table = NSTableView()
        table.translatesAutoresizingMaskIntoConstraints = false
        table.backgroundColor = .clear
        table.headerView = nil // 不显示表头
        table.selectionHighlightStyle = .none
        table.rowHeight = 72 // 根据实际内容调整行高
        
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("AppColumn"))
        column.width = 508 // 与 containerView 宽度一致
        table.addTableColumn(column)
        
        table.delegate = self
        table.dataSource = self
        
        // 注册点击事件
        table.target = self
        table.action = #selector(tableViewClicked(_:))
        
        return table
    }()
    
    private lazy var scrollView: NSScrollView = {
        let scroll = NSScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.hasVerticalScroller = true
        scroll.borderType = .noBorder
        scroll.backgroundColor = .clear
        scroll.drawsBackground = false
        scroll.documentView = tableView
        return scroll
    }()
    
    override func loadView() {
        self.view = MoreAppsView(frame: NSRect(x: 0, y: 0, width: 558, height: 660))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        // 拉取外链应用列表
        NetworkService.shared.fetchLinkList(forceRefresh: false) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let apps):
                    self?.appsInfo = apps
                    self?.tableView.reloadData()
                case .failure(let error):
                    // 可根据需要弹窗或提示
                    print("获取外链应用失败: \(error)")
                }
            }
        }
    }
    
    private func setupUI() {
        view.addSubview(containerView)
        containerView.frame = NSRect(x: 25, y: 24, width: 508, height: 559)
        
        containerView.addSubview(scrollView)
        
        self.view.addSubview(appsIcon)
        self.view.addSubview(titleLabel)
        
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: containerView.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: containerView.bottomAnchor),
            
            appsIcon.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 25),
            appsIcon.topAnchor.constraint(equalTo: view.topAnchor, constant: 30),
            appsIcon.widthAnchor.constraint(equalToConstant: 20),
            appsIcon.heightAnchor.constraint(equalToConstant: 20),
            
            titleLabel.centerYAnchor.constraint(equalTo: appsIcon.centerYAnchor),
            titleLabel.leadingAnchor.constraint(equalTo: appsIcon.trailingAnchor, constant: 12),
            titleLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant:  -24),
        ])
        
    }
    
    @objc private func tableViewClicked(_ sender: NSTableView) {
        let row = sender.clickedRow
        guard row >= 0, row < appsInfo.count else { return }
        let appInfo = appsInfo[row]
        
        if let url = URL(string: appInfo.appUrl) {
            NSWorkspace.shared.open(url)
        }
    }
}

// MARK: - NSTableViewDelegate & NSTableViewDataSource
extension MoreAppsViewController: NSTableViewDelegate, NSTableViewDataSource {
    func numberOfRows(in tableView: NSTableView) -> Int {
        return appsInfo.count
    }
    
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let cellIdentifier = NSUserInterfaceItemIdentifier("AppCell")
        
        var cell = tableView.makeView(withIdentifier: cellIdentifier, owner: self) as? AppTableCellView
        if cell == nil {
            cell = AppTableCellView()
            cell?.identifier = cellIdentifier
        }
        
        let appInfo = appsInfo[row]
        cell?.configure(with: appInfo)
        
        return cell
    }
    
    func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> CGFloat {
        return 72 // 根据实际内容调整行高
    }
}

struct AppInfo {
    let icon: String
    let title: String
    let subtitle: String
    let link: String
}
