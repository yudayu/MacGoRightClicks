# 版本升级 Crash 问题分析

## 问题描述

当升级 app 版本号后，第一次运行 app 会 crash，但如果用脚本删除所有配置后再运行就不会 crash。

## 根本原因

### 1. 配置格式不兼容

在版本升级时，旧版本的配置数据格式可能与新版本不兼容：

- **数据结构变化**：如果 `MenuItem`、`QuickLaunchItem`、`CustomIconItem` 等数据模型在新版本中发生了变化（添加/删除字段、类型变化等），旧配置的 JSON 数据就无法正确解码
- **字段重命名**：如果某个字段在新版本中被重命名，旧配置中仍然使用旧字段名，解码会失败

### 2. 版本升级时的执行顺序问题

在 `MainViewController.checkAndInitializeMenus()` 中：

```swift
// 1. 先检查各种配置是否存在（第 121-185 行）
if ContexMenuItems.checkSharedMenusAvailable() == false {
    ContexMenuItems.createDefaultMenuItems()
    // ...
}

// 2. 然后才检查版本升级（第 187 行）
let versionComparison = compareVersions(savedVersion, currentVersion)
if versionComparison == .orderedAscending {
    // 版本升级逻辑
    ContexMenuItems.createDefaultMenuItems()
    // ...
}
```

**问题**：
- 在版本升级检查之前，代码会先检查配置是否存在
- 如果旧配置存在但格式不兼容，在读取时可能会 crash
- 虽然大部分 `load*()` 方法都有 try-catch，但在某些边缘情况下可能仍然会 crash

### 3. 可能的 Crash 点

1. **JSON 解码失败**：虽然大部分地方有 try-catch，但可能在某些初始化路径中没有正确处理
2. **强制解包**：代码中可能存在 `!` 强制解包，如果旧配置数据不完整，会导致 crash
3. **类型不匹配**：旧配置中的数据类型与新版本期望的类型不匹配

## 解决方案

### 方案 1：在版本升级时先清空旧配置（推荐）

在检测到版本升级时，先删除所有旧配置，然后再初始化新配置：

```swift
if versionComparison == .orderedAscending {
    // 版本升级，先清空所有旧配置
    clearAllConfigurations()
    
    // 然后重新初始化
    ContexMenuItems.createDefaultMenuItems()
    // ...
}
```

### 方案 2：增强配置读取的错误处理

在所有配置读取方法中，增强错误处理，确保即使解码失败也不会 crash：

```swift
public static func loadMenuItems() -> [MenuItem] {
    guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
          let data = sharedDefaults.data(forKey: UserDefaultsKeys.menuItems) else {
        return defaultMenuItems()
    }
    
    do {
        let decoder = JSONDecoder()
        return try decoder.decode([MenuItem].self, from: data)
    } catch {
        // 解码失败，删除损坏的配置并返回默认值
        print("⚠️ 配置解码失败，使用默认配置: \(error)")
        sharedDefaults.removeObject(forKey: UserDefaultsKeys.menuItems)
        return defaultMenuItems()
    }
}
```

### 方案 3：添加配置版本号检查

为配置数据添加版本号，在读取时检查版本号，如果不匹配则清空并重新初始化：

```swift
struct MenuItemsConfig: Codable {
    let version: String
    let items: [MenuItem]
}

public static func loadMenuItems() -> [MenuItem] {
    // ...
    do {
        let config = try decoder.decode(MenuItemsConfig.self, from: data)
        let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        
        // 检查配置版本是否匹配
        if config.version != currentVersion {
            // 版本不匹配，清空并返回默认值
            sharedDefaults.removeObject(forKey: UserDefaultsKeys.menuItems)
            return defaultMenuItems()
        }
        
        return config.items
    } catch {
        // ...
    }
}
```

## 推荐实施步骤

1. **立即修复**：在版本升级检查时，先清空所有旧配置
2. **增强错误处理**：在所有配置读取方法中，确保解码失败时删除损坏的配置并返回默认值
3. **长期方案**：为配置数据添加版本号，实现更完善的迁移机制

## 为什么删除配置后不会 Crash？

删除配置后，所有 `check*Available()` 方法都会返回 `false`，代码会直接创建默认配置，不会尝试读取旧配置，因此不会 crash。



