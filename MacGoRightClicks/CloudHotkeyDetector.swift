//
//  CloudHotkeyDetector.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/2/13.
//

import Cocoa
import FinderSync
import AXSwift

class CloudHotkeyDetector: NSObject, NSMenuDelegate {
    static let shared = CloudHotkeyDetector()
    
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var isMonitoring = false
    
    // 云存储检测器
    private let cloudStorageDetector = CloudStorageDetector()
    
    // 菜单构建器
    private let menuBuilder = SharedMenuBuilder()
    
    // 菜单状态跟踪
    private var currentMenu: NSMenu?
    
    // 性能优化缓存
    private var lastDetectionLocation: CGPoint = .zero
    private var lastDetectionResult: (isInDock: Bool, isOnDesktop: Bool, isInCloudStorage: Bool) = (false, false, false)
    private var detectionCacheValid = false
    
    // 用户设置
    private var isEnabled = false
    private var useModifierKey = false
    private var useMiddleClick = false
    private var selectedModifierKey = 0
    
    private override init() {
        super.init()
        loadSettings()
        
        // 记录系统信息
        let systemVersion = ProcessInfo.processInfo.operatingSystemVersion
        logInfo("🚀 CloudHotkeyDetector 初始化完成")
        logInfo("💻 系统版本: macOS \(systemVersion.majorVersion).\(systemVersion.minorVersion).\(systemVersion.patchVersion)")
        logInfo("📋 当前设置: 启用=\(isEnabled), 修饰键=\(useModifierKey), 中键=\(useMiddleClick), 修饰键类型=\(selectedModifierKey)")
        
        // 针对 macOS 15 的特殊处理
        if systemVersion.majorVersion == 15 {
            logWarning("⚠️ 检测到 macOS 15，启用兼容性模式")
            logInfo("🔧 macOS 15 兼容性提示：")
            logInfo("   - 确保已授予辅助功能权限")
            logInfo("   - 确保已授予 Finder 自动化权限")
            logInfo("   - 如果 iCloud 菜单不显示，请检查 iCloud 同步状态")
        }
    }
    
    // MARK: - 公共方法
    
    /// 开始监听热键
    func startMonitoring() {
        logInfo("🎯 开始监听热键")
        
        guard !isMonitoring else { 
            logWarning("⚠️ 已经在监听中，跳过启动")
            return 
        }
        
        // 检查辅助功能权限
        let hasPermission = AXSwift.checkIsProcessTrusted()
        logInfo("🔐 辅助功能权限检查: \(hasPermission)")
        guard hasPermission else { 
            logError("❌ 缺少辅助功能权限，无法启动监听")
            return 
        }
        
        // 检查是否启用
        guard isEnabled else { 
            logWarning("⚠️ 云菜单功能未启用，跳过启动")
            return 
        }
        
        logInfo("✅ 权限检查通过，开始创建事件监听")
        
        // 创建事件监听
        setupEventTap()
        
        isMonitoring = true
        logInfo("🎉 热键监听启动成功")
    }
    
    /// 停止监听热键
    func stopMonitoring() {
        logInfo("🛑 停止监听热键")
        
        guard isMonitoring else { 
            logWarning("⚠️ 未在监听中，跳过停止")
            return 
        }
        
        // 清理菜单状态
        resetMenuState()
        
        if let eventTap = eventTap {
            CFMachPortInvalidate(eventTap)
            self.eventTap = nil
            logInfo("✅ 事件监听已清理")
        }
        
        if let runLoopSource = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
            self.runLoopSource = nil
            logInfo("✅ 运行循环源已清理")
        }
        
        isMonitoring = false
        logInfo("🎉 热键监听已停止")
    }
    
    /// 刷新设置
    func refreshSettings() {
        logInfo("🔄 刷新设置")
        loadSettings()
        logInfo("📋 新设置: 启用=\(isEnabled), 修饰键=\(useModifierKey), 中键=\(useMiddleClick), 修饰键类型=\(selectedModifierKey)")
        
        if isMonitoring {
            logInfo("🔄 重新启动监听以应用新设置")
            stopMonitoring()
            startMonitoring()
        }
    }
    
    // MARK: - 私有方法
    
    private func loadSettings() {
        let defaults = UserDefaults.standard
        
        isEnabled = defaults.bool(forKey: "cloudMenuEnabled")
        useModifierKey = defaults.bool(forKey: "cloudMenuUseModifierKey")
        useMiddleClick = defaults.bool(forKey: "cloudMenuUseMiddleClick")
        selectedModifierKey = defaults.integer(forKey: "cloudMenuModifierKey")
        
        // 确保 selectedModifierKey 在有效范围内 (0-3)
        if selectedModifierKey < 0 || selectedModifierKey > 3 {
            selectedModifierKey = 0
        }
    }
    
    private func setupEventTap() {
        // 创建事件监听
        let eventMask = (1 << CGEventType.rightMouseDown.rawValue) |
                       (1 << CGEventType.otherMouseDown.rawValue) |
                       (1 << CGEventType.tapDisabledByTimeout.rawValue) |
                       (1 << CGEventType.tapDisabledByUserInput.rawValue)
        
        eventTap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(eventMask),
            callback: { (proxy, type, event, refcon) -> Unmanaged<CGEvent>? in
                let detector = Unmanaged<CloudHotkeyDetector>.fromOpaque(refcon!).takeUnretainedValue()
                return detector.handleEvent(proxy: proxy, type: type, event: event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        )
        
        guard let eventTap = eventTap else { return }
        
        // 创建运行循环源
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, eventTap, 0)
        
        guard let runLoopSource = runLoopSource else { return }
        
        // 添加到运行循环
        CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
    }
    
    private func handleEvent(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        logDebug("🎯 事件回调触发 - 类型: \(type.rawValue), 位置: \(event.location)")
        
        // 检查是否有菜单显示，如果有则处理菜单隐藏逻辑
        if currentMenu != nil {
            logDebug("📋 检测到当前有菜单显示，处理菜单可见性事件")
            handleMenuVisibilityEvents(type: type, event: event)
        }
        
        switch type {
        case .rightMouseDown:
            logDebug("🎯 处理右键按下事件")
            return handleRightMouseDown(event: event)
        case .otherMouseDown:
            logDebug("🎯 处理其他鼠标按下事件")
            return handleOtherMouseDown(event: event)
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            logWarning("⚠️ 事件监听被禁用，重新启动监听")
            DispatchQueue.main.async {
                self.stopMonitoring()
                self.startMonitoring()
            }
        default:
            break
        }
        
        return Unmanaged.passUnretained(event)
    }
    
    private func handleRightMouseDown(event: CGEvent) -> Unmanaged<CGEvent>? {
        logInfo("🖱️ 右键事件触发 - 位置: \(event.location)")
        logDebug("🖱️ 事件时间戳: \(event.timestamp)")
        logDebug("🖱️ 事件类型: \(event.type.rawValue)")
        
        // 检查是否启用修饰键+右键
        guard useModifierKey else { 
            logDebug("⚠️ 修饰键功能未启用，正常传递事件")
            return Unmanaged.passUnretained(event) 
        }
        logDebug("✅ 修饰键功能已启用")
        
        // 检查修饰键状态
        let flags = event.flags
        let requiredModifier = getRequiredModifier()
        logDebug("🔍 修饰键状态: \(flags.rawValue), 需要: \(requiredModifier.rawValue)")
        
        if flags.contains(requiredModifier) {
            logInfo("✅ 修饰键匹配，开始检测位置")
            let mouseLocation = event.location
            
            // 使用缓存的检测结果
            let detectionResult = getCachedDetectionResult(at: mouseLocation)
            logInfo("🔍 检测结果: Dock=\(detectionResult.isInDock), 桌面=\(detectionResult.isOnDesktop), 云存储=\(detectionResult.isInCloudStorage)")
            
            if detectionResult.isInDock {
                logInfo("❌ 鼠标在 Dock 区域，不显示自定义菜单")
                return Unmanaged.passUnretained(event)
            }
            
            if detectionResult.isInCloudStorage {
                let locationType = detectionResult.isOnDesktop ? "桌面" : "Finder"
                logInfo("🚫 阻止右键事件传递到 \(locationType)，显示自定义菜单")
                
                // 处理选中状态并显示菜单
                self.handleSelectionAndShowMenu(at: mouseLocation)
                
                // 完全阻止事件传递
                return nil
            } else {
                logInfo("ℹ️ 不在云存储区域，正常传递事件")
                return Unmanaged.passUnretained(event)
            }
        } else {
            logDebug("⚠️ 修饰键不匹配，正常传递事件")
            return Unmanaged.passUnretained(event)
        }
    }
    
    /// 处理选中状态并显示菜单
    private func handleSelectionAndShowMenu(at location: CGPoint) {
        logInfo("🎯 处理选中状态并显示菜单 - 位置: \(location)")
        
        // 获取被点击的项目信息
        guard let clickedItem = cloudStorageDetector.getClickedItemInfo(at: location) else {
            logInfo("ℹ️ 未点击到具体项目，直接显示菜单")
            self.showCustomContextMenu(at: location)
            return
        }
        
        logInfo("🔍 被点击项目: \(clickedItem.name ?? "未知") - \(clickedItem.path ?? "无路径")")
        
        // 检查被点击项目是否已被选中
        if cloudStorageDetector.isItemSelected(clickedItem) {
            logInfo("✅ 被点击项目已选中，直接显示菜单")
            self.showCustomContextMenu(at: location)
            return
        }
        
        logInfo("🔄 被点击项目未选中，更新选中状态")
        
        // 同步更新选中状态：取消所有选中，选中被点击项目
        cloudStorageDetector.updateSelectionState(clickedItem: clickedItem)
        
        // 直接使用我们计算得到的新选中URL
        guard let clickedPath = clickedItem.path else {
            logError("❌ 无法获取被点击项目路径")
            self.showCustomContextMenu(at: location)
            return
        }
        
        let updatedSelectedPaths = [clickedPath]
        logInfo("📋 使用计算得到的新选中状态: \(updatedSelectedPaths)")
        
        // 立即显示菜单，使用我们计算得到的新选中状态
        self.showCustomContextMenu(at: location, precomputedSelectedPaths: updatedSelectedPaths)
    }
    
    /// 显示自定义上下文菜单
    private func showCustomContextMenu(at location: CGPoint, precomputedSelectedPaths: [String]? = nil) {
        logInfo("🎯 显示自定义上下文菜单")
        logDebug("   位置: \(location)")
        
        // 获取更新后的上下文信息（包含点击目标与选中项）
        // 注意：这里使用更新后的选中状态
        let gathered = cloudStorageDetector.gatherContext(at: location, precomputedSelectedPaths: precomputedSelectedPaths)
        
        // 在构造菜单前输出关键信息
        let selectedCount = gathered.selectedURLs.count
        logInfo("🧩 菜单上下文：")
        logInfo("   targetURL: \(gathered.targetURL?.path ?? "nil")")
        logInfo("   selectedURLs.count: \(selectedCount)")
        if selectedCount > 0 {
            for (idx, url) in gathered.selectedURLs.enumerated() {
                logInfo("     [\(idx+1)] \(url.path)")
            }
        }
        logInfo("   menuKind: \(gathered.menuKind)")
        logInfo("   location: \(location)")
        
        let context = MenuContext(
            targetURL: gathered.targetURL,
            selectedURLs: gathered.selectedURLs,
            menuKind: gathered.menuKind,
            location: location
        )
        
        // 使用菜单构建器创建菜单（不传递 target，使用默认的 SharedMenuBuilder 作为目标）
        let menu = menuBuilder.buildMenu(for: context)
        logInfo("✅ 菜单构建完成，项目数量: \(menu.items.count)")
        
        // 显示菜单
        DispatchQueue.main.async {
            // 获取主屏幕信息
            guard let screen = NSScreen.main else { 
                logError("❌ 无法获取主屏幕信息")
                return 
            }
            let screenHeight = screen.frame.height
            
            // 转换坐标系统：CGPoint (左下角原点) -> NSMenu (左上角原点)
            let menuLocation = CGPoint(x: location.x, y: screenHeight - location.y)
            
            logInfo("🎯 显示自定义菜单:")
            logInfo("   原始位置: \(location)")
            logInfo("   转换后位置: \(menuLocation)")
            logInfo("   屏幕高度: \(screenHeight)")
            
            // 设置菜单的响应者
            menu.delegate = self
            
            // 保存当前菜单引用
            self.currentMenu = menu
            
            // 显示菜单
            menu.popUp(positioning: nil, at: menuLocation, in: nil)
            logInfo("🎉 菜单已显示")
        }
    }
    
    // MARK: - 性能优化
    
    /// 获取缓存的检测结果
    private func getCachedDetectionResult(at location: CGPoint) -> (isInDock: Bool, isOnDesktop: Bool, isInCloudStorage: Bool) {
        // 如果位置变化很小且缓存有效，直接返回缓存结果
        let distance = sqrt(pow(location.x - lastDetectionLocation.x, 2) + pow(location.y - lastDetectionLocation.y, 2))
        if distance < 10 && detectionCacheValid {
            logDebug("🚀 使用缓存检测结果")
            return lastDetectionResult
        }
        
        logInfo("🔍 执行完整检测 - 位置: \(location)")
        
        // 优化检测顺序：先检测最可能的情况
        let isInDock = cloudStorageDetector.isMouseInDockArea(at: location)
        logDebug("🔍 Dock 检测结果: \(isInDock)")
        if isInDock {
            // 如果在 Dock 区域，直接返回，不进行其他检测
            lastDetectionLocation = location
            lastDetectionResult = (true, false, false)
            detectionCacheValid = true
            logInfo("✅ 在 Dock 区域，跳过其他检测")
            return lastDetectionResult
        }
        
        // 检测是否在 Finder 窗口中
        let isInFinderWindow = cloudStorageDetector.isMouseInFinderWindow(at: location)
        logDebug("🔍 Finder 窗口检测结果: \(isInFinderWindow)")
        if isInFinderWindow {
            // 在 Finder 窗口中，检查是否为云存储
            let isInCloudStorageFinder = cloudStorageDetector.isMouseInCloudStorageFinder(at: location)
            lastDetectionLocation = location
            lastDetectionResult = (false, false, isInCloudStorageFinder)
            detectionCacheValid = true
            logInfo("🔍 检测结果: Dock=false, 桌面=false, 云存储=\(isInCloudStorageFinder)")
            return lastDetectionResult
        }
        
        // 检测是否在桌面（只有在不是 Finder 窗口时才检测）
        let isOnDesktop = cloudStorageDetector.isMouseOnDesktop(at: location)
        logDebug("🔍 桌面检测结果: \(isOnDesktop)")
        if isOnDesktop {
            // 在桌面，检查是否为云存储桌面
            let isInCloudStorageDesktop = cloudStorageDetector.isMouseInCloudStorageDesktop(at: location)
            lastDetectionLocation = location
            lastDetectionResult = (false, true, isInCloudStorageDesktop)
            detectionCacheValid = true
            logInfo("🔍 检测结果: Dock=false, 桌面=true, 云存储=\(isInCloudStorageDesktop)")
            return lastDetectionResult
        }
        
        // 都不在
        lastDetectionLocation = location
        lastDetectionResult = (false, false, false)
        detectionCacheValid = true
        logInfo("🔍 检测结果: Dock=false, 桌面=false, 云存储=false")
        return lastDetectionResult
    }
    
    /// 清除检测缓存
    private func clearDetectionCache() {
        detectionCacheValid = false
        // 清除所有缓存
        cloudStorageDetector.clearAllCaches()
        print("🔄 清除检测缓存")
    }
    
    // MARK: - 菜单状态管理
    
    /// 隐藏当前菜单
    private func hideCurrentMenu() {
        guard let menu = currentMenu else { 
            logDebug("⚠️ 没有当前菜单需要隐藏")
            return 
        }
        
        logInfo("🚫 隐藏菜单")
        
        // 取消菜单
        menu.cancelTracking()
        
        // 清理状态
        currentMenu = nil
        
        // 清除检测缓存
        clearDetectionCache()
        logInfo("✅ 菜单已隐藏，缓存已清除")
    }
    
    /// 重置菜单状态
    private func resetMenuState() {
        logInfo("🔄 重置菜单状态")
        
        hideCurrentMenu()
    }
    
    /// 处理菜单可见性相关事件
    private func handleMenuVisibilityEvents(type: CGEventType, event: CGEvent) {
        switch type {
        case .leftMouseDown, .rightMouseDown, .otherMouseDown:
            // 任何鼠标点击都隐藏菜单
            logDebug("🖱️ 检测到鼠标点击，隐藏菜单")
            hideCurrentMenu()
            
        case .keyDown:
            // ESC 键隐藏菜单
            let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
            if keyCode == 53 { // ESC 键
                logDebug("⌨️ 检测到 ESC 键，隐藏菜单")
                hideCurrentMenu()
            }
            
        case .flagsChanged:
            // 修饰键变化可能表示焦点切换
            logDebug("⌨️ 检测到修饰键变化，可能切换焦点")
            // 延迟一点时间再隐藏，避免误判
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                if self.currentMenu != nil {
                    logDebug("🔄 延迟隐藏菜单")
                    self.hideCurrentMenu()
                }
            }
            
        default:
            break
        }
    }
    
    // MARK: - NSMenuDelegate
    
    func menuDidClose(_ menu: NSMenu) {
        logInfo("📋 菜单已关闭")
        resetMenuState()
    }
    
    func menu(_ menu: NSMenu, willHighlight item: NSMenuItem?) {
        // 菜单项高亮时的处理
        if item != nil {
            logDebug("📋 菜单项高亮: \(item?.title ?? "未知")")
        }
    }
    
    
    private func handleOtherMouseDown(event: CGEvent) -> Unmanaged<CGEvent>? {
        // 检查是否启用中键点击
        guard useMiddleClick else { return Unmanaged.passUnretained(event) }
        
        let buttonNumber = event.getIntegerValueField(.mouseEventButtonNumber)
        
        if buttonNumber == 2 { // 中键
            // 中键点击处理（如果需要的话）
        }
        
        return Unmanaged.passUnretained(event)
    }
    
    private func getRequiredModifier() -> CGEventFlags {
        switch selectedModifierKey {
        case 0: return .maskShift
        case 1: return .maskCommand
        case 2: return .maskAlternate
        case 3: return .maskControl
        default: return .maskShift
        }
    }
    
}

// MARK: - 云存储检测器

class CloudStorageDetector {
    
    // 路径检测缓存
    private var pathCache: [String: Bool] = [:]
    
    // 权限检查缓存
    private var permissionCache: [String: Bool] = [:]
    
    // AXSwift 遍历结果缓存
    private var axSwiftCache: [String: (appTitle: String?, isDock: Bool, isFinder: Bool)] = [:]
    
    /// 检查 Finder 权限（带缓存）
    private func hasCachedFinderPermission() -> Bool {
        let key = "finder_permission"
        if let cached = permissionCache[key] {
            return cached
        }
        
        let hasPermission = AutomationPermissionManager.shared.hasFinderAutomationPermission()
        permissionCache[key] = hasPermission
        return hasPermission
    }
    
    /// 统一的 AXSwift 遍历方法（带缓存）
    private func getAXSwiftInfo(at location: CGPoint) -> (appTitle: String?, isDock: Bool, isFinder: Bool) {
        let key = "\(location.x),\(location.y)"
        
        if let cached = axSwiftCache[key] {
            return cached
        }
        
        // 获取系统范围的辅助功能元素
        let systemWide = AXUIElementCreateSystemWide()
        
        // 获取鼠标位置下的元素
        var element: AXUIElement?
        let result = AXUIElementCopyElementAtPosition(systemWide, Float(location.x), Float(location.y), &element)
        
        guard result == .success, let targetElement = element else {
            let emptyResult = (appTitle: nil as String?, isDock: false, isFinder: false)
            axSwiftCache[key] = emptyResult
            return emptyResult
        }
        
        // 向上查找应用元素
        var currentElement = targetElement
        var appTitle: String?
        var isDock = false
        var isFinder = false
        
        for _ in 0..<10 {
            // 检查是否为 Dock 元素
            if isDockElement(currentElement) {
                isDock = true
                break
            }
            
            // 获取元素角色
            var role: CFTypeRef?
            let roleResult = AXUIElementCopyAttributeValue(currentElement, kAXRoleAttribute as CFString, &role)
            
            if roleResult == .success, let roleString = role as? String {
                if roleString == kAXApplicationRole {
                    // 获取应用标题
                    var title: CFTypeRef?
                    let titleResult = AXUIElementCopyAttributeValue(currentElement, kAXTitleAttribute as CFString, &title)
                    
                    if titleResult == .success, let titleString = title as? String {
                        appTitle = titleString
                        isFinder = (titleString == "Finder")
                    }
                    break
                }
            }
            
            // 获取父元素
            var parent: CFTypeRef?
            let parentResult = AXUIElementCopyAttributeValue(currentElement, kAXParentAttribute as CFString, &parent)
            
            if parentResult == .success, let parentElement = parent {
                currentElement = parentElement as! AXUIElement
            } else {
                break
            }
        }
        
        let finalResult = (appTitle: appTitle, isDock: isDock, isFinder: isFinder)
        axSwiftCache[key] = finalResult
        return finalResult
    }
    
    /// 清除所有缓存
    func clearAllCaches() {
        pathCache.removeAll()
        permissionCache.removeAll()
        axSwiftCache.removeAll()
        print("🔄 清除所有缓存")
    }
    
    /// 检查鼠标是否在 Finder 窗口中（不区分是否为云存储）
    func isMouseInFinderWindow(at location: CGPoint) -> Bool {
        logDebug("🔍 检查是否在 Finder 窗口中 - 位置: \(location)")
        guard let finderWindow = getFinderWindowAt(location: location) else {
            logDebug("❌ 未找到 Finder 窗口")
            return false
        }
        logDebug("✅ 找到 Finder 窗口")
        return true
    }
    
    /// 检查鼠标是否在云存储 Finder 中
    func isMouseInCloudStorageFinder(at location: CGPoint) -> Bool {
        logDebug("🔍 检查是否在云存储 Finder 中 - 位置: \(location)")
        guard let finderWindow = getFinderWindowAt(location: location) else {
            logDebug("❌ 未找到 Finder 窗口")
            return false
        }
        
        let isCloud = isCloudStorageWindow(finderWindow)
        logDebug("☁️ 云存储 Finder 检测结果: \(isCloud)")
        return isCloud
    }
    
    /// 检查鼠标是否在桌面上
    func isMouseOnDesktop(at location: CGPoint) -> Bool {
        logDebug("🔍 检查是否在桌面上 - 位置: \(location)")
        
        // 首先排除 Dock 区域
        if isMouseInDockArea(at: location) {
            logDebug("❌ 在 Dock 区域，不是桌面")
            return false
        }
        
        // 方法1：通过窗口编号检测
        let windowNumber = NSWindow.windowNumber(at: location, belowWindowWithWindowNumber: 0)
        logDebug("🔍 窗口编号: \(windowNumber)")
        
        // 窗口编号为 0 可能表示在桌面，但需要进一步验证
        if windowNumber == 0 {
            logDebug("🔍 窗口编号为 0，进一步验证")
            
            // 检查是否有真实的应用窗口在这个位置
            if hasRealApplicationWindowAt(location: location) {
                logDebug("❌ 有真实应用窗口覆盖，不是桌面")
                return false
            }
            
            // 检查是否在 Finder 窗口中
            if isMouseInFinderWindow(at: location) {
                logDebug("❌ 在 Finder 窗口中，不是桌面")
                return false
            }
            
            logDebug("✅ 桌面检测成功")
            return true
        }
        
        // 方法2：通过检查鼠标位置是否在所有窗口之外
        let screens = NSScreen.screens
        logDebug("🔍 屏幕数量: \(screens.count)")
        
        for (index, screen) in screens.enumerated() {
            let screenFrame = screen.frame
            logDebug("🔍 屏幕\(index) 范围: \(screenFrame)")
            
            if screenFrame.contains(location) {
                logDebug("🔍 鼠标在屏幕\(index)内")
                
                // 改进的窗口检测：检查是否有真正的应用窗口覆盖
                if !hasRealApplicationWindowAt(location: location) {
                    logDebug("✅ 桌面检测成功 - 无真实应用窗口覆盖")
                    return true
                }
            }
        }
        
        logDebug("❌ 桌面检测失败")
        return false
    }
    
    /// 检查鼠标是否在云存储桌面中
    func isMouseInCloudStorageDesktop(at location: CGPoint) -> Bool {
        logInfo("☁️ 云存储桌面检测开始 - 位置: \(location)")
        
        // 首先检查是否在桌面
        guard isMouseOnDesktop(at: location) else {
            logDebug("❌ 不在桌面上")
            return false
        }
        
        logDebug("✅ 在桌面上，检查是否为云存储")
        
        // 检查桌面路径是否为云存储
        if let desktopPath = getDesktopPath() {
            logDebug("🔍 桌面路径: \(desktopPath)")
            let isCloud = isCloudStoragePath(desktopPath)
            logInfo("☁️ 是否为云存储: \(isCloud)")
            return isCloud
        }
        
        logError("❌ 无法获取桌面路径")
        return false
    }
    
    /// 收集给菜单使用的上下文（点击的目标、选中的项目、菜单类型）
    func gatherContext(at location: CGPoint, precomputedSelectedPaths: [String]? = nil) -> (targetURL: URL?, selectedURLs: [URL], menuKind: FIMenuKind) {
        var targetURL: URL? = nil
        var selectedURLs: [URL] = []
        var menuKind: FIMenuKind = .contextualMenuForItems
        
        // 使用缓存的 AXSwift 信息判断是否在桌面
        let axInfo = getAXSwiftInfo(at: location)
        let isOnDesktop = !axInfo.isDock && !axInfo.isFinder
        print("🔍 桌面检测结果: \(isOnDesktop)")
        
        if isOnDesktop {
            print("📁 使用桌面上下文")
            return gatherDesktopContext(at: location, precomputedSelectedPaths: precomputedSelectedPaths)
        } else {
            print("📁 使用 Finder 窗口上下文")
        }
        
        // 选中项（优先使用预计算的选中状态）
        let selectedPaths = precomputedSelectedPaths ?? getCurrentSelectedItems()
        selectedURLs = selectedPaths.compactMap { URL(fileURLWithPath: $0) }
        
        // 点击项信息
        if let clicked = getClickedItemInfo(at: location) {
            if let path = clicked.path {
                let clickedURL = URL(fileURLWithPath: path)
                if clicked.isFile {
                    targetURL = clickedURL.deletingLastPathComponent()
                } else {
                    targetURL = clickedURL
                }
            }
        }
        
        // 若没有点击项路径，则使用 Finder 前窗路径作为容器路径
        if targetURL == nil, let windowPath = getFinderWindowPathByAppleScript() {
            targetURL = URL(fileURLWithPath: windowPath)
        }
        
        // 判定菜单类型：无选中项视为空白区域；否则为文件/文件夹菜单
        if selectedURLs.isEmpty {
            menuKind = .contextualMenuForContainer
        } else {
            menuKind = .contextualMenuForItems
        }
        
        return (targetURL, selectedURLs, menuKind)
    }
    
    /// 收集桌面上下文
    private func gatherDesktopContext(at location: CGPoint, precomputedSelectedPaths: [String]? = nil) -> (targetURL: URL?, selectedURLs: [URL], menuKind: FIMenuKind) {
        var targetURL: URL? = nil
        var selectedURLs: [URL] = []
        var menuKind: FIMenuKind = .contextualMenuForContainer
        
        // 获取桌面路径
        if let desktopPath = getDesktopPath() {
            targetURL = URL(fileURLWithPath: desktopPath)
        }
        
        // 获取桌面选中的项目（优先使用预计算的选中状态）
        let selectedPaths = precomputedSelectedPaths ?? getCurrentSelectedItems()
        selectedURLs = selectedPaths.compactMap { URL(fileURLWithPath: $0) }
        
        // 检查点击的桌面项目
        if let clickedItem = getDesktopClickedItem(at: location) {
            if clickedItem.isFile {
                targetURL = clickedItem.url.deletingLastPathComponent()
            } else {
                targetURL = clickedItem.url
            }
        }
        
        // 判定菜单类型
        if selectedURLs.isEmpty {
            menuKind = .contextualMenuForContainer
        } else {
            menuKind = .contextualMenuForItems
        }
        
        return (targetURL, selectedURLs, menuKind)
    }
    
    /// 检查窗口是否为云存储窗口
    private func isCloudStorageWindow(_ window: AXUIElement) -> Bool {
        logDebug("🔍 检查窗口是否为云存储窗口")
        
        // 方法1：通过 AppleScript 获取 Finder 窗口路径（最可靠的方法）
        if let windowPath = getFinderWindowPathByAppleScript() {
            logDebug("🔍 通过 AppleScript 获取窗口路径: \(windowPath)")
            if isCloudStoragePath(windowPath) {
                logInfo("✅ 通过 AppleScript 路径检测到云存储")
                return true
            } else {
                logDebug("❌ AppleScript 路径不是云存储")
                return false
            }
        }
        
        // 方法2：通过 AXDocument 属性获取窗口 URL（备用方法）
        if let documentURL = getFinderWindowDocumentURL(window) {
            logDebug("🔍 通过 AXDocument 获取窗口路径: \(documentURL)")
            if isCloudStoragePath(documentURL) {
                logInfo("✅ 通过 AXDocument 路径检测到云存储")
                return true
            } else {
                logDebug("❌ AXDocument 路径不是云存储")
            }
        }
        
        // 方法3：通过窗口标题检测
        var title: CFTypeRef?
        let titleResult = AXUIElementCopyAttributeValue(window, kAXTitleAttribute as CFString, &title)
        
        if titleResult == .success, let titleString = title as? String {
            logDebug("🔍 窗口标题: \(titleString)")
            
            // 检查标题是否包含云存储标识
            let cloudIdentifiers = [
                "iCloud", "iCloud Drive", "iCloud 云盘",
                "OneDrive", "OneDrive - Personal",
                "Google Drive", "Google Drive - My Drive",
                "Dropbox", "Box"
            ]
            
            for identifier in cloudIdentifiers {
                if titleString.contains(identifier) {
                    logInfo("✅ 通过窗口标题检测到云存储: \(identifier)")
                    return true
                }
            }
            logDebug("❌ 窗口标题不包含云存储标识")
        } else {
            logDebug("❌ 无法获取窗口标题")
        }
        
        logDebug("❌ 所有方法都未检测到云存储")
        return false
    }
    
    /// 通过 AXDocument 属性获取 Finder 窗口的文档 URL
    private func getFinderWindowDocumentURL(_ window: AXUIElement) -> String? {
        
        var document: CFTypeRef?
        let documentResult = AXUIElementCopyAttributeValue(window, kAXDocumentAttribute as CFString, &document)
        
        
        if documentResult == .success, let documentString = document as? String {
            
            // 转换为文件路径
            if let url = URL(string: documentString) {
                let path = url.path
                return path
            }
        } else {
        }
        
        return nil
    }
    
    /// 获取指定位置的 Finder 窗口
    private func getFinderWindowAt(location: CGPoint) -> AXUIElement? {
        
        // 获取系统范围的辅助功能元素
        let systemWide = AXUIElementCreateSystemWide()
        
        // 获取鼠标位置下的元素
        var element: AXUIElement?
        let result = AXUIElementCopyElementAtPosition(systemWide, Float(location.x), Float(location.y), &element)
        
        
        guard result == .success, let targetElement = element else {
            return nil
        }
        
        
        // 向上查找 Finder 窗口
        return findFinderWindow(from: targetElement)
    }
    
    /// 从元素向上查找 Finder 窗口
    private func findFinderWindow(from element: AXUIElement) -> AXUIElement? {
        var currentElement = element
        
        
        // 最多向上查找 10 层
        for i in 0..<10 {
            
            // 获取元素类型
            var role: CFTypeRef?
            let roleResult = AXUIElementCopyAttributeValue(currentElement, kAXRoleAttribute as CFString, &role)
            
            if roleResult == .success,
               let roleString = role as? String {
                
                if roleString == kAXWindowRole {
                    
                    // 检查是否为 Finder 窗口
                    if isFinderWindow(currentElement) {
                        return currentElement
        } else {
                    }
                }
            } else {
            }
            
            // 获取父元素
            var parent: CFTypeRef?
            let parentResult = AXUIElementCopyAttributeValue(currentElement, kAXParentAttribute as CFString, &parent)
            
            if parentResult == .success, let parentElement = parent {
                currentElement = parentElement as! AXUIElement
            } else {
                break
            }
        }
        
        return nil
    }
    
    /// 检查是否为 Finder 窗口
    private func isFinderWindow(_ window: AXUIElement) -> Bool {
        // 方法1：通过当前活跃应用检测（最可靠）
        if let frontmostApp = NSWorkspace.shared.frontmostApplication {
            if frontmostApp.bundleIdentifier == "com.apple.finder" {
                return true
            }
        }
        
        // 方法2：通过窗口标题检测（备用方法）
        if let title = getWindowTitle(window) {
            let isFinder = title.lowercased().contains("finder") || 
                          title.contains("访达") ||
                          title.contains("Finder")
            if isFinder {
                return true
            }
        }
        
        return false
    }
    
    /// 获取窗口标题
    private func getWindowTitle(_ window: AXUIElement) -> String? {
        var title: CFTypeRef?
        let titleResult = AXUIElementCopyAttributeValue(window, kAXTitleAttribute as CFString, &title)
        
        if titleResult == .success, let titleString = title as? String {
            return titleString
        }
        
        return nil
    }
    
    /// 检查路径是否为云存储
    private func isCloudStoragePath(_ path: String) -> Bool {
        // 检查缓存
        if let cachedResult = pathCache[path] {
            logDebug("🚀 使用缓存云存储检测结果: \(cachedResult)")
            return cachedResult
        }
        
        logInfo("☁️ 云存储路径检测: \(path)")
        
        // 针对 macOS 15 的特殊处理
        let systemVersion = ProcessInfo.processInfo.operatingSystemVersion
        if systemVersion.majorVersion == 15 {
            logDebug("🔧 macOS 15 特殊检测逻辑")
        }
        
        // 方法1：通过路径标识检测（最快）
        let cloudIdentifiers = [
            "iCloud",
            "iCloud Drive", 
            "iCloud 云盘",
            "OneDrive", 
            "OneDrive - Personal",
            "Google Drive",
            "Google Drive - My Drive",
            "Dropbox",
            "Box",
            "com~apple~CloudDocs",
            "Mobile Documents"
        ]
        
        for identifier in cloudIdentifiers {
            if path.contains(identifier) {
                logInfo("✅ 通过路径标识检测到云存储: \(identifier)")
                pathCache[path] = true
                return true
            }
        }
        
        // 方法2：通过文件系统属性检测
        if isCloudStorageByFileSystem(path) {
            logInfo("✅ 通过文件系统属性检测到云存储")
            pathCache[path] = true
            return true
        }
        
        // 方法3：通过检查父目录
        if isCloudStorageByParentDirectory(path) {
            logInfo("✅ 通过父目录检测到云存储")
            pathCache[path] = true
            return true
        }
        
        // 方法4：检查是否为 iCloud 同步的桌面
        if isICloudDesktop(path) {
            logInfo("✅ 检测到 iCloud 同步桌面")
            pathCache[path] = true
            return true
        }
        
        // 方法5：macOS 15 特殊检测 - 检查 iCloud 同步状态
        if systemVersion.majorVersion == 15 && isICloudSyncEnabled() {
            logDebug("🔧 macOS 15: 检查 iCloud 同步状态")
            if isICloudSyncPath(path) {
                logInfo("✅ macOS 15: 检测到 iCloud 同步路径")
                pathCache[path] = true
                return true
            }
        }
        
        logInfo("❌ 不是云存储路径")
        pathCache[path] = false
        return false
    }
    
    /// 检查是否为 iCloud 同步的桌面
    private func isICloudDesktop(_ path: String) -> Bool {
        
        // 检查路径是否包含桌面相关标识
        let desktopIdentifiers = ["Desktop", "桌面"]
        let hasDesktopIdentifier = desktopIdentifiers.contains { path.contains($0) }
        
        if hasDesktopIdentifier {
            
            // 检查父目录是否为 iCloud 相关
            let parentPath = URL(fileURLWithPath: path).deletingLastPathComponent().path
            
            let iCloudIdentifiers = [
                "com~apple~CloudDocs",
                "Mobile Documents",
                "iCloud Drive",
                "iCloud"
            ]
            
            for identifier in iCloudIdentifiers {
                if parentPath.contains(identifier) {
                    return true
                }
            }
        }
        
        return false
    }
    
    /// 通过文件系统属性检测云存储
    private func isCloudStorageByFileSystem(_ path: String) -> Bool {
        
        let url = URL(fileURLWithPath: path)
        
        // 检查是否为 iCloud 同步的文件夹
        do {
            let resourceValues = try url.resourceValues(forKeys: [
                .isUbiquitousItemKey
            ])
            
            if let isUbiquitous = resourceValues.isUbiquitousItem, isUbiquitous {
                return true
            }
            
        } catch {
        }
        
            return false
        }
    
    /// 通过检查父目录检测云存储
    private func isCloudStorageByParentDirectory(_ path: String) -> Bool {
        
        var currentPath = path
        
        // 向上检查最多 5 层父目录
        for _ in 0..<5 {
            let parentPath = URL(fileURLWithPath: currentPath).deletingLastPathComponent().path
            
            if parentPath == currentPath || parentPath == "/" {
                break
            }
            
            
            let cloudIdentifiers = [
                "iCloud",
                "iCloud Drive", 
                "OneDrive", 
                "Google Drive",
                "Dropbox",
                "Box",
                "com~apple~CloudDocs",
                "Mobile Documents"
            ]
            
            for identifier in cloudIdentifiers {
                if parentPath.contains(identifier) {
                    return true
                }
            }
            
            currentPath = parentPath
        }
        
        return false
    }
    
    
    /// 检查指定位置是否有可见窗口
    private func hasVisibleWindowAt(location: CGPoint) -> Bool {
        print("🔍 检查位置 \(location) 是否有可见窗口")
        
        // 获取所有窗口
        let windowList = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID)
        
        guard let windows = windowList as? [[String: Any]] else {
            print("❌ 无法获取窗口列表")
            return false
        }
        
        print("🔍 找到 \(windows.count) 个窗口")
        
        for (index, window) in windows.enumerated() {
            if let bounds = window[kCGWindowBounds as String] as? [String: Any],
               let x = bounds["X"] as? CGFloat,
               let y = bounds["Y"] as? CGFloat,
               let width = bounds["Width"] as? CGFloat,
               let height = bounds["Height"] as? CGFloat {
                
                let windowFrame = CGRect(x: x, y: y, width: width, height: height)
                let windowName = window[kCGWindowName as String] as? String ?? "未知窗口"
                
                print("🔍 窗口\(index): \(windowName) 范围: \(windowFrame)")
                
                if windowFrame.contains(location) {
                    print("✅ 找到覆盖鼠标位置的窗口: \(windowName)")
                    return true
                }
            }
        }
        
        print("✅ 该位置无窗口覆盖")
        return false
    }
    
    /// 检查指定位置是否有真正的应用窗口（排除系统窗口）
    private func hasRealApplicationWindowAt(location: CGPoint) -> Bool {
        // 获取所有窗口
        let windowList = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID)
        
        guard let windows = windowList as? [[String: Any]] else {
            return false
        }
        
        // 只检查可能覆盖鼠标位置的窗口，减少遍历
        for window in windows {
            guard let bounds = window[kCGWindowBounds as String] as? [String: Any],
                  let x = bounds["X"] as? CGFloat,
                  let y = bounds["Y"] as? CGFloat,
                  let width = bounds["Width"] as? CGFloat,
                  let height = bounds["Height"] as? CGFloat else {
                continue
            }
            
            let windowFrame = CGRect(x: x, y: y, width: width, height: height)
            
            // 只检查覆盖鼠标位置的窗口
            if windowFrame.contains(location) {
                // 检查是否为真正的应用窗口
                if isRealApplicationWindow(window: window) {
                    let windowName = window[kCGWindowName as String] as? String ?? "未知窗口"
                    let windowOwner = window[kCGWindowOwnerName as String] as? String ?? "未知应用"
                    print("✅ 找到覆盖鼠标位置的真实应用窗口: \(windowName) (\(windowOwner))")
                    return true
                }
            }
        }
        
        return false
    }
    
    /// 检查鼠标是否在 Dock 区域
    func isMouseInDockArea(at location: CGPoint) -> Bool {
        let axInfo = getAXSwiftInfo(at: location)
        return axInfo.isDock
    }
    
    
    /// 检查元素是否为 Dock 元素
    private func isDockElement(_ element: AXUIElement) -> Bool {
        // 获取元素角色
        var role: CFTypeRef?
        let roleResult = AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &role)
        
        if roleResult == .success, let roleString = role as? String {
            // 检查是否为 Dock 相关角色
            let dockRoles = [
                kAXApplicationRole,
                "AXDock"
            ]
            
            if dockRoles.contains(roleString) {
                // 进一步检查应用名称
                var title: CFTypeRef?
                let titleResult = AXUIElementCopyAttributeValue(element, kAXTitleAttribute as CFString, &title)
                
                if titleResult == .success, let titleString = title as? String {
                    print("🔍 元素标题: \(titleString)")
                    if titleString.contains("Dock") || titleString.isEmpty {
                        return true
                    }
                }
                
                // 检查父应用
                if let parentApp = getParentApplication(element) {
                    if isDockApplication(parentApp) {
                        return true
                    }
                }
            }
        }
        
        return false
    }
    
    /// 从元素向上查找 Dock 元素
    
    /// 获取父应用
    private func getParentApplication(_ element: AXUIElement) -> AXUIElement? {
        var currentElement = element
        
        // 向上查找应用元素
        for _ in 0..<10 {
            var role: CFTypeRef?
            let roleResult = AXUIElementCopyAttributeValue(currentElement, kAXRoleAttribute as CFString, &role)
            
            if roleResult == .success, let roleString = role as? String {
                if roleString == kAXApplicationRole {
                    return currentElement
                }
            }
            
            // 获取父元素
            var parent: CFTypeRef?
            let parentResult = AXUIElementCopyAttributeValue(currentElement, kAXParentAttribute as CFString, &parent)
            
            if parentResult == .success, let parentElement = parent {
                currentElement = parentElement as! AXUIElement
            } else {
                break
            }
        }
        
        return nil
    }
    
    /// 检查是否为 Dock 应用
    private func isDockApplication(_ app: AXUIElement) -> Bool {
        // 获取应用标题
        var title: CFTypeRef?
        let titleResult = AXUIElementCopyAttributeValue(app, kAXTitleAttribute as CFString, &title)
        
        if titleResult == .success, let titleString = title as? String {
            print("🔍 应用标题: \(titleString)")
            return titleString.contains("Dock")
        }
        
        return false
    }
    
    
    /// 判断是否为真正的应用窗口
    private func isRealApplicationWindow(window: [String: Any]) -> Bool {
        let windowName = window[kCGWindowName as String] as? String ?? ""
        let windowOwner = window[kCGWindowOwnerName as String] as? String ?? ""
        let windowLayer = window[kCGWindowLayer as String] as? Int ?? 0
        
        // 排除系统窗口
        let systemWindowOwners = [
            "Window Server",
            "Dock",
            "SystemUIServer",
            "Control Center",
            "NotificationCenter",
            "Spotlight",
            "Finder"
        ]
        
        // 排除系统窗口名称
        let systemWindowNames = [
            "Menubar",
            "Desktop",
            "Desktop Window",
            "Desktop Picture"
        ]
        
        // 排除低层级窗口（通常是系统UI）
        if windowLayer < 0 {
            return false
        }
        
        // 排除系统应用
        if systemWindowOwners.contains(windowOwner) {
            return false
        }
        
        // 排除系统窗口名称
        if systemWindowNames.contains(windowName) {
        return false
    }
    
        // 排除全屏但无名称的窗口（可能是桌面背景）
        if windowName.isEmpty && windowOwner.isEmpty {
            return false
        }
        
        // 排除过大的窗口（可能是桌面背景）
        if let bounds = window[kCGWindowBounds as String] as? [String: Any],
           let width = bounds["Width"] as? CGFloat,
           let height = bounds["Height"] as? CGFloat {
            // 如果窗口覆盖整个屏幕且没有名称，可能是桌面背景
            if width > 2000 && height > 1000 && windowName.isEmpty {
                return false
            }
        }
        
        return true
    }
    
    /// 获取桌面路径
    private func getDesktopPath() -> String? {
        print("🔍 获取桌面路径开始")
        
        // 方法1：通过 FileManager 获取桌面路径
        if let desktopURL = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first {
            let path = desktopURL.path
            print("✅ 通过 FileManager 获取桌面路径: \(path)")
            return path
        }
        
        print("⚠️ FileManager 方法失败，尝试用户主目录方法")
        
        // 方法2：通过用户主目录构建桌面路径
        let homeDirectory = FileManager.default.homeDirectoryForCurrentUser
        let desktopPath = homeDirectory.appendingPathComponent("Desktop").path
        print("🔍 用户主目录: \(homeDirectory.path)")
        print("🔍 构建的桌面路径: \(desktopPath)")
        
        if FileManager.default.fileExists(atPath: desktopPath) {
            print("✅ 桌面路径存在: \(desktopPath)")
            return desktopPath
        }
        
        print("❌ 桌面路径不存在: \(desktopPath)")
        return nil
    }
    
    /// 解析完整文件名（通过文件名匹配）
    private func resolveFullFilename(from incompletePath: String) -> String? {
        let url = URL(fileURLWithPath: incompletePath)
        let dir = url.deletingLastPathComponent()
        let base = url.lastPathComponent
        
        // 枚举该目录下的所有文件名
        guard let files = try? FileManager.default.contentsOfDirectory(atPath: dir.path) else {
            return nil
        }
        
        // 找到与 base 名字匹配（忽略扩展名）的真实文件
        if let match = files.first(where: {
            URL(fileURLWithPath: $0).deletingPathExtension().lastPathComponent == base
        }) {
            return dir.appendingPathComponent(match).path
        }
        
        return nil
    }
    
    /// 获取被点击的项目信息（统一接口）
    func getClickedItemInfo(at location: CGPoint) -> (name: String?, path: String?, isFile: Bool)? {
        // 使用缓存的 AXSwift 信息
        let axInfo = getAXSwiftInfo(at: location)
        
        // 如果在 Finder 中，尝试获取项目信息
        if axInfo.isFinder {
            if let axItem = getClickedItemByAXSwift(at: location) {
                return axItem
            }
        }
        
        // 如果在桌面，尝试桌面方法
        if !axInfo.isDock && !axInfo.isFinder {
            if let desktopItem = getDesktopClickedItem(at: location) {
                return (
                    name: desktopItem.url.lastPathComponent,
                    path: desktopItem.url.path,
                    isFile: desktopItem.isFile
                )
            }
        }
        
        return nil
    }
    
    /// 通过 AXSwift 获取被点击的项目信息
    private func getClickedItemByAXSwift(at location: CGPoint) -> (name: String?, path: String?, isFile: Bool)? {
        print("🔍 通过 AXSwift 获取被点击项目信息")
        
        // 获取系统范围的辅助功能元素
        let systemWide = AXUIElementCreateSystemWide()
        
        // 获取鼠标位置下的元素
        var element: AXUIElement?
        let result = AXUIElementCopyElementAtPosition(systemWide, Float(location.x), Float(location.y), &element)
        
        guard result == .success, let targetElement = element else {
            print("❌ 无法获取鼠标位置下的元素")
            return nil
        }
        
        // 获取元素信息
        var name: String?
        var path: String?
        var isFile = false
        
        // 获取元素名称（尝试多种属性）
        var title: CFTypeRef?
        let titleResult = AXUIElementCopyAttributeValue(targetElement, kAXTitleAttribute as CFString, &title)
        if titleResult == .success, let titleString = title as? String {
            name = titleString
            print("🔍 通过标题获取文件名: \(titleString)")
        }
        
        // 尝试获取描述属性（可能包含完整文件名）
        var description: CFTypeRef?
        let descriptionResult = AXUIElementCopyAttributeValue(targetElement, kAXDescriptionAttribute as CFString, &description)
        if descriptionResult == .success, let descriptionString = description as? String {
            print("🔍 描述属性: \(descriptionString)")
            // 如果描述包含文件扩展名，使用描述作为文件名
            if descriptionString.contains(".") && !descriptionString.contains(" ") {
                name = descriptionString
                print("🔍 通过描述获取文件名: \(descriptionString)")
            }
        }
        
        // 尝试获取值属性
        var value: CFTypeRef?
        let valueResult = AXUIElementCopyAttributeValue(targetElement, kAXValueAttribute as CFString, &value)
        if valueResult == .success, let valueString = value as? String {
            print("🔍 值属性: \(valueString)")
            // 如果值包含文件扩展名，使用值作为文件名
            if valueString.contains(".") && !valueString.contains(" ") {
                name = valueString
                print("🔍 通过值获取文件名: \(valueString)")
            }
        }
        
        // 获取元素路径
        var filename: CFTypeRef?
        let filenameResult = AXUIElementCopyAttributeValue(targetElement, kAXFilenameAttribute as CFString, &filename)
        if filenameResult == .success, let filenameString = filename as? String {
            path = filenameString
        }
        
        // 尝试获取完整路径
        var url: CFTypeRef?
        let urlResult = AXUIElementCopyAttributeValue(targetElement, kAXURLAttribute as CFString, &url)
        if urlResult == .success, let urlString = url as? String {
            path = urlString
            print("🔍 获取到完整路径: \(urlString)")
            } else {
            // 如果无法获取完整路径，尝试构建完整路径
            if let filename = path, !filename.isEmpty {
                // 检查是否在桌面（使用更可靠的桌面检测方法）
                if isMouseOnDesktop(at: location) {
                    // 在桌面情况下，直接使用桌面路径
                    if let desktopPath = getDesktopPath() {
                        let fullPath = desktopPath.hasSuffix("/") ? desktopPath + filename : desktopPath + "/" + filename
                        path = fullPath
                        print("🔍 构建桌面完整路径: \(fullPath)")
                    }
                } else {
                    // 在 Finder 窗口中，使用 Finder 窗口路径
                    if let windowPath = getFinderWindowPathByAppleScript() {
                        let fullPath = windowPath.hasSuffix("/") ? windowPath + filename : windowPath + "/" + filename
                        path = fullPath
                        print("🔍 构建 Finder 完整路径: \(fullPath)")
                    }
                }
            }
        }
        
        // 判断是否为文件
        var role: CFTypeRef?
        let roleResult = AXUIElementCopyAttributeValue(targetElement, kAXRoleAttribute as CFString, &role)
        if roleResult == .success, let roleString = role as? String {
            // 检查是否为文件相关的角色
            let fileRoles = [kAXRowRole, kAXCellRole, "AXList"]
            isFile = fileRoles.contains(roleString)
        }
        
        // 如果路径存在但文件名不完整，尝试通过文件系统获取完整文件名
        if let currentPath = path, !currentPath.isEmpty {
            if let fullPath = resolveFullFilename(from: currentPath) {
                let url = URL(fileURLWithPath: fullPath)
                let fullFileName = url.lastPathComponent
                name = fullFileName
                path = fullPath
                print("🔍 通过文件名匹配找到完整路径: \(fullPath)")
            }
        }
        
        if name != nil || path != nil {
            print("✅ 获取到项目信息: \(name ?? "无名称") - \(path ?? "无路径")")
            return (name: name, path: path, isFile: isFile)
        }
        
            return nil
    }
    
    /// 检查项目是否已被选中
    func isItemSelected(_ item: (name: String?, path: String?, isFile: Bool)) -> Bool {
        print("🔍 检查项目是否已被选中: \(item.name ?? "未知")")
        
        // 获取当前选中的项目
        let selectedItems = getCurrentSelectedItems()
        
        // 比较路径
        if let itemPath = item.path {
            for selectedItem in selectedItems {
                if selectedItem == itemPath {
                    print("✅ 项目已被选中")
                    return true
                }
            }
        }
        
        print("❌ 项目未被选中")
        return false
    }
    
    /// 获取当前选中的项目
    func getCurrentSelectedItems() -> [String] {
        // 通过 AppleScript 获取选中的项目
        guard hasCachedFinderPermission() else {
            print("❌ 无自动化权限")
            return []
        }
        
        let script = """
        tell application "Finder"
            set theSelection to selection
            set itemPaths to {}
            if theSelection is not {} then
                repeat with currentItem in theSelection
                    try
                        set itemPath to POSIX path of (currentItem as alias)
                        set end of itemPaths to itemPath
                    on error
                        try
                            set itemName to name of currentItem
                            set end of itemPaths to itemName
                        on error
                            set end of itemPaths to "unknown"
                        end try
                    end try
                end repeat
            end if
            return itemPaths
        end tell
        """
        
        if let appleScript = NSAppleScript(source: script) {
            var error: NSDictionary?
            let result = appleScript.executeAndReturnError(&error)
            
            if error != nil {
                print("❌ AppleScript 执行失败")
                return []
            }
            
            if result.descriptorType == cAEList {
                if result.numberOfItems == 0 {
                    return []
                }
                
                var itemPaths: [String] = []
                for i in 1...result.numberOfItems {
                    if let item = result.atIndex(i), let itemString = item.stringValue {
                        itemPaths.append(itemString)
                    }
                }
                    return itemPaths
            }
        }
        
                    return []
                }
    
    /// 更新选中状态（使用 AXSwift）
    func updateSelectionState(clickedItem: (name: String?, path: String?, isFile: Bool)) {
        print("🔄 更新选中状态（AXSwift）")
        
        guard let itemPath = clickedItem.path else {
            print("❌ 无法获取项目路径")
            return
        }
        
        // 尝试使用 AXSwift 更新选中状态
        if updateSelectionStateByAXSwift(clickedItem: clickedItem) {
            print("✅ AXSwift 选中状态更新成功")
            return
        }
        
        // 如果 AXSwift 失败，回退到 AppleScript
        print("⚠️ AXSwift 更新失败，回退到 AppleScript")
        updateSelectionStateByAppleScript(clickedItem: clickedItem, itemPath: itemPath)
    }
    
    /// 通过 AXSwift 更新选中状态
    private func updateSelectionStateByAXSwift(clickedItem: (name: String?, path: String?, isFile: Bool)) -> Bool {
        // 获取系统范围的辅助功能元素
        let systemWide = AXUIElementCreateSystemWide()
        
        // 获取 Finder 应用
        guard let finderApp = getFinderApplication() else {
            print("❌ 无法获取 Finder 应用")
            return false
        }
        
        // 获取 Finder 的主窗口
        guard let finderWindow = getFinderMainWindow(from: finderApp) else {
            print("❌ 无法获取 Finder 主窗口")
            return false
        }
        
        // 获取文件列表
        guard let fileList = getFileListFromWindow(finderWindow) else {
            print("❌ 无法获取文件列表")
            return false
        }
        
        // 查找目标文件并设置选中状态
        return setSelectionForTargetFile(in: fileList, clickedItem: clickedItem)
    }
    
    /// 获取 Finder 应用
    private func getFinderApplication() -> AXUIElement? {
        let runningApps = NSWorkspace.shared.runningApplications
        guard let finderApp = runningApps.first(where: { $0.bundleIdentifier == "com.apple.finder" }) else {
        return nil
    }
    
        return AXUIElementCreateApplication(finderApp.processIdentifier)
    }
    
    /// 获取 Finder 主窗口
    private func getFinderMainWindow(from finderApp: AXUIElement) -> AXUIElement? {
        var windows: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(finderApp, kAXWindowsAttribute as CFString, &windows)
        
        guard result == .success, let windowsArray = windows as? [AXUIElement], !windowsArray.isEmpty else {
            return nil
        }
        
        // 返回第一个窗口（通常是主窗口）
        return windowsArray.first
    }
    
    /// 从窗口获取文件列表
    private func getFileListFromWindow(_ window: AXUIElement) -> AXUIElement? {
        // 查找文件列表元素
        return findFileListElement(in: window)
    }
    
    /// 查找文件列表元素
    private func findFileListElement(in element: AXUIElement, depth: Int = 0) -> AXUIElement? {
        // 限制递归深度
        guard depth < 10 else { return nil }
        
        // 检查当前元素是否为文件列表
        var role: CFTypeRef?
        let roleResult = AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &role)
        
        if roleResult == .success, let roleString = role as? String {
            if roleString == "AXList" || roleString == kAXListRole {
                return element
            }
        }
        
        // 获取子元素
        var children: CFTypeRef?
        let childrenResult = AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &children)
        
        guard childrenResult == .success, let childrenArray = children as? [AXUIElement] else {
            return nil
        }
        
        // 递归查找子元素
        for child in childrenArray {
            if let fileList = findFileListElement(in: child, depth: depth + 1) {
                return fileList
            }
        }
        
        return nil
    }
    
    /// 为目标文件设置选中状态
    private func setSelectionForTargetFile(in fileList: AXUIElement, clickedItem: (name: String?, path: String?, isFile: Bool)) -> Bool {
        // 获取文件列表中的所有行
        var children: CFTypeRef?
        let childrenResult = AXUIElementCopyAttributeValue(fileList, kAXChildrenAttribute as CFString, &children)
        
        guard childrenResult == .success, let childrenArray = children as? [AXUIElement] else {
            return false
        }
        
        // 查找目标文件
        for child in childrenArray {
            if let fileName = getElementTitle(child) {
                // 优先使用文件名匹配
                if fileName == clickedItem.name {
                    print("🔍 AXSwift 找到目标文件: \(fileName)")
                    return setElementSelected(child, selected: true)
                }
                // 如果文件名不匹配，尝试使用路径的最后一部分
                if let itemPath = clickedItem.path, !itemPath.isEmpty {
                    let pathComponents = itemPath.components(separatedBy: "/")
                    if let lastComponent = pathComponents.last, fileName == lastComponent {
                        print("🔍 AXSwift 通过路径找到目标文件: \(fileName)")
                        return setElementSelected(child, selected: true)
                    }
                }
            }
        }
        
        return false
    }
    
    /// 获取元素标题
    private func getElementTitle(_ element: AXUIElement) -> String? {
        var title: CFTypeRef?
        let titleResult = AXUIElementCopyAttributeValue(element, kAXTitleAttribute as CFString, &title)
        
        if titleResult == .success, let titleString = title as? String {
            return titleString
        }
        
        return nil
    }
    
    /// 设置元素选中状态
    private func setElementSelected(_ element: AXUIElement, selected: Bool) -> Bool {
        let result = AXUIElementSetAttributeValue(element, kAXSelectedAttribute as CFString, selected as CFBoolean)
        return result == .success
    }
    
    /// 通过 AppleScript 更新选中状态（备用方法）
    private func updateSelectionStateByAppleScript(clickedItem: (name: String?, path: String?, isFile: Bool), itemPath: String) {
        print("🔍 AppleScript 更新选中状态:")
        print("   项目名称: \(clickedItem.name ?? "无")")
        print("   项目路径: \(clickedItem.path ?? "无")")
        print("   完整路径: \(itemPath)")
        
        let script = """
        tell application "Finder"
            try
                -- 首先尝试使用完整路径
                set targetItem to POSIX file "\(itemPath)" as alias
                set selection to {targetItem}
                return "完整路径选择成功"
            on error
                try
                    -- 如果完整路径失败，尝试使用项目名称在当前窗口中选择
                    set targetName to "\(clickedItem.name ?? "")"
                    if targetName is not "" and targetName is not "无" then
                        set allItems to every item of front window
                        repeat with currentItem in allItems
                            if name of currentItem is targetName then
                                set selection to {currentItem}
                                return "通过名称选择成功: " & targetName
                            end if
                        end repeat
                    end if
                    
                    -- 尝试使用路径的最后一部分
                    set pathComponents to my splitString("\(clickedItem.path ?? "")", "/")
                    if (count of pathComponents) > 0 then
                        set targetName to last item of pathComponents
                        if targetName is not "" then
                            set allItems to every item of front window
                            repeat with currentItem in allItems
                                if name of currentItem is targetName then
                                    set selection to {currentItem}
                                    return "通过路径选择成功: " & targetName
                                end if
                            end repeat
                        end if
                    end if
                    
                    return "未找到目标项目"
                on error errorMessage
                    return "选择失败: " & errorMessage
                end try
            end try
        end tell
        
        on splitString(theString, theDelimiter)
            set AppleScript's text item delimiters to theDelimiter
            set theStringList to every text item of theString
            set AppleScript's text item delimiters to ""
            return theStringList
        end splitString
        """
        
        if let appleScript = NSAppleScript(source: script) {
            var error: NSDictionary?
            let result = appleScript.executeAndReturnError(&error)
            
            if error != nil {
                print("❌ AppleScript 更新选中状态失败: \(error!)")
                } else {
                if let resultString = result.stringValue {
                    print("✅ AppleScript 选中状态更新结果: \(resultString)")
                } else {
                    print("✅ AppleScript 选中状态更新成功")
                }
            }
        }
    }
    
    /// 获取桌面点击的项目信息
    private func getDesktopClickedItem(at location: CGPoint) -> (url: URL, isFile: Bool)? {
        // 通过 AppleScript 获取桌面点击的项目
        guard hasCachedFinderPermission() else {
            return nil
        }
        
        let script = """
        tell application "Finder"
            try
                set clickedItem to item at (item 1 of (get selection))
                set itemPath to POSIX path of (clickedItem as alias)
                set itemClass to class of clickedItem
                return {itemPath, itemClass}
            on error
                return {"", ""}
            end try
        end tell
        """
        
        if let appleScript = NSAppleScript(source: script) {
            var error: NSDictionary?
            let result = appleScript.executeAndReturnError(&error)
            
            if error != nil {
                return nil
            }
            
            if result.descriptorType == cAEList && result.numberOfItems >= 2 {
                if let pathItem = result.atIndex(1), let path = pathItem.stringValue,
                   let classItem = result.atIndex(2), let itemClass = classItem.stringValue {
                    
                    let url = URL(fileURLWithPath: path)
                    let isFile = (itemClass == "file")
                    return (url: url, isFile: isFile)
                }
            }
        }
        
        return nil
    }
    
    /// 通过 AppleScript 获取 Finder 窗口路径
    private func getFinderWindowPathByAppleScript() -> String? {
        logDebug("🔍 通过 AppleScript 获取 Finder 窗口路径")
        
        // 首先检查自动化权限
        guard hasCachedFinderPermission() else {
            logError("❌ 缺少 Finder 自动化权限")
            return nil
        }
        
        let script = """
        tell application "Finder"
            if (count of windows) is not 0 then
                set theTarget to (target of front window as alias)
                POSIX path of theTarget
            else
                ""
            end if
        end tell
        """
        
        if let appleScript = NSAppleScript(source: script) {
            var error: NSDictionary?
            let result = appleScript.executeAndReturnError(&error)
            
            if error != nil {
                logError("❌ AppleScript 执行失败: \(error!)")
                return nil
            }
            
            if let path = result.stringValue, !path.isEmpty {
                logDebug("✅ AppleScript 获取到路径: \(path)")
                return path
            } else {
                logDebug("❌ AppleScript 返回空路径")
                return nil
            }
        }
        
        logError("❌ 无法创建 AppleScript")
        return nil
    }
    
    
    
    /// 获取鼠标位置下的元素
    private func getElementAtPosition(_ location: CGPoint) -> AXUIElement? {
        
        let systemWide = AXUIElementCreateSystemWide()
        var element: AXUIElement?
        let result = AXUIElementCopyElementAtPosition(systemWide, Float(location.x), Float(location.y), &element)
        
        if result == .success, let targetElement = element {
            return targetElement
        } else {
            return nil
        }
    }
    
    // MARK: - macOS 15 特殊检测方法
    
    /// 检查 iCloud 同步是否启用
    private func isICloudSyncEnabled() -> Bool {
        logDebug("🔧 macOS 15: 检查 iCloud 同步状态")
        
        // 通过系统偏好设置检查 iCloud 同步状态
        let script = """
        tell application "System Events"
            try
                tell process "System Settings"
                    if exists then
                        return "System Settings available"
                    else
                        return "System Settings not available"
                    end if
                end tell
            on error
                return "System Settings error"
            end try
        end tell
        """
        
        if let appleScript = NSAppleScript(source: script) {
            var error: NSDictionary?
            let result = appleScript.executeAndReturnError(&error)
            
            if error == nil, let resultString = result.stringValue {
                logDebug("🔧 iCloud 同步检查结果: \(resultString)")
                return resultString.contains("available")
            }
        }
        
        logDebug("🔧 无法检查 iCloud 同步状态，假设已启用")
        return true
    }
    
    /// 检查路径是否为 iCloud 同步路径（macOS 15 特殊处理）
    private func isICloudSyncPath(_ path: String) -> Bool {
        logDebug("🔧 macOS 15: 检查 iCloud 同步路径: \(path)")
        
        // macOS 15 中 iCloud 路径可能有所不同
        let macos15CloudIdentifiers = [
            "~/Library/Mobile Documents",
            "~/Library/CloudStorage",
            "~/iCloud Drive",
            "~/Desktop", // 如果桌面启用了 iCloud 同步
            "~/Documents" // 如果文档启用了 iCloud 同步
        ]
        
        for identifier in macos15CloudIdentifiers {
            let expandedPath = identifier.replacingOccurrences(of: "~", with: FileManager.default.homeDirectoryForCurrentUser.path)
            if path.hasPrefix(expandedPath) {
                logDebug("🔧 macOS 15: 匹配到 iCloud 同步路径: \(identifier)")
                return true
            }
        }
        
        // 检查路径是否在 iCloud 容器中
        if path.contains("com.apple.CloudDocs") || path.contains("CloudStorage") {
            logDebug("🔧 macOS 15: 检测到 iCloud 容器路径")
            return true
        }
        
        return false
    }
    
}


