import Foundation

// 统一的购买状态枚举
public enum PurchaseStatus {
    case never               // 从未购买
    case expiredTrial         //已过试用期
    case lifetime           // 终身会员
    case activeSubscription // 有效订阅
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
                    return .never
                case .expiredTrial:
                    return .expiredTrial
                case .lifetime:
                    return .lifetime
                case .activeSubscription:
                    return .activeSubscription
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
            return .never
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
        let status = IAPManager.shared.subscriptionStatus
        switch status {
        case .never:
            purchaseStatus = .never
        case .expiredTrial:
            purchaseStatus = .expiredTrial
        case .lifetime:
            purchaseStatus = .lifetime
        case .activeSubscription:
            purchaseStatus = .activeSubscription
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
        
        let canUse = purchaseStatus == .lifetime || purchaseStatus == .activeSubscription || purchaseStatus == .never
        LaunchAtStartupManager.shared.setAppEnable(canUse)
        
        return purchaseStatus
    }
    
    /// 检查用户是否为高级用户（包含终身会员和有效订阅）
    var isPremiumUser: Bool {
        let status = currentStatus
        return status == .lifetime || status == .activeSubscription
    }
    
    var canUseApp: Bool {
        let status = currentStatus
        let canUse = status == .lifetime || status == .activeSubscription || status == .never
        LaunchAtStartupManager.shared.setAppEnable(canUse)
        return canUse
    }
    
    /// 非主线程使用的检查方法
    nonisolated func checkPremiumUserStatus() async -> Bool {
        let status = await getCurrentStatus()
        return status == .lifetime || status == .activeSubscription
    }
} 
