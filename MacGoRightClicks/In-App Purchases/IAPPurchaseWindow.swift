//
//  IAPPurchaseWindow.swift
//  MacGoRightClicks
//
//  Created by AI Assistant on 2025/1/15.
//

import SwiftUI
import AppKit
import StoreKit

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
            loadProducts()
        }
    }
    
    // MARK: - 购买选项数据
    private var purchaseOptions: [PurchaseOption] {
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
        
        let freeOption = PurchaseOption(
            id: "free",
            title: NSLocalizedString("免费版", comment: "Free version title"),
            description: NSLocalizedString("7天内免费使用所有Pro功能, 试用期后可使用基础功能", comment: "Free version description"),
            iconName: "IAPFree",
            price: "¥0",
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
    
    // MARK: - 获取产品价格
    private func getPriceForProduct(_ product: IAPProduct) -> String {
        if let skProduct = IAPManager.shared.product(for: product) {
            return IAPManager.shared.formattedPrice(for: skProduct)
        }
        return "¥0"
    }
    
    // MARK: - 加载产品信息
    private func loadProducts() {
        Task {
            do {
                let products = try await IAPManager.shared.loadProducts()
                await MainActor.run {
                    self.products = products
                    self.isLoading = false
                }
            } catch {
                await MainActor.run {
                    self.isLoading = false
                    showError(NSLocalizedString("加载产品信息失败: \(error.localizedDescription)", comment: "Failed to load product information"))
                }
            }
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
                        showSuccess(NSLocalizedString("购买成功！感谢您的支持！", comment: "Purchase successful"))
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
        isPurchasing = true
        
        Task {
            do {
                let result = try await IAPManager.shared.restorePurchases()
                await MainActor.run {
                    isPurchasing = false
                    switch result {
                    case .success, .restored:
                        showSuccess(NSLocalizedString("购买已恢复！感谢您的支持！", comment: "Purchase restored"))
                        onPurchaseCompleted(true)
                        onClose()
                    case .failure(let error):
                        let errorMessage = error?.localizedDescription ?? NSLocalizedString("未知错误", comment: "Unknown error")
                        showError(String.localizedStringWithFormat(NSLocalizedString("恢复购买失败: %@", comment: "Restore purchases failed with error message"), errorMessage))
                    case .deferred:
                        showError(NSLocalizedString("恢复购买已提交，等待批准", comment: "Restore purchases submitted for approval"))
                    }
                }
            } catch {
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
            Button(option.buttonText) {
                if option.isFree {
                    onPurchase(nil)
                } else {
                    // 获取对应的产品
                    let productId = option.id == "annual" ? IAPProduct.annualSubscription : IAPProduct.lifetimeAccess
                    if let product = IAPManager.shared.product(for: productId) {
                        onPurchase(product)
                    }
                }
            }
            .buttonStyle(PurchaseButtonStyle(isFree: option.isFree))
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
        // 移除所有空格
        let cleanPrice = price.replacingOccurrences(of: " ", with: "")
        
        // 查找数字部分，包括小数点
        let numberPattern = #"(\d+)(?:\.(\d+))?"#
        let regex = try! NSRegularExpression(pattern: numberPattern)
        let range = NSRange(location: 0, length: cleanPrice.utf16.count)
        
        if let match = regex.firstMatch(in: cleanPrice, range: range) {
            let integerPart = String(cleanPrice[Range(match.range(at: 1), in: cleanPrice)!])
            
            // 检查是否有小数部分
            var decimalPart = ""
            if match.range(at: 2).location != NSNotFound {
                decimalPart = "." + String(cleanPrice[Range(match.range(at: 2), in: cleanPrice)!])
            }
            
            // 提取货币符号（数字之前的所有字符）
            let numberStartIndex = match.range.location
            let currency = String(cleanPrice.prefix(numberStartIndex))
            
            return (currency: currency, integerPart: integerPart, decimalPart: decimalPart)
        }
        
        // 如果解析失败，返回原始价格作为整数部分
        return (currency: "", integerPart: cleanPrice, decimalPart: "")
    }
}

// MARK: - 购买按钮样式
struct PurchaseButtonStyle: ButtonStyle {
    let isFree: Bool
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .medium))
            .foregroundColor(.white)
            .frame(height: 30)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isFree ? Color.gray.opacity(0.6) : Color("AccentColor"))
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}
