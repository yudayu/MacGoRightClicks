import Foundation
import Security

// MARK: - 激活状态枚举
enum ActivationState {
    case trial                  // 试用期内
    case trialExpired          // 试用期已过
    case activeSubscription    // 激活的订阅用户
    case activeLifetime        // 激活的终身用户
    case subscriptionExpired   // 订阅过期
    
    var canUseApp: Bool {
        switch self {
        case .trial, .activeSubscription, .activeLifetime:
            return true
        case .trialExpired, .subscriptionExpired:
            return false
        }
    }
}

class ActivationManager {
    static let shared = ActivationManager()
    
    // 定义通知名称
    static let activationStateDidChangeNotification = Notification.Name("ActivationStateDidChange")
    
    private let keychainService = "dayu.macgo.activation"
    private let activationCodeKey = "activationCode"
    private let activationEmailKey = "activationEmail"
    private let expirationDateKey = "expirationDate"
    private let firstLaunchKey = "firstLaunch"
    private let licenseTypeKey = "licenseType"  // 新增：许可证类型
    
    // 试用期天数
    private let trialDays = 7
    
    private var _currentState: ActivationState?
    
    private init() {}
    
    // MARK: - 许可证类型
    enum LicenseType: String {
        case subscription = "subscription"
        case lifetime = "lifetime"
    }
    
    // MARK: - 激活状态管理
    var currentState: ActivationState {
        let newState = calculateCurrentState() // 将原来的状态判断逻辑移到这个私有方法中
        
        // 如果状态发生变化，发送通知
        if _currentState != newState {
            _currentState = newState
            NotificationCenter.default.post(
                name: ActivationManager.activationStateDidChangeNotification,
                object: self,
                userInfo: ["state": newState]
            )
        }
        
        return newState
    }
    
    private func calculateCurrentState() -> ActivationState {
        // 如果有激活信息，优先判断激活状态
        if let licenseType = getLicenseType() {
            switch licenseType {
            case .lifetime:
                return .activeLifetime
            case .subscription:
                guard let expirationDate = getExpirationDate() else {
                    return .activeLifetime
                }
                return Date() < expirationDate ? .activeSubscription : .subscriptionExpired
            }
        }
        
        // 如果没有激活，判断试用期状态
        if isInTrialPeriod {
            return .trial
        }
        
        return .trialExpired
    }
    
    // MARK: - 软件使用权限状态
    var canUseApp: Bool {
        return currentState.canUseApp
    }
    
    // MARK: - 试用期状态
    private var isInTrialPeriod: Bool {
        guard let firstLaunchDate = getFirstLaunchDate() else { return true }
        let trialEndDate = Calendar.current.date(byAdding: .day, value: trialDays, to: firstLaunchDate)!
        return Date() < trialEndDate
    }
    
    // MARK: - 激活管理
    func saveActivation(code: String, email: String, expireTime: String, isLifetime: Bool) {
        // 保存激活码
        saveToKeychain(key: activationCodeKey, value: code)
        // 保存邮箱
        saveToKeychain(key: activationEmailKey, value: email)
        // 保存许可证类型
        let licenseType = isLifetime ? LicenseType.lifetime : LicenseType.subscription
        saveToKeychain(key: licenseTypeKey, value: licenseType.rawValue)
        
        // 只有订阅用户才保存过期时间
        if !isLifetime {
            saveToKeychain(key: expirationDateKey, value: expireTime)
        } else {
            // 终身用户删除过期时间
            deleteFromKeychain(key: expirationDateKey)
        }
    }
    
    func clearActivation() {
        deleteFromKeychain(key: activationCodeKey)
        deleteFromKeychain(key: activationEmailKey)
        deleteFromKeychain(key: expirationDateKey)
        deleteFromKeychain(key: licenseTypeKey)
    }
    
    func checkActivation() {
        if let code = self.getActivationCode() {
            NetworkService.shared.productCheck(code){_ in }
        }
    }
    
    // MARK: - 获取激活信息
    private func getLicenseType() -> LicenseType? {
        guard let typeString = getFromKeychain(key: licenseTypeKey) else { return nil }
        return LicenseType(rawValue: typeString)
    }
    
    func getActivationInfo() -> (code: String, email: String, expirationDate: Date?)? {
        guard let code = getActivationCode(),
              let email = getActivationEmail() else {
            return nil
        }
        
        return (code: code, email: email, expirationDate: getExpirationDate())
    }
    
    // MARK: - 试用期管理
    func recordFirstLaunch() {
        guard getFirstLaunchDate() == nil else { return }
        
        let createDate = Date()
        let dateData = withUnsafeBytes(of: createDate.timeIntervalSince1970) { Data($0) }
        saveToKeychain(key: firstLaunchKey, value: String(createDate.timeIntervalSince1970))
    }
    
    func getFirstLaunchDate() -> Date? {
        guard let timestampString = getFromKeychain(key: firstLaunchKey),
              let timestamp = Double(timestampString) else {
            return nil
        }
        return Date(timeIntervalSince1970: timestamp)
    }
    
    // MARK: - 获取激活信息
    func getActivationCode() -> String? {
        return getFromKeychain(key: activationCodeKey)
    }
    
    func getActivationEmail() -> String? {
        return getFromKeychain(key: activationEmailKey)
    }
    
    func getExpirationDate() -> Date? {
        // 如果是终身用户，直接返回 nil
        guard let licenseType = getLicenseType(),
              case .subscription = licenseType,
              let dateString = getFromKeychain(key: expirationDateKey) else {
            return nil
        }
        
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        if let date = formatter.date(from: dateString) {
            return Calendar.current.date(byAdding: .day, value: 1, to: date)
        } else {
            return nil
        }
    }
    
    // MARK: - Keychain 操作
    private func saveToKeychain(key: String, value: String) {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: keychainService,
            kSecAttrAccount: key,
            kSecValueData: value.data(using: .utf8)!,
            kSecAttrAccessible: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        
        SecItemDelete(query as CFDictionary)
        SecItemAdd(query as CFDictionary, nil)
    }
    
    
    
    private func getFromKeychain(key: String) -> String? {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: keychainService,
            kSecAttrAccount: key,
            kSecReturnData: kCFBooleanTrue!,
            kSecMatchLimit: kSecMatchLimitOne
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        guard status == errSecSuccess,
              let data = result as? Data,
              let value = String(data: data, encoding: .utf8) else {
            return nil
        }
        
        return value
    }
    
    private func deleteFromKeychain(key: String) {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: keychainService,
            kSecAttrAccount: key
        ]
        
        SecItemDelete(query as CFDictionary)
    }
} 
