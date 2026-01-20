//
//  IAPPurchaseWindow.swift
//  MacGoRightClicks
//
//  Created by AI Assistant on 2025/1/15.
//

import SwiftUI
import AppKit
import StoreKit
import Combine

// MARK: - IAP 购买窗口控制器
class IAPPurchaseWindowController: NSWindowController {
    private let onPurchaseCompleted: (Bool) -> Void
    
    override func windowDidLoad() {
        super.windowDidLoad()
        // 确保窗口可以获得焦点
        window?.makeKeyAndOrderFront(nil)
    }
    
    init(onPurchaseCompleted: @escaping (Bool) -> Void) {
        self.onPurchaseCompleted = onPurchaseCompleted
        
        // 创建无标题栏窗口
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 808, height: 516),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        
        // 设置窗口属性
        window.isReleasedWhenClosed = false
        window.center()
        window.setFrameAutosaveName("IAPPurchaseWindow")
        window.isMovableByWindowBackground = true
        
        // 设置窗口背景和边框
        window.backgroundColor = NSColor.clear
        window.isOpaque = false
        window.hasShadow = true
        
        // 设置标题栏透明
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.standardWindowButton(.closeButton)?.isHidden = true
        window.standardWindowButton(.miniaturizeButton)?.isHidden = true
        window.standardWindowButton(.zoomButton)?.isHidden = true
        
        // 设置窗口属性
        window.hidesOnDeactivate = false
        
        super.init(window: window)
        
        // 设置内容视图
        let contentView = IAPPurchaseView(
            onPurchaseCompleted: onPurchaseCompleted,
            onClose: { [weak self] in
                self?.close()
            }
        )
        
        let hostingView = NSHostingView(rootView: contentView)
        hostingView.wantsLayer = true
        hostingView.layer?.cornerRadius = 12
        hostingView.layer?.masksToBounds = true
        
        window.contentView = hostingView
        
        // 确保窗口完全无边框
        window.contentView?.wantsLayer = true
        window.contentView?.layer?.cornerRadius = 12
        window.contentView?.layer?.masksToBounds = true
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func showWindow() {
        window?.makeKeyAndOrderFront(nil)
        window?.makeFirstResponder(window?.contentView)
        NSApp.activate(ignoringOtherApps: true)
    }
}

// MARK: - 购买选项数据模型
struct PurchaseOption {
    let id: String
    let title: String
    let description: String
    let iconName: String
    let price: String
    let buttonText: String
    let features: [FeatureItem]
    let isMostPopular: Bool
    let isFree: Bool
}

struct FeatureItem {
    let name: String
    let isIncluded: Bool
}

// MARK: - 主购买界面
struct IAPPurchaseView: View {
    let onPurchaseCompleted: (Bool) -> Void
    let onClose: () -> Void
    
    @State private var products: [SKProduct] = []
    @State private var isLoading = true
    @State private var isPurchasing = false
    @State private var purchaseError: String?
    
    var body: some View {
        Group {
            if isLoading {
                // 加载状态
                VStack {
                    ProgressView()
                        .scaleEffect(1.2)
                    Text(NSLocalizedString("正在加载产品信息…", comment: "Loading product information"))
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                        .padding(.top, 8)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                // 主购买界面
                VStack(spacing: 0) {
                    // 顶部分割线
                    Rectangle()
                        .fill(Color.secondary.opacity(0.3))
                        .frame(height: 1)
                    
                    // 三个购买选项
                    HStack(spacing: 0) {
                        ForEach(Array(purchaseOptions.enumerated()), id: \.element.id) { index, option in
                            PurchaseOptionCard(
                                option: option,
                                onPurchase: { product in
                                    handlePurchase(product: product)
                                },
                                isPurchasing: isPurchasing
                            )
                            
                            // 添加分割线（除了最后一个）
                            if index < purchaseOptions.count - 1 {
                                Rectangle()
                                    .fill(Color.secondary.opacity(0.3))
                                    .frame(width: 1)
                                    // .frame(height: 400)
                            }
                        }
                    }

                    // Spacer()
                    
                    // 底部分割线
                    Rectangle()
                        .fill(Color.secondary.opacity(0.3))
                        .frame(height: 1)
                }
                .padding(.horizontal, 32)
                .padding(.vertical, 40)
            }
        }
        .frame(width: 808, height: 516)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .appFill()
                .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
        )
        .overlay(
            // 关闭按钮
            Button(action: {
                onClose()
            }) {
                Image(systemName: "xmark.circle")
                    .font(.system(size: 20))
                    .foregroundColor(.secondary)
            }
            .buttonStyle(PlainButtonStyle())
            .padding(.top, 10)
            .padding(.trailing, 10),
            alignment: .topTrailing
        )
        .overlay(
            // 恢复购买按钮 - 右下角
            Button(NSLocalizedString("恢复购买", comment: "Restore purchases button")) {
                handleRestorePurchases()
            }
            .font(.system(size: 12))
            .foregroundColor(.secondary)
            .buttonStyle(PlainButtonStyle())
            .padding(.bottom, 15)
            .padding(.trailing, 32),
            alignment: .bottomTrailing
        )
        .onAppear {
            // 检查是否已经有产品数据（可能在其他地方已经加载过）
            checkExistingProducts()
            // 开始加载产品
            loadProducts()
        }
        .onReceive(NotificationCenter.default.publisher(for: IAPManager.productsDidLoadNotification)) { notification in
            // 当 IAPManager 加载到产品时，自动更新窗口显示
            if let userInfo = notification.userInfo,
               let loadedProducts = userInfo["products"] as? [SKProduct] {
                // 更新产品列表（即使为空也要更新，以停止加载状态）
                self.products = loadedProducts
                // 停止加载状态
                self.isLoading = false
                if !loadedProducts.isEmpty {
                    print("IAPPurchaseWindow: 收到产品加载完成通知，已更新产品列表（\(loadedProducts.count) 个产品）")
                    // 打印产品详情以便调试
                    for product in loadedProducts {
                        print("  - 产品ID: \(product.productIdentifier), 价格: \(IAPManager.shared.formattedPrice(for: product))")
                    }
                } else {
                    print("IAPPurchaseWindow: 收到产品加载完成通知，但产品列表为空")
                }
            }
        }
    }
    
    // MARK: - 购买选项数据
    // 注意：这个计算属性依赖于 products 状态变量，当 products 更新时会自动重新计算
    private var purchaseOptions: [PurchaseOption] {
        // 明确依赖 products，确保当 products 更新时重新计算
        let _ = products.count
        // 免费版功能列表
        var freeFeatures = [
            FeatureItem(name: NSLocalizedString("基础右键功能", comment: "Basic right-click features"), isIncluded: true),
            FeatureItem(name: NSLocalizedString("新建文件", comment: "Create new files"), isIncluded: false),
            FeatureItem(name: NSLocalizedString("重复文件清理", comment: "Duplicate file cleanup"), isIncluded: false),
            FeatureItem(name: NSLocalizedString("执行脚本", comment: "Execute scripts"), isIncluded: false),
            FeatureItem(name: NSLocalizedString("高级右键操作功能", comment: "Advanced right-click features"), isIncluded: false),
            FeatureItem(name: NSLocalizedString("自定义图标", comment: "Custom icons"), isIncluded: false)
        ]
        
        #if !APP_STORE
        freeFeatures.append(FeatureItem(name: NSLocalizedString("在iCloud、One Drive使用右键功能", comment: "Right-click features in iCloud, OneDrive"), isIncluded: false))
        #endif
        
        // 获取货币符号，用于免费版价格显示
        let currencySymbol = getCurrencySymbol()
        
        let freeOption = PurchaseOption(
            id: "free",
            title: NSLocalizedString("免费版", comment: "Free version title"),
            description: NSLocalizedString("7天内免费使用所有Pro功能, 试用期后可使用基础功能", comment: "Free version description"),
            iconName: "IAPFree",
            price: "\(currencySymbol)0",
            buttonText: NSLocalizedString("免费使用", comment: "Free use button"),
            features: freeFeatures,
            isMostPopular: false,
            isFree: true
        )
        
        // 年订阅功能列表
        var annualFeatures = [
            FeatureItem(name: NSLocalizedString("基础右键功能", comment: "Basic right-click features"), isIncluded: true),
            FeatureItem(name: NSLocalizedString("新建文件", comment: "Create new files"), isIncluded: true),
            FeatureItem(name: NSLocalizedString("重复文件清理", comment: "Duplicate file cleanup"), isIncluded: true),
            FeatureItem(name: NSLocalizedString("执行脚本", comment: "Execute scripts"), isIncluded: true),
            FeatureItem(name: NSLocalizedString("高级右键操作功能", comment: "Advanced right-click features"), isIncluded: true),
            FeatureItem(name: NSLocalizedString("自定义图标", comment: "Custom icons"), isIncluded: true)
        ]
        
        #if !APP_STORE
        annualFeatures.append(FeatureItem(name: NSLocalizedString("在iCloud、One Drive使用右键功能", comment: "Right-click features in iCloud, OneDrive"), isIncluded: true))
        #endif
        
        let annualOption = PurchaseOption(
            id: "annual",
            title: NSLocalizedString("一年订阅", comment: "Annual subscription title"),
            description: NSLocalizedString("一年使用所有Pro功能, 使用期间可免费升级", comment: "Annual subscription description"),
            iconName: "IAPAnnual",
            price: getPriceForProduct(.annualSubscription),
            buttonText: NSLocalizedString("立即购买", comment: "Buy now button"),
            features: annualFeatures,
            isMostPopular: false,
            isFree: false
        )
        
        // 终身授权功能列表
        var lifetimeFeatures = [
            FeatureItem(name: NSLocalizedString("基础右键功能", comment: "Basic right-click features"), isIncluded: true),
            FeatureItem(name: NSLocalizedString("新建文件", comment: "Create new files"), isIncluded: true),
            FeatureItem(name: NSLocalizedString("重复文件清理", comment: "Duplicate file cleanup"), isIncluded: true),
            FeatureItem(name: NSLocalizedString("执行脚本", comment: "Execute scripts"), isIncluded: true),
            FeatureItem(name: NSLocalizedString("高级右键操作功能", comment: "Advanced right-click features"), isIncluded: true),
            FeatureItem(name: NSLocalizedString("自定义图标", comment: "Custom icons"), isIncluded: true)
        ]
        
        #if !APP_STORE
        lifetimeFeatures.append(FeatureItem(name: NSLocalizedString("在iCloud、One Drive使用右键功能", comment: "Right-click features in iCloud, OneDrive"), isIncluded: true))
        #endif
        
        let lifetimeOption = PurchaseOption(
            id: "lifetime",
            title: NSLocalizedString("终身授权", comment: "Lifetime license title"),
            description: NSLocalizedString("永久使用所有Pro功能, 一次性购买, 可终身升级", comment: "Lifetime license description"),
            iconName: "IAPLifetime",
            price: getPriceForProduct(.lifetimeAccess),
            buttonText: NSLocalizedString("立即购买", comment: "Buy now button"),
            features: lifetimeFeatures,
            isMostPopular: true,
            isFree: false
        )
        
        return [freeOption, annualOption, lifetimeOption]
    }
    
    // MARK: - 获取货币符号
    private func getCurrencySymbol() -> String {
        // 优先从本地 products 中获取
        if let skProduct = products.first {
            let formatter = NumberFormatter()
            formatter.numberStyle = .currency
            formatter.locale = skProduct.priceLocale
            // 使用 0 作为示例值来获取格式化后的字符串
            if let formatted = formatter.string(from: NSDecimalNumber.zero) {
                // 提取货币符号：找到第一个数字的位置，之前的所有字符就是货币符号
                let numberStartPattern = #"\d"#
                if let regex = try? NSRegularExpression(pattern: numberStartPattern),
                   let match = regex.firstMatch(in: formatted, range: NSRange(location: 0, length: formatted.utf16.count)) {
                    let currency = String(formatted.prefix(match.range.location))
                    return currency.isEmpty ? "¥" : currency
                }
            }
        }
        
        // 如果本地没有，尝试从 IAPManager 获取
        if let skProduct = IAPManager.shared.product(for: .annualSubscription) ?? IAPManager.shared.product(for: .lifetimeAccess) {
            let formatter = NumberFormatter()
            formatter.numberStyle = .currency
            formatter.locale = skProduct.priceLocale
            if let formatted = formatter.string(from: NSDecimalNumber.zero) {
                let numberStartPattern = #"\d"#
                if let regex = try? NSRegularExpression(pattern: numberStartPattern),
                   let match = regex.firstMatch(in: formatted, range: NSRange(location: 0, length: formatted.utf16.count)) {
                    let currency = String(formatted.prefix(match.range.location))
                    return currency.isEmpty ? "¥" : currency
                }
            }
        }
        
        // 如果都获取不到，使用默认值
        return "¥"
    }
    
    // MARK: - 获取产品价格
    private func getPriceForProduct(_ product: IAPProduct) -> String {
        // 优先使用本地 products 状态变量（从 IAPManager 加载的产品数据）
        if let skProduct = products.first(where: { $0.productIdentifier == product.rawValue }) {
            let price = IAPManager.shared.formattedPrice(for: skProduct)
            print("IAPPurchaseWindow: getPriceForProduct(\(product.rawValue)) = \(price) (来自本地 products)")
            return price
        }
        // 如果本地没有，尝试从 IAPManager 获取（可能在其他地方已经加载）
        if let skProduct = IAPManager.shared.product(for: product) {
            let price = IAPManager.shared.formattedPrice(for: skProduct)
            print("IAPPurchaseWindow: getPriceForProduct(\(product.rawValue)) = \(price) (来自 IAPManager)")
            return price
        }
        // 如果获取不到，使用动态货币符号
        let currencySymbol = getCurrencySymbol()
        print("IAPPurchaseWindow: getPriceForProduct(\(product.rawValue)) = \(currencySymbol)0 (未找到产品，本地 products 数量: \(products.count))")
        return "\(currencySymbol)0"
    }
    
    // MARK: - 检查已有产品
    private func checkExistingProducts() {
        // 检查 IAPManager 是否已经有产品数据
        // 通过尝试获取所有已知的产品类型来判断
        var existingProducts: [SKProduct] = []
        
        // 检查年度订阅产品
        if let annualProduct = IAPManager.shared.product(for: .annualSubscription) {
            existingProducts.append(annualProduct)
        }
        
        // 检查终身会员产品
        if let lifetimeProduct = IAPManager.shared.product(for: .lifetimeAccess) {
            existingProducts.append(lifetimeProduct)
        }
        
        // 检查一年会员产品（如果存在）
        if let oneYearProduct = IAPManager.shared.product(for: .oneYear) {
            existingProducts.append(oneYearProduct)
        }
        
        // 如果已经有产品数据，直接使用
        if !existingProducts.isEmpty {
            self.products = existingProducts
            self.isLoading = false
            print("IAPPurchaseWindow: 检测到已有产品数据，直接使用（\(existingProducts.count) 个产品）")
            // 打印产品详情以便调试
            for product in existingProducts {
                print("  - 产品ID: \(product.productIdentifier), 价格: \(IAPManager.shared.formattedPrice(for: product))")
            }
        }
    }
    
    // MARK: - 加载产品信息
    private func loadProducts() {
        Task {
            do {
                // 添加超时处理，避免一直显示加载状态
                let products = try await withTimeout(seconds: 30) {
                    try await IAPManager.shared.loadProducts()
                }
                await MainActor.run {
                    self.products = products
                    self.isLoading = false
                    print("IAPPurchaseWindow: loadProducts 完成，已更新产品列表（\(products.count) 个产品）")
                    // 打印产品详情以便调试
                    for product in products {
                        print("  - 产品ID: \(product.productIdentifier), 价格: \(IAPManager.shared.formattedPrice(for: product))")
                    }
                }
            } catch {
                await MainActor.run {
                    self.isLoading = false
                    let errorMessage = error is TimeoutError 
                        ? NSLocalizedString("加载产品信息超时，请检查网络连接后重试", comment: "Load product information timeout")
                        : NSLocalizedString("加载产品信息失败: \(error.localizedDescription)", comment: "Failed to load product information")
                    showError(errorMessage)
                }
            }
        }
    }
    
    // MARK: - 超时辅助函数
    private func withTimeout<T>(seconds: TimeInterval, operation: @escaping () async throws -> T) async throws -> T {
        return try await withThrowingTaskGroup(of: T.self) { group in
            // 添加超时任务
            group.addTask {
                try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
                throw TimeoutError()
            }
            // 添加实际操作任务
            group.addTask {
                try await operation()
            }
            
            // 返回第一个完成的结果，并取消其他任务
            defer { group.cancelAll() }
            return try await group.next()!
        }
    }
    
    // MARK: - 超时错误类型
    private struct TimeoutError: Error {
        var localizedDescription: String {
            return NSLocalizedString("操作超时", comment: "Operation timeout")
        }
    }
    
    // MARK: - 处理购买
    private func handlePurchase(product: SKProduct?) {
        guard let product = product else {
            // 免费版本
            showSuccess(NSLocalizedString("免费版本已激活", comment: "Free version activated"))
            onPurchaseCompleted(true)
            onClose()
            return
        }
        
        isPurchasing = true
        
        Task {
            do {
                let result = try await IAPManager.shared.purchase(product)
                await MainActor.run {
                    isPurchasing = false
                    switch result {
                    case .success:
                        // 购买成功后，显式触发状态重新计算，确保立即更新Pro状态
                        // IAPManager 已经通过 notifyStateChanged() 发送了通知
                        // PurchaseManager 会监听并更新状态，但为了确保立即生效，我们显式触发一次
                        Task { @MainActor in
                            // 等待一小段时间，确保 IAPManager 的状态已经更新
                            try? await Task.sleep(nanoseconds: 100_000_000) // 0.1秒
                            // 触发 PurchaseManager 重新计算状态（如果还没有自动更新）
                            // 实际上 PurchaseManager 应该已经通过监听 IAPManager.iapStateDidChangeNotification 自动更新了
                            // 这里只是确保状态同步
                            let _ = PurchaseManager.shared.currentStatus
                            print("IAPPurchaseWindow: 购买成功，当前状态: \(PurchaseManager.shared.currentStatus), isPremiumUser: \(PurchaseManager.shared.isPremiumUser)")
                        }
                        showSuccess(NSLocalizedString("购买成功！感谢您的支持！", comment: "Purchase successful"))
                        onPurchaseCompleted(true)
                        onClose()
                    case .alreadyOwned:
                        // 已拥有该商品，显示提示并更新状态
                        Task { @MainActor in
                            // 触发状态重新计算，确保所有UI都能刷新
                            // IAPManager 已经通过 notifyStateChanged() 发送了通知
                            // 这里显式触发一次，确保状态同步
                            try? await Task.sleep(nanoseconds: 100_000_000) // 0.1秒
                            let _ = PurchaseManager.shared.currentStatus
                            print("IAPPurchaseWindow: 已拥有商品，当前状态: \(PurchaseManager.shared.currentStatus), isPremiumUser: \(PurchaseManager.shared.isPremiumUser)")
                        }
                        showSuccess(NSLocalizedString("您已经是会员", comment: "You are already a member"))
                        // 即使已拥有，也调用 onPurchaseCompleted 确保UI更新
                        onPurchaseCompleted(true)
                        onClose()
                    case .failure(let error):
                        let errorMessage = error?.localizedDescription ?? NSLocalizedString("未知错误", comment: "Unknown error")
                        showError(String.localizedStringWithFormat(NSLocalizedString("购买失败: %@", comment: "Purchase failed with error message"), errorMessage))
                    case .restored:
                        showSuccess(NSLocalizedString("购买已恢复！感谢您的支持！", comment: "Purchase restored"))
                        onPurchaseCompleted(true)
                        onClose()
                    case .deferred:
                        showError(NSLocalizedString("购买已提交，等待批准", comment: "Purchase submitted for approval"))
                    }
                }
            } catch {
                await MainActor.run {
                    isPurchasing = false
                    showError(NSLocalizedString("购买失败: \(error.localizedDescription)", comment: "Purchase failed"))
                }
            }
        }
    }
    
    // MARK: - 处理恢复购买
    private func handleRestorePurchases() {
        print("💲 恢复购买: IAPPurchaseWindow.handleRestorePurchases() - 用户点击恢复购买按钮")
        isPurchasing = true
        
        Task {
            do {
                print("💲 恢复购买: 调用 IAPManager.restorePurchases()")
                let result = try await IAPManager.shared.restorePurchases()
                print("💲 恢复购买: IAPManager.restorePurchases() 返回结果: \(result)")
                await MainActor.run {
                    isPurchasing = false
                    switch result {
                    case .success, .restored:
                        print("💲 恢复购买: 恢复成功，开始验证收据和更新状态")
                        // 恢复购买成功后，显式触发状态重新计算，确保立即更新Pro状态
                        Task { @MainActor in
                            // 打印恢复购买后的当前状态
                            let purchasedProducts = IAPManager.shared.purchasedProducts
                            print("💲 恢复购买: 恢复后的已购买产品: \(purchasedProducts)")
                            
                            // 对于订阅产品，主动触发收据验证以获取过期时间
                            // 这样可以确保 annualSubscription 的过期时间被正确设置
                            do {
                                print("💲 恢复购买: 开始收据验证")
                                let status = try await IAPManager.shared.checkSubscriptionStatus()
                                print("💲 恢复购买: 收据验证完成，订阅状态: \(status)")
                                
                                // 打印订阅过期日期（如果可用）
                                if let expirationDate = IAPManager.shared.currentSubscriptionExpirationDate {
                                    let formatter = DateFormatter()
                                    formatter.dateStyle = .medium
                                    formatter.timeStyle = .short
                                    formatter.locale = Locale(identifier: "zh_CN")
                                    print("💲 恢复购买: 订阅过期日期: \(formatter.string(from: expirationDate))")
                                    let isActive = expirationDate > Date()
                                    print("💲 恢复购买: 订阅是否有效: \(isActive ? "是" : "否")")
                                } else {
                                    print("💲 恢复购买: 订阅过期日期: 未设置")
                                }
                                
                                // 打印一年会员过期日期（如果可用）
                                if let oneYearExpiration = IAPManager.shared.getOneYearExpirationDate() {
                                    let formatter = DateFormatter()
                                    formatter.dateStyle = .medium
                                    formatter.timeStyle = .short
                                    formatter.locale = Locale(identifier: "zh_CN")
                                    print("💲 恢复购买: 一年会员过期日期: \(formatter.string(from: oneYearExpiration))")
                                    let isActive = oneYearExpiration > Date()
                                    print("💲 恢复购买: 一年会员是否有效: \(isActive ? "是" : "否")")
                                }
                            } catch {
                                print("💲 恢复购买: 收据验证失败（使用本地状态）: \(error.localizedDescription)")
                            }
                            
                            // 等待一小段时间，确保状态已经更新
                            try? await Task.sleep(nanoseconds: 200_000_000) // 0.2秒，给收据验证更多时间
                            
                            // 触发 PurchaseManager 重新计算状态
                            let _ = PurchaseManager.shared.currentStatus
                            print("💲 恢复购买: 状态更新完成，当前状态: \(PurchaseManager.shared.currentStatus), isPremiumUser: \(PurchaseManager.shared.isPremiumUser)")
                        }
                        showSuccess(NSLocalizedString("购买已恢复！感谢您的支持！", comment: "Purchase restored"))
                        onPurchaseCompleted(true)
                        onClose()
                    case .alreadyOwned:
                        print("💲 恢复购买: 已拥有商品")
                        // 恢复购买时如果已拥有，显示提示并更新状态
                        Task { @MainActor in
                            // 触发状态重新计算，确保所有UI都能刷新
                            try? await Task.sleep(nanoseconds: 100_000_000) // 0.1秒
                            let _ = PurchaseManager.shared.currentStatus
                            print("💲 恢复购买: 已拥有商品，当前状态: \(PurchaseManager.shared.currentStatus), isPremiumUser: \(PurchaseManager.shared.isPremiumUser)")
                        }
                        showSuccess(NSLocalizedString("您已经是会员", comment: "You are already a member"))
                        onPurchaseCompleted(true)
                        onClose()
                    case .failure(let error):
                        let errorMessage = error?.localizedDescription ?? NSLocalizedString("未知错误", comment: "Unknown error")
                        print("💲 恢复购买: 恢复失败，错误: \(errorMessage)")
                        showError(String.localizedStringWithFormat(NSLocalizedString("恢复购买失败: %@", comment: "Restore purchases failed with error message"), errorMessage))
                    case .deferred:
                        print("💲 恢复购买: 恢复已提交，等待批准")
                        showError(NSLocalizedString("恢复购买已提交，等待批准", comment: "Restore purchases submitted for approval"))
                    }
                }
            } catch {
                print("💲 恢复购买: 调用 restorePurchases() 抛出异常: \(error.localizedDescription)")
                await MainActor.run {
                    isPurchasing = false
                    showError(NSLocalizedString("恢复购买失败: \(error.localizedDescription)", comment: "Restore purchases failed"))
                }
            }
        }
    }
    
    // MARK: - 显示错误
    private func showError(_ message: String) {
        let alert = NSAlert()
        alert.messageText = NSLocalizedString("错误", comment: "Error dialog title")
        alert.informativeText = message
        alert.alertStyle = .warning
        alert.addButton(withTitle: NSLocalizedString("确定", comment: "OK button"))
        alert.runModal()
    }
    
    // MARK: - 显示成功
    private func showSuccess(_ message: String) {
        let alert = NSAlert()
        alert.messageText = NSLocalizedString("成功", comment: "Success dialog title")
        alert.informativeText = message
        alert.alertStyle = .informational
        alert.addButton(withTitle: NSLocalizedString("确定", comment: "OK button"))
        alert.runModal()
    }
}

// MARK: - 购买选项卡片
struct PurchaseOptionCard: View {
    let option: PurchaseOption
    let onPurchase: (SKProduct?) -> Void
    let isPurchasing: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 顶部内容区域：标题/描述 VStack 和 图标 HStack - 固定高度
            HStack(alignment: .top, spacing: 16) {
                // 左侧：标题和描述
                VStack(alignment: .leading, spacing: 8) {
                    // 标题和"最受欢迎"标签在同一行
                    HStack(alignment: .center, spacing: 8) {
                        Text(option.title)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        
                        if option.isMostPopular {
                            Text(NSLocalizedString("最受欢迎", comment: "Most popular label"))
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    Capsule()
                                        .fill(Color("AccentColor"))
                                )
                        }
                    }
                    
                    // 描述
                    Text(option.description)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.leading)
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                }
                
                // 右侧：图标
                Image(option.iconName)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 60, height: 60)
            }
            .frame(height: 100) // 固定高度，确保价格标签距离上分割线110px
            .padding(.top, option.isMostPopular ? 16 : 16)
            .padding(.horizontal, 16)
            
            // 价格 - 距离上分割线110px（40px上边距 + 70px HStack高度 = 110px）
            PriceDisplayView(price: option.price)
                .padding(.top, 0) // 不需要额外padding，因为HStack已经固定高度
                .padding(.horizontal, 16)
            
            // 购买按钮
            Button(action: {
                if option.isFree {
                    onPurchase(nil)
                } else {
                    // 获取对应的产品
                    let productId = option.id == "annual" ? IAPProduct.annualSubscription : IAPProduct.lifetimeAccess
                    if let product = IAPManager.shared.product(for: productId) {
                        onPurchase(product)
                    }
                }
            }) {
                Text(option.buttonText)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .buttonStyle(PurchaseButtonStyle(isFree: option.isFree))
            .frame(height: 30)
            .contentShape(Rectangle())
            .disabled(isPurchasing)
            .padding(.top, 8)
            .padding(.horizontal, 16)
            
            // 按钮和功能列表之间的分割线
            Rectangle()
                .fill(Color.secondary.opacity(0.3))
                .frame(height: 1)
                .padding(.top, 24)
                .padding(.horizontal, 16)
            
            // 功能列表
            VStack(alignment: .leading, spacing: 10) {
                ForEach(option.features, id: \.name) { feature in
                    HStack(spacing: 8) {
                        Image(systemName: feature.isIncluded ? "checkmark.circle.fill" : "checkmark.circle.fill")
                            .foregroundColor(feature.isIncluded ? Color("AccentColor") : .secondary)
                            .font(.system(size: 12))
                        
                        Text(feature.name)
                            .font(.system(size: 12))
                            .foregroundColor(.primary)
                            .lineLimit(nil)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .padding(.top, 24)
            .padding(.leading, 16)
            
            Spacer()
        }
        .frame(width: 248)
    }
}

// MARK: - 价格显示组件
struct PriceDisplayView: View {
    let price: String
    
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            let components = parsePrice(price)
            
            // 货币符号
            Text(components.currency)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.primary)
            
            // 整数部分
            Text(components.integerPart)
                .font(.system(size: 30, weight: .semibold))
                .foregroundColor(.primary)
            
            // 小数部分（如果存在）
            if !components.decimalPart.isEmpty {
                Text(components.decimalPart)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.primary)
            }
        }
    }
    
    private func parsePrice(_ price: String) -> (currency: String, integerPart: String, decimalPart: String) {
        // 支持所有地区的千位分隔符格式：
        // - 逗号：¥1,300（美国、日本等）
        // - 点号：1.300,00 €（德国等，点号千位分隔符，逗号小数点）
        // - 空格：1 300,00 €（法国等，空格千位分隔符，逗号小数点）
        // - 无分隔符：¥1300
        
        // 使用更通用的正则表达式匹配数字部分
        // 匹配：数字 + 可选的分隔符（逗号、点号、空格）+ 可选的小数部分
        // 模式：[\d,.\s]+ 匹配数字和常见分隔符
        
        // 首先找到第一个数字的位置
        let numberStartPattern = #"\d"#
        let numberStartRegex = try! NSRegularExpression(pattern: numberStartPattern)
        let range = NSRange(location: 0, length: price.utf16.count)
        
        guard let numberStartMatch = numberStartRegex.firstMatch(in: price, range: range) else {
            // 没有找到数字，返回原始价格
            return (currency: price, integerPart: "", decimalPart: "")
        }
        
        let numberStartIndex = numberStartMatch.range.location
        let currency = String(price.prefix(numberStartIndex))
        let numberPart = String(price.dropFirst(numberStartIndex))
        
        // 现在解析数字部分
        // 尝试匹配不同的格式
        
        // 模式1：逗号千位分隔符 + 点号小数点（如：1,300.00）
        let commaDotPattern = #"^([\d,]+)(?:\.(\d+))?$"#
        if let match = try? NSRegularExpression(pattern: commaDotPattern).firstMatch(in: numberPart, range: NSRange(location: 0, length: numberPart.utf16.count)) {
            let integerPart = String(numberPart[Range(match.range(at: 1), in: numberPart)!])
            var decimalPart = ""
            if match.range(at: 2).location != NSNotFound {
                decimalPart = "." + String(numberPart[Range(match.range(at: 2), in: numberPart)!])
            }
            return (currency: currency, integerPart: integerPart, decimalPart: decimalPart)
        }
        
        // 模式2：点号千位分隔符 + 逗号小数点（如：1.300,00）
        let dotCommaPattern = #"^([\d.]+)(?:,(\d+))?$"#
        if let match = try? NSRegularExpression(pattern: dotCommaPattern).firstMatch(in: numberPart, range: NSRange(location: 0, length: numberPart.utf16.count)) {
            let integerPart = String(numberPart[Range(match.range(at: 1), in: numberPart)!])
            var decimalPart = ""
            if match.range(at: 2).location != NSNotFound {
                decimalPart = "," + String(numberPart[Range(match.range(at: 2), in: numberPart)!])
            }
            return (currency: currency, integerPart: integerPart, decimalPart: decimalPart)
        }
        
        // 模式3：空格千位分隔符 + 逗号或点号小数点（如：1 300,00 或 1 300.00）
        let spacePattern = #"^([\d\s]+)(?:([,.])(\d+))?$"#
        if let match = try? NSRegularExpression(pattern: spacePattern).firstMatch(in: numberPart, range: NSRange(location: 0, length: numberPart.utf16.count)) {
            let integerPart = String(numberPart[Range(match.range(at: 1), in: numberPart)!])
            var decimalPart = ""
            if match.range(at: 2).location != NSNotFound && match.range(at: 3).location != NSNotFound {
                let separator = String(numberPart[Range(match.range(at: 2), in: numberPart)!])
                let decimals = String(numberPart[Range(match.range(at: 3), in: numberPart)!])
                decimalPart = separator + decimals
            }
            return (currency: currency, integerPart: integerPart, decimalPart: decimalPart)
        }
        
        // 模式4：简单数字格式（无千位分隔符，如：1300 或 1300.00）
        let simplePattern = #"^(\d+)(?:\.(\d+))?$"#
        if let match = try? NSRegularExpression(pattern: simplePattern).firstMatch(in: numberPart, range: NSRange(location: 0, length: numberPart.utf16.count)) {
            let integerPart = String(numberPart[Range(match.range(at: 1), in: numberPart)!])
            var decimalPart = ""
            if match.range(at: 2).location != NSNotFound {
                decimalPart = "." + String(numberPart[Range(match.range(at: 2), in: numberPart)!])
            }
            return (currency: currency, integerPart: integerPart, decimalPart: decimalPart)
        }
        
        // 如果所有模式都不匹配，返回整个数字部分作为整数部分
        return (currency: currency, integerPart: numberPart, decimalPart: "")
    }
}

// MARK: - 购买按钮样式
struct PurchaseButtonStyle: ButtonStyle {
    let isFree: Bool
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .medium))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isFree ? Color.gray.opacity(0.6) : Color("AccentColor"))
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}
