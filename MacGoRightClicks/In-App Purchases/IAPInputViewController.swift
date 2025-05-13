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
        label.font = NSFont.systemFont(ofSize: 14, weight: .medium)
//        label.textColor = .black
        label.alignment = .center
        return label
    }()
    
    private lazy var annualSubscriptionView = createOptionView(
        title: "¥ 18",
        subtitle: NSLocalizedString("连续包年", comment: "Annual subscription"),
        tag: 0
    )
    
    private lazy var oneYearView = createOptionView(
        title: "¥ 28",
        subtitle: NSLocalizedString("1年会员", comment: "One year"),
        tag: 1
    )
    
    private lazy var lifetimeAccessView = createOptionView(
        title: "¥ 68",
        subtitle: NSLocalizedString("终身会员", comment: "Lifetime access"),
        tag: 2
    )
    
    private lazy var purchaseButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("购买", comment: "Purchase button"), 
                            target: self, 
                            action: #selector(purchaseButtonClicked))
        button.bezelStyle = .texturedRounded
        button.isBordered = false
        button.wantsLayer = true
        let layer = CAGradientLayer()
        layer.colors = [NSColor(red: 0.831, green: 0.694, blue: 0.569, alpha: 1).cgColor,
                         NSColor(red: 0.327, green: 0.263, blue: 0.204, alpha: 1).cgColor]
        layer.locations = [0, 1]
        layer.startPoint = CGPoint(x: -0.06, y: 1.08)  // Y 轴翻转
        layer.endPoint = CGPoint(x: 0.97, y: -0.13)    // Y 轴翻转
        
        button.layer = layer
        button.layer?.cornerRadius = 15
        button.font = NSFont.systemFont(ofSize: 14, weight: .medium)
        button.contentTintColor = NSColor.white
        return button
    }()
    
    private lazy var restoreButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("恢复购买", comment: "Restore purchase button"), //恢复购买
                            target: self,
                            action: #selector(restoreButtonClicked))
        button.bezelStyle = .texturedRounded
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor(red: 0.204, green: 0.204, blue: 0.204, alpha: 1.0).cgColor
        button.layer?.cornerRadius = 15
        button.font = NSFont.systemFont(ofSize: 14, weight: .medium)
        button.contentTintColor = NSColor.white
        return button
    }()
    
    private lazy var bottomInfoLabel: NSTextField = {
        let label = NSTextField(labelWithString: NSLocalizedString("已经购买过的用户，请单击恢复购买", comment: "Bottom info text"))
        label.font = NSFont.systemFont(ofSize: 10)
        label.textColor = .secondaryLabelColor
        label.alignment = .center
        label.isEditable = false
        label.isBordered = false
        label.backgroundColor = .clear
        return label
    }()
    
    private lazy var privacyPolicyButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("隐私政策", comment: "Privacy Policy button"), 
                            target: self, 
                            action: #selector(privacyPolicyButtonClicked))
        button.bezelStyle = .inline
        button.isBordered = false
        button.font = NSFont.systemFont(ofSize: 12)
        button.contentTintColor = .secondaryLabelColor
        // 文字靠右
        button.alignment = .right
        return button
    }()
    
    private lazy var termsButton: NSButton = {
        let button = NSButton(title: NSLocalizedString("使用条款", comment: "Terms button"), 
                            target: self, 
                            action: #selector(termsButtonClicked))
        button.bezelStyle = .inline
        button.isBordered = false
        button.font = NSFont.systemFont(ofSize: 12)
        button.contentTintColor = .secondaryLabelColor
        // 文字靠左
        button.alignment = .left
        return button
    }()
    
    // 回调
    var purchaseCompletionHandler: ((Bool) -> Void)?
    
    // MARK: - 生命周期
    
    override func loadView() {
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 558, height: 660))
        self.view.wantsLayer = true
        self.view.layer?.cornerRadius = 10
        self.view.layer?.backgroundColor = NSColor(red: 0.965, green: 0.965, blue: 0.965, alpha: 0.84).cgColor
        // 创建 NSVisualEffectView
        let visualEffectView = NSVisualEffectView(frame: self.view.bounds)
        visualEffectView.wantsLayer = true

        // 设置模糊效果
        visualEffectView.blendingMode = .behindWindow  // 设定模糊效果类型
        visualEffectView.material = .titlebar     // 选择适当的材质效果，例如 .light, .dark, .titlebar, .fullScreenUI 等
        visualEffectView.state = .followsWindowActiveState              // 激活毛玻璃效果（可用 .inactive，或 .active）

        // 添加到当前视图
        self.view.addSubview(visualEffectView)

        // 设置毛玻璃视图层级，确保它在最上层
        self.view.layer?.insertSublayer(visualEffectView.layer!, at: 0)
    }
    
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        loadProducts()
    }
    
    // MARK: - UI设置
    
    private func setupUI() {
        
        // 添加子视图
        [titleLabel, loadingIndicator, annualSubscriptionView, oneYearView, lifetimeAccessView,
         purchaseButton, restoreButton, bottomInfoLabel, privacyPolicyButton, termsButton].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview($0)
        }
        
        annualSubscriptionView.state = .on
        oneYearView.state = .off
        lifetimeAccessView.state = .off
        
        // 创建选项容器
        let optionsContainer = NSView()
        optionsContainer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(optionsContainer)
        optionsContainer.addSubview(annualSubscriptionView)
        optionsContainer.addSubview(oneYearView)
        optionsContainer.addSubview(lifetimeAccessView)
        annualSubscriptionView.isHidden = true
        oneYearView.isHidden = true
        lifetimeAccessView.isHidden = true
        
        // 信息图标
        let infoImageView = NSImageView()
        infoImageView.image = NSImage(named: "info")
        infoImageView.contentTintColor = NSColor.secondaryLabelColor
        infoImageView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(infoImageView)
        
        // 布局约束
        NSLayoutConstraint.activate([
            // 标题
            titleLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 16),
            titleLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            // 选项容器
            optionsContainer.topAnchor.constraint(equalTo: view.topAnchor, constant: 137),
            optionsContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 40),
            optionsContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -40),
            optionsContainer.heightAnchor.constraint(equalToConstant: 148),
            
            // 年度订阅选项
            annualSubscriptionView.leadingAnchor.constraint(equalTo: optionsContainer.leadingAnchor),
            annualSubscriptionView.topAnchor.constraint(equalTo: optionsContainer.topAnchor),
            annualSubscriptionView.widthAnchor.constraint(equalToConstant: 148),
            annualSubscriptionView.heightAnchor.constraint(equalToConstant: 148),
            
            // 一年会员选项
            oneYearView.centerXAnchor.constraint(equalTo: optionsContainer.centerXAnchor),
            oneYearView.topAnchor.constraint(equalTo: optionsContainer.topAnchor),
            oneYearView.widthAnchor.constraint(equalToConstant: 148),
            oneYearView.heightAnchor.constraint(equalToConstant: 148),
            
            // 终身会员选项
            lifetimeAccessView.trailingAnchor.constraint(equalTo: optionsContainer.trailingAnchor),
            lifetimeAccessView.topAnchor.constraint(equalTo: optionsContainer.topAnchor),
            lifetimeAccessView.widthAnchor.constraint(equalToConstant: 148),
            lifetimeAccessView.heightAnchor.constraint(equalToConstant: 148),
            
            // 购买按钮
            purchaseButton.topAnchor.constraint(equalTo: view.topAnchor, constant: 354),
            purchaseButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 90),
            purchaseButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -90),
            purchaseButton.heightAnchor.constraint(equalToConstant: 30),
            
            // 恢复购买按钮
            restoreButton.topAnchor.constraint(equalTo: purchaseButton.bottomAnchor, constant: 24),
            restoreButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 90),
            restoreButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -90),
            restoreButton.heightAnchor.constraint(equalToConstant: 30),
            
            // 底部信息标签
            bottomInfoLabel.topAnchor.constraint(equalTo: restoreButton.bottomAnchor, constant: 13),
            bottomInfoLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            bottomInfoLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            
            // 信息图标
            infoImageView.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -71.6),
            infoImageView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            infoImageView.widthAnchor.constraint(equalToConstant: 14.41),
            infoImageView.heightAnchor.constraint(equalToConstant: 14.4),
            
            
            // 隐私政策和使用条款按钮
            privacyPolicyButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -47),
            // trailingAnchor 在view的x中心左5px
            privacyPolicyButton.trailingAnchor.constraint(equalTo: view.centerXAnchor, constant: -5),
            
            // 使用条款按钮
            termsButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -47),
            // leadingAnchor 在view的x中心右5px
            termsButton.leadingAnchor.constraint(equalTo: view.centerXAnchor, constant: 5),
            
            // 加载指示器
            loadingIndicator.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            loadingIndicator.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
        
        // 默认选中第一个选项
        updateSelectionUI()
    }
    
    private func createOptionView(title: String, subtitle: String, tag: Int) -> NSButton {
        let button = NSButton(frame: CGRect(x: 0, y: 0, width: 148, height: 148))
    
        // 加载 PNG 图片
        if let image = NSImage(named: "subscription_check_default") { //subscription_check_default
            button.image = image
            button.imageScaling = .scaleProportionallyUpOrDown // 保持图片比例
        }
        
        if let image = NSImage(named: "subscription_check_selected") {
            button.alternateImage = image
            button.imageScaling = .scaleProportionallyUpOrDown // 保持图片比例
        }

        // 移除默认样式，使按钮只显示图片
        button.bezelStyle = .regularSquare
        button.isBordered = false
        button.bezelStyle = .shadowlessSquare
        button.setButtonType(.toggle)
       
        // 将价格标签拆分为货币符号和数字
        let priceLabel = NSTextField(labelWithString: "")
        let priceText = NSMutableAttributedString()
        
        // 添加货币符号（小号字体）
        let currencyAttr = NSAttributedString(
            string: "¥ ",
            attributes: [
                .font: NSFont.systemFont(ofSize: 17, weight: .medium),
                .foregroundColor: NSColor(red: 0.833, green: 0.696, blue: 0.568, alpha: 1),
                .baselineOffset: 8 // 调整基线，使其与大号数字对齐
            ]
        )
        priceText.append(currencyAttr)
        
        // 添加价格数字（大号字体）
        let priceNumber = title.replacingOccurrences(of: "¥ ", with: "")
        let priceNumberAttr = NSAttributedString(
            string: priceNumber,
            attributes: [
                .font: NSFont.systemFont(ofSize: 39, weight: .medium),
                .foregroundColor: NSColor(red: 0.833, green: 0.696, blue: 0.568, alpha: 1)
            ]
        )
        priceText.append(priceNumberAttr)
        
        priceLabel.attributedStringValue = priceText
        priceLabel.alignment = .center
        priceLabel.isEditable = false
        priceLabel.isBordered = false
        priceLabel.backgroundColor = .clear
        priceLabel.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(priceLabel)
        
        // 副标题标签
        let subtitleLabel = NSTextField(labelWithString: subtitle)
        subtitleLabel.font = NSFont.systemFont(ofSize: 14)
        subtitleLabel.textColor = NSColor(red: 0.833, green: 0.696, blue: 0.568, alpha: 1)
        subtitleLabel.alignment = .center
        subtitleLabel.isEditable = false
        subtitleLabel.isBordered = false
        subtitleLabel.backgroundColor = .clear
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(subtitleLabel)
                
        // 布局约束
        NSLayoutConstraint.activate([
            priceLabel.topAnchor.constraint(equalTo: button.topAnchor, constant: 39),
            priceLabel.centerXAnchor.constraint(equalTo: button.centerXAnchor),
            
            subtitleLabel.bottomAnchor.constraint(equalTo: button.bottomAnchor, constant: -11),
            subtitleLabel.centerXAnchor.constraint(equalTo: button.centerXAnchor),
        ])
        
        // 添加点击手势
//        let clickGesture = NSClickGestureRecognizer(target: self, action: #selector(optionViewClicked(_:)))
//        optionView.addGestureRecognizer(clickGesture)
        
        button.target = self
        button.action = #selector(optionViewClicked(_:))
        
        button.tag = tag
        
        return button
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
            updateFormattedPrice(for: priceLabel, with: annualProduct)
            annualSubscriptionView.isHidden = false
        }
        
        // 更新一年会员价格
        if let oneYearProduct = products.first(where: { $0.productIdentifier == IAPProduct.oneYear.rawValue }),
           let priceLabel = findPriceLabel(in: oneYearView) {
            updateFormattedPrice(for: priceLabel, with: oneYearProduct)
            oneYearView.isHidden = false
        }
        
        // 更新终身会员价格
        if let lifetimeProduct = products.first(where: { $0.productIdentifier == IAPProduct.lifetimeAccess.rawValue }),
           let priceLabel = findPriceLabel(in: lifetimeAccessView) {
            updateFormattedPrice(for: priceLabel, with: lifetimeProduct)
            lifetimeAccessView.isHidden = false
        }
    }
    
    private func findPriceLabel(in view: NSView) -> NSTextField? {
        view.subviews.first { $0 is NSTextField && ($0 as? NSTextField)?.stringValue.hasPrefix("¥") == true } as? NSTextField
    }
    
    private func updateFormattedPrice(for label: NSTextField, with product: SKProduct) {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = product.priceLocale
        
        guard let price = formatter.string(from: product.price) else { return }
        
        // 获取货币符号和数字部分
        let currencySymbol = formatter.currencySymbol ?? ""
        let numberPart = price.replacingOccurrences(of: currencySymbol, with: "").trimmingCharacters(in: .whitespaces)
        
        // 分离整数和小数部分
        let components = numberPart.components(separatedBy: formatter.decimalSeparator ?? ".")
        let integerPart = components[0]
        let decimalPart = components.count > 1 ? components[1] : ""
        
        let priceText = NSMutableAttributedString()
        
        // 添加货币符号（小号字体）
        let currencyAttr = NSAttributedString(
            string: "\(currencySymbol) ",
            attributes: [
                .font: NSFont.systemFont(ofSize: 17, weight: .medium),
                .foregroundColor: NSColor(red: 0.8, green: 0.7, blue: 0.5, alpha: 1.0),
                .baselineOffset: 8
            ]
        )
        priceText.append(currencyAttr)
        
        // 添加整数部分（大号字体）
        let integerAttr = NSAttributedString(
            string: integerPart,
            attributes: [
                .font: NSFont.systemFont(ofSize: 39, weight: .medium),
                .foregroundColor: NSColor(red: 0.8, green: 0.7, blue: 0.5, alpha: 1.0)
            ]
        )
        priceText.append(integerAttr)
        
        // 如果有小数部分，添加小数点和小数（小号字体）
        if !decimalPart.isEmpty {
            let decimalAttr = NSAttributedString(
                string: "\(formatter.decimalSeparator ?? ".")\(decimalPart)",
                attributes: [
                    .font: NSFont.systemFont(ofSize: 17, weight: .medium),
                    .foregroundColor: NSColor(red: 0.8, green: 0.7, blue: 0.5, alpha: 1.0),
                    .baselineOffset: 0  // 改为0使其底部对齐
                ]
            )
            priceText.append(decimalAttr)
        }
        
        label.attributedStringValue = priceText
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
        Task {
            let status = await PurchaseManager.shared.getCurrentStatus()
            await MainActor.run {
                switch status {
                case .lifetime:
                    purchaseButton.isEnabled = false
                    purchaseButton.title = NSLocalizedString("已购买终身会员", comment: "Lifetime member")
                case .activeSubscription:
                    purchaseButton.isEnabled = false
                    purchaseButton.title = NSLocalizedString("订阅有效", comment: "Active subscription")
                case .expiredSubscription:
                    purchaseButton.isEnabled = true
                    purchaseButton.title = NSLocalizedString("续订", comment: "Renew subscription")
                case .never, .expiredTrial:
                    purchaseButton.isEnabled = true
                    purchaseButton.title = NSLocalizedString("购买", comment: "Purchase")
                case .activeOneYear:
                    purchaseButton.isEnabled = false
                    purchaseButton.title = NSLocalizedString("订阅有效", comment: "Active subscription")
                }
            }
        }
    }
    
    private func updateSelectionUI() {
        annualSubscriptionView.state = selectedProduct == .annualSubscription ? .on : .off
        oneYearView.state = selectedProduct == .oneYear ? .on : .off
        lifetimeAccessView.state = selectedProduct == .lifetimeAccess ? .on : .off
    }
    
    // MARK: - 事件处理
    
    @objc private func optionViewClicked(_ sender: NSButton) {
        selectedProduct = switch sender.tag {
            case 0: .annualSubscription
            case 1: .oneYear
            case 2: .lifetimeAccess
            default: .annualSubscription
        }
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
                switch result {
                case .restored:
                    showAlert(title: NSLocalizedString("成功", comment: "Success"), 
                             message: NSLocalizedString("您的购买已恢复", comment: "Purchase restored"))
                    updatePurchaseStatus()
                    purchaseCompletionHandler?(true)
                    
                case .failure(let error):
                    if let error = error as? SKError, error.code != .paymentCancelled {
                        showError(error)
                    }
                    purchaseCompletionHandler?(false)
                    
                case .success:
                    showAlert(title: NSLocalizedString("成功", comment: "Success"), 
                             message: NSLocalizedString("您的购买已恢复", comment: "Purchase restored"))
                    updatePurchaseStatus()
                    purchaseCompletionHandler?(true)
                    
                case .deferred:
                    showAlert(title: NSLocalizedString("等待中", comment: "Pending"), 
                             message: NSLocalizedString("您的购买正在等待批准", comment: "Purchase pending"))
                }
                
                // 如果没有找到任何可恢复的购买，显示提示
                let status = await PurchaseManager.shared.getCurrentStatus()
                if case .never = status {
                    showAlert(title: NSLocalizedString("提示", comment: "Notice"), 
                             message: NSLocalizedString("未找到可恢复的购买记录", comment: "No purchases to restore"))
                }
                
            } catch {
                showError(error)
            }
            showLoading(false)
        }
    }
    
    @objc private func privacyPolicyButtonClicked() {
        // Handle privacy policy button click
        if let url = URL(string: "https://www.macgopro.com/protocol?key=privacy_policy") {
            NSWorkspace.shared.open(url)
        }
    }
    
    @objc private func termsButtonClicked() {
        //https://www.macgopro.com/protocol?key=license_agreement
        if let url = URL(string: "https://www.macgopro.com/protocol?key=license_agreement") {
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
        if let window = self.view.window {
            alert.beginSheetModal(for: window) { _ in }
        }
    }
}

