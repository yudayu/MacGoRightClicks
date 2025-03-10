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
    private var isLoading = true
    private var loadingIndicator: NSProgressIndicator!
    
    // 订阅选项视图
    private var annualSubscriptionView: NSView!
    private var lifetimeAccessView: NSView!
    
    // 选择状态
    private var selectedProductIndex: Int = 0 // 默认选择第一个产品（年度订阅）
    
    // 按钮
    private var purchaseButton: NSButton!
    private var restorePurchaseButton: NSButton!
    
    // 底部信息标签
    private var bottomInfoLabel: NSTextField!
    
    // 隐私政策和使用条款按钮
    private var termsButton: NSButton!
    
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
        
        // 判断用户是否已购买或订阅
        updatePurchaseStatus()
        
        // 监听购买状态变化通知
        setupNotifications()
    }
    
    // MARK: - UI设置
    
    private func setupUI() {
        // 标题
        let titleLabel = NSTextField(labelWithString: NSLocalizedString("订购", comment: "Purchase title"))
        titleLabel.font = NSFont.systemFont(ofSize: 24, weight: .bold)
        titleLabel.alignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(titleLabel)
        
        // 创建选项容器
        let optionsContainer = NSView()
        optionsContainer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(optionsContainer)
        
        // 创建年度订阅选项
        annualSubscriptionView = createOptionView(
            title: "¥ 18",
            subtitle: "连续包年",
            tag: 0
        )
        annualSubscriptionView.translatesAutoresizingMaskIntoConstraints = false
        optionsContainer.addSubview(annualSubscriptionView)
        
        // 创建终身会员选项
        lifetimeAccessView = createOptionView(
            title: "¥ 68",
            subtitle: "终身会员",
            tag: 1
        )
        lifetimeAccessView.translatesAutoresizingMaskIntoConstraints = false
        optionsContainer.addSubview(lifetimeAccessView)
        
        // 创建购买按钮
        purchaseButton = NSButton(title: NSLocalizedString("购买", comment: "Purchase button"), target: self, action: #selector(purchaseButtonClicked))
        purchaseButton.bezelStyle = .regularSquare
        purchaseButton.wantsLayer = true
        purchaseButton.layer?.backgroundColor = NSColor(red: 0.8, green: 0.7, blue: 0.5, alpha: 1.0).cgColor
        purchaseButton.layer?.cornerRadius = 5
        purchaseButton.font = NSFont.systemFont(ofSize: 16, weight: .medium)
        purchaseButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(purchaseButton)
        
        // 创建恢复购买按钮
        restorePurchaseButton = NSButton(title: NSLocalizedString("恢复购买", comment: "Restore purchase button"), target: self, action: #selector(restorePurchaseButtonClicked))
        restorePurchaseButton.bezelStyle = .regularSquare
        restorePurchaseButton.wantsLayer = true
        restorePurchaseButton.layer?.backgroundColor = NSColor(white: 0.2, alpha: 1.0).cgColor
        restorePurchaseButton.layer?.cornerRadius = 5
        restorePurchaseButton.font = NSFont.systemFont(ofSize: 16, weight: .medium)
        restorePurchaseButton.contentTintColor = NSColor.white
        restorePurchaseButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(restorePurchaseButton)
        
        // 底部信息标签
        bottomInfoLabel = NSTextField(labelWithString: NSLocalizedString("已经购买过的用户，请单击恢复购买", comment: "Bottom info text"))
        bottomInfoLabel.font = NSFont.systemFont(ofSize: 12)
        bottomInfoLabel.textColor = NSColor.secondaryLabelColor
        bottomInfoLabel.alignment = .center
        bottomInfoLabel.isEditable = false
        bottomInfoLabel.isBordered = false
        bottomInfoLabel.backgroundColor = .clear
        bottomInfoLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(bottomInfoLabel)
        
        // 隐私政策和使用条款按钮
        termsButton = NSButton(title: NSLocalizedString("隐私政策 & 使用条款", comment: "Terms button"), target: self, action: #selector(termsButtonClicked))
        termsButton.bezelStyle = .inline
        termsButton.isBordered = false
        termsButton.font = NSFont.systemFont(ofSize: 12)
        termsButton.contentTintColor = NSColor.secondaryLabelColor
        termsButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(termsButton)
        
        // 加载指示器
        loadingIndicator = NSProgressIndicator()
        loadingIndicator.style = .spinning
        loadingIndicator.controlSize = .regular
        loadingIndicator.isIndeterminate = true
        loadingIndicator.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(loadingIndicator)
        loadingIndicator.startAnimation(nil)
        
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
            restorePurchaseButton.topAnchor.constraint(equalTo: purchaseButton.bottomAnchor, constant: 20),
            restorePurchaseButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 50),
            restorePurchaseButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -50),
            restorePurchaseButton.heightAnchor.constraint(equalToConstant: 44),
            
            // 底部信息标签
            bottomInfoLabel.topAnchor.constraint(equalTo: restorePurchaseButton.bottomAnchor, constant: 15),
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
        isLoading = true
        
        IAPManager.shared.fetchProducts { [weak self] products in
            guard let self = self else { return }
            
            self.products = products
            self.isLoading = false
            self.loadingIndicator.stopAnimation(nil)
            self.loadingIndicator.isHidden = true
            
            // 更新UI显示产品价格
            self.updateProductPrices()
        }
    }
    
    private func updateProductPrices() {
        guard !products.isEmpty else { return }
        
        // 查找年度订阅产品
        if let annualProduct = products.first(where: { $0.productIdentifier == IAPProduct.annualSubscription.rawValue }) {
            if let priceLabel = findPriceLabel(in: annualSubscriptionView) {
                priceLabel.stringValue = "¥ \(IAPManager.shared.formattedPrice(for: annualProduct))"
            }
        }
        
        // 查找终身会员产品
        if let lifetimeProduct = products.first(where: { $0.productIdentifier == IAPProduct.lifetimeAccess.rawValue }) {
            if let priceLabel = findPriceLabel(in: lifetimeAccessView) {
                priceLabel.stringValue = "¥ \(IAPManager.shared.formattedPrice(for: lifetimeProduct))"
            }
        }
    }
    
    private func findPriceLabel(in view: NSView) -> NSTextField? {
        for subview in view.subviews {
            if let textField = subview as? NSTextField, 
               textField.stringValue.hasPrefix("¥") {
                return textField
            }
        }
        return nil
    }
    
    // MARK: - 购买状态
    
    /// 设置通知监听
    private func setupNotifications() {
        // 监听购买成功通知
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handlePurchaseSucceeded),
            name: .IAPPurchaseSucceeded,
            object: nil
        )
        
        // 监听恢复购买成功通知
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleRestoreSucceeded),
            name: .IAPRestoreSucceeded,
            object: nil
        )
    }
    
    /// 更新购买状态
    private func updatePurchaseStatus() {
        if IAPHelper.shared.hasPremiumAccess() {
            // 用户已购买高级功能，显示已购买状态
            purchaseButton.isEnabled = false
            purchaseButton.title = NSLocalizedString("已购买", comment: "Already purchased")
        } else {
            // 用户未购买高级功能
            purchaseButton.isEnabled = true
            purchaseButton.title = NSLocalizedString("购买", comment: "Purchase")
        }
    }
    
    // MARK: - 事件处理
    
    @objc private func optionViewClicked(_ gesture: NSClickGestureRecognizer) {
        guard let optionView = gesture.view else { return }
        
        selectedProductIndex = optionView.tag
        updateSelectionUI()
    }
    
    private func updateSelectionUI() {
        // 更新年度订阅选项UI
        if let checkmarkView = annualSubscriptionView.viewWithTag(100) as? NSImageView {
            checkmarkView.isHidden = selectedProductIndex != 0
        }
        
        // 更新终身会员选项UI
        if let checkmarkView = lifetimeAccessView.viewWithTag(100) as? NSImageView {
            checkmarkView.isHidden = selectedProductIndex != 1
        }
        
        // 添加选中边框
        annualSubscriptionView.layer?.borderWidth = selectedProductIndex == 0 ? 2 : 0
        annualSubscriptionView.layer?.borderColor = NSColor(red: 0.8, green: 0.7, blue: 0.5, alpha: 1.0).cgColor
        
        lifetimeAccessView.layer?.borderWidth = selectedProductIndex == 1 ? 2 : 0
        lifetimeAccessView.layer?.borderColor = NSColor(red: 0.8, green: 0.7, blue: 0.5, alpha: 1.0).cgColor
    }
    
    @objc private func purchaseButtonClicked() {
        guard !products.isEmpty else {
            showAlert(title: NSLocalizedString("错误", comment: "Error"), 
                     message: NSLocalizedString("无法加载产品信息，请稍后再试", comment: "Cannot load products"))
            return
        }
        
        // 根据选择的索引获取产品
        let productIdentifier = selectedProductIndex == 0 ? 
            IAPProduct.annualSubscription.rawValue : 
            IAPProduct.lifetimeAccess.rawValue
        
        guard let product = products.first(where: { $0.productIdentifier == productIdentifier }) else {
            showAlert(title: NSLocalizedString("错误", comment: "Error"), 
                     message: NSLocalizedString("无法找到所选产品", comment: "Cannot find selected product"))
            return
        }
        
        // 显示加载指示器
        loadingIndicator.isHidden = false
        loadingIndicator.startAnimation(nil)
        
        // 执行购买
        IAPManager.shared.purchase(product: product) { [weak self] status in
            guard let self = self else { return }
            
            self.loadingIndicator.stopAnimation(nil)
            self.loadingIndicator.isHidden = true
            
            switch status {
            case .purchased:
                self.showAlert(title: NSLocalizedString("谢谢", comment: "Thank you"), 
                              message: NSLocalizedString("您的购买已成功", comment: "Purchase successful"))
                self.updatePurchaseStatus()
                self.purchaseCompletionHandler?(true)
                
            case .failed(let error):
                if let error = error as? SKError, error.code != .paymentCancelled {
                    self.showAlert(title: NSLocalizedString("错误", comment: "Error"), 
                                  message: error.localizedDescription)
                }
                self.purchaseCompletionHandler?(false)
                
            case .restored:
                self.showAlert(title: NSLocalizedString("成功", comment: "Success"), 
                              message: NSLocalizedString("您的购买已恢复", comment: "Purchase restored"))
                self.updatePurchaseStatus()
                self.purchaseCompletionHandler?(true)
                
            case .deferred:
                self.showAlert(title: NSLocalizedString("等待中", comment: "Pending"), 
                              message: NSLocalizedString("您的购买正在等待批准", comment: "Purchase pending"))
                
            default:
                break
            }
        }
    }
    
    @objc private func restorePurchaseButtonClicked() {
        // 显示加载指示器
        loadingIndicator.isHidden = false
        loadingIndicator.startAnimation(nil)
        
        // 执行恢复购买
        IAPManager.shared.restorePurchases { [weak self] status in
            guard let self = self else { return }
            
            self.loadingIndicator.stopAnimation(nil)
            self.loadingIndicator.isHidden = true
            
            switch status {
            case .restored:
                self.showAlert(title: NSLocalizedString("成功", comment: "Success"), 
                              message: NSLocalizedString("您的购买已恢复", comment: "Purchase restored"))
                self.updatePurchaseStatus()
                self.purchaseCompletionHandler?(true)
                
            case .failed(let error):
                self.showAlert(title: NSLocalizedString("错误", comment: "Error"), 
                              message: error?.localizedDescription ?? NSLocalizedString("恢复购买失败", comment: "Restore failed"))
                self.purchaseCompletionHandler?(false)
                
            default:
                self.showAlert(title: NSLocalizedString("提示", comment: "Notice"), 
                              message: NSLocalizedString("没有可恢复的购买", comment: "No purchases to restore"))
                self.purchaseCompletionHandler?(false)
            }
        }
    }
    
    @objc private func termsButtonClicked() {
        // 打开隐私政策和使用条款页面
        if let url = URL(string: "https://macgo.cn/privacy") {
            NSWorkspace.shared.open(url)
        }
    }
    
    // MARK: - 通知处理
    
    @objc private func handlePurchaseSucceeded() {
        updatePurchaseStatus()
    }
    
    @objc private func handleRestoreSucceeded() {
        updatePurchaseStatus()
    }
    
    // MARK: - 辅助方法
    
    private func showAlert(title: String, message: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.addButton(withTitle: NSLocalizedString("确定", comment: "OK"))
        alert.beginSheetModal(for: self.view.window!) { _ in }
    }
}

