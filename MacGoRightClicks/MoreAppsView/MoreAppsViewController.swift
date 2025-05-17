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
    
    private let appsInfo: [AppInfo] = [
        AppInfo(icon: "macgo_barwizard", 
                title: NSLocalizedString("MacGO菜单魔方", comment: "MacGO Menu Wizard"), 
                subtitle: NSLocalizedString("Mac用户的得力伙伴。整合多样功能于菜单栏，一键快捷操作，高效管理系统，便捷随心掌控。", comment: "A powerful companion for Mac users. Integrates various functions in the menu bar, one-click quick operation, efficient system management, convenient control."), 
                link: "http://www.macgo.cn/barwizard"),
        AppInfo(icon: "macgo_inputmethodswitching", 
                title: NSLocalizedString("MacGO自动切换输入法", comment: "MacGO Auto Input Method Switching"), 
                subtitle: NSLocalizedString("辅助应用可智能检测匹配设置好的应用自动切换输入法，提高打字效率，优化用户体验，适合多语言用户使用，操作简便。", comment: "The assistant app can intelligently detect and match the set applications to automatically switch input methods, improve typing efficiency, optimize user experience, suitable for multilingual users, and is easy to operate."), 
                link: "http://www.macgo.cn/glideIme"),
        AppInfo(icon:"mago_rec", 
                title: NSLocalizedString("MacGO录屏", comment: "MacGO Screen Recorder"), 
                subtitle: NSLocalizedString("功能强大，操作简便。可高清录制屏幕内容，满足多种录屏需求，是Mac 用户的得力助手。", comment: "Powerful and easy to operate. It can record screen content in high definition, meet various screen recording needs, and is a powerful assistant for Mac users."), 
                link: "http://www.macgo.cn/pixelhaven"),
        AppInfo(icon:"macgo_zippro", 
                title: NSLocalizedString("MacGO解压缩", comment: "MacGO Zip Pro"), 
                subtitle: NSLocalizedString("功能齐全的Mac解压缩工具，支持大部分格式的压缩包处理，并可以压缩文件为指定格式，高效稳定，轻松应对各类文件压缩格式需求。", comment: "A full-featured Mac compression tool that supports the processing of most compressed package formats and can compress files into specified formats, efficient and stable, easily handling various file compression format requirements."), 
                link: "http://www.macgo.cn/nexazippro")
    ]
    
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
        
        if let url = URL(string: appInfo.link) {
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
