//
//  TrialManager.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/3/1.
//

import Cocoa
import Security

class TrialManager {
    // 唯一标识建议用反向域名+混淆字符串（如"com.yourapp.9f3j8d"）
    private static let serviceName = "dayu.macgo.trialguard"
    
    public static func recordFirstLaunch() {
        guard getFirstLaunchDate() == nil else { return }
        
        let createDate = Date()
        let dateData = withUnsafeBytes(of: createDate.timeIntervalSince1970) { Data($0) }
        
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: serviceName,
            kSecAttrAccount: "firstLaunch", // 可进一步混淆字段名
            kSecValueData: dateData,
            kSecAttrAccessible: kSecAttrAccessibleWhenUnlockedThisDeviceOnly // 限制设备与解锁状态
        ]
        SecItemAdd(query as CFDictionary, nil)
    }
    
    public static func getFirstLaunchDate() -> Date? {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: serviceName,
            kSecAttrAccount: "firstLaunch",
            kSecReturnData: kCFBooleanTrue!,
            kSecMatchLimit: kSecMatchLimitOne
        ]
        
        var dataRef: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &dataRef)
        
        guard status == errSecSuccess,
              let data = dataRef as? Data,
              data.count == MemoryLayout<TimeInterval>.size else {
            return nil
        }
        
        let timestamp = data.withUnsafeBytes {
            $0.load(as: TimeInterval.self)
        }
        return Date(timeIntervalSince1970: timestamp)
    }
}

// 首次启动时调用
//TrialManager.recordFirstLaunch()
