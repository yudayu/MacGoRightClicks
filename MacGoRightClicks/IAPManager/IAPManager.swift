import Foundation
import StoreKit

// IAP产品ID
enum IAPProduct: String, CaseIterable {
    case annualSubscription = "com.MacGo.RightMenu.AnnualSubscription"
    case lifetimeAccess = "com.MacGo.RightMenu.LifetimeAccess"
    
    var localizedDescription: String {
        switch self {
        case .annualSubscription:
            return NSLocalizedString("Annual Subscription", comment: "IAP product name")
        case .lifetimeAccess:
            return NSLocalizedString("Lifetime Access", comment: "IAP product name")
        }
    }
}

// IAP购买状态
enum IAPPurchaseStatus {
    case purchased
    case notPurchased
    case restored
    case failed(error: Error?)
    case deferred
}

// IAP管理器
class IAPManager: NSObject {
    // 单例模式
    static let shared = IAPManager()
    
    // 产品信息
    private var products: [SKProduct] = []
    
    // 购买回调
    private var purchaseCompletion: ((IAPPurchaseStatus) -> Void)?
    
    // 产品请求回调
    private var productsRequestCompletion: (([SKProduct]) -> Void)?
    
    // 是否正在处理购买
    private var isProcessingPurchase = false
    
    // 用户购买状态
    private(set) var purchasedProducts: Set<String> = []
    
    // 初始化
    private override init() {
        super.init()
        
        // 设置交易观察者
        SKPaymentQueue.default().add(self)
        
        // 从UserDefaults加载已购买产品
        loadPurchasedProducts()
    }
    
    deinit {
        SKPaymentQueue.default().remove(self)
    }
    
    // MARK: - 公共方法
    
    /// 加载所有IAP产品信息
    func fetchProducts(completion: @escaping ([SKProduct]) -> Void) {
        self.productsRequestCompletion = completion
        
        let productIdentifiers = Set(IAPProduct.allCases.map { $0.rawValue })
        let request = SKProductsRequest(productIdentifiers: productIdentifiers)
        request.delegate = self
        request.start()
    }
    
    /// 购买产品
    func purchase(product: SKProduct, completion: @escaping (IAPPurchaseStatus) -> Void) {
        // 检查是否可以进行支付
        guard SKPaymentQueue.canMakePayments() else {
            completion(.failed(error: nil))
            IAPNotificationManager.shared.postPurchaseFailed(error: nil)
            return
        }
        
        // 检查是否已经购买
        if isPurchased(productIdentifier: product.productIdentifier) {
            completion(.purchased)
            IAPNotificationManager.shared.postPurchaseSucceeded(productId: product.productIdentifier)
            return
        }
        
        // 检查是否正在处理购买
        guard !isProcessingPurchase else {
            completion(.deferred)
            return
        }
        
        // 设置购买回调
        self.purchaseCompletion = completion
        self.isProcessingPurchase = true
        
        // 创建支付请求
        let payment = SKPayment(product: product)
        SKPaymentQueue.default().add(payment)
    }
    
    /// 恢复购买
    func restorePurchases(completion: @escaping (IAPPurchaseStatus) -> Void) {
        self.purchaseCompletion = completion
        self.isProcessingPurchase = true
        SKPaymentQueue.default().restoreCompletedTransactions()
    }
    
    /// 检查产品是否已购买
    func isPurchased(productIdentifier: String) -> Bool {
        return purchasedProducts.contains(productIdentifier)
    }
    
    /// 获取产品
    func product(for identifier: IAPProduct) -> SKProduct? {
        return products.first(where: { $0.productIdentifier == identifier.rawValue })
    }
    
    /// 获取产品价格的格式化字符串
    func formattedPrice(for product: SKProduct) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = product.priceLocale
        return formatter.string(from: product.price) ?? "\(product.price)"
    }
    
    // MARK: - 私有方法
    
    /// 从UserDefaults加载已购买产品
    private func loadPurchasedProducts() {
        if let savedProducts = UserDefaults.standard.array(forKey: "IAPPurchasedProducts") as? [String] {
            purchasedProducts = Set(savedProducts)
        }
        
        // 验证收据
        verifyReceipt()
    }
    
    /// 保存已购买产品到UserDefaults
    private func savePurchasedProducts() {
        UserDefaults.standard.set(Array(purchasedProducts), forKey: "IAPPurchasedProducts")
    }
    
    /// 处理交易
    private func handleTransaction(_ transaction: SKPaymentTransaction) {
        switch transaction.transactionState {
        case .purchased:
            // 购买成功
            purchasedProducts.insert(transaction.payment.productIdentifier)
            savePurchasedProducts()
            SKPaymentQueue.default().finishTransaction(transaction)
            purchaseCompletion?(.purchased)
            isProcessingPurchase = false
            
            // 发送购买成功通知
            IAPNotificationManager.shared.postPurchaseSucceeded(productId: transaction.payment.productIdentifier)
            
        case .failed:
            // 购买失败
            SKPaymentQueue.default().finishTransaction(transaction)
            purchaseCompletion?(.failed(error: transaction.error))
            isProcessingPurchase = false
            
            // 发送购买失败通知
            IAPNotificationManager.shared.postPurchaseFailed(error: transaction.error)
            
        case .restored:
            // 恢复购买
            purchasedProducts.insert(transaction.payment.productIdentifier)
            savePurchasedProducts()
            SKPaymentQueue.default().finishTransaction(transaction)
            purchaseCompletion?(.restored)
            
            // 发送恢复购买成功通知
            IAPNotificationManager.shared.postRestoreSucceeded()
            
        case .deferred:
            // 延迟购买（等待批准）
            purchaseCompletion?(.deferred)
            
        case .purchasing:
            // 正在购买，不做处理
            break
            
        @unknown default:
            break
        }
    }
    
    /// 验证收据
    private func verifyReceipt() {
        // 获取应用收据URL
        guard let receiptURL = Bundle.main.appStoreReceiptURL else {
            return
        }
        
        // 检查收据是否存在
        guard FileManager.default.fileExists(atPath: receiptURL.path) else {
            return
        }
        
        // 读取收据数据
        do {
            let receiptData = try Data(contentsOf: receiptURL)
            // 在实际应用中，您应该将此数据发送到您的服务器进行验证
            // 或者使用Apple的验证服务
            validateReceipt(receiptData)
        } catch {
            print("Error loading receipt data: \(error.localizedDescription)")
        }
    }
    
    /// 验证收据数据
    private func validateReceipt(_ receiptData: Data) {
        // 在实际应用中，您应该将收据数据发送到您的服务器进行验证
        // 或者使用Apple的验证服务
        // 这里只是一个简单的示例
        
        #if DEBUG
        let verificationURL = URL(string: "https://sandbox.itunes.apple.com/verifyReceipt")!
        #else
        let verificationURL = URL(string: "https://buy.itunes.apple.com/verifyReceipt")!
        #endif
        
        // 创建请求
        var request = URLRequest(url: verificationURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // 创建请求体
        let requestBody: [String: Any] = [
            "receipt-data": receiptData.base64EncodedString(),
            "password": "" // 如果您有共享密钥，请在此处添加
        ]
        
        // 序列化请求体
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        } catch {
            print("Error creating receipt validation request: \(error.localizedDescription)")
            return
        }
        
        // 发送请求
        let task = URLSession.shared.dataTask(with: request) { [weak self] (data, response, error) in
            guard let self = self else { return }
            
            if let error = error {
                print("Receipt validation error: \(error.localizedDescription)")
                return
            }
            
            guard let data = data else {
                print("No data received from receipt validation")
                return
            }
            
            // 解析响应
            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let status = json["status"] as? Int {
                    if status == 0 {
                        // 收据有效
                        self.processValidReceipt(json)
                    } else {
                        // 收据无效
                        print("Invalid receipt, status: \(status)")
                    }
                }
            } catch {
                print("Error parsing receipt validation response: \(error.localizedDescription)")
            }
        }
        
        task.resume()
    }
    
    /// 处理有效的收据
    private func processValidReceipt(_ receiptInfo: [String: Any]) {
        // 处理收据中的购买信息
        // 这里应该检查收据中的产品ID、过期日期等
        
        // 示例：检查收据中的购买
        if let receipts = receiptInfo["receipt"] as? [String: Any],
           let inApp = receipts["in_app"] as? [[String: Any]] {
            
            for purchase in inApp {
                if let productId = purchase["product_id"] as? String {
                    // 添加到已购买产品列表
                    purchasedProducts.insert(productId)
                }
            }
            
            // 保存已购买产品
            savePurchasedProducts()
        }
        
        // 检查订阅状态
        if let latestReceiptInfo = receiptInfo["latest_receipt_info"] as? [[String: Any]] {
            for subscription in latestReceiptInfo {
                if let productId = subscription["product_id"] as? String,
                   let expiresDateString = subscription["expires_date_ms"] as? String,
                   let expiresDateMs = Double(expiresDateString) {
                    
                    // 转换为日期
                    let expiresDate = Date(timeIntervalSince1970: expiresDateMs / 1000.0)
                    
                    // 检查是否过期
                    if expiresDate > Date() {
                        // 订阅仍然有效
                        purchasedProducts.insert(productId)
                    } else {
                        // 订阅已过期
                        purchasedProducts.remove(productId)
                    }
                }
            }
            
            // 保存已购买产品
            savePurchasedProducts()
        }
    }
}

// MARK: - SKProductsRequestDelegate
extension IAPManager: SKProductsRequestDelegate {
    func productsRequest(_ request: SKProductsRequest, didReceive response: SKProductsResponse) {
        // 保存产品信息
        self.products = response.products
        
        // 打印产品信息
        for product in response.products {
            print("有效产品: \(product.productIdentifier), 价格: \(product.price), 标题: \(product.localizedTitle)")
        }
        
        // 打印无效产品ID
        if !response.invalidProductIdentifiers.isEmpty {
            print("无效产品ID: \(response.invalidProductIdentifiers)")
            print("请检查App Store Connect中的IAP配置是否正确")
            print("确保产品ID与App Store Connect中完全一致")
            print("确保应用已启用IAP功能")
            print("确保使用了正确的沙盒测试账户")
        }
        
        // 调用回调
        DispatchQueue.main.async { [weak self] in
            self?.productsRequestCompletion?(response.products)
            self?.productsRequestCompletion = nil
            
            // 发送产品加载完成通知
            let productIds = response.products.map { $0.productIdentifier }
            IAPNotificationManager.shared.postProductsLoaded(products: productIds)
        }
    }
    
    func request(_ request: SKRequest, didFailWithError error: Error) {
        print("Product request failed: \(error.localizedDescription)")
        
        DispatchQueue.main.async { [weak self] in
            self?.productsRequestCompletion?([])
            self?.productsRequestCompletion = nil
        }
    }
}

// MARK: - SKPaymentTransactionObserver
extension IAPManager: SKPaymentTransactionObserver {
    func paymentQueue(_ queue: SKPaymentQueue, updatedTransactions transactions: [SKPaymentTransaction]) {
        for transaction in transactions {
            handleTransaction(transaction)
        }
    }
    
    func paymentQueue(_ queue: SKPaymentQueue, restoreCompletedTransactionsFailedWithError error: Error) {
        print("Restore failed: \(error.localizedDescription)")
        purchaseCompletion?(.failed(error: error))
        isProcessingPurchase = false
        
        // 发送恢复购买失败通知
        IAPNotificationManager.shared.postRestoreFailed(error: error)
    }
    
    func paymentQueueRestoreCompletedTransactionsFinished(_ queue: SKPaymentQueue) {
        if queue.transactions.isEmpty {
            // 没有要恢复的交易
            purchaseCompletion?(.failed(error: nil))
            
            // 发送恢复购买失败通知
            IAPNotificationManager.shared.postRestoreFailed(error: nil)
        } else {
            // 发送恢复购买成功通知
            IAPNotificationManager.shared.postRestoreSucceeded()
        }
        
        isProcessingPurchase = false
    }
} 