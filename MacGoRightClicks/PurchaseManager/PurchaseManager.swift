import Foundation

// 统一的购买状态枚举
public enum PurchaseStatus {
    case never               // 从未购买
    case expiredTrial         //已过试用期
    case lifetime           // 终身会员
    case activeSubscription // 有效订阅
    case activeOneYear
    case expiredSubscription // 过期订阅
}

@MainActor // 将整个类标记为 MainActor
class PurchaseManager {
    static let shared = PurchaseManager()
    
    private var isInitialized = false
    private var lastValidationTime: Date?
    private let validationInterval: TimeInterval = 3600 // 1小时验证一次
    
    private init() {}
    
    /// 初始化管理器
    func initialize() async {
        guard !isInitialized else { return }
        
        #if APP_STORE
        // 等待 IAPManager 初始化完成
        await IAPManager.shared.setup()
        do {
            _ = try await IAPManager.shared.loadProducts()
        } catch {
            print("加载产品失败: \(error)")
        }
        #endif
        
        isInitialized = true
    }
    
    /// 获取当前用户的购买状态
    func getCurrentStatus() async -> PurchaseStatus {
        await initialize()
        
        #if APP_STORE
        // 检查是否需要进行在线验证
        let shouldValidate = lastValidationTime == nil || 
            Date().timeIntervalSince(lastValidationTime!) >= validationInterval
        
        if shouldValidate {
            do {
                let status = try await IAPManager.shared.checkSubscriptionStatus()
                lastValidationTime = Date()
                switch status {
                case .never:
                    // 如果IAP状态是never，还需要检查ActivationManager是否有服务器分配的试用期
                    let activationState = ActivationManager.shared.currentState
                    if activationState == .trial {
                        return .never // 有效试用期
                    } else if activationState == .trialExpired {
                        return .expiredTrial // 过期试用期
                    } else {
                        return .never
                    }
                case .expiredTrial:
                    return .expiredTrial
                case .lifetime:
                    return .lifetime
                case .activeSubscription:
                    return .activeSubscription
                case .activeOneYear:
                    return .activeOneYear
                case .expiredSubscription:
                    return .expiredSubscription
                }
            } catch {
                print("在线验证失败: \(error)，使用本地状态")
                return currentStatus
            }
        } else {
            return currentStatus
        }
        #else
        // Standalone 版本通过 ActivationManager 获取状态
        let currentState = ActivationManager.shared.currentState
        switch currentState {
        case .trial:
            return .never
        case .trialExpired:
            return .expiredTrial
        case .activeLifetime:
            return .lifetime
        case .activeSubscription:
            return .activeSubscription
        case .subscriptionExpired:
            return .expiredSubscription
        }
        #endif
    }
    
    /// 同步获取当前用户的购买状态（不进行远程验证）
    var currentStatus: PurchaseStatus {
        var purchaseStatus: PurchaseStatus
        #if APP_STORE
        // 先从IAP获取状态
        let status = IAPManager.shared.subscriptionStatus
        switch status {
        case .never:
            // 对于从未购买的用户，检查ActivationManager是否有服务器分配的试用期
            let activationState = ActivationManager.shared.currentState
            if activationState == .trial {
                purchaseStatus = .never // 有效试用期
            } else if activationState == .trialExpired || activationState == .subscriptionExpired {
                purchaseStatus = .expiredTrial // 过期试用期
            }
            //这是在独立版本中的激活状态，APP_STORE 版本不接受
//            else if activationState == .activeLifetime {
//                purchaseStatus = .lifetime // 服务器激活的终身版
//            } else if activationState == .activeSubscription {
//                purchaseStatus = .activeSubscription // 服务器激活的订阅
//            }
            else {
                purchaseStatus = .never
            }
        case .expiredTrial:
            purchaseStatus = .expiredTrial
        case .lifetime:
            purchaseStatus = .lifetime
        case .activeSubscription:
            purchaseStatus = .activeSubscription
        case .activeOneYear:
            purchaseStatus = .activeOneYear
        case .expiredSubscription:
            purchaseStatus = .expiredSubscription
        }
        #else
        let currentState = ActivationManager.shared.currentState
        switch currentState {
        case .trial:
            purchaseStatus = .never
        case .trialExpired:
            purchaseStatus = .expiredTrial
        case .activeLifetime:
            purchaseStatus = .lifetime
        case .activeSubscription:
            purchaseStatus = .activeSubscription
        case .subscriptionExpired:
            purchaseStatus = .expiredSubscription
        }
        #endif
        
#if DEBUG
        purchaseStatus = .lifetime
#endif
        
        let canUse = purchaseStatus == .lifetime || purchaseStatus == .activeSubscription  || purchaseStatus == .activeOneYear || purchaseStatus == .never
        LaunchAtStartupManager.shared.setAppEnable(canUse)
        
        return purchaseStatus
    }
    
    /// 检查用户是否为高级用户（包含终身会员和有效订阅）
    var isPremiumUser: Bool {
        let status = currentStatus
        return status == .lifetime || status == .activeSubscription || status == .activeOneYear
    }
    
    var canUseApp: Bool {
        let status = currentStatus
        let canUse = status == .lifetime || status == .activeSubscription || status == .activeOneYear || status == .never
        LaunchAtStartupManager.shared.setAppEnable(canUse)
        return canUse
    }
    
    /// 非主线程使用的检查方法
    nonisolated func checkPremiumUserStatus() async -> Bool {
        let status = await getCurrentStatus()
        return status == .lifetime || status == .activeSubscription || status == .activeOneYear
    }
} 
