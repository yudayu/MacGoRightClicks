import Cocoa
import StoreKit

class IAPViewController: NSViewController {
    // MARK: - 属性
    
    private var products: [SKProduct] = []
    private var isLoading = true
    private var loadingIndicator: NSProgressIndicator!
    private var tableView: NSTableView!
    private var scrollView: NSScrollView!
    private var restoreButton: NSButton!
    private var closeButton: NSButton!
    
    // MARK: - 生命周期
    
    override func loadView() {
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 500, height: 400))
        self.view.wantsLayer = true
        self.view.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupUI()
        loadProducts()
    }
    
    // MARK: - UI设置
    
    private func setupUI() {
        // 标题
        let titleLabel = NSTextField(labelWithString: NSLocalizedString("Upgrade Options", comment: "IAP view title"))
        titleLabel.font = NSFont.systemFont(ofSize: 20, weight: .bold)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(titleLabel)
        
        // 描述
        let descriptionLabel = NSTextField(wrappingLabelWithString: NSLocalizedString("Upgrade to unlock all features and support future development.", comment: "IAP view description"))
        descriptionLabel.font = NSFont.systemFont(ofSize: 14)
        descriptionLabel.textColor = NSColor.secondaryLabelColor
        descriptionLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(descriptionLabel)
        
        // 表格视图
        setupTableView()
        
        // 加载指示器
        loadingIndicator = NSProgressIndicator()
        loadingIndicator.style = .spinning
        loadingIndicator.controlSize = .regular
        loadingIndicator.isIndeterminate = true
        loadingIndicator.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(loadingIndicator)
        loadingIndicator.startAnimation(nil)
        
        // 恢复购买按钮
        restoreButton = NSButton(title: NSLocalizedString("Restore Purchases", comment: "Restore purchases button"), target: self, action: #selector(restorePurchases))
        restoreButton.bezelStyle = .rounded
        restoreButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(restoreButton)
        
        // 关闭按钮
        closeButton = NSButton(title: NSLocalizedString("Close", comment: "Close button"), target: self, action: #selector(closeView))
        closeButton.bezelStyle = .rounded
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(closeButton)
        
        // 布局约束
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 20),
            titleLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            titleLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            
            descriptionLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 10),
            descriptionLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            descriptionLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            
            scrollView.topAnchor.constraint(equalTo: descriptionLabel.bottomAnchor, constant: 20),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            scrollView.heightAnchor.constraint(equalToConstant: 200),
            
            loadingIndicator.centerXAnchor.constraint(equalTo: scrollView.centerXAnchor),
            loadingIndicator.centerYAnchor.constraint(equalTo: scrollView.centerYAnchor),
            
            restoreButton.topAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: 20),
            restoreButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            
            closeButton.topAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: 20),
            closeButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20)
        ])
    }
    
    private func setupTableView() {
        // 创建表格视图
        tableView = NSTableView()
        tableView.backgroundColor = NSColor.clear
        tableView.selectionHighlightStyle = .none
        tableView.rowHeight = 80
        
        // 创建列
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("ProductColumn"))
        column.width = 460
        tableView.addTableColumn(column)
        
        // 设置代理和数据源
        tableView.delegate = self
        tableView.dataSource = self
        
        // 创建滚动视图
        scrollView = NSScrollView()
        scrollView.documentView = tableView
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        
        view.addSubview(scrollView)
    }
    
    // MARK: - 数据加载
    
    private func loadProducts() {
        isLoading = true
        tableView.reloadData()
        
        IAPManager.shared.fetchProducts { [weak self] products in
            guard let self = self else { return }
            
            self.products = products
            self.isLoading = false
            self.loadingIndicator.stopAnimation(nil)
            self.loadingIndicator.isHidden = true
            self.tableView.reloadData()
        }
    }
    
    // MARK: - 操作
    
    @objc private func restorePurchases() {
        loadingIndicator.isHidden = false
        loadingIndicator.startAnimation(nil)
        
        IAPManager.shared.restorePurchases { [weak self] status in
            guard let self = self else { return }
            
            self.loadingIndicator.stopAnimation(nil)
            self.loadingIndicator.isHidden = true
            
            switch status {
            case .restored:
                self.showAlert(title: NSLocalizedString("Success", comment: "Alert title"),
                               message: NSLocalizedString("Your purchases have been restored.", comment: "Restore success message"))
                self.tableView.reloadData()
                
            case .failed(let error):
                self.showAlert(title: NSLocalizedString("Error", comment: "Alert title"),
                               message: error?.localizedDescription ?? NSLocalizedString("Failed to restore purchases.", comment: "Restore error message"))
                
            default:
                self.showAlert(title: NSLocalizedString("Notice", comment: "Alert title"),
                               message: NSLocalizedString("No purchases to restore.", comment: "No purchases message"))
            }
        }
    }
    
    @objc private func closeView() {
        self.dismiss(nil)
    }
    
    private func purchaseProduct(_ product: SKProduct) {
        loadingIndicator.isHidden = false
        loadingIndicator.startAnimation(nil)
        
        IAPManager.shared.purchase(product: product) { [weak self] status in
            guard let self = self else { return }
            
            self.loadingIndicator.stopAnimation(nil)
            self.loadingIndicator.isHidden = true
            
            switch status {
            case .purchased:
                self.showAlert(title: NSLocalizedString("Thank You", comment: "Purchase success title"),
                               message: NSLocalizedString("Your purchase was successful.", comment: "Purchase success message"))
                self.tableView.reloadData()
                
            case .failed(let error):
                if let error = error as? SKError, error.code != .paymentCancelled {
                    self.showAlert(title: NSLocalizedString("Error", comment: "Alert title"),
                                   message: error.localizedDescription)
                }
                
            case .restored:
                self.showAlert(title: NSLocalizedString("Success", comment: "Alert title"),
                               message: NSLocalizedString("Your purchase has been restored.", comment: "Restore success message"))
                self.tableView.reloadData()
                
            case .deferred:
                self.showAlert(title: NSLocalizedString("Pending", comment: "Alert title"),
                               message: NSLocalizedString("Your purchase is pending approval.", comment: "Purchase pending message"))
                
            default:
                break
            }
        }
    }
    
    private func showAlert(title: String, message: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.addButton(withTitle: NSLocalizedString("OK", comment: "OK button"))
        alert.beginSheetModal(for: self.view.window!) { _ in }
    }
}

// MARK: - NSTableViewDelegate & NSTableViewDataSource
extension IAPViewController: NSTableViewDelegate, NSTableViewDataSource {
    func numberOfRows(in tableView: NSTableView) -> Int {
        return isLoading ? 0 : products.count
    }
    
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let product = products[row]
        
        // 创建单元格视图
        let cellView = NSView(frame: NSRect(x: 0, y: 0, width: tableView.frame.width, height: 80))
        
        // 产品名称
        let titleLabel = NSTextField(labelWithString: product.localizedTitle)
        titleLabel.font = NSFont.systemFont(ofSize: 16, weight: .bold)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        cellView.addSubview(titleLabel)
        
        // 产品描述
        let descriptionLabel = NSTextField(wrappingLabelWithString: product.localizedDescription)
        descriptionLabel.font = NSFont.systemFont(ofSize: 12)
        descriptionLabel.textColor = NSColor.secondaryLabelColor
        descriptionLabel.translatesAutoresizingMaskIntoConstraints = false
        cellView.addSubview(descriptionLabel)
        
        // 产品价格
        let priceLabel = NSTextField(labelWithString: IAPManager.shared.formattedPrice(for: product))
        priceLabel.font = NSFont.systemFont(ofSize: 14, weight: .semibold)
        priceLabel.translatesAutoresizingMaskIntoConstraints = false
        cellView.addSubview(priceLabel)
        
        // 购买按钮
        let isPurchased = IAPManager.shared.isPurchased(productIdentifier: product.productIdentifier)
        let buttonTitle = isPurchased ? NSLocalizedString("Purchased", comment: "Purchased button") : NSLocalizedString("Buy", comment: "Buy button")
        
        let buyButton = NSButton(title: buttonTitle, target: self, action: #selector(buyButtonClicked(_:)))
        buyButton.bezelStyle = .rounded
        buyButton.translatesAutoresizingMaskIntoConstraints = false
        buyButton.tag = row
        buyButton.isEnabled = !isPurchased
        
        if isPurchased {
            buyButton.contentTintColor = NSColor.systemGreen
        }
        
        cellView.addSubview(buyButton)
        
        // 布局约束
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: cellView.topAnchor, constant: 10),
            titleLabel.leadingAnchor.constraint(equalTo: cellView.leadingAnchor, constant: 10),
            titleLabel.trailingAnchor.constraint(equalTo: buyButton.leadingAnchor, constant: -10),
            
            descriptionLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 5),
            descriptionLabel.leadingAnchor.constraint(equalTo: cellView.leadingAnchor, constant: 10),
            descriptionLabel.trailingAnchor.constraint(equalTo: buyButton.leadingAnchor, constant: -10),
            descriptionLabel.bottomAnchor.constraint(lessThanOrEqualTo: cellView.bottomAnchor, constant: -10),
            
            priceLabel.leadingAnchor.constraint(equalTo: cellView.leadingAnchor, constant: 10),
            priceLabel.bottomAnchor.constraint(equalTo: cellView.bottomAnchor, constant: -10),
            
            buyButton.trailingAnchor.constraint(equalTo: cellView.trailingAnchor, constant: -10),
            buyButton.centerYAnchor.constraint(equalTo: cellView.centerYAnchor),
            buyButton.widthAnchor.constraint(equalToConstant: 100)
        ])
        
        // 添加分隔线
        if row < products.count - 1 {
            let separator = NSBox()
            separator.boxType = .separator
            separator.translatesAutoresizingMaskIntoConstraints = false
            cellView.addSubview(separator)
            
            NSLayoutConstraint.activate([
                separator.leadingAnchor.constraint(equalTo: cellView.leadingAnchor),
                separator.trailingAnchor.constraint(equalTo: cellView.trailingAnchor),
                separator.bottomAnchor.constraint(equalTo: cellView.bottomAnchor),
                separator.heightAnchor.constraint(equalToConstant: 1)
            ])
        }
        
        return cellView
    }
    
    @objc func buyButtonClicked(_ sender: NSButton) {
        let product = products[sender.tag]
        purchaseProduct(product)
    }
} 