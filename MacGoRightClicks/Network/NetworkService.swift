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
    private let baseURL = "https://open.macgo.cn/api" // 替换为实际的基础URL
    
    // 固定的认证信息
    private let appId = "114538025189"
    private let appSecret = "si1DBXTs8vMpBYIN5rpPTvAQlRcJmQms"
    
    private init() {}
    
    // MARK: - 请求头处理
    
    /// 生成请求头
    private func generateHeaders() -> [String: String] {
        let timestamp = String(Int(Date().timeIntervalSince1970 * 1000))
        let sign = generateSign(timestamp: timestamp)
        
        return [
            "Content-Type": "application/json",
            "appId": appId,
            "timestamp": timestamp,
            "sign": sign
        ]
    }
    
    /// 生成签名
    private func generateSign(timestamp: String) -> String {
        let signString = appId + timestamp
        return md5(string: signString, key: appSecret)
    }
    
    /// MD5加密
    private func md5(string: String, key: String) -> String {
        let str = string.cString(using: String.Encoding.utf8)
        let strLen = CUnsignedInt(string.lengthOfBytes(using: String.Encoding.utf8))
        let digestLen = Int(CC_MD5_DIGEST_LENGTH)
        let result = UnsafeMutablePointer<CUnsignedChar>.allocate(capacity: digestLen)
        
        let keyStr = key.cString(using: String.Encoding.utf8)
        let keyLen = CUnsignedInt(key.lengthOfBytes(using: String.Encoding.utf8))
        
        CCHmac(CCHmacAlgorithm(kCCHmacAlgMD5), keyStr, Int(keyLen), str, Int(strLen), result)
        
        let hash = NSMutableString()
        for i in 0..<digestLen {
            hash.appendFormat("%02x", result[i])
        }
        
        result.deallocate()
        return String(format: hash as String)
    }
    
    // MARK: - 激活相关接口
    func productActive(_ code: String, email: String, completion: @escaping (Result<ApiResponse<ActivationData>, NetworkError>) -> Void) {
        let endpoint = "/product/active"
        let parameters: [String: Any] = [
            "code": code,
            "email": email,
            "deviceNo": getDeviceIdentifier()
        ]
        
        post(endpoint: endpoint, parameters: parameters) { (result: Result<ApiResponse<ActivationData>, NetworkError>) in
            switch result {
            case .success(let response):
                if response.code == "200", let data = response.data {
                    // 如果 expireTime 为空字符串，则为终身用户
                    let isLifetime = data.expireTime.isEmpty
                    ActivationManager.shared.saveActivation(
                        code: code,
                        email: email,
                        expireTime: data.expireTime,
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
    ///   - code: 激活码
    ///   - completion: 完成回调
    func productCheck(_ code: String, completion: @escaping (Result<ApiResponse<ActivationData>, NetworkError>) -> Void) {
        let endpoint = "/product/check"
        let parameters: [String: Any] = [
            "code": code
        ]
        
        post(endpoint: endpoint, parameters: parameters, completion: completion)
    }
    
    /// 取消激活
    /// - Parameters:
    ///   - code: 激活码
    ///   - completion: 完成回调
    func productCancel(_ code: String, completion: @escaping (Result<ApiResponse<EmptyData>, NetworkError>) -> Void) {
        let endpoint = "/product/cancel"
        let parameters: [String: Any] = [
            "code": code,
            "deviceNo": getDeviceIdentifier()
        ]
        
        post(endpoint: endpoint, parameters: parameters) { (result: Result<ApiResponse<EmptyData>, NetworkError>) in
            switch result {
            case .success(let response):
                if response.code == "200" {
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
        let endpoint = "/version/check"
        let parameters: [String: Any] = [
            "appVersion": currentVersion
        ]
        
        post(endpoint: endpoint, parameters: parameters, completion: completion)
    }
    
    /// 获取设备标识符
    private func getDeviceIdentifier() -> String {
        // 首先尝试从缓存获取
        if let savedIdentifier = UserDefaults.standard.string(forKey: "DeviceIdentifier") {
            return savedIdentifier
        }
        
        // 获取主网卡的MAC地址
        let macAddress = getMacAddress()
        let deviceId = "MAC-" + macAddress
        
        // 保存到缓存
        UserDefaults.standard.set(deviceId, forKey: "DeviceIdentifier")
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
                decoder.keyDecodingStrategy = .convertFromSnakeCase
                let result = try decoder.decode(ApiResponse<T>.self, from: data)
                
                // 统一处理响应结果
                if result.code == "200" {
                    completion(.success(result))
                } else {
                    completion(.failure(.serverError(result.msg)))
                }
            } catch {
                completion(.failure(.decodingError))
            }
        }
        
        task.resume()
    }
}

// MARK: - 响应模型

/// 通用响应模型
struct ApiResponse<T: Codable>: Codable {
    let code: String
    let msg: String
    let data: T?
}

/// 激活数据模型
struct ActivationData: Codable {
    let activeTime: String
    let expireTime: String
    let activeCount: String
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
                if response.code == "200" {
                    print("激活成功: \(response.data)")
                } else {
                    print("激活失败: \(response.msg)")
                }
            case .failure(let error):
                print("请求失败: \(error)")
            }
        }
    }
    
    static func checkExample() {
        NetworkService.shared.productCheck("xxx-xxx-xxx") { result in
            switch result {
            case .success(let response):
                if response.code == "200" {
                    if let data = response.data {
                        print("检查成功:")
                        print("激活时间: \(data.activeTime)")
                        print("过期时间: \(data.expireTime)")
                        print("激活次数: \(data.activeCount)")
                    }
                } else {
                    print("检查失败: \(response.msg)")
                }
            case .failure(let error):
                print("请求失败: \(error)")
            }
        }
    }
    
    static func cancelExample() {
        NetworkService.shared.productCancel("xxx-xxx-xxx") { result in
            switch result {
            case .success(let response):
                if response.code == "200" {
                    print("取消激活成功")
                } else {
                    print("取消激活失败: \(response.msg)")
                }
            case .failure(let error):
                print("请求失败: \(error)")
            }
        }
    }
    
    static func versionCheckExample() {
        NetworkService.shared.versionCheck(currentVersion: "0.0.1") { result in
            switch result {
            case .success(let response):
                if response.code == "200" {
                    if let data = response.data {
                        print("版本检查成功:")
                        print("最新版本: \(data.appVersion)")
                        print("下载地址: \(data.appUrl)")
                        if let remark = data.remark {
                            print("更新说明: \(remark)")
                        }
                        if let createTime = data.createTime {
                            print("更新时间: \(createTime)")
                        }
                    }
                } else {
                    print("版本检查失败: \(response.msg)")
                }
            case .failure(let error):
                print("请求失败: \(error)")
            }
        }
    }
} 
