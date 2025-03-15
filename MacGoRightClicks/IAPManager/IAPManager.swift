import Foundation
import StoreKit

// MARK: - 产品定义
enum IAPProduct: String, CaseIterable {
    case annualSubscription = "com.MacGo.RightClicks.AnnualSubscription"
    case lifetimeAccess = "com.MacGo.RightClicks.LifetimeAccess"
    
    var localizedDescription: String {
        switch self {
        case .annualSubscription:
            return NSLocalizedString("年度订阅", comment: "IAP product name")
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
    /// 终身会员
    case lifetime
    /// 订阅且在有效期内
    case activeSubscription
    /// 订阅已过期
    case expiredSubscription
}


// MARK: - IAP管理器
@MainActor
final class IAPManager: NSObject {
    static let shared = IAPManager()
    
    private var products: [SKProduct] = []
    private var purchaseHandler: ((IAPPurchaseResult) -> Void)?
    private var isProcessingPurchase = false
    private var productsRequestCompletion: CheckedContinuation<[SKProduct], Error>?
    private var isSetup = false
    private var setupRetryCount = 0
    private var setupTask: Task<Void, Never>?
    
    private(set) var purchasedProducts: Set<String> = []
    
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
        
        if isPurchased(productIdentifier: product.productIdentifier) {
            return .success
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
        return try await withCheckedThrowingContinuation { continuation in
            self.purchaseHandler = continuation.resume
            self.isProcessingPurchase = true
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
    
    private func loadPurchasedProducts() {
        if let savedProducts = UserDefaults.standard.array(forKey: "IAPPurchasedProducts") as? [String] {
            purchasedProducts = Set(savedProducts)
        }
        verifyReceipt()
    }
    
    private func savePurchasedProducts() {
        UserDefaults.standard.set(Array(purchasedProducts), forKey: "IAPPurchasedProducts")
    }
    
    private func handlePurchaseResult(_ result: IAPPurchaseResult) {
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
        let verificationURL = URL(string: ProcessInfo.processInfo.environment["DEBUG"] != nil
                                ? "https://sandbox.itunes.apple.com/verifyReceipt"
                                : "https://buy.itunes.apple.com/verifyReceipt")!
        
        var request = URLRequest(url: verificationURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let requestBody = ["receipt-data": receiptData.base64EncodedString(),
                          "password": ""] // 您的共享密钥
        
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        
        let (data, _) = try await URLSession.shared.data(for: request)
        
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let status = json["status"] as? Int else {
            throw IAPError.receiptValidationFailed
        }
        
        if status == 0 {
            try await processValidReceipt(json)
        } else {
            throw IAPError.receiptValidationFailed
        }
    }
    
    private func processValidReceipt(_ receiptInfo: [String: Any]) async throws {
        if let receipts = receiptInfo["receipt"] as? [String: Any],
           let inApp = receipts["in_app"] as? [[String: Any]] {
            
            for purchase in inApp {
                if let productId = purchase["product_id"] as? String {
                    purchasedProducts.insert(productId)
                }
            }
        }
        
        if let latestReceiptInfo = receiptInfo["latest_receipt_info"] as? [[String: Any]] {
            var latestExpirationDate: Date?
            
            for subscription in latestReceiptInfo {
                if let productId = subscription["product_id"] as? String,
                   let expiresDateString = subscription["expires_date_ms"] as? String,
                   let expiresDateMs = Double(expiresDateString) {
                    
                    let expiresDate = Date(timeIntervalSince1970: expiresDateMs / 1000.0)
                    
                    // 更新最新的过期时间
                    if latestExpirationDate == nil || expiresDate > latestExpirationDate! {
                        latestExpirationDate = expiresDate
                    }
                    
                    if expiresDate > Date() {
                        purchasedProducts.insert(productId)
                    } else {
                        purchasedProducts.remove(productId)
                    }
                }
            }
            
            // 更新订阅过期时间
            subscriptionExpirationDate = latestExpirationDate
        }
        
        savePurchasedProducts()
    }
    
    // 添加订阅过期时间属性
    private var subscriptionExpirationDate: Date? {
        get {
            UserDefaults.standard.object(forKey: "subscription_expiration_date") as? Date
        }
        set {
            UserDefaults.standard.set(newValue, forKey: "subscription_expiration_date")
        }
    }
    
    /// 同步获取用户当前的订购状态
       var subscriptionStatus: IAPSubscriptionStatus {
           // 检查是否有终身会员权限
           if purchasedProducts.contains(where: { $0 == IAPProduct.lifetimeAccess.rawValue }) {
               return .lifetime
           }
           
           // 检查是否有订阅记录
           if let expirationDate = subscriptionExpirationDate {
               // 检查订阅是否在有效期内
               return expirationDate > Date() ? .activeSubscription : .expiredSubscription
           }
           
           return .never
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
            case .lifetime, .activeSubscription:
                return true
            case .never, .expiredSubscription:
                return false
            }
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
    }
    
    func request(_ request: SKRequest, didFailWithError error: Error) {
        print("产品请求失败: \(error.localizedDescription)")
        productsRequestCompletion?.resume(throwing: error)
        productsRequestCompletion = nil
    }
}

// MARK: - SKPaymentTransactionObserver
extension IAPManager: SKPaymentTransactionObserver {
    func paymentQueue(_ queue: SKPaymentQueue, updatedTransactions transactions: [SKPaymentTransaction]) {
        for transaction in transactions {
            switch transaction.transactionState {
            case .purchased:
                purchasedProducts.insert(transaction.payment.productIdentifier)
                savePurchasedProducts()
                queue.finishTransaction(transaction)
                handlePurchaseResult(.success)
                
            case .failed:
                queue.finishTransaction(transaction)
                handlePurchaseResult(.failure(transaction.error))
                
            case .restored:
                purchasedProducts.insert(transaction.payment.productIdentifier)
                savePurchasedProducts()
                queue.finishTransaction(transaction)
                handlePurchaseResult(.restored)
                
            case .deferred:
                handlePurchaseResult(.deferred)
                
            case .purchasing:
                break
                
            @unknown default:
                break
            }
        }
    }
    
    func paymentQueue(_ queue: SKPaymentQueue, restoreCompletedTransactionsFailedWithError error: Error) {
        handlePurchaseResult(.failure(error))
    }
    
    func paymentQueueRestoreCompletedTransactionsFinished(_ queue: SKPaymentQueue) {
        if queue.transactions.isEmpty {
            handlePurchaseResult(.failure(IAPError.unknown))
        } else {
            handlePurchaseResult(.restored)
        }
    }
} 
