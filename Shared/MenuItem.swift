//
//  MenuItem.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/2/20.
//

import Cocoa

// 添加 UserDefaults keys
struct UserDefaultsKeys {
        static let appGroup = "group.com.macgo.rightclicks"
        static let menuItems = "com.macgo.rightclicks.menuItems"
    }

enum CellType {
    case regular
    case withDropdown
}

// 修改 MenuItem 结构体，添加 Codable 支持
struct MenuItem: Codable {
    let icon: String  // 修改为存储图标名称而不是 NSImage
    let title: String
    var isEnabled: Bool
    var selectedOption: String?
    let type: MenuItemType
    let dropdownOptions: [String]?
    var dropdownSeletedIndex: Int?
    
    // 添加一个便利初始化方法，用于从 NSImage 创建
    init(icon: NSImage, title: String, isEnabled: Bool, selectedOption: String?, type: MenuItemType, dropdownOptions: [String]?, dropdownSeletedIndex: Int? = nil) {
        self.icon = icon.name() ?? ""
        self.title = title
        self.isEnabled = isEnabled
        self.selectedOption = selectedOption
        self.type = type
        self.dropdownOptions = dropdownOptions
        self.dropdownSeletedIndex = dropdownSeletedIndex
    }
}

enum MenuItemType: String, Codable {
    case regular
    case withDropdown
}
