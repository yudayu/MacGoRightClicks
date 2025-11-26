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
    
    // 添加通知名称
//    public let activationStatusDidChangeNotification = NSNotification.Name("ActivationStatusDidChangeNotification")
    
    private let activationCodeKey = "activationCode"
    private let activationEmailKey = "activationEmail"
    private let expirationDateKey = "expirationDate"
    private let firstLaunchKey = "firstLaunch"
    private let licenseTypeKey = "licenseType"  // 新增：许可证类型
    
    // 新增：试用期相关的键
    //兼容 trialStartDateKey = firstLaunchKey
    private let trialStartDateKey = "firstLaunch"
    private let trialEndDateKey = "trialEndDate"
    
    // 试用期天数
    let trialDays = 7
    
    private var _currentState: ActivationState?
    
    // 修改存储相关属性
    private let sharedFolderName = "com.macgo.RightMenu"
    private let activationFileName = "activation.data"
    private var sharedStorageURL: URL? {
        let sharedURL = URL(fileURLWithPath: "/Users/Shared")
        return sharedURL.appendingPathComponent(sharedFolderName)
    }
    
    private init() {}
    
    // MARK: - 许可证类型
    enum LicenseType: String {
        case subscription = "subscription"
        case lifetime = "lifetime"
    }
    
    // MARK: - 激活状态管理
    var currentState: ActivationState {
        let newState = calculateCurrentState()
        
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
     public var isInTrialPeriod: Bool {
        // 优先使用服务器返回的试用期信息
        if let trialEndDate = getTrialEndDate() {
            return Date() < trialEndDate
        }
        
        // 如果没有服务器数据，使用本地计算的试用期
        guard let firstLaunchDate = getFirstLaunchDate() else { return true }
        let trialEndDate = Calendar.current.date(byAdding: .day, value: trialDays, to: firstLaunchDate)!
        return Date() < trialEndDate
    }
    
    // MARK: - 试用期管理 (新增)
    func updateTrialInfo(startDate: String, endDate: String) {
        /*
         "activeTime": "2024-10-15 18:15:11 ",
         "expireTime": "2024-11-15 18:15:11 ",
         转换成 String(timestamp) 形式 存储 存储
        */
        
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        
        if let startDateTime = formatter.date(from: startDate) {
            saveData(key: trialStartDateKey, value: String(startDateTime.timeIntervalSince1970))
        }
    
        // 判断当前日期是否在试用期内
        
        if let endDateTime = formatter.date(from: endDate) {
            saveData(key: trialEndDateKey, value: String(endDateTime.timeIntervalSince1970))
            let currentState: ActivationState
            
            if Date() < endDateTime {
                currentState = .trial
            } else {
                currentState = .trialExpired
            }
            deleteData(key: licenseTypeKey)
            //saveData(key: licenseTypeKey , value: licenseType.rawValue )
            
            // 只有在状态发生变化时才发送通知
            if _currentState != currentState {
                _currentState = currentState
                
                // 发送状态变化通知
                NotificationCenter.default.post(
                    name: ActivationManager.activationStateDidChangeNotification,
                    object: self,
                    userInfo: ["state": currentState]
                )
            }
        }
    }
    
    func getTrialStartDate() -> Date? {
        guard let dateString = getData(key: trialStartDateKey) else { return nil }
        
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.date(from: dateString)
    }
    
    func getTrialEndDate() -> Date? {
        guard let dateString = getData(key: trialEndDateKey) else { return nil }
        
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.date(from: dateString)
    }
    
    // MARK: - 激活管理
    func saveActivation(code: String, email: String, expireTime: String, isLifetime: Bool) {
        print("🧐 [ActivationManager] saveActivation 被调用: code=\(code), email=\(email), expireTime=\(expireTime), isLifetime=\(isLifetime)")
        saveData(key: activationCodeKey, value: code)
        saveData(key: activationEmailKey, value: email)
        
        let licenseType = isLifetime ? LicenseType.lifetime : LicenseType.subscription
        saveData(key: licenseTypeKey, value: licenseType.rawValue)
        print("🧐 [ActivationManager] licenseType 已保存: \(licenseType.rawValue)")
        
        if !isLifetime {
            saveData(key: expirationDateKey, value: expireTime)
        } else {
            deleteData(key: expirationDateKey)
        }

        // 计算最新状态并按需通知（供上层统一状态机监听）
        let newState = calculateCurrentState()
        print("🧐 [ActivationManager] 计算后的新状态: \(newState), 旧状态: \(_currentState ?? .trialExpired)")
        if _currentState != newState {
            _currentState = newState
            print("🧐 [ActivationManager] 状态已变化，发送通知: \(newState)")
            NotificationCenter.default.post(
                name: ActivationManager.activationStateDidChangeNotification,
                object: self,
                userInfo: ["state": newState]
            )
        } else {
            print("🧐 [ActivationManager] 状态未变化，不发送通知")
        }
    }
    
    func clearActivation() {
        deleteData(key: activationCodeKey)
        deleteData(key: activationEmailKey)
        deleteData(key: expirationDateKey)
        deleteData(key: licenseTypeKey)
        
        // 重新计算状态并通知
        let newState = calculateCurrentState()
        if _currentState != newState {
            _currentState = newState
            NotificationCenter.default.post(
                name: ActivationManager.activationStateDidChangeNotification,
                object: self,
                userInfo: ["state": newState]
            )
        }
    }
    
    func checkActivation() {
        if let code = self.getActivationCode() {
            NetworkService.shared.productCheck(code){_ in }
        } else {
            // 即使没有激活码也调用接口，用于验证和更新试用期
            NetworkService.shared.productCheck(""){_ in }
        }
    }
    
    // MARK: - 获取激活信息
    private func getLicenseType() -> LicenseType? {
        guard let typeString = getData(key: licenseTypeKey) else {
            print("🧐 [ActivationManager] getLicenseType - 没有找到 licenseTypeKey 的值")
            return nil
        }
        let result = LicenseType(rawValue: typeString)
        print("🧐 [ActivationManager] getLicenseType - typeString: \(typeString), 结果: \(result?.rawValue ?? "nil")")
        return result
    }
    
    func getActivationInfo() -> (code: String, email: String, expirationDate: Date?)? {
        guard let code = getActivationCode(),
              let email = getActivationEmail() else {
            return nil
        }
        
        return (code: code, email: email, expirationDate: getExpirationDate())
    }

    // MARK: - 对外提供的权益信息（供统一状态管理使用）
    /// 是否拥有终身权益（独立版有效，App Store 版本恒为 false）
    public func hasLifetimeEntitlement() -> Bool {
        if let type = getLicenseType() {
            print("🧐 [ActivationManager] hasLifetimeEntitlement - licenseType: \(type.rawValue), 结果: \(type == .lifetime)")
            return type == .lifetime
        }
        print("🧐 [ActivationManager] hasLifetimeEntitlement - 没有 licenseType，返回 false")
        return false
    }

    /// 订阅到期时间（独立版由服务器分配）
    public func getSubscriptionExpirationDate() -> Date? {
        return getExpirationDate()
    }
    
    // MARK: - 试用期管理
    func recordFirstLaunch() {
        guard getData(key: firstLaunchKey) == nil else { return }
        let timestamp = Date().timeIntervalSince1970
        saveData(key: firstLaunchKey, value: String(timestamp))
    }
    
    func getFirstLaunchDate() -> Date? {
        guard let timestampString = getData(key: firstLaunchKey),
              let timestamp = Double(timestampString) else {
            return nil //
        }
        return Date(timeIntervalSince1970: timestamp)
    }
    
    // MARK: - 获取激活信息
    func getActivationCode() -> String? {
        return getData(key: activationCodeKey)
    }
    
    func getActivationEmail() -> String? {
        return getData(key: activationEmailKey)
    }
    
    func getExpirationDate() -> Date? {
        guard let licenseType = getLicenseType(),
              case .subscription = licenseType,
              let dateString = getData(key: expirationDateKey) else {
            print("🧐 [ActivationManager] getExpirationDate - 没有订阅信息，返回 nil (licenseType: \(getLicenseType()?.rawValue ?? "nil"))")
            return nil
        }
        
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        if let date = formatter.date(from: dateString) {
            let result = Calendar.current.date(byAdding: .day, value: 1, to: date)
            print("🧐 [ActivationManager] getExpirationDate - dateString: \(dateString), 解析后的日期: \(date), 结果: \(result?.description ?? "nil")")
            return result
        }
        print("🧐 [ActivationManager] getExpirationDate - 日期解析失败，dateString: \(dateString)")
        return nil
    }
    
    // MARK: - 存储操作
    func saveData(key: String, value: String) {
#if APP_STORE
    UserDefaults.standard.set(value, forKey: key)
#else
        guard let filePath = getSharedStoragePath() else { return }
        
        // 读取现有数据或创建新的数据字典
        var dataDict = loadAllData() ?? [:]
        dataDict[key] = value
        
        // 保存数据
        if let jsonData = try? JSONSerialization.data(withJSONObject: dataDict) {
            let encryptedData = encryptData(jsonData)
            do {
                try encryptedData.write(to: filePath)
                try FileManager.default.setAttributes([.posixPermissions: 0o666], 
                                                    ofItemAtPath: filePath.path)
            } catch {
                print("保存数据失败: \(error)")
            }
        }
#endif
    }
    
    private func getData(key: String) -> String? {
#if APP_STORE
    return UserDefaults.standard.string(forKey: key)
#else
        return loadAllData()?[key]
#endif
    }
    
    private func deleteData(key: String) {
#if APP_STORE
    UserDefaults.standard.removeObject(forKey: key)
#else
        guard var dataDict = loadAllData() else { return }
        dataDict.removeValue(forKey: key)
        
        if let filePath = getSharedStoragePath(),
           let jsonData = try? JSONSerialization.data(withJSONObject: dataDict) {
            let encryptedData = encryptData(jsonData)
            try? encryptedData.write(to: filePath)
        }
#endif
    }
    
    private func loadAllData() -> [String: String]? {
#if APP_STORE
    let keys = [activationCodeKey, activationEmailKey, expirationDateKey, firstLaunchKey, licenseTypeKey]
    var dataDict = [String: String]()
    for key in keys {
        if let value = UserDefaults.standard.string(forKey: key) {
            dataDict[key] = value
        }
    }
    return dataDict.isEmpty ? nil : dataDict
#else
        guard let filePath = getSharedStoragePath(),
              FileManager.default.fileExists(atPath: filePath.path) else {
            return nil
        }
        
        do {
            let encryptedData = try Data(contentsOf: filePath)
            let decryptedData = decryptData(encryptedData)
            return try JSONSerialization.jsonObject(with: decryptedData) as? [String: String]
        } catch {
            print("读取数据失败: \(error)")
            return nil
        }
#endif
    }
    
#if APP_STORE
#else
    private func getSharedStoragePath() -> URL? {
        guard let sharedURL = sharedStorageURL else { return nil }
        
        // 确保目录存在
        if !FileManager.default.fileExists(atPath: sharedURL.path) {
            do {
                try FileManager.default.createDirectory(at: sharedURL, 
                                                      withIntermediateDirectories: true, 
                                                      attributes: [.posixPermissions: 0o777])
            } catch {
                print("创建共享目录失败: \(error)")
                return nil
            }
        }
        
        return sharedURL.appendingPathComponent(activationFileName)
    }
#endif
    
    // 简单的加解密方法（建议在实际使用时采用更安全的加密方式）
    private func encryptData(_ data: Data) -> Data {
        let key: UInt8 = 0xAB
        var encrypted = Data(count: data.count)
        for i in 0..<data.count {
            encrypted[i] = data[i] ^ key
        }
        return encrypted
    }
    
    private func decryptData(_ data: Data) -> Data {
        return encryptData(data)  // 异或加密的解密操作与加密相同
    }
} 
