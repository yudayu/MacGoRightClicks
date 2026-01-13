import Foundation
import StoreKit

// MARK: - 产品定义
enum IAPProduct: String, CaseIterable {
    case annualSubscription = "com.MacGo.RightClicks.AnnualSubscription"
    case oneYear = "com.MacGo.RightClicks.OneYear"
    case lifetimeAccess = "com.MacGo.RightClicks.LifetimeAccess"
    
    
    var localizedDescription: String {
        switch self {
        case .annualSubscription:
            return NSLocalizedString("年度订阅", comment: "IAP product name")
        case .oneYear:
            return NSLocalizedString("1年会员", comment: "IAP product name")
        case .lifetimeAccess:
            return NSLocalizedString("终身会员", comment: "IAP product name")
        }
    }
}

// MARK: - 购买状态
enum IAPPurchaseResult {
    case success
    case failure(Error?)
    case restored
    case deferred
    case alreadyOwned  // 已拥有该商品
}

// MARK: - 错误类型
enum IAPError: LocalizedError {
    case paymentNotAllowed
    case productNotFound
    case purchaseInProgress
    case receiptValidationFailed
    case networkError
    case unknown
    
    var errorDescription: String? {
        switch self {
        case .paymentNotAllowed:
            return NSLocalizedString("设备不支持应用内购买", comment: "")
        case .productNotFound:
            return NSLocalizedString("未找到产品信息", comment: "")
        case .purchaseInProgress:
            return NSLocalizedString("已有购买正在进行中", comment: "")
        case .receiptValidationFailed:
            return NSLocalizedString("购买凭证验证失败", comment: "")
        case .networkError:
            return NSLocalizedString("网络连接错误", comment: "")
        case .unknown:
            return NSLocalizedString("未知错误", comment: "")
        }
    }
}

// MARK:  用户订购状态
public enum IAPSubscriptionStatus {
    /// 从未付费
    case never
    ///已过试用期
    case expiredTrial
    /// 终身会员
    case lifetime
    /// 订阅且在有效期内
    case activeSubscription
    //一年不续费
    case activeOneYear
    /// 订阅已过期
    case expiredSubscription
}


// MARK: - IAP管理器
@MainActor
final class IAPManager: NSObject {
    static let shared = IAPManager()
    // 统一对外的 IAP 内部状态变更通知（供上层汇总器监听）
    static let iapStateDidChangeNotification = Notification.Name("IAPStateDidChange")
    // 产品加载完成通知（当产品信息从服务器加载完成时发送）
    static let productsDidLoadNotification = Notification.Name("IAPProductsDidLoad")
    
    private var products: [SKProduct] = []
    private var purchaseHandler: ((IAPPurchaseResult) -> Void)?
    private var isProcessingPurchase = false
    private var productsRequestCompletion: CheckedContinuation<[SKProduct], Error>?
    private var isSetup = false
    private var setupRetryCount = 0
    private var setupTask: Task<Void, Never>?
    
    private(set) var purchasedProducts: Set<String> = []
    
    // 添加非续期订阅过期时间的存储键
    private let oneYearExpirationKey = "one_year_expiration_date"
    
    private override init() {
        super.init()
        loadPurchasedProducts()
    }
    
    deinit {
        setupTask?.cancel()
        if isSetup {
            SKPaymentQueue.default().remove(self)
        }
    }
    
    // MARK: - 公共方法
    
    /// 初始化StoreKit
    func setup() async {
        guard !isSetup else { return }
        
        // 取消之前的设置任务（如果存在）
        setupTask?.cancel()
        
        setupTask = Task {
            // 最多重试5次，每次间隔增加
            while !isSetup && setupRetryCount < 5 && !Task.isCancelled {
                do {
                    // 等待一段时间后再重试，时间随重试次数增加
                    if setupRetryCount > 0 {
                        try? await Task.sleep(nanoseconds: UInt64(setupRetryCount * 1_000_000_000))
                    }
                    
                    print("正在初始化StoreKit... 尝试次数: \(setupRetryCount + 1)")
                    
                    // 确保在主线程上执行
                    await MainActor.run {
                        SKPaymentQueue.default().add(self)
                    }
                    
                    // 尝试预热StoreKit，通过发送一个空的产品请求
                    let request = SKProductsRequest(productIdentifiers: Set())
                    request.delegate = self
                    request.start()
                    
                    // 等待一小段时间让StoreKit初始化
                    try? await Task.sleep(nanoseconds: 500_000_000) // 0.5秒
                    
                    isSetup = true
                    print("StoreKit初始化成功")
                    break
                } catch {
                    setupRetryCount += 1
                    print("StoreKit初始化失败: \(error.localizedDescription)")
                }
            }
            
            if !isSetup {
                print("StoreKit初始化失败，已达到最大重试次数")
            }
        }
        
        await setupTask?.value
    }
    
    /// 加载产品信息
    func loadProducts() async throws -> [SKProduct] {
        // 确保已经初始化
        await setup()
        
        // 如果已经加载过产品且不为空，直接返回
        if !products.isEmpty {
            return products
        }
        
        let productIdentifiers = Set(IAPProduct.allCases.map(\.rawValue))
        
        // 添加重试逻辑
        for attempt in 1...3 {
            do {
                print("正在加载产品信息... 尝试次数: \(attempt)")
                
                let products = try await withCheckedThrowingContinuation { continuation in
                    let request = SKProductsRequest(productIdentifiers: productIdentifiers)
                    request.delegate = self
                    self.productsRequestCompletion = continuation
                    request.start()
                }
                
                if !products.isEmpty {
                    return products
                }
                
                print("产品列表为空，将重试...")
            } catch {
                print("加载产品失败，尝试次数: \(attempt), 错误: \(error.localizedDescription)")
                if attempt == 3 {
                    throw error
                }
                try await Task.sleep(nanoseconds: UInt64(2_000_000_000)) // 等待2秒后重试
            }
        }
        
        throw IAPError.productNotFound
    }
    
    /// 购买产品
    func purchase(_ product: SKProduct) async throws -> IAPPurchaseResult {
        guard SKPaymentQueue.canMakePayments() else {
            throw IAPError.paymentNotAllowed
        }
        
        // 如果已经购买，返回已拥有状态，并触发状态更新以确保UI刷新
        if isPurchased(productIdentifier: product.productIdentifier) {
            // 触发状态更新，确保所有UI都能刷新
            notifyStateChanged()
            return .alreadyOwned
        }
        
        guard !isProcessingPurchase else {
            throw IAPError.purchaseInProgress
        }
        
        return try await withCheckedThrowingContinuation { continuation in
            self.purchaseHandler = continuation.resume
            self.isProcessingPurchase = true
            
            let payment = SKPayment(product: product)
            SKPaymentQueue.default().add(payment)
        }
    }
    
    /// 恢复购买
    func restorePurchases() async throws -> IAPPurchaseResult {
        print("💲 恢复购买: 开始调用 restorePurchases()")
        return try await withCheckedThrowingContinuation { continuation in
            self.purchaseHandler = continuation.resume
            self.isProcessingPurchase = true
            print("💲 恢复购买: 调用 SKPaymentQueue.restoreCompletedTransactions()")
            SKPaymentQueue.default().restoreCompletedTransactions()
        }
    }
    
    /// 检查产品是否已购买
    func isPurchased(productIdentifier: String) -> Bool {
        purchasedProducts.contains(productIdentifier)
    }
    
    /// 获取产品
    func product(for identifier: IAPProduct) -> SKProduct? {
        products.first { $0.productIdentifier == identifier.rawValue }
    }
    
    /// 格式化价格
    func formattedPrice(for product: SKProduct) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = product.priceLocale
        return formatter.string(from: product.price) ?? "\(product.price)"
    }
    
    // MARK: - 私有方法
    
    /// 获取产品名称（用于日志）
    private func getProductName(for productId: String) -> String {
        // 首先尝试从已加载的产品中获取
        if let product = products.first(where: { $0.productIdentifier == productId }) {
            return product.localizedTitle
        }
        // 如果产品未加载，使用 IAPProduct 的本地化描述
        if let iapProduct = IAPProduct(rawValue: productId) {
            return iapProduct.localizedDescription
        }
        return productId
    }
    
    /// 格式化日期（用于日志）
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "zh_CN")
        return formatter.string(from: date)
    }
    
    private func loadPurchasedProducts() {
        if let savedProducts = UserDefaults.standard.array(forKey: "IAPPurchasedProducts") as? [String] {
            purchasedProducts = Set(savedProducts)
        }
//        verifyReceipt()
    }
    
    private func savePurchasedProducts() {
        UserDefaults.standard.set(Array(purchasedProducts), forKey: "IAPPurchasedProducts")
        notifyStateChanged()
    }
    
    private func handlePurchaseResult(_ result: IAPPurchaseResult) {
        print("💲 恢复购买: handlePurchaseResult() - 结果: \(result)")
        isProcessingPurchase = false
        purchaseHandler?(result)
        purchaseHandler = nil
    }
    
    private func verifyReceipt() {
        Task {
            do {
                guard let receiptURL = Bundle.main.appStoreReceiptURL,
                      FileManager.default.fileExists(atPath: receiptURL.path) else {
                    return
                }
                
                let receiptData = try Data(contentsOf: receiptURL)
                try await validateReceipt(receiptData)
            } catch {
                print("Receipt validation error: \(error.localizedDescription)")
            }
        }
    }
    
    private func validateReceipt(_ receiptData: Data) async throws {
        // 从配置文件获取共享密钥
        let sharedSecret = "7574d11815664d489fadff76d8a756cd"//Configuration.iapSharedSecret
        
        // 根据环境选择验证服务器
        let verificationURL = URL(string: ProcessInfo.processInfo.environment["DEBUG"] != nil
                                ? "https://sandbox.itunes.apple.com/verifyReceipt"
                                : "https://buy.itunes.apple.com/verifyReceipt")!
        
        var request = URLRequest(url: verificationURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let requestBody = [
            "receipt-data": receiptData.base64EncodedString(),
            "password": sharedSecret,
            "exclude-old-transactions": true // 只获取最新的交易记录
        ] as [String : Any]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            // 检查 HTTP 状态码
            if let httpResponse = response as? HTTPURLResponse,
               !(200...299).contains(httpResponse.statusCode) {
                throw IAPError.networkError
            }
            
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let status = json["status"] as? Int else {
                throw IAPError.receiptValidationFailed
            }
            
            switch status {
            case 0: // 成功
                try await processValidReceipt(json)
            case 21007: // 这是一个 Sandbox 收据，但发送到了生产环境
                // 重试使用 Sandbox 环境
                let sandboxURL = URL(string: "https://sandbox.itunes.apple.com/verifyReceipt")!
                request.url = sandboxURL
                let (sandboxData, _) = try await URLSession.shared.data(for: request)
                if let sandboxJson = try JSONSerialization.jsonObject(with: sandboxData) as? [String: Any] {
                    try await processValidReceipt(sandboxJson)
                } else {
                    throw IAPError.receiptValidationFailed
                }
            default:
                throw IAPError.receiptValidationFailed
            }
        } catch {
            throw IAPError.networkError
        }
    }
    
    private func processValidReceipt(_ receiptInfo: [String: Any]) async throws {
        // 从收据中提取的产品ID集合（而不是直接清空）
        var receiptProducts = Set<String>()
        
        // 处理非订阅类型的购买（比如终身会员）
        if let receipts = receiptInfo["receipt"] as? [String: Any],
           let inApp = receipts["in_app"] as? [[String: Any]] {
            for purchase in inApp {
                if let productId = purchase["product_id"] as? String {
                    // 如果是终身会员产品，添加到收据产品集合
                    if productId == IAPProduct.lifetimeAccess.rawValue {
                        receiptProducts.insert(productId)
                    }
                }
            }
        }
        
        // 处理订阅类型的购买
        var latestExpirationDate: Date?
        var hasActiveSubscription = false
        
        if let latestReceiptInfo = receiptInfo["latest_receipt_info"] as? [[String: Any]] {
            for subscription in latestReceiptInfo {
                if let productId = subscription["product_id"] as? String,
                   productId == IAPProduct.annualSubscription.rawValue,  // 确保是我们的订阅产品
                   let expiresDateString = subscription["expires_date_ms"] as? String,
                   let expiresDateMs = Double(expiresDateString) {
                    
                    let expiresDate = Date(timeIntervalSince1970: expiresDateMs / 1000.0)
                    
                    // 更新最新的过期时间
                    if latestExpirationDate == nil || expiresDate > latestExpirationDate! {
                        latestExpirationDate = expiresDate
                    }
                    
                    // 检查订阅是否仍然有效
                    if expiresDate > Date() {
                        hasActiveSubscription = true
                        receiptProducts.insert(productId)
                    }
                }
            }
        }
        
        // 合并收据中的产品到现有购买记录（而不是清空）
        // 这样可以保留恢复购买时添加的产品，即使收据还没更新
        purchasedProducts = purchasedProducts.union(receiptProducts)
        
        // 保存订阅过期时间（如果从收据中获取到了）
        if let expirationDate = latestExpirationDate {
            subscriptionExpirationDate = expirationDate
        }
        
        // 更新过期状态记录
        if hasActiveSubscription {
            // 如果有活跃的订阅，清除过期状态
            UserDefaults.standard.removeObject(forKey: "HasExpiredSubscription")
        } else if let expirationDate = latestExpirationDate,
                  expirationDate <= Date() {
            // 只有在确实过期的情况下才设置过期状态
            UserDefaults.standard.set(true, forKey: "HasExpiredSubscription")
        }
        
        savePurchasedProducts()
        notifyStateChanged()
    }
    
    // 添加订阅过期时间属性
    private var subscriptionExpirationDate: Date? {
        get {
            UserDefaults.standard.object(forKey: "subscription_expiration_date") as? Date
        }
        set {
            UserDefaults.standard.set(newValue, forKey: "subscription_expiration_date")
            UserDefaults.standard.synchronize()
        }
    }

    // 对外只读访问当前的订阅与一年期到期时间（供 Provider 使用）
    public var currentSubscriptionExpirationDate: Date? { subscriptionExpirationDate }
    public func getOneYearExpirationDate() -> Date? {
        return UserDefaults.standard.object(forKey: oneYearExpirationKey) as? Date
    }
    
    /// 检查订阅状态
    private var _currentState: IAPSubscriptionStatus?
    var subscriptionStatus: IAPSubscriptionStatus {
        var newState: IAPSubscriptionStatus = .never

        // 首先检查是否是终身会员
        if isPurchased(productIdentifier: IAPProduct.lifetimeAccess.rawValue) {
            newState = .lifetime
        }
        // 检查一年会员状态
        else if isPurchased(productIdentifier: IAPProduct.oneYear.rawValue) {
            if let expirationDate = UserDefaults.standard.object(forKey: oneYearExpirationKey) as? Date {
                if expirationDate > Date() {
                    newState = .activeOneYear
                } else {
                    newState = .expiredSubscription
                    // 过期后从已购买列表中移除
                    purchasedProducts.remove(IAPProduct.oneYear.rawValue)
                    savePurchasedProducts()
                }
            }
        }
        // 检查自动续期订阅状态
        else if isPurchased(productIdentifier: IAPProduct.annualSubscription.rawValue) {
            if let expirationDate = subscriptionExpirationDate {
                newState = expirationDate > Date() ? .activeSubscription : .expiredSubscription
            }
        }
        // 检查是否有过期的订阅记录
        else if UserDefaults.standard.bool(forKey: "HasExpiredSubscription") {
            newState = .expiredSubscription
        }

        // IAPManager 不再涉及试用期与跨组件通知，仅跟踪自身状态
        if _currentState != newState {
            _currentState = newState
            notifyStateChanged()
        }
        
        return newState
    }
    
    /// 异步检查用户的订购状态（包含远程验证）
        /// - Parameter completion: 回调闭包，返回用户订购状态
    func checkSubscriptionStatus() async throws -> IAPSubscriptionStatus {
        // 先检查本地状态
        let localStatus = subscriptionStatus
        
        // 如果是终身会员，直接返回
        if localStatus == .lifetime {
            return .lifetime
        }
        
        // 验证远程收据
        do {
            if let receiptURL = Bundle.main.appStoreReceiptURL,
               FileManager.default.fileExists(atPath: receiptURL.path) {
                let receiptData = try Data(contentsOf: receiptURL)
                try await validateReceipt(receiptData)
            }
            return subscriptionStatus
        } catch {
            print("Receipt validation error: \(error.localizedDescription)")
            throw error
        }
    }
    
    // 原有的 isPremiumUser 基于新接口实现
        var isPremiumUser: Bool {
            switch subscriptionStatus {
            case .lifetime, .activeSubscription, .activeOneYear:
                return true
            case .never, .expiredSubscription, .expiredTrial:
                return false
        
            }
        }
    
    // 处理非续期订阅购买
    private func handleNonRenewingPurchase(productId: String) {
        if productId == IAPProduct.oneYear.rawValue {
            // 设置一年后的过期时间
            let expirationDate = Calendar.current.date(byAdding: .year, value: 1, to: Date()) ?? Date()
            UserDefaults.standard.set(expirationDate, forKey: oneYearExpirationKey)
        }
    }
    
    // 修改现有的 paymentQueue(_:updatedTransactions:) 方法
    func paymentQueue(_ queue: SKPaymentQueue, updatedTransactions transactions: [SKPaymentTransaction]) {
        for transaction in transactions {
            switch transaction.transactionState {
            case .purchased:
                purchasedProducts.insert(transaction.payment.productIdentifier)
                savePurchasedProducts()
                
                // 处理非续期订阅
                handleNonRenewingPurchase(productId: transaction.payment.productIdentifier)
                
                // 如果是订阅产品，清除过期状态
                if transaction.payment.productIdentifier == IAPProduct.annualSubscription.rawValue {
                    UserDefaults.standard.removeObject(forKey: "HasExpiredSubscription")
                }
                queue.finishTransaction(transaction)
                handlePurchaseResult(.success)
                notifyStateChanged()
                
            case .failed:
                queue.finishTransaction(transaction)
                handlePurchaseResult(.failure(transaction.error))
                
            case .restored:
                let productId = transaction.payment.productIdentifier
                let productName = getProductName(for: productId)
                let transactionDate = transaction.transactionDate ?? Date()
                let originalDate = transaction.original?.transactionDate
                print("💲 恢复购买: 收到恢复的交易")
                print("💲 恢复购买:   产品ID: \(productId)")
                print("💲 恢复购买:   产品名称: \(productName)")
                print("💲 恢复购买:   交易日期: \(formatDate(transactionDate))")
                if let originalDate = originalDate {
                    print("💲 恢复购买:   原始购买日期: \(formatDate(originalDate))")
                }
                handleRestoredTransaction(transaction)
                queue.finishTransaction(transaction)
                notifyStateChanged()
                
            case .deferred:
                handlePurchaseResult(.deferred)
                
            case .purchasing:
                break
                
            @unknown default:
                break
            }
        }
    }
    
    // 修改恢复购买的处理
    private func handleRestoredTransaction(_ transaction: SKPaymentTransaction) {
        let productId = transaction.payment.productIdentifier
        let productName = getProductName(for: productId)
        let transactionDate = transaction.transactionDate ?? Date()
        let originalTransaction = transaction.original
        let originalDate = originalTransaction?.transactionDate
        
        print("💲 恢复购买: handleRestoredTransaction() 开始处理")
        print("💲 恢复购买:   产品ID: \(productId)")
        print("💲 恢复购买:   产品名称: \(productName)")
        print("💲 恢复购买:   交易日期: \(formatDate(transactionDate))")
        if let originalDate = originalDate {
            print("💲 恢复购买:   原始购买日期: \(formatDate(originalDate))")
        }
        
        // 判断产品类型
        if productId == IAPProduct.lifetimeAccess.rawValue {
            print("💲 恢复购买:   产品类型: 终身会员（一次性购买）")
        } else if productId == IAPProduct.annualSubscription.rawValue {
            print("💲 恢复购买:   产品类型: 年度订阅（自动续期）")
            // 对于自动续期订阅，过期日期需要从收据中获取
            if let expirationDate = subscriptionExpirationDate {
                print("💲 恢复购买:   订阅过期日期: \(formatDate(expirationDate))")
                let isActive = expirationDate > Date()
                print("💲 恢复购买:   订阅状态: \(isActive ? "有效" : "已过期")")
            } else {
                print("💲 恢复购买:   订阅过期日期: 未设置（需要收据验证）")
            }
        } else if productId == IAPProduct.oneYear.rawValue {
            print("💲 恢复购买:   产品类型: 一年会员（非续期订阅）")
        }
        
        purchasedProducts.insert(productId)
        print("💲 恢复购买:   已添加产品到 purchasedProducts，当前集合: \(purchasedProducts)")
        savePurchasedProducts()
        
        // 处理非续期订阅的恢复
        if productId == IAPProduct.oneYear.rawValue {
            print("💲 恢复购买:   处理一年会员产品")
            // 检查原始购买日期
            if let originalTransaction = originalTransaction,
               let purchaseDate = originalTransaction.transactionDate {
                let expirationDate = Calendar.current.date(byAdding: .year, value: 1, to: purchaseDate) ?? Date()
                print("💲 恢复购买:   一年会员 - 购买日期: \(formatDate(purchaseDate))")
                print("💲 恢复购买:   一年会员 - 过期日期: \(formatDate(expirationDate))")
                // 只有在未过期的情况下才恢复
                if expirationDate > Date() {
                    UserDefaults.standard.set(expirationDate, forKey: oneYearExpirationKey)
                    print("💲 恢复购买:   一年会员未过期，已设置过期时间")
                } else {
                    // 如果已过期，从已购买列表中移除
                    purchasedProducts.remove(transaction.payment.productIdentifier)
                    print("💲 恢复购买:   一年会员已过期，已从 purchasedProducts 移除")
                }
            } else {
                print("💲 恢复购买:   一年会员 - 无法获取原始购买日期")
            }
        }
        
        savePurchasedProducts()
        print("💲 恢复购买:   已保存 purchasedProducts 到 UserDefaults")
        notifyStateChanged()
        print("💲 恢复购买:   已发送状态变更通知")
    }
}

private extension IAPManager {
    func notifyStateChanged() {
        NotificationCenter.default.post(
            name: IAPManager.iapStateDidChangeNotification,
            object: self
        )
    }
}

// MARK: - SKProductsRequestDelegate
extension IAPManager: SKProductsRequestDelegate {
    func productsRequest(_ request: SKProductsRequest, didReceive response: SKProductsResponse) {
        let validProducts = response.products
        self.products = validProducts
        
        // 详细的日志输出
        print("===== IAP产品加载结果 =====")
        if validProducts.isEmpty {
            print("没有找到有效的产品")
        } else {
            print("找到 \(validProducts.count) 个有效产品:")
            for product in validProducts {
                print("- 产品ID: \(product.productIdentifier)")
                print("  标题: \(product.localizedTitle)")
                print("  描述: \(product.localizedDescription)")
                print("  价格: \(formattedPrice(for: product))")
                print("  ----")
            }
        }
        
        if !response.invalidProductIdentifiers.isEmpty {
            print("无效的产品ID:")
            for invalidId in response.invalidProductIdentifiers {
                print("- \(invalidId)")
            }
        }
        print("========================")
        
        productsRequestCompletion?.resume(returning: validProducts)
        productsRequestCompletion = nil
        
        // 发送产品加载完成通知，通知所有监听者（如 IAPPurchaseWindow）
        NotificationCenter.default.post(
            name: IAPManager.productsDidLoadNotification,
            object: self,
            userInfo: ["products": validProducts]
        )
    }
    
    func request(_ request: SKRequest, didFailWithError error: Error) {
        print("产品请求失败: \(error.localizedDescription)")
        productsRequestCompletion?.resume(throwing: error)
        productsRequestCompletion = nil
    }
}

// MARK: - SKPaymentTransactionObserver
extension IAPManager: SKPaymentTransactionObserver {

    func paymentQueue(_ queue: SKPaymentQueue, restoreCompletedTransactionsFailedWithError error: Error) {
        print("💲 恢复购买: 恢复失败，错误: \(error.localizedDescription)")
        handlePurchaseResult(.failure(error))
    }
    
    func paymentQueueRestoreCompletedTransactionsFinished(_ queue: SKPaymentQueue) {
        print("💲 恢复购买: paymentQueueRestoreCompletedTransactionsFinished() - 恢复完成")
        print("💲 恢复购买:   交易数量: \(queue.transactions.count)")
        
        if queue.transactions.isEmpty {
            print("💲 恢复购买:   没有找到可恢复的交易")
            handlePurchaseResult(.failure(IAPError.unknown))
        } else {
            print("💲 恢复购买:   成功恢复 \(queue.transactions.count) 个交易，详情如下：")
            for (index, transaction) in queue.transactions.enumerated() {
                let productId = transaction.payment.productIdentifier
                let productName = getProductName(for: productId)
                let transactionDate = transaction.transactionDate ?? Date()
                let originalDate = transaction.original?.transactionDate
                
                print("💲 恢复购买:   交易 #\(index + 1):")
                print("💲 恢复购买:     产品ID: \(productId)")
                print("💲 恢复购买:     产品名称: \(productName)")
                print("💲 恢复购买:     交易日期: \(formatDate(transactionDate))")
                if let originalDate = originalDate {
                    print("💲 恢复购买:     原始购买日期: \(formatDate(originalDate))")
                }
                
                // 显示订阅相关信息
                if productId == IAPProduct.annualSubscription.rawValue {
                    if let expirationDate = subscriptionExpirationDate {
                        print("💲 恢复购买:     订阅过期日期: \(formatDate(expirationDate))")
                        let isActive = expirationDate > Date()
                        print("💲 恢复购买:     订阅状态: \(isActive ? "有效" : "已过期")")
                    } else {
                        print("💲 恢复购买:     订阅过期日期: 未设置（需要收据验证）")
                    }
                } else if productId == IAPProduct.oneYear.rawValue {
                    if let expirationDate = UserDefaults.standard.object(forKey: oneYearExpirationKey) as? Date {
                        print("💲 恢复购买:     过期日期: \(formatDate(expirationDate))")
                        let isActive = expirationDate > Date()
                        print("💲 恢复购买:     状态: \(isActive ? "有效" : "已过期")")
                    }
                }
            }
            handlePurchaseResult(.restored)
        }
    }
} 
