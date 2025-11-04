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
        print("🔄 刷新云菜单设置...")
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
        print("🔍 修饰键状态: \(flags.rawValue), 需要: \(requiredModifier.rawValue)")
        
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
            print("🔍 被点击项目: \(clickedItem.name ?? "未知") - \(clickedItem.path ?? "无路径")")
            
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
                print("🔄 被点击项目不在之前选中列表中，只选中被点击项目")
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
        print("🔄 重置菜单状态")
        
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
        print("🔄 清除所有缓存")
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
        // 首先排除 Dock 区域
        if isMouseInDockArea(at: location) {
            return false
        }
        
        // 检查是否在 Finder 窗口中（优先检测，避免重复检测）
        if isMouseInFinderWindow(at: location) {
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
                print("🔍 使用预计算的桌面点击项目: \(clicked.name ?? "未知") - \(path)")
            }
        }
        // 如果没有预计算的点击项目，尝试获取桌面点击项目
        else if let clickedItem = getDesktopClickedItem(at: location) {
            if clickedItem.isFile {
                targetURL = clickedItem.url.deletingLastPathComponent()
            } else {
                targetURL = clickedItem.url
            }
            print("🔍 获取桌面点击项目: \(clickedItem.url.lastPathComponent) - \(clickedItem.url.path)")
        }
        // 如果都没有，使用桌面路径作为默认值
        else {
            if let desktopPath = getDesktopPath() {
                targetURL = URL(fileURLWithPath: desktopPath)
                print("🔍 使用桌面路径作为默认值: \(desktopPath)")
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
        let key = "\(location.x),\(location.y)"
        
        // 检查缓存
        if let cached = windowDetectionCache[key] {
            if cached.hasRealWindow {
                print("🚀 使用缓存的窗口检测结果: \(cached.windowName ?? "未知") (\(cached.windowOwner ?? "未知"))")
            }
            return cached.hasRealWindow
        }
        
        // 获取所有窗口（前到后顺序）
        let windowList = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID)
        
        guard let windows = windowList as? [[String: Any]] else {
            let emptyResult = (hasRealWindow: false, windowName: nil as String?, windowOwner: nil as String?)
            windowDetectionCache[key] = emptyResult
            return false
        }
        
        // 只检查可能覆盖鼠标位置的窗口，按系统返回的前后顺序遍历
        for (idx, window) in windows.enumerated() {
            guard let bounds = window[kCGWindowBounds as String] as? [String: Any],
                  let x = bounds["X"] as? CGFloat,
                  let y = bounds["Y"] as? CGFloat,
                  let width = bounds["Width"] as? CGFloat,
                  let height = bounds["Height"] as? CGFloat else {
                continue
            }
            
            let windowFrame = CGRect(x: x, y: y, width: width, height: height)
            
            // 只检查覆盖鼠标位置的窗口（前->后第一个命中作为候选）
            if windowFrame.contains(location) {
                let windowName = window[kCGWindowName as String] as? String ?? ""
                let windowOwner = window[kCGWindowOwnerName as String] as? String ?? ""
                let layer = window[kCGWindowLayer as String] as? Int ?? 0
                let alpha = window[kCGWindowAlpha as String] as? CGFloat ?? 1.0
                print("🔎 覆盖位置的候选窗口[\(idx)]: name=\(windowName), owner=\(windowOwner), layer=\(layer), alpha=\(alpha)")

                if isRealApplicationWindow(window: window) {
                    let visibleName = windowName.isEmpty ? "(无标题窗口)" : windowName
                    let visibleOwner = windowOwner.isEmpty ? "(未知应用)" : windowOwner
                    print("✅ 找到覆盖鼠标位置的真实应用窗口: \(visibleName) (\(visibleOwner))")
                    let result = (hasRealWindow: true, windowName: visibleName, windowOwner: visibleOwner)
                    windowDetectionCache[key] = result
                    return true
                } else {
                    // 继续寻找下一层（例如系统 UI 或透明窗口）
                    continue
                }
            }
        }
        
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
        let windowAlpha = window[kCGWindowAlpha as String] as? CGFloat ?? 1.0
        
        // 排除系统窗口
        let systemWindowOwners = [
            "Window Server",
            "Dock",
            "SystemUIServer",
            "Control Center",
            "NotificationCenter",
            "Spotlight"
        ]
        
        // 排除系统窗口名称
        let systemWindowNames = [
            "Menubar",
            "Desktop",
            "Desktop Window",
            "Desktop Picture"
        ]
        
        // 排除低层级或完全透明窗口
        if windowLayer < 0 {
            return false
        }
        if windowAlpha <= 0.01 {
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
        
        // 统一使用 getpwuid(getuid()) 获取真实用户目录
        if let pw = getpwuid(getuid()) {
            let homeDir = String(cString: pw.pointee.pw_dir)
            let desktopPath = (homeDir as NSString).appendingPathComponent("Desktop")
            print("✅ 通过 getpwuid 获取桌面路径: \(desktopPath)")
            return desktopPath
        }
        
        print("❌ 无法获取桌面路径")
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
        
        print("🔍 获取点击项目信息 - 位置: \(location)")
        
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
                // 使用更可靠的桌面检测方法，而不是依赖 AXSwift 缓存
                let isOnDesktop = isMouseOnDesktop(at: location)
                
                if isOnDesktop {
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
        #if APP_STORE
        // 沙盒环境：尝试使用 AXSwift 获取选中的项目
        print("🔍 沙盒环境：尝试使用 AXSwift 获取选中项目")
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
        print("🔄 更新选中状态（AppleScript）")
        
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
        print("🔍 AppleScript 更新选中状态:")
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
        print("🔍 AppleScript 更新桌面选中状态: \(itemPath)")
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
            print("🔍 沙盒环境：无自动化权限，跳过 AppleScript 获取 Finder 窗口路径")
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

