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
    static let purchaseStatusDidChange = Notification.Name("PurchaseStatusDidChange")
    
    private var isInitialized = false
    private var lastValidationTime: Date?
    private let validationInterval: TimeInterval = 3600 // 1小时验证一次
    private var lastBroadcastStatus: PurchaseStatus?
    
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
        
        // 检查激活状态（无论是 APP_STORE 还是 STANDALONE 版本都需要）
        // 这会触发网络请求，完成后会更新 ActivationManager 的状态
        print("PurchaseManager: 开始调用 checkActivation()")
        ActivationManager.shared.checkActivation()
        print("PurchaseManager: checkActivation() 调用完成（网络请求异步进行中）")
        
        // 等待激活检查完成（给网络请求一些时间完成）
        // 使用一个合理的等待时间，让网络请求有机会完成
        // 同时监听状态变化通知，如果提前完成就继续
        await withTaskGroup(of: Void.self) { group in
            // 任务1：等待状态变化通知（如果状态发生变化）
            group.addTask {
                await withCheckedContinuation { continuation in
                    var observer: NSObjectProtocol?
                    var hasResumed = false
                    let lock = NSLock()
                    
                    let safeResume: () -> Void = {
                        lock.lock()
                        defer { lock.unlock() }
                        guard !hasResumed else { return }
                        hasResumed = true
                        if let obs = observer {
                            NotificationCenter.default.removeObserver(obs)
                            observer = nil
                        }
                        continuation.resume()
                    }
                    
                    observer = NotificationCenter.default.addObserver(
                        forName: ActivationManager.activationStateDidChangeNotification,
                        object: nil,
                        queue: .main
                    ) { _ in
                        safeResume()
                    }
                    
                    // 设置超时，避免无限等待
                    Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 3_000_000_000) // 3秒超时
                        safeResume()
                    }
                }
            }
            
            // 任务2：固定等待时间（确保网络请求有时间完成）
            group.addTask {
                try? await Task.sleep(nanoseconds: 2_000_000_000) // 2秒
            }
            
            // 等待任一任务完成
            await group.next()
            group.cancelAll()
        }
        
        isInitialized = true

        // 监听底层权益变动，统一重算并广播
        NotificationCenter.default.addObserver(forName: IAPManager.iapStateDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.recomputeAndBroadcastIfNeeded()
        }
        NotificationCenter.default.addObserver(forName: ActivationManager.activationStateDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.recomputeAndBroadcastIfNeeded()
        }

        // 初始化时也计算一次并广播
        recomputeAndBroadcastIfNeeded(force: true)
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
        // 统一读取“权益事实”并进行一次性计算，无副作用
        let status = computeStatus()
        return status
    }

    private func computeStatus() -> PurchaseStatus {
        var purchaseStatus: PurchaseStatus
        #if APP_STORE
        let iap = IAPManager.shared.subscriptionStatus
        switch iap {
        case .never:
            let activationState = ActivationManager.shared.currentState
            if activationState == .trial {
                purchaseStatus = .never
            } else if activationState == .trialExpired || activationState == .subscriptionExpired {
                purchaseStatus = .expiredTrial
            } else {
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
        let activation = ActivationManager.shared.currentState
        switch activation {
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
         if let override = PurchaseManager.debugOverrideStatus { return override }
 #endif
        return purchaseStatus
    }
    
    /// 检查用户是否为高级用户（包含终身会员和有效订阅）
    var isPremiumUser: Bool {
        let status = currentStatus
        return status == .lifetime || status == .activeSubscription || status == .activeOneYear
    }
    
    var canUseApp: Bool {
        let status = currentStatus
        return status == .lifetime || status == .activeSubscription || status == .activeOneYear || status == .never
    }
    
    /// 非主线程使用的检查方法
    nonisolated func checkPremiumUserStatus() async -> Bool {
        let status = await getCurrentStatus()
        return status == .lifetime || status == .activeSubscription || status == .activeOneYear
    }

    // MARK: - 内部：状态重算与广播
    private func recomputeAndBroadcastIfNeeded(force: Bool = false) {
        let status = computeStatus()
        if force || lastBroadcastStatus != status {
            lastBroadcastStatus = status
            
            // 如果用户已成为高级用户（购买/恢复购买成功），清除试用期过期标记
            if status == .lifetime || status == .activeSubscription || status == .activeOneYear {
                ActivationManager.shared.clearTrialExpiredFlag()
            }
            
            // 集中副作用：根据状态开关启动项
            let canUse = (status == .lifetime || status == .activeSubscription || status == .activeOneYear || status == .never)
            LaunchAtStartupManager.shared.setAppEnable(canUse)

            NotificationCenter.default.post(name: PurchaseManager.purchaseStatusDidChange, object: self, userInfo: ["status": status])
        }
    }
} 

#if DEBUG
extension PurchaseManager {
    static var debugOverrideStatus: PurchaseStatus?
}
#endif
