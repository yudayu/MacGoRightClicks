//
//  Color+Hex.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/8/22.
//


import SwiftUI

extension Color {
    /// 从 hex 字符串初始化颜色
    /// 支持格式：RRGGBB 或 RRGGBBAA
    /// - Parameter hex: hex 字符串，支持 # 前缀
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        let success = Scanner(string: hex).scanHexInt64(&int)
        
        // 如果解析失败或字符串为空，返回透明色
        guard success && !hex.isEmpty else {
            self.init(.sRGB, red: 0, green: 0, blue: 0, opacity: 0)
            return
        }
        
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RRGGBB
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // RRGGBBAA
            (a, r, g, b) = (int & 0xFF, (int >> 24) & 0xFF, (int >> 16) & 0xFF, (int >> 8) & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
    
    /// 从 hex 字符串初始化颜色（带默认透明度）
    /// - Parameters:
    ///   - hex: hex 字符串，支持 # 前缀
    ///   - alpha: 透明度，默认 1.0
    init(hex: String, alpha: Double = 1.0) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        
        let r, g, b: UInt64
        switch hex.count {
        case 3: // RGB
            (r, g, b) = ((int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RRGGBB
            (r, g, b) = (int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // RRGGBBAA (忽略 AA 部分，使用传入的 alpha)
            (r, g, b) = (int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (0, 0, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: alpha
        )
    }
    
    /// 获取颜色的 hex 字符串表示
    var hexString: String {
        let components = NSColor(self).cgColor.components ?? [0, 0, 0, 1]
        let r = Int(components[0] * 255)
        let g = Int(components[1] * 255)
        let b = Int(components[2] * 255)
        let a = Int(components[3] * 255)
        
        return String(format: "#%02X%02X%02X%02X", r, g, b, a)
    }
    
    /// 获取颜色的 RGB hex 字符串表示（不包含透明度）
    var rgbHexString: String {
        let components = NSColor(self).cgColor.components ?? [0, 0, 0, 1]
        let r = Int(components[0] * 255)
        let g = Int(components[1] * 255)
        let b = Int(components[2] * 255)
        
        return String(format: "#%02X%02X%02X", r, g, b)
    }
}

// MARK: - 便利初始化方法
extension Color {
    /// 从 RRGGBB 格式初始化
    static func hex(_ hex: String) -> Color {
        return Color(hex: hex)
    }
    
    /// 从 RRGGBB 格式初始化，指定透明度
    static func hex(_ hex: String, alpha: Double) -> Color {
        return Color(hex: hex, alpha: alpha)
    }
}
