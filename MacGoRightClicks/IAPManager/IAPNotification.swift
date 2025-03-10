import Foundation

/// IAP通知名称
extension Notification.Name {
    static let IAPPurchaseSucceeded = Notification.Name("IAPPurchaseSucceeded")
    static let IAPPurchaseFailed = Notification.Name("IAPPurchaseFailed")
    static let IAPRestoreSucceeded = Notification.Name("IAPRestoreSucceeded")
    static let IAPRestoreFailed = Notification.Name("IAPRestoreFailed")
    static let IAPProductsLoaded = Notification.Name("IAPProductsLoaded")
}

/// IAP通知键
struct IAPNotificationKey {
    static let productId = "productId"
    static let error = "error"
    static let products = "products"
}

/// IAP通知管理器
class IAPNotificationManager {
    // 单例模式
    static let shared = IAPNotificationManager()
    
    // 私有初始化方法
    private init() {
        // 注册IAP管理器的通知
        setupNotifications()
    }
    
    // MARK: - 私有方法
    
    /// 设置通知
    private func setupNotifications() {
        // 监听IAP管理器的购买状态变化
        NotificationCenter.default.addObserver(
            forName: .IAPPurchaseSucceeded,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            self?.handlePurchaseSucceeded(notification)
        }
        
        NotificationCenter.default.addObserver(
            forName: .IAPPurchaseFailed,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            self?.handlePurchaseFailed(notification)
        }
        
        NotificationCenter.default.addObserver(
            forName: .IAPRestoreSucceeded,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            self?.handleRestoreSucceeded(notification)
        }
        
        NotificationCenter.default.addObserver(
            forName: .IAPRestoreFailed,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            self?.handleRestoreFailed(notification)
        }
    }
    
    /// 处理购买成功通知
    private func handlePurchaseSucceeded(_ notification: Notification) {
        // 在这里处理购买成功的逻辑
        if let productId = notification.userInfo?[IAPNotificationKey.productId] as? String {
            // 根据产品ID执行相应的操作
            if productId == IAPProduct.lifetimeAccess.rawValue {
                // 处理终身访问权限购买成功
                unlockPremiumFeatures()
            } else if productId == IAPProduct.annualSubscription.rawValue {
                // 处理年度订阅购买成功
                unlockPremiumFeatures()
            }
        }
    }
    
    /// 处理购买失败通知
    private func handlePurchaseFailed(_ notification: Notification) {
        // 在这里处理购买失败的逻辑
        if let error = notification.userInfo?[IAPNotificationKey.error] as? Error {
            print("Purchase failed: \(error.localizedDescription)")
        }
    }
    
    /// 处理恢复购买成功通知
    private func handleRestoreSucceeded(_ notification: Notification) {
        // 在这里处理恢复购买成功的逻辑
        if IAPHelper.shared.hasPremiumAccess() {
            unlockPremiumFeatures()
        }
    }
    
    /// 处理恢复购买失败通知
    private func handleRestoreFailed(_ notification: Notification) {
        // 在这里处理恢复购买失败的逻辑
        if let error = notification.userInfo?[IAPNotificationKey.error] as? Error {
            print("Restore failed: \(error.localizedDescription)")
        }
    }
    
    /// 解锁高级功能
    private func unlockPremiumFeatures() {
        // 在这里解锁高级功能
        // 例如，更新UI、启用高级功能等
        
        // 发送通知，通知应用其他部分用户已解锁高级功能
        NotificationCenter.default.post(name: .init("PremiumFeaturesUnlocked"), object: nil)
    }
    
    // MARK: - 公共方法
    
    /// 发送购买成功通知
    func postPurchaseSucceeded(productId: String) {
        NotificationCenter.default.post(
            name: .IAPPurchaseSucceeded,
            object: nil,
            userInfo: [IAPNotificationKey.productId: productId]
        )
    }
    
    /// 发送购买失败通知
    func postPurchaseFailed(error: Error?) {
        var userInfo: [String: Any] = [:]
        if let error = error {
            userInfo[IAPNotificationKey.error] = error
        }
        
        NotificationCenter.default.post(
            name: .IAPPurchaseFailed,
            object: nil,
            userInfo: userInfo
        )
    }
    
    /// 发送恢复购买成功通知
    func postRestoreSucceeded() {
        NotificationCenter.default.post(
            name: .IAPRestoreSucceeded,
            object: nil
        )
    }
    
    /// 发送恢复购买失败通知
    func postRestoreFailed(error: Error?) {
        var userInfo: [String: Any] = [:]
        if let error = error {
            userInfo[IAPNotificationKey.error] = error
        }
        
        NotificationCenter.default.post(
            name: .IAPRestoreFailed,
            object: nil,
            userInfo: userInfo
        )
    }
    
    /// 发送产品加载完成通知
    func postProductsLoaded(products: [String]) {
        NotificationCenter.default.post(
            name: .IAPProductsLoaded,
            object: nil,
            userInfo: [IAPNotificationKey.products: products]
        )
    }
} 