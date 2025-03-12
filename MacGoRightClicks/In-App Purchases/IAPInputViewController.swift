//
//  IAPInputViewController.swift
//  MacGo右键
//
//  Created by Yu Dayu on 2025/3/10.
//

import Cocoa
import StoreKit

class IAPInputViewController: NSViewController {
    
    // MARK: - 属性
    
    private var products: [SKProduct] = []
    private var selectedProduct: IAPProduct = .annualSubscription
    private var isLoading = false
    
    // UI元素
    private lazy var loadingIndicator: NSProgressIndicator = {
        let indicator = NSProgressIndicator()
        indicator.style = .spinning
        indicator.controlSize = .regular
        indicator.isIndeterminate = true
        indicator.isHidden = true
        return indicator
    }()
    
    private lazy var titleLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("订购", comment: "Purchase title"))
        label.font = NSFont.systemFont(ofSize: 24, weight: .bold)
        label.alignment = .center
        return label
    }()
    
    private lazy var annualSubscriptionView = createOptionView(
        title: "¥ 18",
        subtitle: NSLocalizedString("连续包年", comment: "Annual subscription"),
        tag: 0
    )
    
    private lazy var lifetimeAccessView = createOptionView(
        title: "¥ 68",
        subtitle: NSLocalizedString("终身会员", comment: "Lifetime access"),
        tag: 1
    )
    
    private lazy var purchaseButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("购买", comment: "Purchase button"), 
                            target: self, 
                            action: #selector(purchaseButtonClicked))
        button.bezelStyle = .regularSquare
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor(red: 0.8, green: 0.7, blue: 0.5, alpha: 1.0).cgColor
        button.layer?.cornerRadius = 5
        button.font = NSFont.systemFont(ofSize: 16, weight: .medium)
        return button
    }()
    
    private lazy var restoreButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("恢复购买", comment: "Restore purchase button"), 
                            target: self, 
                            action: #selector(restoreButtonClicked))
        button.bezelStyle = .regularSquare
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor(white: 0.2, alpha: 1.0).cgColor
        button.layer?.cornerRadius = 5
        button.font = NSFont.systemFont(ofSize: 16, weight: .medium)
        button.contentTintColor = NSColor.white
        return button
    }()
    
    private lazy var bottomInfoLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("已经购买过的用户，请单击恢复购买", comment: "Bottom info text"))
        label.font = NSFont.systemFont(ofSize: 12)
        label.textColor = NSColor.secondaryLabelColor
        label.alignment = .center
        label.isEditable = false
        label.isBordered = false
        label.backgroundColor = .clear
        return label
    }()
    
    private lazy var termsButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("隐私政策 & 使用条款", comment: "Terms button"), 
                            target: self, 
                            action: #selector(termsButtonClicked))
        button.bezelStyle = .inline
        button.isBordered = false
        button.font = NSFont.systemFont(ofSize: 12)
        button.contentTintColor = NSColor.secondaryLabelColor
        return button
    }()
    
    // 回调
    var purchaseCompletionHandler: ((Bool) -> Void)?
    
    // MARK: - 生命周期
    
    override func loadView() {
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 500, height: 600))
        self.view.wantsLayer = true
        self.view.layer?.backgroundColor = NSColor(calibratedWhite: 0.95, alpha: 1.0).cgColor
        self.view.layer?.cornerRadius = 10
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        loadProducts()
    }
    
    // MARK: - UI设置
    
    private func setupUI() {
        // 添加子视图
        [titleLabel, loadingIndicator, annualSubscriptionView, lifetimeAccessView,
         purchaseButton, restoreButton, bottomInfoLabel, termsButton].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview($0)
        }
        
        // 创建选项容器
        let optionsContainer = NSView()
        optionsContainer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(optionsContainer)
        optionsContainer.addSubview(annualSubscriptionView)
        optionsContainer.addSubview(lifetimeAccessView)
        
        // 布局约束
        NSLayoutConstraint.activate([
            // 标题
            titleLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 30),
            titleLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            // 选项容器
            optionsContainer.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 50),
            optionsContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 50),
            optionsContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -50),
            optionsContainer.heightAnchor.constraint(equalToConstant: 200),
            
            // 年度订阅选项
            annualSubscriptionView.leadingAnchor.constraint(equalTo: optionsContainer.leadingAnchor),
            annualSubscriptionView.topAnchor.constraint(equalTo: optionsContainer.topAnchor),
            annualSubscriptionView.widthAnchor.constraint(equalTo: optionsContainer.widthAnchor, multiplier: 0.45),
            annualSubscriptionView.heightAnchor.constraint(equalTo: optionsContainer.heightAnchor),
            
            // 终身会员选项
            lifetimeAccessView.trailingAnchor.constraint(equalTo: optionsContainer.trailingAnchor),
            lifetimeAccessView.topAnchor.constraint(equalTo: optionsContainer.topAnchor),
            lifetimeAccessView.widthAnchor.constraint(equalTo: optionsContainer.widthAnchor, multiplier: 0.45),
            lifetimeAccessView.heightAnchor.constraint(equalTo: optionsContainer.heightAnchor),
            
            // 购买按钮
            purchaseButton.topAnchor.constraint(equalTo: optionsContainer.bottomAnchor, constant: 40),
            purchaseButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 50),
            purchaseButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -50),
            purchaseButton.heightAnchor.constraint(equalToConstant: 44),
            
            // 恢复购买按钮
            restoreButton.topAnchor.constraint(equalTo: purchaseButton.bottomAnchor, constant: 20),
            restoreButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 50),
            restoreButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -50),
            restoreButton.heightAnchor.constraint(equalToConstant: 44),
            
            // 底部信息标签
            bottomInfoLabel.topAnchor.constraint(equalTo: restoreButton.bottomAnchor, constant: 15),
            bottomInfoLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            bottomInfoLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            
            // 隐私政策和使用条款按钮
            termsButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -20),
            termsButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            // 加载指示器
            loadingIndicator.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            loadingIndicator.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
        
        // 默认选中第一个选项
        updateSelectionUI()
    }
    
    private func createOptionView(title: String, subtitle: String, tag: Int) -> NSView {
        let optionView = NSView()
        optionView.wantsLayer = true
        optionView.layer?.backgroundColor = NSColor(white: 0.3, alpha: 1.0).cgColor
        optionView.layer?.cornerRadius = 10
        
        // 价格标签
        let priceLabel = NSTextField(labelWithString: title)
        priceLabel.font = NSFont.systemFont(ofSize: 36, weight: .bold)
        priceLabel.textColor = NSColor(red: 0.8, green: 0.7, blue: 0.5, alpha: 1.0)
        priceLabel.alignment = .center
        priceLabel.isEditable = false
        priceLabel.isBordered = false
        priceLabel.backgroundColor = .clear
        priceLabel.translatesAutoresizingMaskIntoConstraints = false
        optionView.addSubview(priceLabel)
        
        // 分隔线
        let separator = NSBox()
        separator.boxType = .separator
        separator.translatesAutoresizingMaskIntoConstraints = false
        optionView.addSubview(separator)
        
        // 副标题标签
        let subtitleLabel = NSTextField(labelWithString: subtitle)
        subtitleLabel.font = NSFont.systemFont(ofSize: 14)
        subtitleLabel.textColor = NSColor.white
        subtitleLabel.alignment = .center
        subtitleLabel.isEditable = false
        subtitleLabel.isBordered = false
        subtitleLabel.backgroundColor = .clear
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        optionView.addSubview(subtitleLabel)
        
        // 选中标记
        let checkmarkView = NSImageView()
        checkmarkView.image = NSImage(named: "NSMenuOnStateTemplate")
        checkmarkView.contentTintColor = NSColor.white
        checkmarkView.isHidden = true
        checkmarkView.tag = 100 // 用于后续查找
        checkmarkView.translatesAutoresizingMaskIntoConstraints = false
        optionView.addSubview(checkmarkView)
        
        // 布局约束
        NSLayoutConstraint.activate([
            priceLabel.topAnchor.constraint(equalTo: optionView.topAnchor, constant: 30),
            priceLabel.centerXAnchor.constraint(equalTo: optionView.centerXAnchor),
            
            separator.topAnchor.constraint(equalTo: optionView.centerYAnchor, constant: 10),
            separator.leadingAnchor.constraint(equalTo: optionView.leadingAnchor, constant: 10),
            separator.trailingAnchor.constraint(equalTo: optionView.trailingAnchor, constant: -10),
            
            subtitleLabel.topAnchor.constraint(equalTo: separator.bottomAnchor, constant: 10),
            subtitleLabel.centerXAnchor.constraint(equalTo: optionView.centerXAnchor),
            
            checkmarkView.trailingAnchor.constraint(equalTo: optionView.trailingAnchor, constant: -10),
            checkmarkView.bottomAnchor.constraint(equalTo: optionView.bottomAnchor, constant: -10),
            checkmarkView.widthAnchor.constraint(equalToConstant: 20),
            checkmarkView.heightAnchor.constraint(equalToConstant: 20)
        ])
        
        // 添加点击手势
        let clickGesture = NSClickGestureRecognizer(target: self, action: #selector(optionViewClicked(_:)))
        optionView.addGestureRecognizer(clickGesture)
        //optionView.tag = tag
        
        return optionView
    }
    
    // MARK: - 数据加载
    
    private func loadProducts() {
        showLoading(true)
        
        Task {
            do {
                products = try await IAPManager.shared.loadProducts()
                updateProductPrices()
                updatePurchaseStatus()
                showLoading(false)
            } catch {
                showError(error)
                showLoading(false)
            }
        }
    }
    
    private func updateProductPrices() {
        // 更新年度订阅价格
        if let annualProduct = products.first(where: { $0.productIdentifier == IAPProduct.annualSubscription.rawValue }),
           let priceLabel = findPriceLabel(in: annualSubscriptionView) {
            priceLabel.stringValue = IAPManager.shared.formattedPrice(for: annualProduct)
        }
        
        // 更新终身会员价格
        if let lifetimeProduct = products.first(where: { $0.productIdentifier == IAPProduct.lifetimeAccess.rawValue }),
           let priceLabel = findPriceLabel(in: lifetimeAccessView) {
            priceLabel.stringValue = IAPManager.shared.formattedPrice(for: lifetimeProduct)
        }
    }
    
    private func findPriceLabel(in view: NSView) -> NSTextField? {
        view.subviews.first { $0 is NSTextField && ($0 as? NSTextField)?.stringValue.hasPrefix("¥") == true } as? NSTextField
    }
    
    // MARK: - UI更新
    
    private func showLoading(_ show: Bool) {
        isLoading = show
        loadingIndicator.isHidden = !show
        if show {
            loadingIndicator.startAnimation(nil)
        } else {
            loadingIndicator.stopAnimation(nil)
        }
    }
    
    private func updatePurchaseStatus() {
        let hasAccess = products.contains { IAPManager.shared.isPurchased(productIdentifier: $0.productIdentifier) }
        purchaseButton.isEnabled = !hasAccess
        purchaseButton.title = hasAccess ? NSLocalizedString("已购买", comment: "Already purchased") : NSLocalizedString("购买", comment: "Purchase")
    }
    
    private func updateSelectionUI() {
        // 更新年度订阅选项UI
        if let checkmarkView = annualSubscriptionView.viewWithTag(100) as? NSImageView {
            checkmarkView.isHidden = selectedProduct != .annualSubscription
        }
        annualSubscriptionView.layer?.borderWidth = selectedProduct == .annualSubscription ? 2 : 0
        annualSubscriptionView.layer?.borderColor = NSColor(red: 0.8, green: 0.7, blue: 0.5, alpha: 1.0).cgColor
        
        // 更新终身会员选项UI
        if let checkmarkView = lifetimeAccessView.viewWithTag(100) as? NSImageView {
            checkmarkView.isHidden = selectedProduct != .lifetimeAccess
        }
        lifetimeAccessView.layer?.borderWidth = selectedProduct == .lifetimeAccess ? 2 : 0
        lifetimeAccessView.layer?.borderColor = NSColor(red: 0.8, green: 0.7, blue: 0.5, alpha: 1.0).cgColor
    }
    
    // MARK: - 事件处理
    
    @objc private func optionViewClicked(_ gesture: NSClickGestureRecognizer) {
        guard let optionView = gesture.view else { return }
        selectedProduct = optionView.tag == 0 ? .annualSubscription : .lifetimeAccess
        updateSelectionUI()
    }
    
    @objc private func purchaseButtonClicked() {
        guard !products.isEmpty else {
            showAlert(title: NSLocalizedString("错误", comment: "Error"), 
                     message: NSLocalizedString("无法加载产品信息，请稍后再试", comment: "Cannot load products"))
            return
        }
        
        guard let product = products.first(where: { $0.productIdentifier == selectedProduct.rawValue }) else {
            showAlert(title: NSLocalizedString("错误", comment: "Error"), 
                     message: NSLocalizedString("无法找到所选产品", comment: "Cannot find selected product"))
            return
        }
        
        showLoading(true)
        
        Task {
            do {
                let result = try await IAPManager.shared.purchase(product)
                handlePurchaseResult(result)
            } catch {
                showError(error)
            }
            showLoading(false)
        }
    }
    
    @objc private func restoreButtonClicked() {
        showLoading(true)
        
        Task {
            do {
                let result = try await IAPManager.shared.restorePurchases()
                handlePurchaseResult(result)
            } catch {
                showError(error)
            }
            showLoading(false)
        }
    }
    
    @objc private func termsButtonClicked() {
        if let url = URL(string: "https://macgo.cn/privacy") {
            NSWorkspace.shared.open(url)
        }
    }
    
    // MARK: - 辅助方法
    
    private func handlePurchaseResult(_ result: IAPPurchaseResult) {
        switch result {
        case .success:
            showAlert(title: NSLocalizedString("谢谢", comment: "Thank you"), 
                     message: NSLocalizedString("您的购买已成功", comment: "Purchase successful"))
            updatePurchaseStatus()
            purchaseCompletionHandler?(true)
            
        case .failure(let error):
            if let error = error as? SKError, error.code != .paymentCancelled {
                showError(error)
            }
            purchaseCompletionHandler?(false)
            
        case .restored:
            showAlert(title: NSLocalizedString("成功", comment: "Success"), 
                     message: NSLocalizedString("您的购买已恢复", comment: "Purchase restored"))
            updatePurchaseStatus()
            purchaseCompletionHandler?(true)
            
        case .deferred:
            showAlert(title: NSLocalizedString("等待中", comment: "Pending"), 
                     message: NSLocalizedString("您的购买正在等待批准", comment: "Purchase pending"))
        }
    }
    
    private func showError(_ error: Error) {
        let message: String
        if let iapError = error as? IAPError {
            message = iapError.localizedDescription
        } else {
            message = error.localizedDescription
        }
        
        showAlert(title: NSLocalizedString("错误", comment: "Error"), message: message)
    }
    
    private func showAlert(title: String, message: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.addButton(withTitle: NSLocalizedString("确定", comment: "OK"))
        alert.beginSheetModal(for: self.view.window!) { _ in }
    }
}

