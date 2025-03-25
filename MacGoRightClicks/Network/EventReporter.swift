import Foundation

/// 事件上报管理类
class EventReporter {
    static let shared = EventReporter()
    private let networkService = NetworkService.shared
    
    private init() {}
    
    /// 基础事件结构
    struct EventBase: Codable {
        let deviceId: String
        let timestamp: Int64
        let eventType: String
        
        init(eventType: String) {
            self.deviceId = NetworkService.shared.getMacSerialNumber()
            self.timestamp = Int64(Date().timeIntervalSince1970 * 1000)
            self.eventType = eventType
        }
    }
    
    /// 系统信息事件
    struct SystemInfoEvent: Codable {
        let base: EventBase
        let osVersion: String
        let appVersion: String
        let cpuType: String
        let memorySize: UInt64
        //let diskSize: UInt64
        
        init() {
            self.base = EventBase(eventType: "system_info")
            self.osVersion = ProcessInfo.processInfo.operatingSystemVersionString
            self.appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "unknown"
            self.cpuType = Self.getCPUType()
            self.memorySize = Self.getMemorySize()
            //self.diskSize = Self.getDiskSize()
        }
        
        private static func getCPUType() -> String {
            var sysinfo = utsname()
            uname(&sysinfo)
            let machine = Mirror(reflecting: sysinfo.machine)
            let identifier = machine.children.reduce("") { identifier, element in
                guard let value = element.value as? Int8, value != 0 else { return identifier }
                return identifier + String(UnicodeScalar(UInt8(value)))
            }
            return identifier
        }
        
        private static func getMemorySize() -> UInt64 {
            return ProcessInfo.processInfo.physicalMemory
        }
        
        private static func getDiskSize() -> UInt64 {
            if let path = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
                do {
                    let values = try path.resourceValues(forKeys: [.volumeTotalCapacityKey])
                    return UInt64(values.volumeTotalCapacity ?? 0)
                } catch {
                    print("Error getting disk size: \(error)")
                }
            }
            return 0
        }
    }
    
    /// 自定义事件
    struct CustomEvent: Codable {
        let base: EventBase
        let name: String
        let properties: [String: String]
        
        init(name: String, properties: [String: String] = [:]) {
            self.base = EventBase(eventType: "custom")
            self.name = name
            self.properties = properties
        }
    }
    
    /// 上报系统信息
    func reportSystemInfo() {
        let event = SystemInfoEvent()
        reportEvent(event)
    }
    
    /// 上报自定义事件
    func reportCustomEvent(name: String, properties: [String: String] = [:]) {
        let event = CustomEvent(name: name, properties: properties)
        reportEvent(event)
    }
    
    /// 通用事件上报方法
    private func reportEvent<T: Encodable>(_ event: T) {
        do {
            let jsonEncoder = JSONEncoder()
            let jsonData = try jsonEncoder.encode(event)
            
            if let jsonString = String(data: jsonData, encoding: .utf8) {
                networkService.reportEvent(content: jsonString) { success, message in
                    if !success {
                        print("事件上报失败: \(message)")
                    }
                }
            }
        } catch {
            print("事件编码失败: \(error)")
        }
    }
}

// MARK: - 使用示例
extension EventReporter {
    static func example() {
        // 上报系统信息
        EventReporter.shared.reportSystemInfo()
        
        // 上报自定义事件
        EventReporter.shared.reportCustomEvent(
            name: "button_click",
            properties: [
                "button_name": "activate_button",
                "page": "main_window"
            ]
        )
    }
} 
