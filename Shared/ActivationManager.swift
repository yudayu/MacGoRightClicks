import Foundation
import Security

class ActivationManager {
    static let shared = ActivationManager()
    
    private let keychainService = "dayu.macgo.activation"
    private let activationCodeKey = "activationCode"
    private let activationEmailKey = "activationEmail"
    private let expirationDateKey = "expirationDate"
    private let firstLaunchKey = "firstLaunch"
    
    // 试用期天数
    private let trialDays = 7
    
    private init() {}
    
    // MARK: - 软件使用权限状态
    var canUseApp: Bool {
        if isActivated { return true }
        return isInTrialPeriod
    }
    
    // MARK: - 激活状态
    var isActivated: Bool {
        guard let _ = getActivationCode(),
              let expirationDate = getExpirationDate() else {
            return false
        }
        return expirationDate > Date()
    }
    
    // MARK: - 试用期状态
    var isInTrialPeriod: Bool {
        guard let firstLaunchDate = getFirstLaunchDate() else { return true }
        let trialEndDate = Calendar.current.date(byAdding: .day, value: trialDays, to: firstLaunchDate)!
        return Date() < trialEndDate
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
    
    // MARK: - 激活管理
    func saveActivation(code: String, email: String, expireTime: String) {
        // 保存激活码
        saveToKeychain(key: activationCodeKey, value: code)
        // 保存邮箱
        saveToKeychain(key: activationEmailKey, value: email)
        // 保存过期时间
        saveToKeychain(key: expirationDateKey, value: expireTime)
    }
    
    // MARK: - 清除激活信息
    func clearActivation() {
        deleteFromKeychain(key: activationCodeKey)
        deleteFromKeychain(key: activationEmailKey)
        deleteFromKeychain(key: expirationDateKey)
    }
    
    // MARK: - 获取激活信息
    func getActivationCode() -> String? {
        return getFromKeychain(key: activationCodeKey)
    }
    
    func getActivationEmail() -> String? {
        return getFromKeychain(key: activationEmailKey)
    }
    
    func getExpirationDate() -> Date? {
        guard let dateString = getFromKeychain(key: expirationDateKey) else { return nil }
        
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.date(from: dateString)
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