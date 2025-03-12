import Foundation
import StoreKit

// MARK: - 产品定义
enum IAPProduct: String, CaseIterable {
    case annualSubscription = "com.MacGo.RightMenu.AnnualSubscription"
    case lifetimeAccess = "com.MacGo.RightMenu.LifetimeAccess"
    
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

// MARK: - IAP管理器
@MainActor
final class IAPManager: NSObject {
    static let shared = IAPManager()
    
    private var products: [SKProduct] = []
    private var purchaseHandler: ((IAPPurchaseResult) -> Void)?
    private var isProcessingPurchase = false
    private var productsRequestCompletion: CheckedContinuation<[SKProduct], Error>?
    
    private(set) var purchasedProducts: Set<String> = []
    
    private override init() {
        super.init()
        setupPaymentQueue()
        loadPurchasedProducts()
    }
    
    deinit {
        SKPaymentQueue.default().remove(self)
    }
    
    // MARK: - 公共方法
    
    /// 加载产品信息
    func loadProducts() async throws -> [SKProduct] {
        let productIdentifiers = Set(IAPProduct.allCases.map(\.rawValue))
        return try await withCheckedThrowingContinuation { continuation in
            let request = SKProductsRequest(productIdentifiers: productIdentifiers)
            request.delegate = self
            self.productsRequestCompletion = continuation
            request.start()
        }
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
    
    private func setupPaymentQueue() {
        SKPaymentQueue.default().add(self)
    }
    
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
            for subscription in latestReceiptInfo {
                if let productId = subscription["product_id"] as? String,
                   let expiresDateString = subscription["expires_date_ms"] as? String,
                   let expiresDateMs = Double(expiresDateString) {
                    
                    let expiresDate = Date(timeIntervalSince1970: expiresDateMs / 1000.0)
                    
                    if expiresDate > Date() {
                        purchasedProducts.insert(productId)
                    } else {
                        purchasedProducts.remove(productId)
                    }
                }
            }
        }
        
        savePurchasedProducts()
    }
}

// MARK: - SKProductsRequestDelegate
extension IAPManager: SKProductsRequestDelegate {
    func productsRequest(_ request: SKProductsRequest, didReceive response: SKProductsResponse) {
        self.products = response.products
        
        for product in response.products {
            print("加载产品: \(product.productIdentifier), 价格: \(product.price), 标题: \(product.localizedTitle)")
        }
        
        if !response.invalidProductIdentifiers.isEmpty {
            print("无效产品ID: \(response.invalidProductIdentifiers)")
        }
        
        productsRequestCompletion?.resume(returning: response.products)
        productsRequestCompletion = nil
    }
    
    func request(_ request: SKRequest, didFailWithError error: Error) {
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
