//
//  CloudHotkeyDetector.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/2/13.
//

import Cocoa
import FinderSync
import AXSwift
import ApplicationServices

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
    private var pendingMenuWorkItem: DispatchWorkItem?
    private var menuRequestCounter: UInt64 = 0
    private var isMenuPending = false
    private var deferredPopupAfterHide = false
    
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
        
        // 监听设置变更通知
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleSettingsChanged),
            name: .cloudMenuSettingsChanged,
            object: nil
        )
    }
    
    @objc private func handleSettingsChanged() {
        print("🔔 收到云菜单设置变更通知")
        refreshSettings()
    }
    
    // MARK: - 公共方法
    
    /// 开始监听热键
    func startMonitoring() {
        guard !isMonitoring else {
            print("⚠️ 已经在监听中，跳过")
            return
        }
        
        // 检查辅助功能权限
        let hasPermission = AXSwift.checkIsProcessTrusted()
        guard hasPermission else {
            print("❌ 辅助功能权限未授权，无法开始监听")
            return
        }
        
        // 检查是否启用
        guard isEnabled else {
            print("❌ 云菜单功能未启用，无法开始监听")
            return
        }
        
        print("✅ 开始监听云菜单热键...")
        // 创建事件监听
        setupEventTap()
        
        isMonitoring = true
        print("✅ 云菜单热键监听已启动")
    }
    
    /// 停止监听热键
    func stopMonitoring() {
        guard isMonitoring else {
            print("⚠️ 未在监听中，跳过停止")
            return
        }
        
        print("🛑 停止监听云菜单热键...")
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
        print("✅ 云菜单热键监听已停止")
    }
    
    /// 刷新设置
    func refreshSettings() {
        let oldIsEnabled = isEnabled
        loadSettings()
        print("   isEnabled: \(oldIsEnabled) -> \(isEnabled)")
        print("   useModifierKey: \(useModifierKey)")
        print("   useMiddleClick: \(useMiddleClick)")
        print("   selectedModifierKey: \(selectedModifierKey)")
        
        if isMonitoring {
            // 如果正在监听，先停止再重新开始
            print("   正在监听中，重新启动监听...")
            stopMonitoring()
            startMonitoring()
        } else if isEnabled {
            // 如果之前没有监听，但现在启用了，开始监听
            print("   之前未监听，现在启用，开始监听...")
            startMonitoring()
        } else {
            print("   设置已更新，但未启用监听")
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
        
        print("📋 加载云菜单设置: isEnabled=\(isEnabled), useModifierKey=\(useModifierKey), useMiddleClick=\(useMiddleClick), selectedModifierKey=\(selectedModifierKey)")
    }
    
    private func setupEventTap() {
        // 创建事件监听
        let eventMask = (1 << CGEventType.rightMouseDown.rawValue) |
                       (1 << CGEventType.otherMouseDown.rawValue) |
                       (1 << CGEventType.leftMouseDown.rawValue) |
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
        // 菜单可见时的特殊处理：
        // - 右键：关闭旧菜单并在短延时后按新事件流程重新弹出（阻断系统事件）
        // - 键盘/修饰键：交给可见性处理（如 ESC 关闭）
        // - 其它鼠标事件：不截获，让 NSMenu 自己处理
        if currentMenu != nil {
            switch type {
            case .rightMouseDown:
                print("🔁 菜单可见期间再次右键，关闭并重新弹出")
                // 复制事件供异步使用
                let eventCopy = event.copy()!
                hideCurrentMenu()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
                    _ = self.handleRightMouseDown(event: eventCopy)
                }
                return nil
            case .keyDown, .flagsChanged:
                handleMenuVisibilityEvents(type: type, event: event)
            default:
                break
            }
        }
        
        switch type {
        case .rightMouseDown:
            print("🎯 处理右键按下事件")
            return handleRightMouseDown(event: event)
        case .otherMouseDown:
            return handleOtherMouseDown(event: event)
        case .leftMouseDown:
            // 当菜单可见时，不处理左键，让 NSMenu 自行处理点击（避免截获菜单点击）
            if currentMenu != nil { return Unmanaged.passUnretained(event) }
            // 菜单不可见时，左键只取消 pending（若有）
            if let work = pendingMenuWorkItem { work.cancel(); pendingMenuWorkItem = nil; isMenuPending = false }
            return Unmanaged.passUnretained(event)
        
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
        
        // 每次点击开始时清除缓存，因为可能点击不同位置
        clearDetectionCache()
        
        // 检查是否启用修饰键+右键
        guard useModifierKey else {
            print("⚠️ 修饰键功能未启用")
            return Unmanaged.passUnretained(event)
        }
        print("✅ 修饰键功能已启用")
        
        // 检查修饰键状态
        let flags = event.flags
        let requiredModifier = getRequiredModifier()
        
        if flags.contains(requiredModifier) {
            print("✅ 修饰键匹配，开始检测位置")
            let mouseLocation = event.location

            // 若鼠标在 Finder 窗口上，但 Finder 非前台，则先尝试将该窗口置前，便于后续 AppleScript/路径解析
            if cloudStorageDetector.isMouseInFinderWindow(at: mouseLocation) {
                let didBring = cloudStorageDetector.bringFinderWindowToFront(at: mouseLocation)
                if didBring { Thread.sleep(forTimeInterval: 0.05) }
            }
            
            // 使用缓存的检测结果
            let detectionResult = getCachedDetectionResult(at: mouseLocation)
            
            if detectionResult.isInDock {
                print("❌ 鼠标在 Dock 区域，不显示自定义菜单")
                return Unmanaged.passUnretained(event)
            }
            
            if detectionResult.isInCloudStorage {
                let locationType = detectionResult.isOnDesktop ? "桌面" : "Finder"
                print("🚫 阻止右键事件传递到 \(locationType)，显示自定义菜单")
                
                // 若刚刚因为右键隐藏了菜单，则稍作延迟再弹出，避免与系统菜单跟踪冲突
                if self.deferredPopupAfterHide {
                    self.deferredPopupAfterHide = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                        self.handleSelectionAndShowMenu(at: mouseLocation)
                    }
                } else {
                    // 处理选中状态并显示菜单
                    self.handleSelectionAndShowMenu(at: mouseLocation)
                }
                
                // 完全阻止事件传递
                return nil
            } else {
                print("ℹ️ 不在云存储区域，正常传递事件")
                // 允许系统菜单显示时，主动隐藏我们可能残留的菜单状态
                if self.currentMenu != nil { self.hideCurrentMenu() }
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
        
        // 获取右键点击之前已经被选中的 items
        let previouslySelectedItems = cloudStorageDetector.getCurrentSelectedItems()
        print("📋 右键点击之前已经被选中的 items:")
        if previouslySelectedItems.isEmpty {
            print("   (无选中项目)")
        } else {
            for (index, item) in previouslySelectedItems.enumerated() {
                print("   [\(index + 1)] \(item)")
            }
        }
        
        // 获取被点击的项目信息
        let clickedItem = cloudStorageDetector.getClickedItemInfo(at: location)
        
        if let clickedItem = clickedItem {
            
            // 计算新的选中状态
            let updatedSelectedPaths: [String]
            
            // 检查被点击项目是否在之前的选中列表中
            let clickedPath = clickedItem.path ?? ""
            let isClickedItemInPreviousSelection = previouslySelectedItems.contains { selectedPath in
                // 处理路径匹配，考虑 / 结尾的情况
                let normalizedSelectedPath = selectedPath.hasSuffix("/") ? selectedPath : selectedPath + "/"
                let normalizedClickedPath = clickedPath.hasSuffix("/") ? clickedPath : clickedPath + "/"
                return normalizedSelectedPath == normalizedClickedPath
            }
            
            if isClickedItemInPreviousSelection {
                print("✅ 被点击项目在之前选中列表中，保持之前的选中状态")
                updatedSelectedPaths = previouslySelectedItems
            } else {
                updatedSelectedPaths = [clickedPath]
                // 根据位置区分：桌面使用桌面选择脚本，Finder 窗口使用 Finder 选择脚本
                let isOnDesktop = cloudStorageDetector.isMouseOnDesktop(at: location)
                cloudStorageDetector.updateSelectionState(clickedItem: clickedItem, isOnDesktop: isOnDesktop)
            }
            
            print("📋 使用计算得到的新选中状态: \(updatedSelectedPaths)")
            
            // 立即显示菜单，使用我们计算得到的新选中状态和预获取的点击项目
            self.showCustomContextMenu(at: location, precomputedSelectedPaths: updatedSelectedPaths, precomputedClickedItem: clickedItem)
        } else {
            print("ℹ️ 未点击到具体项目，显示空白区域菜单")
            // 点击空白处，保持之前的选中状态
            print("📋 点击空白处，保持之前的选中状态: \(previouslySelectedItems)")
            self.showCustomContextMenu(at: location, precomputedSelectedPaths: previouslySelectedItems, precomputedClickedItem: nil)
        }
    }
    
    /// 显示自定义上下文菜单
    private func showCustomContextMenu(at location: CGPoint, precomputedSelectedPaths: [String]? = nil, precomputedClickedItem: (name: String?, path: String?, isFile: Bool)? = nil) {
        print("🎯 显示自定义上下文菜单")
        print("   位置: \(location)")
        
        // 获取更新后的上下文信息（包含点击目标与选中项）
        // 注意：这里使用更新后的选中状态和预获取的点击项目
        let gathered = cloudStorageDetector.gatherContext(at: location, precomputedSelectedPaths: precomputedSelectedPaths, precomputedClickedItem: precomputedClickedItem)
        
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

        // 在主线程构建并显示菜单，避免在事件 Tap 线程上触发 AppKit 调用
        DispatchQueue.main.async {
            // 若当前已有菜单显示，则不在此时再行弹出，交由用户关闭或点击触发隐藏
            if self.currentMenu != nil {
                print("⏸️ 菜单可见期间忽略重复弹出请求")
                return
            }

            // 取消上一个 pending
            if let work = self.pendingMenuWorkItem { work.cancel(); self.pendingMenuWorkItem = nil }

            self.isMenuPending = true
            let requestId = (self.menuRequestCounter &+ 1)
            self.menuRequestCounter = requestId

            let work = DispatchWorkItem { [weak self] in
                guard let self = self else { return }
                guard self.menuRequestCounter == requestId else { return }
                guard self.isMonitoring else { return }

                // 如果此时又有菜单显示了，放弃当前请求（由最新请求负责）
                guard self.currentMenu == nil else { return }

                let appKitPoint = NSEvent.mouseLocation
                let menu = self.menuBuilder.buildMenu(for: context)
                print("   菜单项数量: \(menu.items.count)")
                print("🎯 显示自定义菜单:")
                print("   AppKit位置(NSEvent.mouseLocation): \(appKitPoint)")
                menu.delegate = self
                self.currentMenu = menu
                self.isMenuPending = false
                self.pendingMenuWorkItem = nil
                menu.popUp(positioning: nil, at: appKitPoint, in: nil)
            }

            self.pendingMenuWorkItem = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05, execute: work)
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
            if !isInCloudStorageFinder {
                // 非云存储 Finder，允许事件继续传递
                return lastDetectionResult
            }
            // 若是云存储 Finder，继续后续流程由上层决定是否弹菜单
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
            return lastDetectionResult
        }
        
        // 都不在
        lastDetectionLocation = location
        lastDetectionResult = (false, false, false)
        detectionCacheValid = true
        return lastDetectionResult
    }
    
    /// 清除检测缓存
    private func clearDetectionCache() {
        detectionCacheValid = false
        // 清除所有缓存
        cloudStorageDetector.clearAllCaches()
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
        isMenuPending = false
        if let work = pendingMenuWorkItem {
            work.cancel()
            pendingMenuWorkItem = nil
        }
        
        // 清除检测缓存
        clearDetectionCache()
    }
    
    /// 重置菜单状态
    private func resetMenuState() {
        hideCurrentMenu()
    }
    
    /// 处理菜单可见性相关事件
    private func handleMenuVisibilityEvents(type: CGEventType, event: CGEvent) {
        switch type {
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
        // 最小化清理，避免再次触发 cancelTracking
        currentMenu = nil
        isMenuPending = false
        if let work = pendingMenuWorkItem { work.cancel(); pendingMenuWorkItem = nil }
        clearDetectionCache()
    }
    
    func menu(_ menu: NSMenu, willHighlight item: NSMenuItem?) {
        // 菜单项高亮时的处理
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
    
    // 窗口检测缓存
    private var windowDetectionCache: [String: (hasRealWindow: Bool, windowName: String?, windowOwner: String?)] = [:]
    
    // 点击项目信息缓存
    private var clickedItemCache: [String: (name: String?, path: String?, isFile: Bool)?] = [:]
    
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
        windowDetectionCache.removeAll()
        clickedItemCache.removeAll()
    }
    
    /// 检查鼠标是否在 Finder 窗口中（不区分是否为云存储）
    func isMouseInFinderWindow(at location: CGPoint) -> Bool {
        // 首选：通过 AX 定位窗口
        if getFinderWindowAt(location: location) != nil {
            print("[Detect] 通过 AX 命中 Finder 窗口")
            return true
        }
        #if APP_STORE
        // 兜底：在沙盒中，AX 有时拿不到鼠标下元素；用 CGWindow 列表判断顶层窗口是否 Finder
        if isFinderWindowUnderMouseByCGWindow(at: location) {
            print("[Detect] 通过 CGWindow 命中 Finder 顶层窗口")
            return true
        }
        #endif
        return false
    }
    
    /// 检查鼠标是否在云存储 Finder 中
    func isMouseInCloudStorageFinder(at location: CGPoint) -> Bool {
        if let finderWindow = getFinderWindowAt(location: location) {
            let isCloud = isCloudStorageWindow(finderWindow)
            #if APP_STORE
            if !isCloud {
                // AX 命中但无法通过窗口属性判断，继续用聚焦窗口 document 兜底
                if let fallback = isCloudStorageFinderByFocusedAX() {
                    print("[Detect] AX 窗口检查非云存储，聚焦窗口兜底=\(fallback)")
                    return fallback
                }
                // 进一步兜底：使用 CGWindow 标题进行启发式判断
                if let title = topFinderWindowTitleUnderMouse(at: location) {
                    let isCloudByTitle = isCloudStorageTitleHeuristic(title)
                    print("[Detect] 通过 CGWindow 标题启发式判断云存储=\(isCloudByTitle), 标题=\(title)")
                    return isCloudByTitle
                }
            }
            #endif
            return isCloud
        }
        #if APP_STORE
        // 兜底：若 AX 未命中，但顶层窗口为 Finder，则尝试通过聚焦 Finder 窗口的 document 判断
        if isFinderWindowUnderMouseByCGWindow(at: location) {
            if let isCloud = isCloudStorageFinderByFocusedAX() {
                print("[Detect] 通过聚焦 Finder 窗口 document 判断云存储: \(isCloud)")
                return isCloud
            }
            // 进一步兜底：标题启发式
            if let title = topFinderWindowTitleUnderMouse(at: location) {
                let isCloudByTitle = isCloudStorageTitleHeuristic(title)
                print("[Detect] 通过 CGWindow 标题启发式判断云存储(AX/AS失败)=\(isCloudByTitle), 标题=\(title)")
                return isCloudByTitle
            }
        }
        #endif
        return false
    }
    
    /// 检查鼠标是否在桌面上
    func isMouseOnDesktop(at location: CGPoint) -> Bool {
        NSLog("🖱️ [桌面检测] 开始检测 - 位置: (%.1f, %.1f)", location.x, location.y)
        
        // 首先排除 Dock 区域
        let inDock = isMouseInDockArea(at: location)
        if inDock {
            NSLog("🖱️ [桌面检测] ❌ 在 Dock 区域，返回 false")
            return false
        }
        
        // 检查是否在 Finder 窗口中（优先检测，避免重复检测）
        let inFinder = isMouseInFinderWindow(at: location)
        if inFinder {
            NSLog("🖱️ [桌面检测] ❌ 在 Finder 窗口中，返回 false")
            return false
        }
        
        // 方法1：通过窗口编号检测
        let windowNumber = NSWindow.windowNumber(at: location, belowWindowWithWindowNumber: 0)
        NSLog("🖱️ [桌面检测] 窗口编号: %d", windowNumber)
        
        // 窗口编号为 0 可能表示在桌面，但需要进一步验证
        if windowNumber == 0 {
            // 检查是否有真实的应用窗口在这个位置
            let hasRealWindow = hasRealApplicationWindowAt(location: location)
            NSLog("🖱️ [桌面检测] 窗口编号为0，检查真实应用窗口: %@", hasRealWindow ? "有" : "无")
            
            if hasRealWindow {
                NSLog("🖱️ [桌面检测] ❌ 有真实应用窗口，返回 false")
                return false
            }
            
            NSLog("🖱️ [桌面检测] ✅ 窗口编号为0且无真实应用窗口，返回 true")
            return true
        }
        
        // 方法2：通过检查鼠标位置是否在所有窗口之外
        let screens = NSScreen.screens
        NSLog("🖱️ [桌面检测] 屏幕数量: %d", screens.count)
        
        for (index, screen) in screens.enumerated() {
            let screenFrame = screen.frame
            NSLog("🖱️ [桌面检测] 屏幕 %d: frame=(%.1f, %.1f, %.1f, %.1f)", index, screenFrame.origin.x, screenFrame.origin.y, screenFrame.width, screenFrame.height)
            
            if screenFrame.contains(location) {
                NSLog("🖱️ [桌面检测] 位置在屏幕 %d 内", index)
                
                // 改进的窗口检测：检查是否有真正的应用窗口覆盖
                let hasRealWindow = hasRealApplicationWindowAt(location: location)
                NSLog("🖱️ [桌面检测] 检查真实应用窗口: %@", hasRealWindow ? "有" : "无")
                
                if !hasRealWindow {
                    NSLog("🖱️ [桌面检测] ✅ 无真实应用窗口覆盖，返回 true")
                    return true
                }
            }
        }
        
        NSLog("🖱️ [桌面检测] ❌ 所有检测方法都失败，返回 false")
        return false
    }
    
    /// 检查鼠标是否在云存储桌面中
    func isMouseInCloudStorageDesktop(at location: CGPoint) -> Bool {
        NSLog("🖱️ [iCloud桌面检测] 开始检测 - 位置: (%.1f, %.1f)", location.x, location.y)
        
        // 首先检查是否在桌面
        let onDesktop = isMouseOnDesktop(at: location)
        NSLog("🖱️ [iCloud桌面检测] 桌面检测结果: %@", onDesktop ? "在桌面" : "不在桌面")
        
        guard onDesktop else {
            NSLog("🖱️ [iCloud桌面检测] ❌ 不在桌面上，返回 false")
            return false
        }
        
        NSLog("🖱️ [iCloud桌面检测] ✅ 确认在桌面上，开始检查是否为云存储")
        
        // 检查桌面路径是否为云存储
        if let desktopPath = getDesktopPath() {
            NSLog("🖱️ [iCloud桌面检测] 获取到桌面路径: %@", desktopPath)
            let isCloud = isCloudStoragePath(desktopPath)
            NSLog("🖱️ [iCloud桌面检测] 云存储检测结果: %@ (路径: %@)", isCloud ? "是云存储" : "不是云存储", desktopPath)
            return isCloud
        }
        
        NSLog("🖱️ [iCloud桌面检测] ❌ 无法获取桌面路径，返回 false")
        return false
    }
    
    /// 收集给菜单使用的上下文（点击的目标、选中的项目、菜单类型）
    func gatherContext(at location: CGPoint, precomputedSelectedPaths: [String]? = nil, precomputedClickedItem: (name: String?, path: String?, isFile: Bool)? = nil) -> (targetURL: URL?, selectedURLs: [URL], menuKind: FIMenuKind) {
        var targetURL: URL? = nil
        var selectedURLs: [URL] = []
        var menuKind: FIMenuKind = .contextualMenuForItems
        
        // 优先判断 Finder 窗口，其次才是桌面
        if isMouseInFinderWindow(at: location) {
            print("📁 使用 Finder 窗口上下文 (优先)")
        } else if isMouseOnDesktop(at: location) {
            print("📁 使用桌面上下文 (Finder 未命中)")
            return gatherDesktopContext(at: location, precomputedSelectedPaths: precomputedSelectedPaths, precomputedClickedItem: precomputedClickedItem)
        } else {
            print("📁 使用 Finder 窗口上下文 (兜底)")
        }
        
        // 选中项（优先使用预计算的选中状态；避免切换选中影响前窗）
        let selectedPaths = precomputedSelectedPaths ?? getCurrentSelectedItems()
        selectedURLs = selectedPaths.compactMap { URL(fileURLWithPath: $0) }
        
        // 点击项信息（优先使用预计算的点击项目，避免重复检测）
        if let clicked = precomputedClickedItem ?? getClickedItemInfo(at: location) {
            if let path = clicked.path {
                let clickedURL = URL(fileURLWithPath: path)
                if clicked.isFile {
                    targetURL = clickedURL.deletingLastPathComponent()
                } else {
                    targetURL = clickedURL
                }
            }
        }
        
        // 若没有点击项路径，则优先使用“鼠标下 Finder 窗口”的路径（APP_STORE 优先 AXDocument）
        if targetURL == nil {
            if let win = getFinderWindowAt(location: location) {
                // APP_STORE: 优先通过 AXDocument 获取
                #if APP_STORE
                if let doc: String = getFinderWindowDocumentURL(win) {
                    targetURL = URL(fileURLWithPath: doc)
                }
                #endif
                if targetURL == nil {
                    // 置前窗口，尽力而为
                    _ = bringAXWindowToFront(win)
                    Thread.sleep(forTimeInterval: 0.05)
                }
            }
            #if APP_STORE
            if targetURL == nil {
                // 兜底：使用聚焦 Finder 窗口 document
                if let app = Application.allForBundleID("com.apple.finder").first,
                   let focused: UIElement = try? app.attribute(.focusedWindow),
                   let doc: String = try? focused.attribute(.document) {
                    let path = doc.hasPrefix("file://") ? (URL(string: doc)?.path ?? doc) : doc
                    targetURL = URL(fileURLWithPath: path)
                }
            }
            #endif
            #if !APP_STORE
            if targetURL == nil, let windowPath = getFinderWindowPathByMatchingBounds(at: location) {
                targetURL = URL(fileURLWithPath: windowPath)
            } else if targetURL == nil, let frontPath = getFinderWindowPathByAppleScript() {
                targetURL = URL(fileURLWithPath: frontPath)
            }
            #endif
        }
        
        // 判定菜单类型：无选中项视为空白区域；否则为文件/文件夹菜单
        if selectedURLs.isEmpty {
            menuKind = .contextualMenuForContainer
        } else {
            menuKind = .contextualMenuForItems
        }
        
        return (targetURL, selectedURLs, menuKind)
    }

    /// 通过窗口 bounds 在 AppleScript 中匹配鼠标下 Finder 窗口，获取其 target 路径
    private func getFinderWindowPathByMatchingBounds(at location: CGPoint) -> String? {
        guard let window = getFinderWindowAt(location: location) else { return nil }
        // 获取 AX window 的位置与尺寸
        var posValue: CFTypeRef?
        var sizeValue: CFTypeRef?
        let posOK = AXUIElementCopyAttributeValue(window, kAXPositionAttribute as CFString, &posValue) == .success
        let sizeOK = AXUIElementCopyAttributeValue(window, kAXSizeAttribute as CFString, &sizeValue) == .success
        guard posOK, sizeOK else { return nil }
        let pos = posValue  as! AXValue
        let size = sizeValue as! AXValue
        var cgPoint = CGPoint.zero
        var cgSize = CGSize.zero
        guard AXValueGetType(pos) == .cgPoint, AXValueGetValue(pos, .cgPoint, &cgPoint),
              AXValueGetType(size) == .cgSize, AXValueGetValue(size, .cgSize, &cgSize) else { return nil }

        // 近似匹配容差（像素）
        let tolPos: Int = 12
        let tolSize: Int = 4
        let L = Int(round(cgPoint.x))
        let W = Int(round(cgSize.width))
        let H = Int(round(cgSize.height))

        let script = """
        on absDiff(a, b)
            set d to a - b
            if d < 0 then set d to -d
            return d
        end absDiff

        tell application "Finder"
            set winCount to (count of windows)
            repeat with i from 1 to winCount
                try
                    set b to bounds of window i -- {left, top, right, bottom}
                    set L to item 1 of b
                    set R to item 3 of b
                    set T to item 2 of b
                    set B to item 4 of b
                    set W to (R - L)
                    set H to (B - T)
                    if (absDiff(W, \(W)) ≤ \(tolSize)) and (absDiff(H, \(H)) ≤ \(tolSize)) and (absDiff(L, \(L)) ≤ \(tolPos)) then
                        set theTarget to (target of window i as alias)
                        return POSIX path of theTarget
                    end if
                on error
                    -- 忽略异常窗口
                end try
            end repeat
            return ""
        end tell
        """

        if let appleScript = NSAppleScript(source: script) {
            var error: NSDictionary?
            let result = appleScript.executeAndReturnError(&error)
            if error == nil, let path = result.stringValue, !path.isEmpty {
                return path
            }
        }
        return nil
    }
    
    /// 收集桌面上下文
    private func gatherDesktopContext(at location: CGPoint, precomputedSelectedPaths: [String]? = nil, precomputedClickedItem: (name: String?, path: String?, isFile: Bool)? = nil) -> (targetURL: URL?, selectedURLs: [URL], menuKind: FIMenuKind) {
        var targetURL: URL? = nil
        var selectedURLs: [URL] = []
        var menuKind: FIMenuKind = .contextualMenuForContainer
        
        // 获取桌面选中的项目（优先使用预计算的选中状态）
        let selectedPaths = precomputedSelectedPaths ?? getCurrentSelectedItems()
        selectedURLs = selectedPaths.compactMap { URL(fileURLWithPath: $0) }
        
        // 优先使用预计算的点击项目信息
        if let clicked = precomputedClickedItem {
            if let path = clicked.path {
                let clickedURL = URL(fileURLWithPath: path)
                if clicked.isFile {
                    targetURL = clickedURL.deletingLastPathComponent()
                } else {
                    targetURL = clickedURL
                }
            }
        }
        // 如果没有预计算的点击项目，尝试获取桌面点击项目
        else if let clickedItem = getDesktopClickedItem(at: location) {
            if clickedItem.isFile {
                targetURL = clickedItem.url.deletingLastPathComponent()
            } else {
                targetURL = clickedItem.url
            }
        }
        // 如果都没有，使用桌面路径作为默认值
        else {
            if let desktopPath = getDesktopPath() {
                targetURL = URL(fileURLWithPath: desktopPath)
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
        // 方法1（首选）：通过 AXDocument 属性获取该窗口文档 URL（针对鼠标下窗口）
        if let documentURL = getFinderWindowDocumentURL(window) {
            print("☁️ Finder窗口AX文档URL: \(documentURL)")
            if isCloudStoragePath(documentURL) {
                return true
            }
        }

        // 方法2（次选）：通过窗口标题检测关键字（启发式）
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
        }
        
        // 方法3（兜底）：使用 AppleScript 前窗路径，仅用于积极判断为云存储（不应因非云存储而提前返回）
        if let windowPath = getFinderWindowPathByAppleScript() {
            print("☁️ AppleScript前窗路径: \(windowPath)")
            if isCloudStoragePath(windowPath) {
                return true
            }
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

    /// 将鼠标下的 Finder 窗口置前（若存在）
    func bringFinderWindowToFront(at location: CGPoint) -> Bool {
        guard let win = getFinderWindowAt(location: location) else { return false }
        // 抬起窗口
        var actions: CFArray?
        if AXUIElementCopyActionNames(win, &actions) == .success,
           let actionNames = actions as? [String],
           actionNames.contains(kAXRaiseAction as String) {
            _ = AXUIElementPerformAction(win, kAXRaiseAction as CFString)
        }
        // 聚焦窗口
        _ = AXUIElementSetAttributeValue(win, kAXMainAttribute as CFString, kCFBooleanTrue)
        _ = AXUIElementSetAttributeValue(win, kAXFocusedAttribute as CFString, kCFBooleanTrue)
        return true
    }
    
    /// 从元素向上查找 Finder 窗口
    private func findFinderWindow(from element: AXUIElement) -> AXUIElement? {
        var currentElement = element
        
        
        // 最多向上查找 10 层
        for _ in 0..<10 {
            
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
        // 方法1：通过窗口所属应用的 PID 获取 bundleIdentifier（不要求活跃）
        var appElement: AXUIElement = window
        for _ in 0..<8 {
            var role: CFTypeRef?
            if AXUIElementCopyAttributeValue(appElement, kAXRoleAttribute as CFString, &role) == .success,
               let roleString = role as? String, roleString == kAXApplicationRole {
                break
            }
            var parent: CFTypeRef?
            if AXUIElementCopyAttributeValue(appElement, kAXParentAttribute as CFString, &parent) != .success { break }
            appElement = parent as! AXUIElement
        }
        var pid: pid_t = 0
        AXUIElementGetPid(appElement, &pid)
        if pid != 0, let runningApp = NSRunningApplication(processIdentifier: pid) {
            if runningApp.bundleIdentifier == "com.apple.finder" {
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

    #if APP_STORE
    /// 兜底：使用 CGWindow 列表判断鼠标下是否为 Finder 顶层窗口
    private func isFinderWindowUnderMouseByCGWindow(at location: CGPoint) -> Bool {
        guard let windowList = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] else {
            return false
        }
        for window in windowList {
            guard let bounds = window[kCGWindowBounds as String] as? [String: Any],
                  let x = bounds["X"] as? CGFloat,
                  let y = bounds["Y"] as? CGFloat,
                  let width = bounds["Width"] as? CGFloat,
                  let height = bounds["Height"] as? CGFloat else { continue }
            let frame = CGRect(x: x, y: y, width: width, height: height)
            if !frame.contains(location) { continue }
            let owner = window[kCGWindowOwnerName as String] as? String ?? ""
            let layer = window[kCGWindowLayer as String] as? Int ?? 0
            let alpha = window[kCGWindowAlpha as String] as? CGFloat ?? 1.0
            if owner == "Finder" && layer == 0 && alpha > 0.01 {
                return true
            }
        }
        return false
    }

    /// 兜底：通过聚焦 Finder 窗口的 document 路径判断是否为云存储
    private func isCloudStorageFinderByFocusedAX() -> Bool? {
        do {
            guard let app = Application.allForBundleID("com.apple.finder").first else { return nil }
            if let focusedWin: UIElement = try app.attribute(.focusedWindow) {
                if let doc: String = try? focusedWin.attribute(.document) {
                    let path = doc.hasPrefix("file://") ? (URL(string: doc)?.path ?? doc) : doc
                    print("[Detect] 聚焦 Finder 窗口 document: \(path)")
                    return isCloudStoragePath(path)
                }
            }
        } catch {
            print("[Detect] AX 读取聚焦 Finder 窗口失败: \(error)")
        }
        #if APP_STORE
        // 兜底：尝试使用 AppleScript 获取前台 Finder 窗口路径（需要自动化权限）
        if hasCachedFinderPermission(), let path = getFinderWindowPathByAppleScript() {
            print("[Detect] 兜底 AppleScript 前窗路径: \(path)")
            return isCloudStoragePath(path)
        }
        #endif
        return nil
    }

    /// 获取鼠标下顶层 Finder 窗口的标题（CGWindow）
    private func topFinderWindowTitleUnderMouse(at location: CGPoint) -> String? {
        guard let windowList = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] else {
            return nil
        }
        for window in windowList {
            guard let bounds = window[kCGWindowBounds as String] as? [String: Any],
                  let x = bounds["X"] as? CGFloat,
                  let y = bounds["Y"] as? CGFloat,
                  let width = bounds["Width"] as? CGFloat,
                  let height = bounds["Height"] as? CGFloat else { continue }
            let frame = CGRect(x: x, y: y, width: width, height: height)
            if !frame.contains(location) { continue }
            let owner = window[kCGWindowOwnerName as String] as? String ?? ""
            let layer = window[kCGWindowLayer as String] as? Int ?? 0
            let alpha = window[kCGWindowAlpha as String] as? CGFloat ?? 1.0
            if owner == "Finder" && layer == 0 && alpha > 0.01 {
                let name = window[kCGWindowName as String] as? String
                return name
            }
        }
        return nil
    }

    /// 基于窗口标题的云存储启发式判断
    private func isCloudStorageTitleHeuristic(_ title: String) -> Bool {
        let identifiers = [
            "iCloud", "iCloud Drive", "iCloud 云盘",
            "OneDrive", "OneDrive -", // 组织/个人
            "Google Drive", "Google Drive -",
            "Dropbox", "Box"
        ]
        for key in identifiers {
            if title.localizedCaseInsensitiveContains(key) { return true }
        }
        return false
    }
    #endif
    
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
        NSLog("🖱️ [云存储路径检测] 开始检测路径: %@", path)
        
        // 检查缓存
        if let cachedResult = pathCache[path] {
            NSLog("🖱️ [云存储路径检测] 使用缓存结果: %@", cachedResult ? "是云存储" : "不是云存储")
            return cachedResult
        }
        
        NSLog("🖱️ [云存储路径检测] 缓存未命中，开始完整检测")
        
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
        
        NSLog("🖱️ [云存储路径检测] 方法1: 路径标识检测，检查 %d 个标识符", cloudIdentifiers.count)
        for identifier in cloudIdentifiers {
            if path.contains(identifier) {
                NSLog("🖱️ [云存储路径检测] ✅ 方法1成功: 通过路径标识检测到云存储 - %@", identifier)
                pathCache[path] = true
                return true
            }
        }
        NSLog("🖱️ [云存储路径检测] 方法1失败: 未找到匹配的路径标识")
        
        // 方法2：通过文件系统属性检测
        NSLog("🖱️ [云存储路径检测] 方法2: 文件系统属性检测")
        if isCloudStorageByFileSystem(path) {
            NSLog("🖱️ [云存储路径检测] ✅ 方法2成功: 通过文件系统属性检测到云存储")
            pathCache[path] = true
            return true
        }
        NSLog("🖱️ [云存储路径检测] 方法2失败: 文件系统属性检测未发现云存储")
        
        // 方法3：通过检查父目录
        NSLog("🖱️ [云存储路径检测] 方法3: 父目录检测")
        if isCloudStorageByParentDirectory(path) {
            NSLog("🖱️ [云存储路径检测] ✅ 方法3成功: 通过父目录检测到云存储")
            pathCache[path] = true
            return true
        }
        NSLog("🖱️ [云存储路径检测] 方法3失败: 父目录检测未发现云存储")
        
        // 方法4：检查是否为 iCloud 同步的桌面
        NSLog("🖱️ [云存储路径检测] 方法4: iCloud 桌面专用检测")
        if isICloudDesktop(path) {
            NSLog("🖱️ [云存储路径检测] ✅ 方法4成功: 检测到 iCloud 同步桌面")
            pathCache[path] = true
            return true
        }
        NSLog("🖱️ [云存储路径检测] 方法4失败: 不是 iCloud 同步桌面")
        
        NSLog("🖱️ [云存储路径检测] ❌ 所有方法都失败，不是云存储路径")
        pathCache[path] = false
        return false
    }
    
    /// 检查是否为 iCloud 同步的桌面
    private func isICloudDesktop(_ path: String) -> Bool {
        NSLog("🖱️ [iCloud桌面检测] 开始检测路径: %@", path)
        
        // 检查路径是否包含桌面相关标识
        let desktopIdentifiers = ["Desktop", "桌面"]
        NSLog("🖱️ [iCloud桌面检测] 检查桌面标识符: %@", desktopIdentifiers.joined(separator: ", "))
        
        var matchedDesktopIdentifier: String? = nil
        for identifier in desktopIdentifiers {
            if path.contains(identifier) {
                matchedDesktopIdentifier = identifier
                NSLog("🖱️ [iCloud桌面检测] ✅ 找到桌面标识符: %@", identifier)
                break
            }
        }
        
        guard let matchedIdentifier = matchedDesktopIdentifier else {
            NSLog("🖱️ [iCloud桌面检测] ❌ 路径中未包含桌面标识符")
            return false
        }
        
        // 检查父目录是否为 iCloud 相关
        let parentPath = URL(fileURLWithPath: path).deletingLastPathComponent().path
        NSLog("🖱️ [iCloud桌面检测] 父目录路径: %@", parentPath)
        
        let iCloudIdentifiers = [
            "com~apple~CloudDocs",
            "Mobile Documents",
            "iCloud Drive",
            "iCloud"
        ]
        
        NSLog("🖱️ [iCloud桌面检测] 检查 iCloud 标识符: %@", iCloudIdentifiers.joined(separator: ", "))
        for identifier in iCloudIdentifiers {
            if parentPath.contains(identifier) {
                NSLog("🖱️ [iCloud桌面检测] ✅ 在父目录中找到 iCloud 标识符: %@", identifier)
                NSLog("🖱️ [iCloud桌面检测] 完整路径分析: 路径包含'%@'，父目录包含'%@'", matchedIdentifier, identifier)
                return true
            }
        }
        
        NSLog("🖱️ [iCloud桌面检测] ❌ 父目录中未找到 iCloud 标识符")
        NSLog("🖱️ [iCloud桌面检测] 路径详情: 完整路径=%@, 父目录=%@", path, parentPath)
        return false
    }
    
    /// 通过文件系统属性检测云存储
    private func isCloudStorageByFileSystem(_ path: String) -> Bool {
        NSLog("🖱️ [文件系统属性检测] 开始检测路径: %@", path)
        
        let url = URL(fileURLWithPath: path)
        
        // 检查路径是否存在
        let fileManager = FileManager.default
        var isDirectory: ObjCBool = false
        let exists = fileManager.fileExists(atPath: path, isDirectory: &isDirectory)
        NSLog("🖱️ [文件系统属性检测] 路径存在: %@, 是目录: %@", exists ? "是" : "否", isDirectory.boolValue ? "是" : "否")
        
        if !exists {
            NSLog("🖱️ [文件系统属性检测] ❌ 路径不存在，返回 false")
            return false
        }
        
        // 检查是否为 iCloud 同步的文件夹
        do {
            NSLog("🖱️ [文件系统属性检测] 获取资源值: isUbiquitousItemKey")
            let resourceValues = try url.resourceValues(forKeys: [
                .isUbiquitousItemKey
            ])
            
            if let isUbiquitous = resourceValues.isUbiquitousItem {
                NSLog("🖱️ [文件系统属性检测] isUbiquitousItem 值: %@", isUbiquitous ? "true" : "false")
                if isUbiquitous {
                    NSLog("🖱️ [文件系统属性检测] ✅ 检测到 iCloud 同步项")
                    return true
                }
            } else {
                NSLog("🖱️ [文件系统属性检测] isUbiquitousItem 值为 nil")
            }
            
        } catch {
            NSLog("🖱️ [文件系统属性检测] ❌ 获取资源值失败: %@", error.localizedDescription)
        }
        
        NSLog("🖱️ [文件系统属性检测] ❌ 不是 iCloud 同步项，返回 false")
        return false
    }
    
    /// 通过检查父目录检测云存储
    private func isCloudStorageByParentDirectory(_ path: String) -> Bool {
        NSLog("🖱️ [父目录检测] 开始检测路径: %@", path)
        
        var currentPath = path
        
        // 向上检查最多 5 层父目录
        for level in 0..<5 {
            let parentPath = URL(fileURLWithPath: currentPath).deletingLastPathComponent().path
            NSLog("🖱️ [父目录检测] 第 %d 层: 当前路径=%@, 父路径=%@", level + 1, currentPath, parentPath)
            
            if parentPath == currentPath || parentPath == "/" {
                NSLog("🖱️ [父目录检测] 到达根目录或路径未变化，停止检测")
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
            
            NSLog("🖱️ [父目录检测] 检查父路径中的云存储标识符")
            for identifier in cloudIdentifiers {
                if parentPath.contains(identifier) {
                    NSLog("🖱️ [父目录检测] ✅ 在第 %d 层父目录中找到云存储标识符: %@", level + 1, identifier)
                    NSLog("🖱️ [父目录检测] 匹配详情: 父路径=%@, 标识符=%@", parentPath, identifier)
                    return true
                }
            }
            
            currentPath = parentPath
        }
        
        NSLog("🖱️ [父目录检测] ❌ 向上检查 5 层父目录都未找到云存储标识符")
        return false
    }
    
    
    /// 检查指定位置是否有可见窗口
    private func hasVisibleWindowAt(location: CGPoint) -> Bool {
        // 获取所有窗口
        let windowList = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID)
        
        guard let windows = windowList as? [[String: Any]] else {
            print("❌ 无法获取窗口列表")
            return false
        }
        
        for (index, window) in windows.enumerated() {
            if let bounds = window[kCGWindowBounds as String] as? [String: Any],
               let x = bounds["X"] as? CGFloat,
               let y = bounds["Y"] as? CGFloat,
               let width = bounds["Width"] as? CGFloat,
               let height = bounds["Height"] as? CGFloat {
                
                let windowFrame = CGRect(x: x, y: y, width: width, height: height)
                let windowName = window[kCGWindowName as String] as? String ?? "未知窗口"
                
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
        // 在多显示器环境下，使用更精确的缓存键（包含屏幕信息）
        // 因为不同显示器可能有不同的窗口列表
        let screens = NSScreen.screens
        var locationScreenIndex: Int = -1
        for (index, screen) in screens.enumerated() {
            if screen.frame.contains(location) {
                locationScreenIndex = index
                NSLog("🖱️ [真实窗口检测] 位置在屏幕 %d 内: frame=(%.1f, %.1f, %.1f, %.1f)", 
                      index, screen.frame.origin.x, screen.frame.origin.y, screen.frame.width, screen.frame.height)
                break
            }
        }
        
        // 使用屏幕索引和位置作为缓存键，确保不同显示器的缓存不冲突
        let key = "\(locationScreenIndex)_\(location.x),\(location.y)"
        NSLog("🖱️ [真实窗口检测] 开始检测位置: (%.1f, %.1f), 屏幕索引: %d", location.x, location.y, locationScreenIndex)
        
        // 检查缓存
        if let cached = windowDetectionCache[key] {
            NSLog("🖱️ [真实窗口检测] 使用缓存结果: %@", cached.hasRealWindow ? "有真实窗口" : "无真实窗口")
            if cached.hasRealWindow {
                NSLog("🖱️ [真实窗口检测] 缓存窗口信息: %@ (%@)", cached.windowName ?? "未知", cached.windowOwner ?? "未知")
            }
            return cached.hasRealWindow
        }
        
        // 获取所有窗口（前到后顺序）
        // 注意：CGWindowInfo 返回的坐标是全局坐标（屏幕坐标），和 CGEvent.location 一致
        let windowList = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID)
        
        guard let windows = windowList as? [[String: Any]] else {
            NSLog("🖱️ [真实窗口检测] ❌ 无法获取窗口列表")
            let emptyResult = (hasRealWindow: false, windowName: nil as String?, windowOwner: nil as String?)
            windowDetectionCache[key] = emptyResult
            return false
        }
        
        NSLog("🖱️ [真实窗口检测] 获取到 %d 个窗口，开始遍历", windows.count)
        
        // 只检查可能覆盖鼠标位置的窗口，按系统返回的前后顺序遍历
        var checkedCount = 0
        for (idx, window) in windows.enumerated() {
            guard let bounds = window[kCGWindowBounds as String] as? [String: Any],
                  let x = bounds["X"] as? CGFloat,
                  let y = bounds["Y"] as? CGFloat,
                  let width = bounds["Width"] as? CGFloat,
                  let height = bounds["Height"] as? CGFloat else {
                continue
            }
            
            // CGWindowInfo 返回的坐标是全局坐标（屏幕坐标）
            // 注意：macOS 的坐标系统是左下角为原点，Y 轴向上
            // 但 CGWindowInfo 返回的坐标可能使用不同的坐标系统
            // 需要确保和 CGEvent.location 的坐标系统一致
            let windowFrame = CGRect(x: x, y: y, width: width, height: height)
            
            // 调试：记录窗口 frame 和鼠标位置的关系
            let containsLocation = windowFrame.contains(location)
            if containsLocation || (abs(x - location.x) < 50 && abs(y - location.y) < 50) {
                NSLog("🖱️ [真实窗口检测] 窗口[%d] frame=(%.1f, %.1f, %.1f, %.1f), 鼠标位置=(%.1f, %.1f), 包含: %@", 
                      idx, x, y, width, height, location.x, location.y, containsLocation ? "是" : "否")
            }
            
            // 只检查覆盖鼠标位置的窗口（前->后第一个命中作为候选）
            if windowFrame.contains(location) {
                checkedCount += 1
                let windowName = window[kCGWindowName as String] as? String ?? ""
                let windowOwner = window[kCGWindowOwnerName as String] as? String ?? ""
                let layer = window[kCGWindowLayer as String] as? Int ?? 0
                let alpha = window[kCGWindowAlpha as String] as? CGFloat ?? 1.0
                let windowNumber = window[kCGWindowNumber as String] as? Int ?? -1
                
                // 尝试获取进程 ID（用于调试）
                var ownerPID: Int32? = nil
                if let pid = window[kCGWindowOwnerPID as String] as? Int32 {
                    ownerPID = pid
                } else if let pid = window["kCGWindowOwnerPID"] as? Int32 {
                    ownerPID = pid
                } else if let pid = window["OwnerPID"] as? Int32 {
                    ownerPID = pid
                }
                
                if let pid = ownerPID {
                    NSLog("🖱️ [真实窗口检测] 覆盖位置的窗口[%d/%d]: name='%@', owner='%@', layer=%d, alpha=%.2f, number=%d, PID=%d, frame=(%.1f, %.1f, %.1f, %.1f)",
                          idx, windows.count, windowName, windowOwner, layer, alpha, windowNumber, pid, x, y, width, height)
                } else {
                    NSLog("🖱️ [真实窗口检测] 覆盖位置的窗口[%d/%d]: name='%@', owner='%@', layer=%d, alpha=%.2f, number=%d, PID=未知, frame=(%.1f, %.1f, %.1f, %.1f)",
                          idx, windows.count, windowName, windowOwner, layer, alpha, windowNumber, x, y, width, height)
                    // 调试：打印窗口字典的所有键
                    let allKeys = Array(window.keys)
                    NSLog("🖱️ [真实窗口检测] 窗口字典的所有键: %@", allKeys.joined(separator: ", "))
                }

                let isReal = isRealApplicationWindow(window: window)
                NSLog("🖱️ [真实窗口检测] 窗口[%d] 是否为真实应用窗口: %@", idx, isReal ? "是" : "否")
                
                if isReal {
                    // 特殊处理：如果窗口是 Window Server 且尺寸很小，可能是系统 UI 元素，继续检查下一层
                    if windowOwner.localizedCaseInsensitiveContains("Window Server") {
                        // 检查窗口尺寸
                        if let bounds = window[kCGWindowBounds as String] as? [String: Any],
                           let width = bounds["Width"] as? CGFloat,
                           let height = bounds["Height"] as? CGFloat {
                            // 如果窗口很小（可能是鼠标指针、菜单阴影等系统 UI），继续检查下一层
                            if width < 100 && height < 100 {
                                NSLog("🖱️ [真实窗口检测] 窗口[%d] 是 Window Server 且尺寸很小 (%.1f x %.1f)，可能是系统 UI，继续检查下一层", idx, width, height)
                                continue
                            }
                        }
                    }
                    
                    let visibleName = windowName.isEmpty ? "(无标题窗口)" : windowName
                    let visibleOwner = windowOwner.isEmpty ? "(未知应用)" : windowOwner
                    NSLog("🖱️ [真实窗口检测] ✅ 找到覆盖鼠标位置的真实应用窗口: %@ (%@)", visibleName, visibleOwner)
                    let result = (hasRealWindow: true, windowName: visibleName, windowOwner: visibleOwner)
                    windowDetectionCache[key] = result
                    return true
                } else {
                    // 继续寻找下一层（例如系统 UI 或透明窗口）
                    NSLog("🖱️ [真实窗口检测] 窗口[%d] 不是真实应用窗口，继续检查下一层", idx)
                    continue
                }
            }
        }
        
        NSLog("🖱️ [真实窗口检测] 检查了 %d 个覆盖位置的窗口，未找到真实应用窗口", checkedCount)
        // 缓存结果
        let result = (hasRealWindow: false, windowName: nil as String?, windowOwner: nil as String?)
        windowDetectionCache[key] = result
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
            return titleString.contains("Dock")
        }
        
        return false
    }
    
    
    /// 判断是否为真正的应用窗口
    private func isRealApplicationWindow(window: [String: Any]) -> Bool {
        let windowName = window[kCGWindowName as String] as? String ?? ""
        let windowOwner = window[kCGWindowOwnerName as String] as? String ?? ""
        let windowLayer = window[kCGWindowLayer as String] as? Int ?? 0
        let windowAlpha = window[kCGWindowAlpha as String] as? CGFloat ?? 1.0
        
        NSLog("🖱️ [窗口判断] 开始判断窗口: name='%@', owner='%@', layer=%d, alpha=%.2f", windowName, windowOwner, windowLayer, windowAlpha)
        
        // 方法1：通过进程 ID 和 Bundle ID 判断（最可靠，不依赖语言）
        // CGWindowInfo 字典中的键可能是 kCGWindowOwnerPID 或 "kCGWindowOwnerPID"
        var ownerPID: Int32? = nil
        if let pid = window[kCGWindowOwnerPID as String] as? Int32 {
            ownerPID = pid
        } else if let pid = window["kCGWindowOwnerPID"] as? Int32 {
            ownerPID = pid
        } else if let pid = window["OwnerPID"] as? Int32 {
            ownerPID = pid
        }
        
        if let pid = ownerPID {
            NSLog("🖱️ [窗口判断] 窗口进程 ID: %d", pid)
            
            if let runningApp = NSRunningApplication(processIdentifier: pid) {
                let bundleID = runningApp.bundleIdentifier ?? ""
                let processName = runningApp.localizedName ?? ""
                NSLog("🖱️ [窗口判断] 窗口 Bundle ID: %@, 进程名: %@", bundleID, processName)
                
                // 排除所有系统应用（com.apple.*）
                if bundleID.hasPrefix("com.apple.") {
                    NSLog("🖱️ [窗口判断] ❌ 是系统应用 (Bundle ID: %@)，排除", bundleID)
                    return false
                }
                
                // 排除常见的系统进程（即使没有 bundle ID）
                // 注意：这些是进程名，不是窗口所有者名，所以不受语言影响
                let systemProcessNames = [
                    "Window Server",
                    "Dock",
                    "SystemUIServer",
                    "ControlCenter",
                    "NotificationCenter",
                    "Spotlight"
                ]
                
                for sysName in systemProcessNames {
                    if processName.localizedCaseInsensitiveContains(sysName) {
                        NSLog("🖱️ [窗口判断] ❌ 是系统进程 (进程名: %@)，排除", processName)
                        return false
                    }
                }
            } else {
                NSLog("🖱️ [窗口判断] ⚠️ 无法获取进程信息 (PID: %d)", pid)
                // 无法获取进程信息时，检查窗口所有者是否为系统窗口
                let systemWindowOwners = [
                    "Window Server",
                    "Dock",
                    "SystemUIServer",
                    "Control Center",
                    "NotificationCenter",
                    "Spotlight",
                    "Finder"
                ]
                for sysOwner in systemWindowOwners {
                    if windowOwner.localizedCaseInsensitiveContains(sysOwner) {
                        NSLog("🖱️ [窗口判断] ❌ 无法获取进程信息但窗口所有者是系统窗口 (%@)，排除", windowOwner)
                        return false
                    }
                }
            }
        } else {
            NSLog("🖱️ [窗口判断] ⚠️ 无法获取窗口进程 ID，使用备用检测方法")
            // 即使无法获取进程 ID，也检查窗口所有者是否为系统窗口
            let systemWindowOwners = [
                "Window Server",
                "Dock",
                "SystemUIServer",
                "Control Center",
                "NotificationCenter",
                "Spotlight",
                "Finder"
            ]
            for sysOwner in systemWindowOwners {
                if windowOwner.localizedCaseInsensitiveContains(sysOwner) {
                    NSLog("🖱️ [窗口判断] ❌ 无法获取进程 ID 但窗口所有者是系统窗口 (%@)，排除", windowOwner)
                    return false
                }
            }
        }
        
        // 方法2：排除低层级或异常高层级的窗口
        // 系统窗口通常在负层级，但有些系统窗口在异常高的正层级（如 2147483630）
        if windowLayer < 0 {
            NSLog("🖱️ [窗口判断] ❌ 层级 < 0 (layer=%d)，排除", windowLayer)
            return false
        }
        // 排除异常高的正层级（通常是系统窗口的特殊层级）
        // macOS 窗口层级范围通常是 -2147483648 到 2147483647
        // 如果层级接近最大值（如 > 2000000000），很可能是系统窗口
        if windowLayer > 2000000000 {
            NSLog("🖱️ [窗口判断] ❌ 层级异常高 (layer=%d > 2000000000)，排除（可能是系统窗口）", windowLayer)
            return false
        }
        if windowAlpha <= 0.01 {
            NSLog("🖱️ [窗口判断] ❌ 透明度太低 (alpha=%.2f)，排除", windowAlpha)
            return false
        }
        
        // 方法3：排除 Window Server 的小窗口（可能是系统 UI 元素，如鼠标指针、菜单阴影等）
        if windowOwner.localizedCaseInsensitiveContains("Window Server") {
            if let bounds = window[kCGWindowBounds as String] as? [String: Any],
               let width = bounds["Width"] as? CGFloat,
               let height = bounds["Height"] as? CGFloat {
                // Window Server 的小窗口（< 100x100）通常是系统 UI 元素，应该排除
                if width < 100 && height < 100 {
                    NSLog("🖱️ [窗口判断] ❌ Window Server 的小窗口 (%.1f x %.1f)，排除（可能是系统 UI 元素）", width, height)
                    return false
                }
            }
        }
        
        // 方法4：排除全屏但无名称的窗口（可能是桌面背景）
        if windowName.isEmpty && windowOwner.isEmpty {
            NSLog("🖱️ [窗口判断] ❌ 窗口名称和所有者都为空，排除（可能是桌面背景）")
            return false
        }
        
        // 方法4：排除过大的窗口（可能是桌面背景或 Dock）
        if let bounds = window[kCGWindowBounds as String] as? [String: Any],
           let x = bounds["X"] as? CGFloat,
           let y = bounds["Y"] as? CGFloat,
           let width = bounds["Width"] as? CGFloat,
           let height = bounds["Height"] as? CGFloat {
            NSLog("🖱️ [窗口判断] 窗口尺寸和位置: (%.1f, %.1f) %.1f x %.1f", x, y, width, height)
            
            // 获取屏幕尺寸
            let screens = NSScreen.screens
            var isFullScreen = false
            var matchedScreen: NSScreen?
            for screen in screens {
                let screenFrame = screen.frame
                // 检查窗口是否覆盖整个屏幕（允许小的误差）
                if abs(x - screenFrame.origin.x) < 1.0 &&
                   abs(y - screenFrame.origin.y) < 1.0 &&
                   abs(width - screenFrame.width) < 1.0 &&
                   abs(height - screenFrame.height) < 1.0 {
                    isFullScreen = true
                    matchedScreen = screen
                    NSLog("🖱️ [窗口判断] 窗口覆盖整个屏幕: (%.1f, %.1f) %.1f x %.1f", screenFrame.origin.x, screenFrame.origin.y, screenFrame.width, screenFrame.height)
                    break
                }
            }
            
            // 如果窗口覆盖整个屏幕，很可能是桌面背景或 Dock
            if isFullScreen {
                // 如果窗口名称或所有者为空，排除
                if windowName.isEmpty || windowOwner.isEmpty {
                    NSLog("🖱️ [窗口判断] ❌ 全屏窗口且名称或所有者为空 (%.1f x %.1f)，排除（可能是桌面背景）", width, height)
                    return false
                }
                
                // 如果窗口很大且层级较高，可能是 Dock 或系统 UI
                // Dock 通常层级较高（layer >= 20），且覆盖整个屏幕
                if windowLayer >= 20 && width >= 1000 && height >= 600 {
                    NSLog("🖱️ [窗口判断] ❌ 全屏窗口且层级较高 (layer=%d, %.1f x %.1f)，排除（可能是 Dock 或系统 UI）", windowLayer, width, height)
                    return false
                }
            }
            
            // 排除异常大的窗口（可能是桌面背景）
            // 如果窗口尺寸远大于任何屏幕，可能是系统窗口
            var maxScreenSize: CGFloat = 0
            for screen in screens {
                let screenSize = screen.frame.width * screen.frame.height
                maxScreenSize = max(maxScreenSize, screenSize)
            }
            let windowSize = width * height
            if windowSize > maxScreenSize * 1.1 {  // 允许 10% 误差
                NSLog("🖱️ [窗口判断] ❌ 窗口尺寸异常大 (%.1f x %.1f, 屏幕最大: %.1f)，排除", width, height, maxScreenSize)
                return false
            }
        }
        
        NSLog("🖱️ [窗口判断] ✅ 通过所有检查，判定为真实应用窗口")
        return true
    }
    
    /// 获取桌面路径
    private func getDesktopPath() -> String? {
        NSLog("🖱️ [获取桌面路径] 开始获取桌面路径")
        
        // 统一使用 getpwuid(getuid()) 获取真实用户目录
        let uid = getuid()
        NSLog("🖱️ [获取桌面路径] 当前用户 UID: %d", uid)
        
        if let pw = getpwuid(uid) {
            let homeDir = String(cString: pw.pointee.pw_dir)
            NSLog("🖱️ [获取桌面路径] 用户主目录: %@", homeDir)
            
            let desktopPath = (homeDir as NSString).appendingPathComponent("Desktop")
            NSLog("🖱️ [获取桌面路径] ✅ 计算得到桌面路径: %@", desktopPath)
            
            // 检查路径是否存在
            let fileManager = FileManager.default
            var isDirectory: ObjCBool = false
            let exists = fileManager.fileExists(atPath: desktopPath, isDirectory: &isDirectory)
            NSLog("🖱️ [获取桌面路径] 路径存在: %@, 是目录: %@", exists ? "是" : "否", isDirectory.boolValue ? "是" : "否")
            
            if exists {
                // 尝试获取真实路径（处理符号链接）
                if let resolvedPath = try? fileManager.destinationOfSymbolicLink(atPath: desktopPath) {
                    NSLog("🖱️ [获取桌面路径] 发现符号链接，真实路径: %@", resolvedPath)
                } else {
                    // 检查是否是符号链接
                    let attributes = try? fileManager.attributesOfItem(atPath: desktopPath)
                    if let type = attributes?[.type] as? FileAttributeType, type == .typeSymbolicLink {
                        NSLog("🖱️ [获取桌面路径] 是符号链接，尝试解析")
                        if let realPath = try? fileManager.destinationOfSymbolicLink(atPath: desktopPath) {
                            let fullPath = (realPath as NSString).isAbsolutePath ? realPath : (homeDir as NSString).appendingPathComponent(realPath)
                            NSLog("🖱️ [获取桌面路径] 解析后的真实路径: %@", fullPath)
                            return fullPath
                        }
                    }
                }
            }
            
            return desktopPath
        }
        
        NSLog("🖱️ [获取桌面路径] ❌ 无法通过 getpwuid 获取用户信息")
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
        let key = "\(location.x),\(location.y)"
        
        // 检查缓存
        if let cached = clickedItemCache[key] {
            if let cachedItem = cached {
                print("🚀 使用缓存的点击项目信息: \(cachedItem.name ?? "未知") - \(cachedItem.path ?? "无路径")")
            } else {
                print("🚀 使用缓存的点击项目信息: 无项目")
            }
            return cached
        }
        
        
        // 使用缓存的 AXSwift 信息
        let axInfo = getAXSwiftInfo(at: location)
        
        var result: (name: String?, path: String?, isFile: Bool)?
        
        // 如果在 Finder 中，尝试获取项目信息
        if axInfo.isFinder {
            result = getClickedItemByAXSwift(at: location)
        }
        // 如果在桌面，尝试桌面方法
        else if !axInfo.isDock && !axInfo.isFinder {
            if let desktopItem = getDesktopClickedItem(at: location) {
                result = (
                    name: desktopItem.url.lastPathComponent,
                    path: desktopItem.url.path,
                    isFile: desktopItem.isFile
                )
            }
        }
        
        // 缓存结果
        clickedItemCache[key] = result
        
        if let item = result {
            print("✅ 获取到项目信息: \(item.name ?? "无名称") - \(item.path ?? "无路径")")
        } else {
            print("ℹ️ 未获取到项目信息")
        }
        
        return result
    }
    
    /// 通过 AXSwift 获取被点击的项目信息
    private func getClickedItemByAXSwift(at location: CGPoint) -> (name: String?, path: String?, isFile: Bool)? {
        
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
        }
        
        // 尝试获取描述属性（可能包含完整文件名）
        var description: CFTypeRef?
        let descriptionResult = AXUIElementCopyAttributeValue(targetElement, kAXDescriptionAttribute as CFString, &description)
        if descriptionResult == .success, let descriptionString = description as? String {
            // 如果描述包含文件扩展名，使用描述作为文件名
            if descriptionString.contains(".") && !descriptionString.contains(" ") {
                name = descriptionString
            }
        }
        
        // 尝试获取值属性
        var value: CFTypeRef?
        let valueResult = AXUIElementCopyAttributeValue(targetElement, kAXValueAttribute as CFString, &value)
        if valueResult == .success, let valueString = value as? String {
            // 如果值包含文件扩展名，使用值作为文件名
            if valueString.contains(".") && !valueString.contains(" ") {
                name = valueString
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
            } else {
            // 如果无法获取完整路径，尝试构建完整路径
            if let filename = path, !filename.isEmpty {
                // 使用更可靠的桌面检测方法，而不是依赖 AXSwift 缓存
                let isOnDesktop = isMouseOnDesktop(at: location)
                
                if isOnDesktop {
                    // 在桌面情况下，直接使用桌面路径
                    if let desktopPath = getDesktopPath() {
                        let fullPath = desktopPath.hasSuffix("/") ? desktopPath + filename : desktopPath + "/" + filename
                        path = fullPath
                    }
                } else {
                    // 在 Finder 窗口中，使用 Finder 窗口路径
                    if let windowPath = getFinderWindowPathByAppleScript() {
                        let fullPath = windowPath.hasSuffix("/") ? windowPath + filename : windowPath + "/" + filename
                        path = fullPath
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
        #if APP_STORE
        // 沙盒环境：尝试使用 AXSwift 获取选中的项目
        return getCurrentSelectedItemsByAXSwift()
        #else
        // 非沙盒环境：通过 AppleScript 获取选中的项目
        guard hasCachedFinderPermission() else {
            print("❌ 无自动化权限")
            return []
        }
        
        let script = """
        with timeout of 1 seconds
        tell application "Finder"
            set itemPaths to {}
            set theSelection to {}
            -- 简单轮询等待 Finder 内部选择状态完成同步
            repeat 3 times
                set theSelection to selection
                if theSelection is not {} then exit repeat
                delay 0.05
            end repeat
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
        end timeout
        """
        
        if let appleScript = NSAppleScript(source: script) {
            var error: NSDictionary?
            let result = appleScript.executeAndReturnError(&error)
            
            if let error = error {
                print("❌ AppleScript 执行失败: \(error)")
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
        #endif
    }

    // MARK: - AX 辅助工具（仅 APP_STORE 使用）

    /// 判断是否为桌面窗口标题（空/含 Desktop/桌面）
    private func axIsDesktopWindowTitle(_ title: String?) -> Bool {
        guard let t = title?.trimmingCharacters(in: .whitespacesAndNewlines) else { return false }
        return t.isEmpty || t.localizedCaseInsensitiveContains("Desktop") || t.contains("桌面")
    }

    /// 在容器中寻找文件列表（Outline/List），通过遍历子节点（BFS，限制深度）
    private func axFindFileListElement(in container: UIElement) -> UIElement? {
        struct QueueItem { let element: UIElement; let depth: Int }
        var queue: [QueueItem] = [QueueItem(element: container, depth: 0)]
        let maxDepth = 6
        var index = 0
        while index < queue.count {
            let current = queue[index]
            index += 1
            if current.depth > maxDepth { continue }

            if let role: Role = try? current.element.attribute(.role) {
                if role == .outline || role == .list {
                    print("[AXSelected] 找到文件列表 role=\(role)")
                    return current.element
                }
            }

            if let children: [UIElement] = try? current.element.attribute(.children) {
                for child in children {
                    queue.append(QueueItem(element: child, depth: current.depth + 1))
                }
            }
        }
        print("[AXSelected] 未找到文件列表元素")
        return nil
    }

    /// 获取窗口的基础路径（优先 .document，兼容 file://）
    private func axGetBasePathForWindow(_ window: UIElement) -> String? {
        if let docString: String = try? window.attribute(.document) {
            if docString.hasPrefix("file://") { return URL(string: docString)?.path }
            return docString
        }
        return nil
    }

    /// 通过 AXSwift 获取当前选中的项目（沙盒环境）
    private func getCurrentSelectedItemsByAXSwift() -> [String] {
        print("[AXSelected] 开始通过 AXSwift 获取选中项目（APP_STORE）")
        var selectedPaths: [String] = []

        do {
            // Finder 应用
            guard let finderApp = Application.allForBundleID("com.apple.finder").first else {
                print("❌ Finder 未运行")
                return []
            }

            // 聚焦窗口 + 所有窗口 作为候选
            var candidateWindows: [UIElement] = []
            let focused: UIElement? = try? finderApp.attribute(.focusedWindow)
            print("[AXSelected] 是否有聚焦窗口: \(focused != nil)")
            if let focused = focused { candidateWindows.append(focused) }
            if let all = try finderApp.windows() { candidateWindows.append(contentsOf: all) }
            print("[AXSelected] 候选 Finder 窗口数量: \(candidateWindows.count)")

            // 遍历候选窗口，提取选中项
            for window in candidateWindows {
                let title: String? = try? window.attribute(.title)
                let basePath = axGetBasePathForWindow(window)
                print("[AXSelected] 窗口标题=\(title ?? "(无)") basePath=\(basePath ?? "nil")")

                guard let fileList = axFindFileListElement(in: window) else {
                    print("[AXSelected] 未找到文件列表，跳过该窗口")
                    continue
                }
                guard let selection: [UIElement] = try fileList.attribute(.selectedChildren), !selection.isEmpty else {
                    print("[AXSelected] 文件列表中无选中项，跳过该窗口")
                    continue
                }

                print("[AXSelected] 命中选中项数量: \(selection.count)")

                for item in selection {
                    if let url: URL = try? item.attribute(.url) {
                        selectedPaths.append(url.path)
                        continue
                    }
                    let name: String? = try? item.attribute(.title)
                    if let name = name, !name.isEmpty {
                        if let base = basePath {
                            let path = URL(fileURLWithPath: base).appendingPathComponent(name).path
                            selectedPaths.append(path)
                        } else if axIsDesktopWindowTitle(title), let desktop = getDesktopPath() {
                            let path = URL(fileURLWithPath: desktop).appendingPathComponent(name).path
                            selectedPaths.append(path)
                        }
                    }
                }

                if !selectedPaths.isEmpty { break }
            }

            // 兜底：直接从桌面窗口读取
            if selectedPaths.isEmpty {
                print("[AXSelected] 候选窗口未取到选中项，尝试桌面窗口兜底…")
                if let all = try? finderApp.windows() {
                    if let desktopWin = all.first(where: { axIsDesktopWindowTitle((try? $0.attribute(.title) as String?) ?? nil) }) {
                        let basePath = axGetBasePathForWindow(desktopWin) ?? getDesktopPath()
                        if let list = axFindFileListElement(in: desktopWin),
                           let selection: [UIElement] = try? list.attribute(.selectedChildren),
                           !selection.isEmpty {
                            print("[AXSelected] 桌面窗口选中项数量: \(selection.count)")
                            for item in selection {
                                if let url: URL = try? item.attribute(.url) {
                                    selectedPaths.append(url.path)
                                } else if let name: String = (try? item.attribute(.title)) ?? nil, let base = basePath {
                                    let path = URL(fileURLWithPath: base).appendingPathComponent(name).path
                                    selectedPaths.append(path)
                                }
                            }
                        } else {
                            print("[AXSelected] 桌面窗口无选中项")
                        }
                    } else {
                        print("[AXSelected] 未找到疑似桌面窗口")
                    }
                }
            }
        } catch {
            print("❌ AXSwift 错误: \(error)")
        }

        print("[AXSelected] 完成，获取到选中项目数量: \(selectedPaths.count)")
        return selectedPaths
    }
    
    /// 更新选中状态（Finder/桌面分支）
    func updateSelectionState(clickedItem: (name: String?, path: String?, isFile: Bool), isOnDesktop: Bool = false) {
        guard let itemPath = clickedItem.path else {
            print("❌ 无法获取项目路径")
            return
        }
        
        if isOnDesktop {
            updateDesktopSelectionByAppleScript(itemPath: itemPath)
        } else {
            // Finder 窗口选择
            updateSelectionStateByAppleScript(clickedItem: clickedItem, itemPath: itemPath)
        }
    }
    
    // AXSwift 无法可靠设置 Finder 选中状态，相关实现已移除，统一由 AppleScript 负责
    
    /// 通过 AppleScript 更新选中状态（备用方法）
    private func updateSelectionStateByAppleScript(clickedItem: (name: String?, path: String?, isFile: Bool), itemPath: String) {
        print("   项目名称: \(clickedItem.name ?? "无")")
        print("   项目路径: \(clickedItem.path ?? "无")")
        print("   完整路径: \(itemPath)")

        // 使用 'select' 而非直接设置 selection，以确保 Finder 内部选择状态与 UI 同步
        // 同时加入少量 delay 与清空 selection，提升一致性
        let script = """
        with timeout of 1 seconds
        tell application "Finder"
            try
                set targetAlias to POSIX file "\(itemPath)" as alias
                activate
                set selection to {}
                delay 0.05
                select targetAlias
                delay 0.05
                return "select success (alias)"
            on error errMsg
                try
                    set targetName to "\(clickedItem.name ?? "")"
                    if targetName is not "" and targetName is not "无" then
                        activate
                        set selection to {}
                        delay 0.05
                        try
                            set candidates to every item of front window whose name is targetName
                            if candidates is not {} then
                                select item 1 of candidates
                                delay 0.05
                                return "select success (name): " & targetName
                            end if
                        on error
                            -- 忽略，用下面的回退
                        end try
                        -- 作为回退，继续使用 alias 再尝试一次
                        try
                            select POSIX file "\(itemPath)" as alias
                            delay 0.05
                            return "select success (fallback alias)"
                        on error errMsg2
                            return "选择失败: " & errMsg2
                        end try
                    end if
                    return "未找到目标项目"
                on error errMsg3
                    return "选择失败: " & errMsg3
                end try
            end try
        end tell
        end timeout

        """

        if let appleScript = NSAppleScript(source: script) {
            var error: NSDictionary?
            let result = appleScript.executeAndReturnError(&error)

            if let error = error {
                print("❌ AppleScript 更新选中状态失败: \(error)")
            } else {
                if let resultString = result.stringValue {
                    print("✅ AppleScript 选中状态更新结果: \(resultString)")
                } else {
                    print("✅ AppleScript 选中状态更新成功")
                }
            }
        }
    }

    /// 通过 AppleScript 更新桌面选中项（避免激活/打开 Finder 窗口）
    private func updateDesktopSelectionByAppleScript(itemPath: String) {
        let script = """
        with timeout of 1 seconds
        tell application "Finder"
            try
                set targetAlias to POSIX file "\(itemPath)" as alias
                -- 不使用 activate，避免打开新窗口
                set selection to {targetAlias}
                return "desktop select success"
            on error errMsg
                return "desktop select failed: " & errMsg
            end try
        end tell
        end timeout
        """
        if let appleScript = NSAppleScript(source: script) {
            var error: NSDictionary?
            let result = appleScript.executeAndReturnError(&error)
            if let error = error {
                print("❌ 桌面选中更新失败: \(error)")
            } else {
                print("✅ 桌面选中更新结果: \(result.stringValue ?? "ok")")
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
        #if APP_STORE
        // 沙盒环境：若已授予自动化权限，则尝试 AppleScript
        guard hasCachedFinderPermission() else {
            return nil
        }
        #endif
        // 非沙盒环境：通过 AppleScript 获取 Finder 窗口路径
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

    /// 置前指定 AX 窗口（尽力而为）
    private func bringAXWindowToFront(_ window: AXUIElement) -> Bool {
        // 先尝试 AXRaise 动作
        var actions: CFArray?
        if AXUIElementCopyActionNames(window, &actions) == .success,
           let actionNames = actions as? [String],
           actionNames.contains(kAXRaiseAction as String) {
            if AXUIElementPerformAction(window, kAXRaiseAction as CFString) == .success {
                return true
            }
        }
        // 再尝试设置主窗口/焦点窗口属性
        _ = AXUIElementSetAttributeValue(window, kAXMainAttribute as CFString, kCFBooleanTrue)
        _ = AXUIElementSetAttributeValue(window, kAXFocusedAttribute as CFString, kCFBooleanTrue)
        return true
    }
    
    
}

