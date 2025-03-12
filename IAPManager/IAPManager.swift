/// 加载所有IAP产品信息
func fetchProducts(completion: @escaping ([SKProduct]) -> Void) {
    self.productsRequestCompletion = completion
    
    let productIdentifiers = Set(IAPProduct.allCases.map { $0.rawValue })
    let request = SKProductsRequest(productIdentifiers: productIdentifiers)
    request.delegate = self
    request.start()
}

// MARK: - 公共方法

/// 检查 StoreKit 状态
func checkStoreKitAvailability(completion: @escaping (Bool) -> Void) {
    // 检查是否可以进行支付
    guard SKPaymentQueue.canMakePayments() else {
        completion(false)
        return
    }
    
    // 尝试获取产品列表来验证 StoreKit 是否正常工作
    let productIdentifiers = Set(IAPProduct.allCases.map { $0.rawValue })
    let request = SKProductsRequest(productIdentifiers: productIdentifiers)
    request.delegate = self
    
    // 保存原有的completion
    let originalCompletion = self.productsRequestCompletion
    
    self.productsRequestCompletion = { products in
        // 恢复原有的completion
        self.productsRequestCompletion = originalCompletion
        
        // 如果能获取到产品列表，说明 StoreKit 正常工作
        completion(!products.isEmpty)
    }
    
    request.start()
}

// 初始化
private override init() {
    super.init()
    
    // 检查是否可以进行支付
    guard SKPaymentQueue.canMakePayments() else {
        print("设备不支持应用内购买")
        return
    }
    
    // 设置交易观察者
    DispatchQueue.main.async {
        SKPaymentQueue.default().add(self)
    }
    
    // 从UserDefaults加载已购买产品
    loadPurchasedProducts()
}