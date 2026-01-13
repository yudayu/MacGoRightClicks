# 避免 TestFlight 和 APP_STORE 数据共享的解决方案

## 问题背景

**当前问题：**
- TestFlight 和 APP_STORE 版本使用相同的 Bundle ID
- 共享 UserDefaults 和收据文件
- TestFlight 的测试数据可能影响 APP_STORE 版本
- 用户在不同环境间切换时可能遇到状态不一致

## 解决方案

### 方案 1: 使用环境区分的 UserDefaults 键（推荐）

**原理：** 在 UserDefaults 键中添加环境标识，让不同环境使用不同的存储键。

**优点：**
- ✅ 简单易实现
- ✅ 不影响现有逻辑
- ✅ 可以保留历史数据（如果需要）
- ✅ 不需要修改 Bundle ID

**缺点：**
- ⚠️ 需要迁移现有数据（可选）

**实现方式：**

```swift
// 在 IAPManager.swift 中添加环境标识
private var storageKeyPrefix: String {
    #if APP_STORE
    return "IAPPurchasedProducts_Production"
    #else
    // TestFlight 或 Debug 版本
    if Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt" {
        return "IAPPurchasedProducts_TestFlight"
    } else {
        return "IAPPurchasedProducts_Debug"
    }
    #endif
}

private var purchasedProductsKey: String {
    return storageKeyPrefix
}

private func loadPurchasedProducts() {
    if let savedProducts = UserDefaults.standard.array(forKey: purchasedProductsKey) as? [String] {
        purchasedProducts = Set(savedProducts)
    }
}

private func savePurchasedProducts() {
    UserDefaults.standard.set(Array(purchasedProducts), forKey: purchasedProductsKey)
    notifyStateChanged()
}
```

**更简单的方式（基于编译条件）：**

```swift
private var purchasedProductsKey: String {
    #if APP_STORE
    return "IAPPurchasedProducts_Production"
    #else
    return "IAPPurchasedProducts_TestFlight"
    #endif
}
```

### 方案 2: 在数据中存储环境标识

**原理：** 在保存购买数据时，同时保存环境标识，读取时验证环境是否匹配。

**优点：**
- ✅ 可以保留所有环境的数据
- ✅ 可以显示数据来源信息（调试用）

**缺点：**
- ⚠️ 需要修改数据结构
- ⚠️ 需要处理数据迁移

**实现方式：**

```swift
private struct PurchasedProductsData: Codable {
    let products: [String]
    let environment: String  // "production" 或 "testflight"
    let timestamp: Date
}

private var currentEnvironment: String {
    #if APP_STORE
    return "production"
    #else
    return "testflight"
    #endif
}

private func loadPurchasedProducts() {
    guard let data = UserDefaults.standard.data(forKey: "IAPPurchasedProducts"),
          let decoded = try? JSONDecoder().decode(PurchasedProductsData.self, from: data),
          decoded.environment == currentEnvironment else {
        return
    }
    purchasedProducts = Set(decoded.products)
}

private func savePurchasedProducts() {
    let data = PurchasedProductsData(
        products: Array(purchasedProducts),
        environment: currentEnvironment,
        timestamp: Date()
    )
    if let encoded = try? JSONEncoder().encode(data) {
        UserDefaults.standard.set(encoded, forKey: "IAPPurchasedProducts")
    }
    notifyStateChanged()
}
```

### 方案 3: 仅依赖收据验证（最安全）

**原理：** 不依赖 UserDefaults 存储，完全依赖收据验证来获取购买状态。

**优点：**
- ✅ 最安全，不会受测试数据影响
- ✅ 数据来源唯一（Apple 服务器）
- ✅ 自动处理环境差异（Sandbox vs Production）

**缺点：**
- ⚠️ 需要网络请求
- ⚠️ 启动时可能较慢
- ⚠️ 离线时无法判断状态

**实现方式：**

```swift
private func loadPurchasedProducts() {
    // 不加载 UserDefaults，完全依赖收据验证
    // 或者只在收据验证失败时作为缓存使用
}

// 在应用启动时主动验证收据
func initialize() async {
    // 立即触发收据验证
    do {
        _ = try await checkSubscriptionStatus()
    } catch {
        // 验证失败时，可以尝试从 UserDefaults 读取（作为缓存）
        if let savedProducts = UserDefaults.standard.array(forKey: "IAPPurchasedProducts") as? [String] {
            purchasedProducts = Set(savedProducts)
        }
    }
}
```

### 方案 4: 混合方案（推荐用于生产环境）

**原理：** 使用环境区分的键，但保留收据验证作为最终权威来源。

**优点：**
- ✅ 环境隔离
- ✅ 收据验证作为备份
- ✅ 离线时可以使用缓存

**实现方式：**

```swift
private var purchasedProductsKey: String {
    #if APP_STORE
    return "IAPPurchasedProducts_Production"
    #else
    return "IAPPurchasedProducts_TestFlight"
    #endif
}

private func loadPurchasedProducts() {
    // 从环境特定的键加载
    if let savedProducts = UserDefaults.standard.array(forKey: purchasedProductsKey) as? [String] {
        purchasedProducts = Set(savedProducts)
    }
}

private func savePurchasedProducts() {
    // 保存到环境特定的键
    UserDefaults.standard.set(Array(purchasedProducts), forKey: purchasedProductsKey)
    notifyStateChanged()
}

// 在应用启动时，验证收据并更新（如果收据验证成功，会覆盖本地数据）
func initialize() async {
    // 先加载本地缓存
    loadPurchasedProducts()
    
    // 然后验证收据（异步，不阻塞）
    Task {
        do {
            _ = try await checkSubscriptionStatus()
            // 收据验证成功后会更新 purchasedProducts
        } catch {
            // 验证失败时，使用本地缓存
            print("收据验证失败，使用本地缓存: \(error)")
        }
    }
}
```

## 推荐方案：方案 1（环境区分的键）

### 实现步骤

1. **修改存储键名**
2. **可选：数据迁移**（如果需要保留现有数据）
3. **测试验证**

### 完整实现代码

```swift
// 在 IAPManager.swift 中

// 添加环境特定的键
private var purchasedProductsKey: String {
    #if APP_STORE
    return "IAPPurchasedProducts_Production"
    #else
    // TestFlight 或 Debug 版本
    return "IAPPurchasedProducts_TestFlight"
    #endif
}

// 修改 loadPurchasedProducts
private func loadPurchasedProducts() {
    if let savedProducts = UserDefaults.standard.array(forKey: purchasedProductsKey) as? [String] {
        purchasedProducts = Set(savedProducts)
        print("IAPManager: 从 \(purchasedProductsKey) 加载了 \(savedProducts.count) 个产品")
    } else {
        print("IAPManager: 没有找到已保存的产品（键: \(purchasedProductsKey)）")
    }
}

// 修改 savePurchasedProducts
private func savePurchasedProducts() {
    UserDefaults.standard.set(Array(purchasedProducts), forKey: purchasedProductsKey)
    UserDefaults.standard.synchronize()  // 确保立即同步
    print("IAPManager: 保存了 \(purchasedProducts.count) 个产品到 \(purchasedProductsKey)")
    notifyStateChanged()
}
```

### 可选：数据迁移

如果需要将现有数据迁移到新键：

```swift
private func migratePurchasedProductsIfNeeded() {
    let oldKey = "IAPPurchasedProducts"
    let newKey = purchasedProductsKey
    
    // 如果新键已有数据，不需要迁移
    if UserDefaults.standard.array(forKey: newKey) != nil {
        return
    }
    
    // 如果旧键有数据，迁移到新键
    if let oldProducts = UserDefaults.standard.array(forKey: oldKey) as? [String] {
        UserDefaults.standard.set(oldProducts, forKey: newKey)
        print("IAPManager: 从 \(oldKey) 迁移了 \(oldProducts.count) 个产品到 \(newKey)")
        
        // 可选：清除旧数据
        // UserDefaults.standard.removeObject(forKey: oldKey)
    }
}

// 在 init() 中调用
private override init() {
    super.init()
    migratePurchasedProductsIfNeeded()
    loadPurchasedProducts()
}
```

## 其他需要隔离的数据

除了 `IAPPurchasedProducts`，还需要检查其他可能共享的数据：

### 1. 订阅过期时间

```swift
private var subscriptionExpirationDateKey: String {
    #if APP_STORE
    return "subscription_expiration_date_Production"
    #else
    return "subscription_expiration_date_TestFlight"
    #endif
}
```

### 2. 一年会员过期时间

```swift
private var oneYearExpirationKey: String {
    #if APP_STORE
    return "one_year_expiration_date_Production"
    #else
    return "one_year_expiration_date_TestFlight"
    #endif
}
```

### 3. 过期状态标记

```swift
private var hasExpiredSubscriptionKey: String {
    #if APP_STORE
    return "HasExpiredSubscription_Production"
    #else
    return "HasExpiredSubscription_TestFlight"
    #endif
}
```

## 注意事项

### 1. 收据验证的环境处理

收据验证已经能自动处理 Sandbox 和 Production 环境：

```swift
// validateReceipt 中已经有处理
case 21007: // 这是一个 Sandbox 收据，但发送到了生产环境
    // 重试使用 Sandbox 环境
    let sandboxURL = URL(string: "https://sandbox.itunes.apple.com/verifyReceipt")!
    // ...
```

所以收据验证不需要额外处理。

### 2. 测试建议

实施后，建议测试：

1. **TestFlight 版本购买** → 检查数据是否保存到 TestFlight 键
2. **APP_STORE 版本启动** → 检查是否读取不到 TestFlight 的数据
3. **APP_STORE 版本购买** → 检查数据是否保存到 Production 键
4. **TestFlight 版本启动** → 检查是否读取不到 Production 的数据

### 3. 数据清理

如果需要清理测试数据：

```swift
#if DEBUG
func clearTestFlightData() {
    UserDefaults.standard.removeObject(forKey: "IAPPurchasedProducts_TestFlight")
    UserDefaults.standard.removeObject(forKey: "subscription_expiration_date_TestFlight")
    UserDefaults.standard.removeObject(forKey: "one_year_expiration_date_TestFlight")
    UserDefaults.standard.removeObject(forKey: "HasExpiredSubscription_TestFlight")
    print("已清除 TestFlight 测试数据")
}
#endif
```

## 总结

**推荐方案：方案 1（环境区分的键）**

**原因：**
- ✅ 实现简单
- ✅ 不影响现有逻辑
- ✅ 完全隔离不同环境的数据
- ✅ 可以保留历史数据（如果需要）

**实施优先级：**
1. 高优先级：`IAPPurchasedProducts`（购买产品列表）
2. 中优先级：`subscription_expiration_date`（订阅过期时间）
3. 低优先级：其他辅助数据

**注意：** 收据验证不需要修改，因为它已经能正确处理 Sandbox 和 Production 环境。
