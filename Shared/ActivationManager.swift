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
    private let trialExpiredByServerKey = "trialExpiredByServer" // 服务器标记试用期已过
    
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
    
    // MARK: - App Group UserDefaults (APP_STORE 版本)
#if APP_STORE
    private var appGroupDefaults: UserDefaults? {
        // 使用与项目中其他地方一致的 App Group 标识符
        return UserDefaults(suiteName: "group.32PM2B225A.MacGo.RightMenu")
    }
#endif
    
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
        // 如果服务器已标记试用期已过，直接返回 false
        if getData(key: trialExpiredByServerKey) == "true" {
            return false
        }
        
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
            // 服务器重新分配试用期，清除过期标记
            deleteData(key: trialExpiredByServerKey)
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
        
        // 如果存储的是时间戳（String格式的Double）
        if let timestamp = Double(dateString) {
            return Date(timeIntervalSince1970: timestamp)
        }
        
        // 否则尝试按日期格式解析
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.date(from: dateString)
    }
    
    func getTrialEndDate() -> Date? {
        guard let dateString = getData(key: trialEndDateKey) else { return nil }
        
        // 如果存储的是时间戳（String格式的Double）
        if let timestamp = Double(dateString) {
            return Date(timeIntervalSince1970: timestamp)
        }
        
        // 否则尝试按日期格式解析
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.date(from: dateString)
    }
    
    /// 检查服务器是否标记试用期已过
    func isTrialExpiredByServer() -> Bool {
        return getData(key: trialExpiredByServerKey) == "true"
    }
    
    /// 清除试用期过期标记（用于购买/激活成功后）
    func clearTrialExpiredFlag() {
        deleteData(key: trialExpiredByServerKey)
    }
    
    // MARK: - 激活管理
    func saveActivation(code: String, email: String, expireTime: String, isLifetime: Bool) {
        saveData(key: activationCodeKey, value: code)
        saveData(key: activationEmailKey, value: email)
        
        let licenseType = isLifetime ? LicenseType.lifetime : LicenseType.subscription
        saveData(key: licenseTypeKey, value: licenseType.rawValue)
        
        if !isLifetime {
            saveData(key: expirationDateKey, value: expireTime)
        } else {
            deleteData(key: expirationDateKey)
        }
        
        // 激活成功后，清除试用期过期标记
        deleteData(key: trialExpiredByServerKey)

        // 计算最新状态并按需通知（供上层统一状态机监听）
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
    
    func clearActivation(clearTrialInfo: Bool = false) {
        deleteData(key: activationCodeKey)
        deleteData(key: activationEmailKey)
        deleteData(key: expirationDateKey)
        deleteData(key: licenseTypeKey)
        
        // 如果需要清除试用期信息（例如试用期已过），也清除试用期相关数据
        if clearTrialInfo {
            deleteData(key: trialEndDateKey)
            // 标记服务器已确认试用期已过，防止使用本地计算的试用期
            saveData(key: trialExpiredByServerKey, value: "true")
            // 注意：不清除 firstLaunch，因为可能需要用于其他用途
        } else {
            // 如果只是清除激活（不是试用期已过），清除服务器过期标记
            deleteData(key: trialExpiredByServerKey)
        }
        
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
            return nil
        }
        let result = LicenseType(rawValue: typeString)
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
            return type == .lifetime
        }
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
            return nil
        }
        
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        if let date = formatter.date(from: dateString) {
            let result = Calendar.current.date(byAdding: .day, value: 1, to: date)
            return result
        }
        return nil
    }
    
    // MARK: - 存储操作
    func saveData(key: String, value: String) {
#if APP_STORE
    // 同时保存到 App Group 和标准 UserDefaults（兼容旧数据）
    appGroupDefaults?.set(value, forKey: key)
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
    // 优先从 App Group 读取，如果没有则从标准 UserDefaults 读取（兼容旧数据）
    if let appGroupValue = appGroupDefaults?.string(forKey: key) {
        return appGroupValue
    }
    // 如果 App Group 中没有，尝试从标准 UserDefaults 读取并迁移到 App Group
    if let standardValue = UserDefaults.standard.string(forKey: key) {
        appGroupDefaults?.set(standardValue, forKey: key)
        return standardValue
    }
    return nil
#else
        return loadAllData()?[key]
#endif
    }
    
    private func deleteData(key: String) {
#if APP_STORE
    // 同时从 App Group 和标准 UserDefaults 删除
    appGroupDefaults?.removeObject(forKey: key)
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
    let keys = [activationCodeKey, activationEmailKey, expirationDateKey, firstLaunchKey, licenseTypeKey, trialEndDateKey]
    var dataDict = [String: String]()
    for key in keys {
        // 优先从 App Group 读取
        if let value = appGroupDefaults?.string(forKey: key) {
            dataDict[key] = value
        } else if let value = UserDefaults.standard.string(forKey: key) {
            // 如果 App Group 中没有，从标准 UserDefaults 读取并迁移
            dataDict[key] = value
            appGroupDefaults?.set(value, forKey: key)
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
