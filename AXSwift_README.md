# AXSwift 集成指南

## 概述

AXSwift 是一个用于 macOS 无障碍访问 API 的 Swift 包装器，它让您能够：
- 获取应用程序和窗口信息
- 监控用户界面元素
- 执行系统级操作
- 实现自动化功能

## 已添加的文件

### 1. Package.swift
- 配置了 AXSwift 依赖
- 指定了 macOS 13+ 作为最低版本要求

### 2. AXSwiftWrapper.swift
- 提供了 AXSwift 的便捷包装器
- 包含常用的无障碍访问功能
- 错误处理和权限管理

### 3. AccessibilityManager.swift
- 专门为右键菜单应用设计的无障碍访问管理器
- 使用 @Published 属性，支持 SwiftUI 绑定
- 包含应用程序监控、Finder 操作等功能

### 4. AXSwiftExample.swift
- 完整的使用示例和演示代码
- 展示各种无障碍访问功能的使用方法
- 可以直接运行测试

## 使用方法

### 基本权限检查

```swift
import AXSwift

// 检查是否有无障碍访问权限
if AXSwift.checkIsProcessTrusted(withPrompt: false) {
    print("已有权限")
} else {
    // 请求权限
    let granted = AXSwift.checkIsProcessTrusted(withPrompt: true)
}
```

### 使用包装器

```swift
let wrapper = AXSwiftWrapper.shared

// 检查权限
if wrapper.hasAccessibilityPermission {
    // 获取运行中的应用
    let apps = wrapper.getRunningApplications()
    
    // 获取 Finder 窗口
    let finderWindows = wrapper.getFinderWindows()
}
```

### 使用无障碍访问管理器

```swift
let manager = AccessibilityManager.shared

// 检查权限状态
manager.checkAccessibilityStatus()

// 请求权限
if manager.requestAccessibilityPermission() {
    // 获取当前活跃应用
    let appInfo = manager.getCurrentActiveApp()
    
    // 获取 Finder 窗口信息
    let finderInfo = manager.getFinderWindowInfo()
}
```

### 运行示例

```swift
// 运行所有示例
AXSwiftExample.runAllExamples()

// 运行特定示例
AXSwiftExample.runExample("finder")    // Finder 窗口信息
AXSwiftExample.runExample("apps")      // 运行中的应用
AXSwiftExample.runExample("permission") // 权限检查
```

## 主要功能

### 1. 应用程序信息
- 获取所有运行中的应用
- 获取当前活跃应用
- 获取应用窗口信息

### 2. Finder 操作
- 获取 Finder 窗口
- 监控文件选择变化
- 执行文件操作

### 3. 系统信息
- 屏幕信息
- 鼠标位置
- 系统状态

### 4. UI 元素操作
- 查找特定类型的 UI 元素
- 获取元素属性
- 设置元素属性

### 5. 应用程序监控
- 监控应用切换
- 监控窗口变化
- 实时状态更新

## 权限要求

使用 AXSwift 需要以下权限：

### 辅助功能权限
- 在系统偏好设置 > 安全性与隐私 > 隐私 > 辅助功能中添加应用
- 允许应用控制其他应用

### 自动化权限
- 在系统偏好设置 > 安全性与隐私 > 隐私 > 自动化中添加应用
- 允许应用控制其他应用

## 注意事项

1. **权限检查**：在使用任何功能前，始终检查权限状态
2. **错误处理**：AXSwift 操作可能失败，要妥善处理异常
3. **性能考虑**：频繁的 UI 元素查询可能影响性能
4. **沙盒限制**：在沙盒环境中，某些功能可能受限

## 常见用例

### 右键菜单增强
```swift
// 获取当前选中的文件
let selectedFiles = manager.getFinderSelectedFiles()

// 根据文件类型显示不同菜单
if let fileType = getFileType(from: selectedFiles) {
    showContextMenu(for: fileType)
}
```

### 应用程序监控
```swift
// 监控应用切换
manager.startAppSwitchingMonitor()

// 根据当前应用调整菜单
if manager.isFinderActive() {
    showFinderSpecificMenu()
} else {
    showGeneralMenu()
}
```

### 系统信息获取
```swift
// 获取屏幕信息
let screenInfo = manager.getSystemScreenInfo()

// 根据屏幕调整 UI
if let mainScreen = screenInfo["mainScreen"] as? [String: Any] {
    adjustUILayout(for: mainScreen)
}
```

## 故障排除

### 权限问题
- 确保应用已在辅助功能权限列表中
- 重启应用后再试
- 检查系统偏好设置

### 功能不工作
- 检查是否有必要的权限
- 查看控制台日志中的错误信息
- 确认目标应用支持无障碍访问

### 性能问题
- 减少不必要的 UI 元素查询
- 使用缓存机制
- 在后台线程执行耗时操作

## 下一步

1. 在您的代码中导入 AXSwift
2. 根据需要选择合适的包装器或管理器
3. 实现特定的无障碍访问功能
4. 测试权限和功能
5. 优化性能和用户体验

## 支持

如果遇到问题，可以：
- 查看 AXSwift 官方文档
- 检查系统日志
- 参考示例代码
- 联系开发团队
