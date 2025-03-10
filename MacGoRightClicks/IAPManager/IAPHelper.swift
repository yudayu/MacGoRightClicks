import Foundation
import StoreKit

/// IAP助手类，用于简化IAP功能的使用
class IAPHelper {
    // 单例模式
    static let shared = IAPHelper()
    
    // IAP窗口控制器
//    private var windowController: IAPWindowController?
    
    // 私有初始化方法
    private init() {}
    
    // MARK: - 公共方法
    
    /// 显示IAP窗口
//    func showIAPWindow() {
//        if windowController == nil {
//            windowController = IAPWindowController()
//        }
//        
//        windowController?.showWindow()
//    }
    
    /// 检查用户是否已购买终身访问权限
    func hasLifetimeAccess() -> Bool {
        return IAPManager.shared.isPurchased(productIdentifier: IAPProduct.lifetimeAccess.rawValue)
    }
    
    /// 检查用户是否有有效的年度订阅
    func hasValidSubscription() -> Bool {
        return IAPManager.shared.isPurchased(productIdentifier: IAPProduct.annualSubscription.rawValue)
    }
    
    /// 检查用户是否有权访问高级功能
    func hasPremiumAccess() -> Bool {
        return hasLifetimeAccess() || hasValidSubscription()
    }
    
    /// 恢复购买
    func restorePurchases(completion: @escaping (Bool) -> Void) {
        IAPManager.shared.restorePurchases { status in
            switch status {
            case .restored:
                completion(true)
            default:
                completion(false)
            }
        }
    }
    
    /// 获取产品价格
    func getProductPrice(for product: IAPProduct, completion: @escaping (String?) -> Void) {
        IAPManager.shared.fetchProducts { products in
            if let product = products.first(where: { $0.productIdentifier == product.rawValue }) {
                completion(IAPManager.shared.formattedPrice(for: product))
            } else {
                completion(nil)
            }
        }
    }
    
    /// 购买产品
    func purchaseProduct(productId: IAPProduct, completion: @escaping (Bool) -> Void) {
        IAPManager.shared.fetchProducts { products in
            if let product = products.first(where: { $0.productIdentifier == productId.rawValue }) {
                IAPManager.shared.purchase(product: product) { status in
                    switch status {
                    case .purchased, .restored:
                        completion(true)
                    default:
                        completion(false)
                    }
                }
            } else {
                completion(false)
            }
        }
    }
} 
