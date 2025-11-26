import Foundation
import CommonCrypto
import IOKit

/// 网络服务错误枚举
enum NetworkError: Error {
    case invalidURL
    case noData
    case decodingError
    case serverError(String)
    case networkError(Error)
}

/// 网络服务类
class NetworkService {
    
    static let shared = NetworkService()
    #if DEBUG
    private let baseURL = "https://open.macgo.cn" //http://open.test.macgo.cn
    #else
    private let baseURL = "https://open.macgo.cn"
    #endif
    
    // 固定的认证信息
#if DEBUG
//    private let appId = "114538025189"
//    private let appSecret = "si1DBXTs8vMpBYIN5rpPTvAQlRcJmQms"
    //改成和 正式版 一样
    private let appId = "718961214580"
    private let appSecret = "6XqjgB5cM7jeXpDGuu0PSVolJDRKOLEF"
#else
    private let appId = "718961214580"
    private let appSecret = "6XqjgB5cM7jeXpDGuu0PSVolJDRKOLEF"
#endif
    
    
    private init() {}
    
    // MARK: - 请求头处理
    
    /// 生成请求头
    private func generateHeaders() -> [String: String] {
        let timestamp = String(Int(Date().timeIntervalSince1970 * 1000))
        let sign = generateSign(timestamp: timestamp)
        
        var langCode: String = "en" // 默认英语
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           let userLanguage = sharedDefaults.string(forKey: "selectedLanguage"), !userLanguage.isEmpty {
            langCode = userLanguage
        } else if let preferred = Locale.preferredLanguages.first {
            langCode = preferred
        }
        let langMap: [String: String] = [
            "zh": "zh",
            "en": "en",
            "ko": "kor", "kor": "kor",
            "fr": "fra", "fra": "fra",
            "th": "th",
            "ar": "ara", "ara": "ara",
            "pt": "pt",
            "de": "de",
            "el": "el",
            "nl": "nl",
            "bg": "bul", "bul": "bul",
            "et": "est", "est": "est",
            "fi": "fin", "fin": "fin",
            "cs": "cs",
            "sl": "slo", "slo": "slo",
            "sv": "swe", "swe": "swe",
            "zh-Hant": "cht", "zh_TW": "cht", "cht": "cht",
            "vi": "vie", "vie": "vie",
            "ja": "jp", "jp": "jp",
            "es": "spa", "spa": "spa",
            "ru": "ru",
            "it": "it",
            "pl": "pl",
            "da": "dan", "dan": "dan",
            "ro": "rom", "rom": "rom",
            "hu": "hu"
        ]
        let mainLang = langCode.components(separatedBy: CharacterSet(charactersIn: "-_")).first ?? langCode
        let xLan = langMap[langCode] ?? langMap[mainLang] ?? "en"
        
        return [
            "Content-Type": "application/json",
            "appId": appId,
            "timestamp": timestamp,
            "sign": sign,
            "x-lan": xLan
        ]
    }
    
    /// 生成签名
    private func generateSign(timestamp: String) -> String {
        let signString = appId + timestamp + appSecret
        return md5(string: signString)
    }
    
    /// MD5加密
    private func md5(string: String) -> String {
        let str = string.cString(using: .utf8)!
        let strLen = CC_LONG(string.lengthOfBytes(using: .utf8))
        let digestLen = Int(CC_MD5_DIGEST_LENGTH)
        let result = UnsafeMutablePointer<UInt8>.allocate(capacity: digestLen)
        
        CC_MD5(str, strLen, result)
        
        let hash = NSMutableString()
        for i in 0..<digestLen {
            hash.appendFormat("%02x", result[i])
        }
        
        result.deallocate()
        return String(format: hash as String)
    }
    
    // MARK: - 激活相关接口
    func productActive(_ code: String, email: String, completion: @escaping (Result<ApiResponse<ActivationData>, NetworkError>) -> Void) {
        let endpoint = "/api/product/active"
        let parameters: [String: Any] = [
            "code": code,
            "email": email,
            "deviceNo": getDeviceIdentifier()
        ]
        
        post(endpoint: endpoint, parameters: parameters) { (result: Result<ApiResponse<ActivationData>, NetworkError>) in
            switch result {
            case .success(let response):
                if response.code == 200, let data = response.data {
                    // 如果 expireTime 为空字符串或null，则为终身用户
                    let expireTime = data.expireTime ?? ""
                    let isLifetime = expireTime.isEmpty || expireTime.contains("2999")
                    ActivationManager.shared.saveActivation(
                        code: code,
                        email: email,
                        expireTime: expireTime,
                        isLifetime: isLifetime
                    )
                }
            case .failure:
                break
            }
            completion(result)
        }
    }
    
    /// 检查激活码
    /// - Parameters:
    ///   - completion: 完成回调
    func productCheck(_ code: String, completion: @escaping (Result<ApiResponse<CheckActivationData>, NetworkError>) -> Void) {
        let endpoint = "/api/product/check"
        let parameters: [String: Any] = [
            "deviceNo": getDeviceIdentifier()
        ]
        
        post(endpoint: endpoint, parameters: parameters) { (result: Result<ApiResponse<CheckActivationData>, NetworkError>) in
            switch result {
            case .success(let response):
                print("🧐 [NetworkService] productCheck 响应: code=\(response.code)")
                if response.code == 200 {
                    // 处理成功响应
                    if let data = response.data {
                        print("🧐 [NetworkService] 响应数据: type=\(data.type), activeTime=\(data.activeTime ?? "nil"), expireTime=\(data.expireTime ?? "nil")")
                        // 根据type判断是激活状态还是试用期状态
                        if let activeTimeStr = data.activeTime {
                            print("🧐 [NetworkService] activeTime 存在: \(activeTimeStr), type=\(data.type)")
                            if data.type == 0 { // 试用期状态
                                print("🧐 [NetworkService] 检测到 type=0 (试用期状态)")
                                if let expireTimeStr = data.expireTime {
                                    // 更新试用期信息
                                    ActivationManager.shared.updateTrialInfo(startDate: activeTimeStr, endDate: expireTimeStr)
                                }
                            }
                            else if data.type == 1 { // 激活状态
                                print("🧐 [NetworkService] 检测到 type=1 (激活状态)")
                                // 对于终身版，expireTime可能为空或不存在
                                let expireTimeStr = data.expireTime ?? ""
                                let isLifetime = expireTimeStr.isEmpty || expireTimeStr == "2999-01-01 00:00:00"// 终身版的判断条件：为空
                                // 保留现有的 email，不要覆盖
                                let existingEmail = ActivationManager.shared.getActivationEmail() ?? ""
                                print("🧐 [NetworkService] 服务器返回 type=1，准备保存激活信息: code=\(code), email=\(existingEmail), expireTime=\(expireTimeStr), isLifetime=\(isLifetime)")
                                ActivationManager.shared.saveActivation(code: code, email: existingEmail, expireTime: expireTimeStr, isLifetime: isLifetime)
                                print("🧐 [NetworkService] 激活信息已保存，当前状态: \(ActivationManager.shared.currentState)")
                            } else {
                                print("🧐 [NetworkService] 未知的 type 值: \(data.type)")
                            }
                        } else {
                            print("🧐 [NetworkService] activeTime 为空，跳过处理")
                        }
                    } else {
                        print("🧐 [NetworkService] 响应数据为空")
                    }
                } else if response.code == 1003 || response.code == 1004 || response.code == 1005 || response.code == 1006 || response.code == 1009 {
                    print("🧐 [NetworkService] 响应码为 \(response.code)，清除激活信息")
                    // 清除激活信息
                    ActivationManager.shared.clearActivation()
                } else {
                    print("🧐 [NetworkService] 响应码为 \(response.code)，未处理")
                }
            case .failure(let error):
                print("🧐 [NetworkService] productCheck 失败: \(error)")
                break
            }
            completion(result)
        }
    }
    
    /// 取消激活
    /// - Parameters:
    ///   - code: 激活码
    ///   - completion: 完成回调
    func productCancel(_ code: String, completion: @escaping (Result<ApiResponse<EmptyData>, NetworkError>) -> Void) {
        let endpoint =  "/api/product/cancel"
        let parameters: [String: Any] = [
            "code": code,
            "deviceNo": getDeviceIdentifier()
        ]
        
        post(endpoint: endpoint, parameters: parameters) { (result: Result<ApiResponse<EmptyData>, NetworkError>) in
            switch result {
            case .success(let response):
                if response.code == 200 {
                    ActivationManager.shared.clearActivation()
                }
            case .failure:
                break
            }
            completion(result)
        }
    }
    
    /// 检查版本更新
    /// - Parameters:
    ///   - currentVersion: 当前版本号
    ///   - completion: 完成回调
    func versionCheck(currentVersion: String, completion: @escaping (Result<ApiResponse<VersionData>, NetworkError>) -> Void) {
        let endpoint = "/api/version/check"
        let parameters: [String: Any] = [
            "appVersion": currentVersion
        ]
        
        post(endpoint: endpoint, parameters: parameters, completion: completion)
    }
    
    /// 事件上报
    /// - Parameters:
    ///   - content: 事件内容
    ///   - completion: 完成回调
    func reportEvent(content: String, completion: @escaping (Result<ApiResponse<EmptyData>, NetworkError>) -> Void) {
        let endpoint = "/api/event/report"
        let parameters: [String: Any] = [
            "content": content,
            "deviceNo": getDeviceIdentifier()
        ]
        
        post(endpoint: endpoint, parameters: parameters, completion: completion)
    }
    
    /// 获取设备标识符
    private func getDeviceIdentifier() -> String {
        // 首先尝试从缓存获取
//        if let savedIdentifier = UserDefaults.standard.string(forKey: "DeviceIdentifier") {
//            return savedIdentifier
//        }
        
        // 获取主网卡的MAC地址
        let macAddress = getMacSerialNumber()// getMacAddress()
        let deviceId = macAddress
        
        // 保存到缓存
//        UserDefaults.standard.set(deviceId, forKey: "DeviceIdentifier")
        return deviceId
    }
    
    /// 获取MAC地址
    private func getMacAddress() -> String {
        let matching = IOServiceMatching("IOEthernetInterface")
        var servicesIterator: io_iterator_t = 0
        
        if #available(macOS 12.0, *) {
            if IOServiceGetMatchingServices(kIOMainPortDefault, matching, &servicesIterator) == KERN_SUCCESS {
                var service = IOIteratorNext(servicesIterator)
                
                while service != 0 {
                    var parentService: io_object_t = 0
                    
                    if IORegistryEntryGetParentEntry(service, kIOServicePlane, &parentService) == KERN_SUCCESS {
                        let addressData = IORegistryEntryCreateCFProperty(parentService, "IOMACAddress" as CFString, kCFAllocatorDefault, 0)
                        
                        if let data = addressData?.takeRetainedValue() as? Data {
                            IOObjectRelease(parentService)
                            IOObjectRelease(service)
                            IOObjectRelease(servicesIterator)
                            
                            // 将MAC地址转换为字符串
                            return data.map { String(format: "%02x", $0) }.joined(separator: ":")
                        }
                        
                        IOObjectRelease(parentService)
                    }
                    
                    IOObjectRelease(service)
                    service = IOIteratorNext(servicesIterator)
                }
                
                IOObjectRelease(servicesIterator)
            }
        } else {
            // Fallback on earlier versions
        }
        
        // 如果获取失败,使用备用方案
        return fallbackDeviceIdentifier().replacingOccurrences(of: "MAC-", with: "")
    }
    
    func getMacSerialNumber() -> String {
        #if os(macOS)
        let masterPort: mach_port_t = kIOMasterPortDefault // 兼容 macOS 12 之前的版本
        let platformExpert = IOServiceGetMatchingService(masterPort, IOServiceMatching("IOPlatformExpertDevice"))

        guard platformExpert != 0 else { return "Unknown" }

        let serialNumberAsCFString = IORegistryEntryCreateCFProperty(platformExpert, "IOPlatformSerialNumber" as CFString, kCFAllocatorDefault, 0)
        IOObjectRelease(platformExpert)

        if let serialNumber = serialNumberAsCFString?.takeRetainedValue() as? String {
            return serialNumber
        } else {
            return "Unknown"
        }
        #else
        return "Unsupported platform"
        #endif
    }
    
    /// 获取备用设备标识符
    private func fallbackDeviceIdentifier() -> String {
        if let savedIdentifier = UserDefaults.standard.string(forKey: "DeviceIdentifier") {
            return savedIdentifier
        }
        
        let fallbackId = "MAC-" + UUID().uuidString
        UserDefaults.standard.set(fallbackId, forKey: "DeviceIdentifier")
        return fallbackId
    }
    
    // MARK: - 通用网络请求方法
    
    private func post<T: Codable>(
        endpoint: String,
        parameters: [String: Any],
        completion: @escaping (Result<ApiResponse<T>, NetworkError>) -> Void
    ) {
        guard let url = URL(string: baseURL + endpoint) else {
            completion(.failure(.invalidURL))
            return
        }
        
        // 日志输出请求的URL和参数
        print("\n➡️ 请求URL: \(url.absoluteString)")
        print("➡️ 请求参数: \(parameters)\n")
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        
        // 添加统一的请求头
        let headers = generateHeaders()
        headers.forEach { request.setValue($0.value, forHTTPHeaderField: $0.key) }
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: parameters)
        } catch {
            completion(.failure(.networkError(error)))
            return
        }
        
        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(.failure(.networkError(error)))
                return
            }
            
            guard let data = data else {
                completion(.failure(.noData))
                return
            }
            
            do {
                let decoder = JSONDecoder()
//                decoder.keyDecodingStrategy = .useDefaultKeys
                
                // 添加日志记录原始数据
                if let jsonString = String(data: data, encoding: .utf8) {
                    print("🌐 API响应原始数据: \(jsonString)")
                }
                
                // 尝试先解析为字典，以便检查结构
                if let jsonDict = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    print("📊 API响应结构: \(jsonDict)")
                }
                
                let result = try decoder.decode(ApiResponse<T>.self, from: data)
                
                // 统一处理响应结果
                if result.code == 200 || result.code == 1006 || result.code == 1005 {
                    completion(.success(result))
                } else {
                    completion(.failure(.serverError(result.msg)))
                }
            } catch {
                // 增强错误日志
                print("解码错误: \(error)")
                if let decodingError = error as? DecodingError {
                    switch decodingError {
                    case .typeMismatch(let type, let context):
                        print("类型不匹配: 期望 \(type) 在路径: \(context.codingPath)")
                    case .valueNotFound(let type, let context):
                        print("未找到值: 期望 \(type) 在路径: \(context.codingPath)")
                    case .keyNotFound(let key, let context):
                        print("未找到键: \(key) 在路径: \(context.codingPath)")
                    case .dataCorrupted(let context):
                        print("数据损坏: \(context)")
                    @unknown default:
                        print("未知解码错误")
                    }
                }
                completion(.failure(.decodingError))
            }
        }
        
        task.resume()
    }
    
    /// 产品试用
    /// - Parameter completion: 完成回调
    func productTrial(completion: @escaping (Result<ApiResponse<ActivationData>, NetworkError>) -> Void) {
        let endpoint = "/api/product/trial"
        let parameters: [String: Any] = [
            "deviceNo": getDeviceIdentifier()
        ]
        
        post(endpoint: endpoint, parameters: parameters) { (result: Result<ApiResponse<ActivationData>, NetworkError>) in
            switch result {
            case .success(let response):
                if response.code == 200, let data = response.data {
                    // 保存试用信息
                    let expireTime = data.expireTime ?? ""
                    ActivationManager.shared.saveActivation(
                        code: "",  // 试用模式下没有激活码
                        email: "", // 试用模式下没有邮箱
                        expireTime: expireTime,
                        isLifetime: false  // 试用模式一定不是终身版
                    )
                }
            case .failure:
                break
            }
            completion(result)
        }
    }
}

// MARK: - 响应模型

/// 通用响应模型
struct ApiResponse<T: Codable>: Codable {
    let code: Int
    let msg: String
    let data: T?
//    let error: Bool?
//    let success: Bool?
//    let warn: Bool?
}

/// 检测激活数据模型
struct CheckActivationData: Codable {
    let activeTime: String?
    let expireTime: String?
    let activeCount: Int?
    let type: Int
}

/// 激活数据模型
struct ActivationData: Codable {
    let activeTime: String?
    let expireTime: String?
    let activeCount: Int?
}

/// 空数据响应模型(用于 data 为 null 的接口)
struct EmptyData: Codable {}

/// 版本检查数据模型
struct VersionData: Codable {
    let appVersion: String
    let appUrl: String
    let remark: String?
    let createTime: String?
}

// MARK: - 版本相关接口
extension NetworkService {
}

// MARK: - 使用示例
extension NetworkService {
    static func example() {
        NetworkService.shared.productActive("XXXX-XXXX-XXXX-XXXX", email: "y@m.com") { result in
            switch result {
            case .success(let response):
                if response.code == 200 {
                    print("激活成功: \(String(describing: response.data))")
                } else {
                    // 服务器返回了非200状态码，显示错误信息
                    print("激活失败: \(response.msg)")
                    // 这里可以添加UI提示，例如：
                    // DispatchQueue.main.async {
                    //     showAlert(title: "激活失败", message: response.msg)
                    // }
                }
            case .failure(let error):
                // 处理网络错误
                let errorMessage = getErrorMessage(from: error)
                print("请求失败: \(errorMessage)")
                // 这里可以添加UI提示，例如：
                // DispatchQueue.main.async {
                //     showAlert(title: "请求失败", message: errorMessage)
                // }
            }
        }
    }
    
    // 辅助方法：从NetworkError获取用户友好的错误信息
    private static func getErrorMessage(from error: NetworkError) -> String {
        switch error {
        case .invalidURL:
            return "无效的URL地址"
        case .noData:
            return "服务器未返回数据"
        case .decodingError:
            return "数据解析错误"
        case .serverError(let message):
            return message
        case .networkError(let underlyingError):
            return "网络错误: \(underlyingError.localizedDescription)"
        }
    }
    
    // 辅助方法：显示警告对话框（实际使用时需要实现）
    private static func showAlert(title: String, message: String) {
        // 在实际应用中，这里应该实现显示警告对话框的代码
        // 例如使用NSAlert或在AppKit应用中显示警告
    }
}

// 实际使用的网络请求示例
extension NetworkService {
    // 激活产品并处理结果
    func activateProduct(code: String, email: String, completion: @escaping (Bool, String) -> Void) {
        productActive(code, email: email) { result in
            switch result {
            case .success(let response):
                if response.code == 200 {
                    // 激活成功
                    completion(true, "产品激活成功")
                } else {
                    // 服务器返回错误
                    completion(false, response.msg)
                }
            case .failure(let error):
                // 网络或其他错误
                let errorMessage: String
                switch error {
                case .serverError(let message):
                    errorMessage = message
                case .networkError:
                    errorMessage = "网络连接错误，请检查您的网络连接"
                case .decodingError:
                    errorMessage = "数据解析错误，请联系客服"
                case .invalidURL:
                    errorMessage = "无效的请求地址"
                case .noData:
                    errorMessage = "服务器未返回数据"
                }
                completion(false, errorMessage)
            }
        }
    }
    
    // 检查激活码并处理结果
    func checkActivationCode(code: String, completion: @escaping (Bool, String, CheckActivationData?) -> Void) {
        productCheck(code) { result in
            switch result {
            case .success(let response):
                if response.code == 200 {
                    if let data = response.data {
                        completion(true, "激活码有效", data)
                    } else {
                        completion(false, "无法获取激活码信息", nil)
                    }
                } else {
                    completion(false, response.msg, nil)
                }
            case .failure(let error):
                let errorMessage: String
                switch error {
                case .serverError(let message):
                    errorMessage = message
                case .networkError:
                    errorMessage = "网络连接错误，请检查您的网络连接"
                case .decodingError:
                    errorMessage = "数据解析错误，请联系客服"
                case .invalidURL:
                    errorMessage = "无效的请求地址"
                case .noData:
                    errorMessage = "服务器未返回数据"
                }
                completion(false, errorMessage, nil)
            }
        }
    }
    
    // 取消激活并处理结果
    func cancelActivation(code: String, completion: @escaping (Bool, String) -> Void) {
        productCancel(code) { result in
            switch result {
            case .success(let response):
                if response.code == 200 {
                    completion(true, "成功取消激活")
                } else {
                    completion(false, response.msg)
                }
            case .failure(let error):
                let errorMessage: String
                switch error {
                case .serverError(let message):
                    errorMessage = message
                case .networkError:
                    errorMessage = "网络连接错误，请检查您的网络连接"
                case .decodingError:
                    errorMessage = "数据解析错误，请联系客服"
                case .invalidURL:
                    errorMessage = "无效的请求地址"
                case .noData:
                    errorMessage = "服务器未返回数据"
                }
                completion(false, errorMessage)
            }
        }
    }
    
    // 检查版本更新并处理结果
    func checkForUpdates(currentVersion: String, completion: @escaping (Bool, String, VersionData?) -> Void) {
        versionCheck(currentVersion: currentVersion) { result in
            switch result {
            case .success(let response):
                if response.code == 200 {
                    if let data = response.data {
                        completion(true, "成功获取版本信息", data)
                    } else {
                        completion(false, "无法获取版本信息", nil)
                    }
                } else {
                    completion(false, response.msg, nil)
                }
            case .failure(let error):
                let errorMessage: String
                switch error {
                case .serverError(let message):
                    errorMessage = message
                case .networkError:
                    errorMessage = "网络连接错误，请检查您的网络连接"
                case .decodingError:
                    errorMessage = "数据解析错误，请联系客服"
                case .invalidURL:
                    errorMessage = "无效的请求地址"
                case .noData:
                    errorMessage = "服务器未返回数据"
                }
                completion(false, errorMessage, nil)
            }
        }
    }
    
    // 开始产品试用
    func startTrial(completion: @escaping (Bool, String) -> Void) {
        productTrial { result in
            switch result {
            case .success(let response):
                if response.code == 200 {
                    completion(true, "开始试用成功")
                } else {
                    completion(false, response.msg)
                }
            case .failure(let error):
                let errorMessage: String
                switch error {
                case .serverError(let message):
                    errorMessage = message
                case .networkError:
                    errorMessage = "网络连接错误，请检查您的网络连接"
                case .decodingError:
                    errorMessage = "数据解析错误，请联系客服"
                case .invalidURL:
                    errorMessage = "无效的请求地址"
                case .noData:
                    errorMessage = "服务器未返回数据"
                }
                completion(false, errorMessage)
            }
        }
    }
}

// MARK: - 事件上报接口
extension NetworkService {
    
    // 事件上报的便捷方法
    func reportEvent(content: String, completion: @escaping (Bool, String) -> Void) {
        reportEvent(content: content) { result in
            switch result {
            case .success(let response):
                if response.code == 200 {
                    completion(true, "事件上报成功")
                } else {
                    completion(false, response.msg)
                }
            case .failure(let error):
                let errorMessage: String
                switch error {
                case .serverError(let message):
                    errorMessage = message
                case .networkError:
                    errorMessage = "网络连接错误，请检查您的网络连接"
                case .decodingError:
                    errorMessage = "数据解析错误"
                case .invalidURL:
                    errorMessage = "无效的请求地址"
                case .noData:
                    errorMessage = "服务器未返回数据"
                }
                completion(false, errorMessage)
            }
        }
    }
}

// 外链产品信息
struct LinkAppInfo: Codable {
    let appName: String
    let logo: String
    let title: String
    let appstoreUrl: String?
    let appUrl: String
    let appNameLan: [String: String]?
    let titleLan: [String: String]?
}

// 响应模型
struct LinkListResponse: Codable {
    let code: Int
    let msg: String
    let data: [LinkAppInfo]?
}

extension NetworkService {
    /// 获取外链列表（支持强制刷新）
    func fetchLinkList(forceRefresh: Bool = false, completion: @escaping (Result<[LinkAppInfo], NetworkError>) -> Void) {
        if true {
            fetchLinkListFromNetwork(completion)
            return
        }
        // 优先本地缓存
        if let cached = loadLinkListFromCache(), !cached.isEmpty {
            completion(.success(cached))
            // 可选：同时后台刷新
            fetchLinkListFromNetwork { _ in }
            return
        }
        // 无缓存则走网络
        fetchLinkListFromNetwork(completion)
    }

    // 真正的网络请求
    private func fetchLinkListFromNetwork(_ completion: @escaping (Result<[LinkAppInfo], NetworkError>) -> Void) {
        let endpoint = "/api/app/getLinkList"
        guard let url = URL(string: baseURL + endpoint) else {
            completion(.failure(.invalidURL))
            return
        }
        // 日志输出GET请求的URL
        print("\n➡️ 请求URL: \(url.absoluteString) [GET]\n")
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        let headers = generateHeaders()
        headers.forEach { request.setValue($0.value, forHTTPHeaderField: $0.key) }

        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(.failure(.networkError(error)))
                return
            }
            guard let data = data else {
                completion(.failure(.noData))
                return
            }
            do {
                let decoder = JSONDecoder()
                let resp = try decoder.decode(LinkListResponse.self, from: data)
                if resp.code == 200, let apps = resp.data {
                    self.saveLinkListToCache(apps)
                    completion(.success(apps))
                } else {
                    completion(.failure(.serverError(resp.msg)))
                }
            } catch {
                completion(.failure(.decodingError))
            }
        }
        task.resume()
    }

    private var linkListCacheURL: URL {
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        return caches.appendingPathComponent("MacGoLinkListCache.json")
    }

    private func saveLinkListToCache(_ apps: [LinkAppInfo]) {
        do {
            let data = try JSONEncoder().encode(apps)
            try data.write(to: linkListCacheURL)
        } catch {
            print("保存外链列表到本地失败: \(error)")
        }
    }

    private func loadLinkListFromCache() -> [LinkAppInfo]? {
        guard FileManager.default.fileExists(atPath: linkListCacheURL.path) else { return nil }
        do {
            let data = try Data(contentsOf: linkListCacheURL)
            let apps = try JSONDecoder().decode([LinkAppInfo].self, from: data)
            return apps
        } catch {
            print("读取本地外链列表失败: \(error)")
            return nil
        }
    }
} 
