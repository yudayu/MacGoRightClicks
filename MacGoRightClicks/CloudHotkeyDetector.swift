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
        
    }
    
    // MARK: - 公共方法
    
    /// 开始监听热键
    func startMonitoring() {
        guard !isMonitoring else { return }
        
        // 检查辅助功能权限
        let hasPermission = AXSwift.checkIsProcessTrusted()
        guard hasPermission else { return }
        
        // 检查是否启用
        guard isEnabled else { return }
        
        // 创建事件监听
        setupEventTap()
        
        isMonitoring = true
    }
    
    /// 停止监听热键
    func stopMonitoring() {
        guard isMonitoring else { return }
        
        // 清理菜单状态
        resetMenuState()
        
        if let eventTap = eventTap {
            CFMachPortInvalidate(eventTap)
            self.eventTap = nil
        }
        
        if let runLoopSource = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
            self.runLoopSource = nil
        }
        
        isMonitoring = false
    }
    
    /// 刷新设置
    func refreshSettings() {
        loadSettings()
        if isMonitoring {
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
        print("🎯 事件回调触发 - 类型: \(type.rawValue), 位置: \(event.location)")
        
        // 检查是否有菜单显示，如果有则处理菜单隐藏逻辑
        if currentMenu != nil {
            handleMenuVisibilityEvents(type: type, event: event)
        }
        
        switch type {
        case .rightMouseDown:
            print("🎯 处理右键按下事件")
            return handleRightMouseDown(event: event)
        case .otherMouseDown:
            return handleOtherMouseDown(event: event)
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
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
        print("🖱️ 右键事件触发 - 位置: \(event.location)")
        print("🖱️ 事件时间戳: \(event.timestamp)")
        print("🖱️ 事件类型: \(event.type.rawValue)")
        
        // 检查是否启用修饰键+右键
        guard useModifierKey else { 
            print("⚠️ 修饰键功能未启用")
            return Unmanaged.passUnretained(event) 
        }
        print("✅ 修饰键功能已启用")
        
        // 检查修饰键状态
        let flags = event.flags
        let requiredModifier = getRequiredModifier()
        print("🔍 修饰键状态: \(flags.rawValue), 需要: \(requiredModifier.rawValue)")
        
        if flags.contains(requiredModifier) {
            print("✅ 修饰键匹配，开始检测位置")
            let mouseLocation = event.location
            
            // 使用缓存的检测结果
            let detectionResult = getCachedDetectionResult(at: mouseLocation)
            
            if detectionResult.isInDock {
                print("❌ 鼠标在 Dock 区域，不显示自定义菜单")
                return Unmanaged.passUnretained(event)
            }
            
            if detectionResult.isInCloudStorage {
                let locationType = detectionResult.isOnDesktop ? "桌面" : "Finder"
                print("🚫 阻止右键事件传递到 \(locationType)，显示自定义菜单")
                
                // 处理选中状态并显示菜单
                self.handleSelectionAndShowMenu(at: mouseLocation)
                
                // 完全阻止事件传递
                return nil
            } else {
                print("ℹ️ 不在云存储区域，正常传递事件")
                return Unmanaged.passUnretained(event)
            }
        } else {
            print("⚠️ 修饰键不匹配，正常传递事件")
            return Unmanaged.passUnretained(event)
        }
    }
    
    /// 处理选中状态并显示菜单
    private func handleSelectionAndShowMenu(at location: CGPoint) {
        print("🎯 处理选中状态并显示菜单 - 位置: \(location)")
        
        // 获取被点击的项目信息
        guard let clickedItem = cloudStorageDetector.getClickedItemInfo(at: location) else {
            print("ℹ️ 未点击到具体项目，直接显示菜单")
            self.showCustomContextMenu(at: location)
            return
        }
        
        print("🔍 被点击项目: \(clickedItem.name ?? "未知") - \(clickedItem.path ?? "无路径")")
        
        // 检查被点击项目是否已被选中
        if cloudStorageDetector.isItemSelected(clickedItem) {
            print("✅ 被点击项目已选中，直接显示菜单")
            self.showCustomContextMenu(at: location)
            return
        }
        
        print("🔄 被点击项目未选中，更新选中状态")
        
        // 更新选中状态：取消所有选中，选中被点击项目
        cloudStorageDetector.updateSelectionState(clickedItem: clickedItem)
        
        // 等待系统更新选中状态，然后显示菜单
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            print("⏱️ 选中状态更新完成，显示菜单")
            self.showCustomContextMenu(at: location)
        }
    }
    
    /// 显示自定义上下文菜单
    private func showCustomContextMenu(at location: CGPoint) {
        print("🎯 显示自定义上下文菜单")
        print("   位置: \(location)")
        
        // 获取更新后的上下文信息（包含点击目标与选中项）
        // 注意：这里使用更新后的选中状态
        let gathered = cloudStorageDetector.gatherContext(at: location)
        
        // 在构造菜单前输出关键信息
        let selectedCount = gathered.selectedURLs.count
        print("🧩 菜单上下文：")
        print("   targetURL: \(gathered.targetURL?.path ?? "nil")")
        print("   selectedURLs.count: \(selectedCount)")
        if selectedCount > 0 {
            for (idx, url) in gathered.selectedURLs.enumerated() {
                print("     [\(idx+1)] \(url.path)")
            }
        }
        print("   menuKind: \(gathered.menuKind)")
        print("   location: \(location)")
        
        let context = MenuContext(
            targetURL: gathered.targetURL,
            selectedURLs: gathered.selectedURLs,
            menuKind: gathered.menuKind,
            location: location
        )
        
        // 使用菜单构建器创建菜单（不传递 target，使用默认的 SharedMenuBuilder 作为目标）
        let menu = menuBuilder.buildMenu(for: context)
        
        // 显示菜单
        DispatchQueue.main.async {
            // 获取主屏幕信息
            guard let screen = NSScreen.main else { return }
            let screenHeight = screen.frame.height
            
            // 转换坐标系统：CGPoint (左下角原点) -> NSMenu (左上角原点)
            let menuLocation = CGPoint(x: location.x, y: screenHeight - location.y)
            
            print("🎯 显示自定义菜单:")
            print("   原始位置: \(location)")
            print("   转换后位置: \(menuLocation)")
            print("   屏幕高度: \(screenHeight)")
            
            // 设置菜单的响应者
            menu.delegate = self
            
            // 保存当前菜单引用
            self.currentMenu = menu
            
            // 显示菜单
            menu.popUp(positioning: nil, at: menuLocation, in: nil)
        }
    }
    
    // MARK: - 性能优化
    
    /// 获取缓存的检测结果
    private func getCachedDetectionResult(at location: CGPoint) -> (isInDock: Bool, isOnDesktop: Bool, isInCloudStorage: Bool) {
        // 如果位置变化很小且缓存有效，直接返回缓存结果
        let distance = sqrt(pow(location.x - lastDetectionLocation.x, 2) + pow(location.y - lastDetectionLocation.y, 2))
        if distance < 10 && detectionCacheValid {
            print("🚀 使用缓存检测结果")
            return lastDetectionResult
        }
        
        print("🔍 执行完整检测")
        
        // 优化检测顺序：先检测最可能的情况
        let isInDock = cloudStorageDetector.isMouseInDockArea(at: location)
        if isInDock {
            // 如果在 Dock 区域，直接返回，不进行其他检测
            lastDetectionLocation = location
            lastDetectionResult = (true, false, false)
            detectionCacheValid = true
            return lastDetectionResult
        }
        
        // 检测是否在 Finder 窗口中
        let isInFinderWindow = cloudStorageDetector.isMouseInFinderWindow(at: location)
        if isInFinderWindow {
            // 在 Finder 窗口中，检查是否为云存储
            let isInCloudStorageFinder = cloudStorageDetector.isMouseInCloudStorageFinder(at: location)
            lastDetectionLocation = location
            lastDetectionResult = (false, false, isInCloudStorageFinder)
            detectionCacheValid = true
            print("🔍 检测结果: Dock=false, 桌面=false, 云存储=\(isInCloudStorageFinder)")
            return lastDetectionResult
        }
        
        // 检测是否在桌面（只有在不是 Finder 窗口时才检测）
        let isOnDesktop = cloudStorageDetector.isMouseOnDesktop(at: location)
        if isOnDesktop {
            // 在桌面，检查是否为云存储桌面
            let isInCloudStorageDesktop = cloudStorageDetector.isMouseInCloudStorageDesktop(at: location)
            lastDetectionLocation = location
            lastDetectionResult = (false, true, isInCloudStorageDesktop)
            detectionCacheValid = true
            print("🔍 检测结果: Dock=false, 桌面=true, 云存储=\(isInCloudStorageDesktop)")
            return lastDetectionResult
        }
        
        // 都不在
        lastDetectionLocation = location
        lastDetectionResult = (false, false, false)
        detectionCacheValid = true
        print("🔍 检测结果: Dock=false, 桌面=false, 云存储=false")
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
        guard let menu = currentMenu else { return }
        
        print("🚫 隐藏菜单")
        
        // 取消菜单
        menu.cancelTracking()
        
        // 清理状态
        currentMenu = nil
        
        // 清除检测缓存
        clearDetectionCache()
    }
    
    /// 重置菜单状态
    private func resetMenuState() {
        print("🔄 重置菜单状态")
        
        hideCurrentMenu()
    }
    
    /// 处理菜单可见性相关事件
    private func handleMenuVisibilityEvents(type: CGEventType, event: CGEvent) {
        switch type {
        case .leftMouseDown, .rightMouseDown, .otherMouseDown:
            // 任何鼠标点击都隐藏菜单
            print("🖱️ 检测到鼠标点击，隐藏菜单")
            hideCurrentMenu()
            
        case .keyDown:
            // ESC 键隐藏菜单
            let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
            if keyCode == 53 { // ESC 键
                print("⌨️ 检测到 ESC 键，隐藏菜单")
                hideCurrentMenu()
            }
            
        case .flagsChanged:
            // 修饰键变化可能表示焦点切换
            print("⌨️ 检测到修饰键变化，可能切换焦点")
            // 延迟一点时间再隐藏，避免误判
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                if self.currentMenu != nil {
                    print("🔄 延迟隐藏菜单")
                    self.hideCurrentMenu()
                }
            }
            
        default:
            break
        }
    }
    
    // MARK: - NSMenuDelegate
    
    func menuDidClose(_ menu: NSMenu) {
        print("📋 菜单已关闭")
        resetMenuState()
    }
    
    func menu(_ menu: NSMenu, willHighlight item: NSMenuItem?) {
        // 菜单项高亮时的处理
        if item != nil {
            print("📋 菜单项高亮")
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
    
    // 窗口检测缓存
    private var windowDetectionCache: [String: (isFinder: Bool, isDesktop: Bool)] = [:]
    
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
        windowDetectionCache.removeAll()
        axSwiftCache.removeAll()
        print("🔄 清除所有缓存")
    }
    
    /// 检查鼠标是否在 Finder 窗口中（不区分是否为云存储）
    func isMouseInFinderWindow(at location: CGPoint) -> Bool {
        guard let finderWindow = getFinderWindowAt(location: location) else {
            return false
        }
        return true
    }
    
    /// 检查鼠标是否在云存储 Finder 中
    func isMouseInCloudStorageFinder(at location: CGPoint) -> Bool {
        guard let finderWindow = getFinderWindowAt(location: location) else {
            return false
        }
        
        return isCloudStorageWindow(finderWindow)
    }
    
    /// 检查鼠标是否在桌面上
    func isMouseOnDesktop(at location: CGPoint) -> Bool {
        // 首先排除 Dock 区域
        if isMouseInDockArea(at: location) {
            return false
        }
        
        // 方法1：通过窗口编号检测
        let windowNumber = NSWindow.windowNumber(at: location, belowWindowWithWindowNumber: 0)
        
        // 窗口编号为 0 可能表示在桌面，但需要进一步验证
        if windowNumber == 0 {
            // 检查是否有真实的应用窗口在这个位置
            if hasRealApplicationWindowAt(location: location) {
                return false
            }
            
            // 检查是否在 Finder 窗口中
            if isMouseInFinderWindow(at: location) {
                return false
            }
            
            return true
        }
        
        // 方法2：通过检查鼠标位置是否在所有窗口之外
        let screens = NSScreen.screens
        print("🔍 屏幕数量: \(screens.count)")
        
        for (index, screen) in screens.enumerated() {
            let screenFrame = screen.frame
            print("🔍 屏幕\(index) 范围: \(screenFrame)")
            
            if screenFrame.contains(location) {
                print("🔍 鼠标在屏幕\(index)内")
                
                // 改进的窗口检测：检查是否有真正的应用窗口覆盖
                if !hasRealApplicationWindowAt(location: location) {
                    print("✅ 桌面检测成功 - 无真实应用窗口覆盖")
                    return true
                }
            }
        }
        
        print("❌ 桌面检测失败")
        return false
    }
    
    /// 检查鼠标是否在云存储桌面中
    func isMouseInCloudStorageDesktop(at location: CGPoint) -> Bool {
        print("☁️ 云存储桌面检测开始 - 位置: \(location)")
        
        // 首先检查是否在桌面
        guard isMouseOnDesktop(at: location) else {
            print("❌ 不在桌面上")
            return false
        }
        
        print("✅ 在桌面上，检查是否为云存储")
        
        // 检查桌面路径是否为云存储
        if let desktopPath = getDesktopPath() {
            print("🔍 桌面路径: \(desktopPath)")
            let isCloud = isCloudStoragePath(desktopPath)
            print("☁️ 是否为云存储: \(isCloud)")
            return isCloud
        }
        
        print("❌ 无法获取桌面路径")
        return false
    }
    
    /// 收集给菜单使用的上下文（点击的目标、选中的项目、菜单类型）
    func gatherContext(at location: CGPoint) -> (targetURL: URL?, selectedURLs: [URL], menuKind: FIMenuKind) {
        var targetURL: URL? = nil
        var selectedURLs: [URL] = []
        var menuKind: FIMenuKind = .contextualMenuForItems
        
        // 使用缓存的 AXSwift 信息判断是否在桌面
        let axInfo = getAXSwiftInfo(at: location)
        let isOnDesktop = !axInfo.isDock && !axInfo.isFinder
        print("🔍 桌面检测结果: \(isOnDesktop)")
        
        if isOnDesktop {
            print("📁 使用桌面上下文")
            return gatherDesktopContext(at: location)
        } else {
            print("📁 使用 Finder 窗口上下文")
        }
        
        // 选中项（使用更新后的选中状态）
        let selectedPaths = getCurrentSelectedItems()
        selectedURLs = selectedPaths.compactMap { URL(fileURLWithPath: $0) }
        
        // 点击项信息
        if let element = getElementAtPosition(location),
           let clicked = getClickedItemInfo(element) {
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
    private func gatherDesktopContext(at location: CGPoint) -> (targetURL: URL?, selectedURLs: [URL], menuKind: FIMenuKind) {
        var targetURL: URL? = nil
        var selectedURLs: [URL] = []
        var menuKind: FIMenuKind = .contextualMenuForContainer
        
        // 获取桌面路径
        if let desktopPath = getDesktopPath() {
            targetURL = URL(fileURLWithPath: desktopPath)
        }
        
        // 获取桌面选中的项目（使用更新后的选中状态）
        let selectedPaths = getCurrentSelectedItems()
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
        
        // 方法1：通过 AppleScript 获取 Finder 窗口路径（最可靠的方法）
        if let windowPath = getFinderWindowPathByAppleScript() {
            if isCloudStoragePath(windowPath) {
                return true
        } else {
                return false
            }
        }
        
        // 方法2：通过 AXDocument 属性获取窗口 URL（备用方法）
        if let documentURL = getFinderWindowDocumentURL(window) {
            if isCloudStoragePath(documentURL) {
                return true
            }
        }
        
        // 方法3：通过窗口标题检测
        var title: CFTypeRef?
        let titleResult = AXUIElementCopyAttributeValue(window, kAXTitleAttribute as CFString, &title)
        
        if titleResult == .success, let titleString = title as? String {
            
            // 检查标题是否包含云存储标识
            let cloudIdentifiers = [
                "iCloud", "iCloud Drive", "iCloud 云盘",
                "OneDrive", "OneDrive - Personal",
                "Google Drive", "Google Drive - My Drive",
                "Dropbox", "Box"
            ]
            
            for identifier in cloudIdentifiers {
                if titleString.contains(identifier) {
                    return true
                }
            }
        } else {
        }
        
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
            return cachedResult
        }
        
        print("☁️ 云存储路径检测: \(path)")
        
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
                print("✅ 通过路径标识检测到云存储: \(identifier)")
                pathCache[path] = true
                return true
            }
        }
        
        // 方法2：通过文件系统属性检测
        if isCloudStorageByFileSystem(path) {
            print("✅ 通过文件系统属性检测到云存储")
            pathCache[path] = true
            return true
        }
        
        // 方法3：通过检查父目录
        if isCloudStorageByParentDirectory(path) {
            print("✅ 通过父目录检测到云存储")
            pathCache[path] = true
            return true
        }
        
        // 方法4：检查是否为 iCloud 同步的桌面
        if isICloudDesktop(path) {
            print("✅ 检测到 iCloud 同步桌面")
            pathCache[path] = true
            return true
        }
        
        print("❌ 不是云存储路径")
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
    
    /// 通过 AXSwift 检测是否在 Dock 区域
    private func isMouseInDockByAXSwift(at location: CGPoint) -> Bool {
        // 获取系统范围的辅助功能元素
        let systemWide = AXUIElementCreateSystemWide()
        
        // 获取鼠标位置下的元素
        var element: AXUIElement?
        let result = AXUIElementCopyElementAtPosition(systemWide, Float(location.x), Float(location.y), &element)
        
        guard result == .success, let targetElement = element else {
            return false
        }
        
        // 检查元素是否为 Dock 相关
        if isDockElement(targetElement) {
            return true
        }
        
        // 向上查找 Dock 元素
        return findDockElement(from: targetElement) != nil
    }
    
    /// 检查元素是否为 Dock 元素
    private func isDockElement(_ element: AXUIElement) -> Bool {
        // 获取元素角色
        var role: CFTypeRef?
        let roleResult = AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &role)
        
        if roleResult == .success, let roleString = role as? String {
            print("🔍 元素角色: \(roleString)")
            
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
    private func findDockElement(from element: AXUIElement) -> AXUIElement? {
        var currentElement = element
        
        // 最多向上查找 10 层
        for i in 0..<10 {
            print("🔍 向上查找第\(i)层")
            
            // 检查当前元素是否为 Dock
            if isDockElement(currentElement) {
                return currentElement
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
    
    /// 获取桌面选中的项目
    private func getDesktopSelectedItems() -> [String] {
        // 通过 AppleScript 获取桌面选中的项目
        guard hasCachedFinderPermission() else {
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
            
            if let error = error {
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
            } else if let items = result.stringValue, !items.isEmpty {
                let itemPaths = items.components(separatedBy: ", ")
                return itemPaths
            }
        }
        
        return []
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
        
        // 获取元素名称
        var title: CFTypeRef?
        let titleResult = AXUIElementCopyAttributeValue(targetElement, kAXTitleAttribute as CFString, &title)
        if titleResult == .success, let titleString = title as? String {
            name = titleString
        }
        
        // 获取元素路径
        var filename: CFTypeRef?
        let filenameResult = AXUIElementCopyAttributeValue(targetElement, kAXFilenameAttribute as CFString, &filename)
        if filenameResult == .success, let filenameString = filename as? String {
            path = filenameString
        }
        
        // 判断是否为文件
        var role: CFTypeRef?
        let roleResult = AXUIElementCopyAttributeValue(targetElement, kAXRoleAttribute as CFString, &role)
        if roleResult == .success, let roleString = role as? String {
            // 检查是否为文件相关的角色
            let fileRoles = [kAXRowRole, kAXCellRole, "AXList"]
            isFile = fileRoles.contains(roleString)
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
    private func getCurrentSelectedItems() -> [String] {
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
    
    /// 更新选中状态
    func updateSelectionState(clickedItem: (name: String?, path: String?, isFile: Bool)) {
        print("🔄 更新选中状态")
        
        guard let itemPath = clickedItem.path else {
            print("❌ 无法获取项目路径")
            return
        }
        
        // 通过 AppleScript 更新选中状态
        let script = """
        tell application "Finder"
            try
                set targetItem to POSIX file "\(itemPath)" as alias
                set selection to {targetItem}
            on error
                -- 如果路径无效，尝试通过名称选择
                set targetName to "\(clickedItem.name ?? "")"
                set allItems to every item of front window
                repeat with currentItem in allItems
                    if name of currentItem is targetName then
                        set selection to {currentItem}
                        exit repeat
                    end if
                end repeat
            end try
        end tell
        """
        
        if let appleScript = NSAppleScript(source: script) {
            var error: NSDictionary?
            let result = appleScript.executeAndReturnError(&error)
            
            if error != nil {
                print("❌ 更新选中状态失败: \(error!)")
            } else {
                print("✅ 选中状态更新成功")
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
        // 首先检查自动化权限
        guard hasCachedFinderPermission() else {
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
                return nil
            }
            
            if let path = result.stringValue, !path.isEmpty {
                return path
            } else {
                return nil
            }
        }
        
        return nil
    }
    
    /// 分析鼠标点击的区域和选中的项目
    func analyzeClickAreaAndSelection(at location: CGPoint) {
        
        // 1. 获取鼠标位置下的元素
        guard let targetElement = getElementAtPosition(location) else {
            return
        }
        
        // 2. 判断点击的是空白区域还是文件/文件夹
        let clickArea = determineClickArea(targetElement)
        
        // 3. 获取被点击的 item 信息
        let clickedItemInfo = getClickedItemInfo(targetElement)
        
        // 4. 获取所有选中的项目
        let selectedItems = getSelectedItems()
        
        // 输出关键日志
        print("🎯 点击区域: \(clickArea)")
        print("📋 选中项目数量: \(selectedItems.count)")
        
        if let clickedItemInfo = clickedItemInfo {
            print("📁 被点击的项目:")
            print("   名称: \(clickedItemInfo.name ?? "无")")
            print("   路径: \(clickedItemInfo.path ?? "无")")
            print("   类型: \(clickedItemInfo.isFile ? "文件" : "文件夹")")
        } else {
            print("⬜ 点击空白区域")
        }
        
        if !selectedItems.isEmpty {
            print("📋 所有选中的项目:")
            for (index, item) in selectedItems.enumerated() {
                print("   \(index + 1). \(item)")
            }
        } else {
            print("📋 没有选中的项目")
        }
        
        // 5. 根据点击区域和选中项目进行相应处理
        handleClickAreaAndSelection(clickArea: clickArea, selectedItems: selectedItems, clickedItem: clickedItemInfo, location: location)
    }
    
    /// 分析桌面点击的区域和选中的项目
    func analyzeDesktopClickAreaAndSelection(at location: CGPoint) {
        
        // 1. 获取桌面选中的项目
        let selectedItems = getDesktopSelectedItems()
        
        // 2. 获取被点击的桌面项目信息
        let clickedItem = getDesktopClickedItem(at: location)
        
        // 3. 判断点击区域类型
        let clickArea: ClickAreaType
        if let clickedItem = clickedItem {
            clickArea = clickedItem.isFile ? .fileOrFolder : .fileOrFolder
        } else {
            clickArea = .blankArea
        }
        
        // 输出关键日志
        print("🎯 桌面点击区域: \(clickArea)")
        print("📋 桌面选中项目数量: \(selectedItems.count)")
        
        if let clickedItem = clickedItem {
            print("📁 被点击的桌面项目:")
            print("   名称: \(clickedItem.url.lastPathComponent)")
            print("   路径: \(clickedItem.url.path)")
            print("   类型: \(clickedItem.isFile ? "文件" : "文件夹")")
        } else {
            print("⬜ 点击桌面空白区域")
        }
        
        if !selectedItems.isEmpty {
            print("📋 所有选中的桌面项目:")
            for (index, item) in selectedItems.enumerated() {
                print("   \(index + 1). \(item)")
            }
        } else {
            print("📋 没有选中的桌面项目")
        }
        
        // 4. 根据点击区域和选中项目进行相应处理
        handleDesktopClickAreaAndSelection(clickArea: clickArea, selectedItems: selectedItems, clickedItem: clickedItem, location: location)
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
    
    /// 判断点击区域类型
    private func determineClickArea(_ element: AXUIElement) -> ClickAreaType {
        
        // 获取元素角色
        var role: CFTypeRef?
        let roleResult = AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &role)
        
        if roleResult == .success, let roleString = role as? String {
            
            // 检查是否为文件或文件夹
            if isFileOrFolderElement(element) {
                return .fileOrFolder
            }
            
            // 检查是否为列表项
            if roleString == kAXRowRole || roleString == kAXCellRole {
                return .fileOrFolder
            }
            
            // 检查是否为空白区域
            if isBlankAreaElement(element) {
                return .blankArea
            }
        }
        
        // 向上查找，看是否在文件列表中
        if isInFileList(element) {
            return .fileOrFolder
        }
        
        return .unknown
    }
    
    /// 检查元素是否为文件或文件夹
    private func isFileOrFolderElement(_ element: AXUIElement) -> Bool {
        // 检查元素是否有文件名属性
        var filename: CFTypeRef?
        let filenameResult = AXUIElementCopyAttributeValue(element, kAXFilenameAttribute as CFString, &filename)
        
        if filenameResult == .success, let _ = filename as? String {
                            return true
                        }
        
        // 检查元素是否有描述属性（可能包含文件信息）
        var description: CFTypeRef?
        let descriptionResult = AXUIElementCopyAttributeValue(element, kAXDescriptionAttribute as CFString, &description)
        
        if descriptionResult == .success, let descriptionString = description as? String {
            // 如果描述包含文件扩展名，可能是文件
            if descriptionString.contains(".") && !descriptionString.contains(" ") {
                return true
            }
        }
        
        return false
    }
    
    /// 获取被点击的 item 信息
    private func getClickedItemInfo(_ element: AXUIElement) -> (name: String?, path: String?, isFile: Bool)? {
        
        var itemName: String?
        var itemPath: String?
        var isFile = false
        
        // 1. 获取文件名
        var filename: CFTypeRef?
        let filenameResult = AXUIElementCopyAttributeValue(element, kAXFilenameAttribute as CFString, &filename)
        
        if filenameResult == .success, let filenameString = filename as? String {
            itemName = filenameString
        }
        
        // 2. 获取文件路径（如果可能）
        var path: CFTypeRef?
        let pathResult = AXUIElementCopyAttributeValue(element, kAXFilenameAttribute as CFString, &path)
        
        if pathResult == .success, let pathString = path as? String {
            // 检查是否是完整路径
            if pathString.hasPrefix("/") {
                itemPath = pathString
            } else if let itemName = itemName {
                // 如果是相对路径，尝试构建完整路径
                if let windowPath = getFinderWindowPathByAppleScript() {
                    itemPath = windowPath.hasSuffix("/") ? windowPath + itemName : windowPath + "/" + itemName
                }
            }
        }
        
        // 3. 检查是否为文件
        var role: CFTypeRef?
        let roleResult = AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &role)
        
        if roleResult == .success, let roleString = role as? String {
            // 检查是否为文件相关的角色
            let fileRoles = [kAXRowRole, kAXCellRole, "AXList"]
            isFile = fileRoles.contains(roleString)
        }
        
        // 4. 通过描述属性进一步判断
        var description: CFTypeRef?
        let descriptionResult = AXUIElementCopyAttributeValue(element, kAXDescriptionAttribute as CFString, &description)
        
        if descriptionResult == .success, let descriptionString = description as? String {
            // 如果描述包含文件扩展名，可能是文件
            if descriptionString.contains(".") && !descriptionString.contains(" ") {
                isFile = true
            }
        }
        
        if itemName != nil || itemPath != nil {
            return (name: itemName, path: itemPath, isFile: isFile)
        }
        
        return nil
    }
    
    /// 检查元素是否为空白区域
    private func isBlankAreaElement(_ element: AXUIElement) -> Bool {
        var role: CFTypeRef?
        let roleResult = AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &role)
        
        if roleResult == .success, let roleString = role as? String {
            // 空白区域通常是这些角色
            let blankAreaRoles = [
                kAXGroupRole,
                kAXScrollAreaRole,
                kAXSplitGroupRole,
                "AXList" // Finder 的文件列表
            ]
            
            return blankAreaRoles.contains(roleString)
        }
        
        return false
    }
    
    /// 检查是否在文件列表中
    private func isInFileList(_ element: AXUIElement) -> Bool {
        var currentElement = element
        
        // 向上查找最多 5 层
        for _ in 0..<5 {
            var role: CFTypeRef?
            let roleResult = AXUIElementCopyAttributeValue(currentElement, kAXRoleAttribute as CFString, &role)
            
            if roleResult == .success, let roleString = role as? String {
                if roleString == "AXList" {
                    return true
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
        
        return false
    }
    
    /// 获取所有选中的项目
    private func getSelectedItems() -> [String] {
        
        // 通过 AppleScript 获取选中的项目路径
        if let appleScriptItems = getSelectedItemsByAppleScript() {
            return appleScriptItems
        } else {
            return []
        }
    }
    
    /// 通过 AppleScript 获取选中的项目
    // 保留这个正确的方法
    private func getSelectedItemsByAppleScript() -> [String]? {
        
        // 首先检查自动化权限
        guard hasCachedFinderPermission() else {
            return nil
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
                return nil
            }
            
            // result 是一个 NSAppleEventDescriptor，需要正确解析
            
            // 检查结果是否为列表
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
                
                if !itemPaths.isEmpty {
                    return itemPaths
                } else {
                    return []
                }
            } else if let items = result.stringValue, !items.isEmpty {
                // 备用方法：如果结果是一个字符串
                let itemPaths = items.components(separatedBy: ", ")
                return itemPaths
            }
        }
        
        return nil
    }
    
    
    /// 处理点击区域和选中项目
    private func handleClickAreaAndSelection(clickArea: ClickAreaType, selectedItems: [String], clickedItem: (name: String?, path: String?, isFile: Bool)?, location: CGPoint) {
        
        if clickedItem != nil {
        }
        
        switch clickArea {
        case .blankArea:
            break
            
        case .fileOrFolder:
            if let clickedItem = clickedItem {
                if clickedItem.isFile {
                    break
                } else {
                    break
                }
            }
            break
            
        case .unknown:
            break
        }
    }
    
    /// 处理桌面点击区域和选中项目
    private func handleDesktopClickAreaAndSelection(clickArea: ClickAreaType, selectedItems: [String], clickedItem: (url: URL, isFile: Bool)?, location: CGPoint) {
        
        if let clickedItem = clickedItem {
            print("🖱️ 桌面点击处理: \(clickedItem.url.lastPathComponent)")
        }
        
        switch clickArea {
        case .blankArea:
            print("🖱️ 桌面空白区域点击")
            break
            
        case .fileOrFolder:
            if let clickedItem = clickedItem {
                if clickedItem.isFile {
                    print("🖱️ 桌面文件点击: \(clickedItem.url.lastPathComponent)")
                } else {
                    print("🖱️ 桌面文件夹点击: \(clickedItem.url.lastPathComponent)")
                }
            }
            break
            
        case .unknown:
            print("🖱️ 桌面未知区域点击")
            break
        }
    }
    
}

// MARK: - 点击区域类型枚举

enum ClickAreaType: String {
    case blankArea = "空白区域"
    case fileOrFolder = "文件或文件夹"
    case unknown = "未知"
}
