//
//  CloudHotkeyDetector.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/2/13.
//

import Cocoa
import AXSwift

class CloudHotkeyDetector: NSObject, NSMenuDelegate {
    static let shared = CloudHotkeyDetector()
    
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var isMonitoring = false
    
    // 云存储检测器
    private let cloudStorageDetector = CloudStorageDetector()
    
    // 用户设置
    private var isEnabled = false
    private var useModifierKey = false
    private var useMiddleClick = false
    private var useThreeFingerTap = false
    private var selectedModifierKey = 0
    
    // 修饰键映射
    private let modifierKeyMapping: [(code: String, name: String)] = [
        ("shift", "Shift"),
        ("command", "Command"),
        ("option", "Option"),
        ("control", "Control")
    ]
    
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
        useThreeFingerTap = defaults.bool(forKey: "cloudMenuUseThreeFingerTap")
        selectedModifierKey = defaults.integer(forKey: "cloudMenuModifierKey")
        
        // 确保 selectedModifierKey 在有效范围内
        if selectedModifierKey >= modifierKeyMapping.count {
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
        switch type {
        case .rightMouseDown:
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
        // 检查是否启用修饰键+右键
        guard useModifierKey else { return Unmanaged.passUnretained(event) }
        
        // 检查修饰键状态
        let flags = event.flags
        let requiredModifier = getRequiredModifier()
        
        if flags.contains(requiredModifier) {
            // 检查是否在云存储 Finder 中
            let mouseLocation = event.location
            let isInFinderWindow = cloudStorageDetector.isMouseInFinderWindow(at: mouseLocation)
            
            if isInFinderWindow && cloudStorageDetector.isMouseInCloudStorageFinder(at: mouseLocation) {
                print("🚫 阻止右键事件传递到 Finder，显示自定义菜单")
                
                // 显示自定义菜单
                self.showCustomContextMenu(at: mouseLocation)
                
                // 完全阻止事件传递到 Finder
                return nil
            }
        }
        
        // 如果不在云存储 Finder 中，正常传递事件
        checkCloudStorageAndLog(event: event)
        return Unmanaged.passUnretained(event)
    }
    
    /// 显示自定义上下文菜单
    private func showCustomContextMenu(at location: CGPoint) {
        print("🎯 显示自定义上下文菜单")
        print("   位置: \(location)")
        
        // 创建菜单
        let menu = NSMenu()
        
        // 添加测试菜单项
        let item1 = NSMenuItem(title: "📁 新建文件夹", action: #selector(menuAction1), keyEquivalent: "")
        let item2 = NSMenuItem(title: "📄 新建文件", action: #selector(menuAction2), keyEquivalent: "")
        let item3 = NSMenuItem(title: "📋 复制路径", action: #selector(menuAction3), keyEquivalent: "")
        let item4 = NSMenuItem(title: "🗑️ 删除", action: #selector(menuAction4), keyEquivalent: "")
        
        menu.addItem(item1)
        menu.addItem(item2)
        menu.addItem(NSMenuItem.separator())
        menu.addItem(item3)
        menu.addItem(item4)
        
        // 设置菜单目标
        item1.target = self
        item2.target = self
        item3.target = self
        item4.target = self
        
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
            
            // 显示菜单
            menu.popUp(positioning: nil, at: menuLocation, in: nil)
        }
    }
    
    // MARK: - 菜单动作方法
    
    @objc private func menuAction1() {
        print("📁 新建文件夹 被点击")
    }
    
    @objc private func menuAction2() {
        print("📄 新建文件 被点击")
    }
    
    @objc private func menuAction3() {
        print("📋 复制路径 被点击")
    }
    
    @objc private func menuAction4() {
        print("🗑️ 删除 被点击")
    }
    
    private func handleOtherMouseDown(event: CGEvent) -> Unmanaged<CGEvent>? {
        // 检查是否启用中键点击
        guard useMiddleClick else { return Unmanaged.passUnretained(event) }
        
        let buttonNumber = event.getIntegerValueField(.mouseEventButtonNumber)
        
        if buttonNumber == 2 { // 中键
            checkCloudStorageAndLog(event: event)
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
    
    private func checkCloudStorageAndLog(event: CGEvent) {
        // 获取鼠标位置
        let mouseLocation = event.location
        
        // 首先检查是否在 Finder 窗口中
        let isInFinderWindow = cloudStorageDetector.isMouseInFinderWindow(at: mouseLocation)
        
        if isInFinderWindow {
            // 进一步检查是否为云存储 Finder
            if cloudStorageDetector.isMouseInCloudStorageFinder(at: mouseLocation) {
                print("☁️ 云存储 Finder 热键触发")
                print("   位置: \(mouseLocation)")
                print("   时间: \(Date())")
                
                // 检测鼠标点击的区域和选中的项目
                cloudStorageDetector.analyzeClickAreaAndSelection(at: mouseLocation)
            }
        }
    }
}

// MARK: - 云存储检测器

class CloudStorageDetector {
    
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
    
    /// 检测云存储环境
    private func detectCloudStorageEnvironment() -> Bool {
        // 方法1：检查当前活跃的 Finder 窗口
        if let activeFinderWindow = getActiveFinderWindow() {
            if isCloudStorageWindow(activeFinderWindow) {
                return true
            }
        }
        
        // 方法2：检查所有 Finder 窗口
        if let allFinderWindows = getAllFinderWindows() {
            for window in allFinderWindows {
                if isCloudStorageWindow(window) {
                    return true
                }
            }
        }
        
        // 方法3：检查当前工作目录
        let currentPath = FileManager.default.currentDirectoryPath
        if isCloudStoragePath(currentPath) {
            return true
        }
        
        // 方法4：检查桌面路径
        let desktopPath = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first?.path ?? ""
        if isCloudStoragePath(desktopPath) {
            return true
        }
        
        return false
    }
    
    /// 获取当前活跃的 Finder 窗口
    private func getActiveFinderWindow() -> AXUIElement? {
        
        // 获取当前活跃应用
        guard let frontmostApp = NSWorkspace.shared.frontmostApplication,
              frontmostApp.bundleIdentifier == "com.apple.finder" else {
            return nil
        }
        
        
        // 获取 Finder 的窗口
        let finderApp = AXUIElementCreateApplication(frontmostApp.processIdentifier)
        var windows: CFTypeRef?
        let windowsResult = AXUIElementCopyAttributeValue(finderApp, kAXWindowsAttribute as CFString, &windows)
        
        if windowsResult == .success, let windowsArray = windows as? [AXUIElement], !windowsArray.isEmpty {
            return windowsArray.first
        }
        
        return nil
    }
    
    /// 获取所有 Finder 窗口
    private func getAllFinderWindows() -> [AXUIElement]? {
        
        // 获取 Finder 应用
        let finderApp = AXUIElementCreateApplication(NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first?.processIdentifier ?? 0)
        
        var windows: CFTypeRef?
        let windowsResult = AXUIElementCopyAttributeValue(finderApp, kAXWindowsAttribute as CFString, &windows)
        
        if windowsResult == .success, let windowsArray = windows as? [AXUIElement] {
            return windowsArray
        }
        
        return nil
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
    
    /// 获取 Finder 窗口的当前路径
    private func getFinderWindowCurrentPath(_ window: AXUIElement) -> String? {
        
        // 方法1：通过 Finder 窗口的路径属性
        var path: CFTypeRef?
        let pathResult = AXUIElementCopyAttributeValue(window, "AXPath" as CFString, &path)
        
        if pathResult == .success, let pathString = path as? String {
            return pathString
        }
        
        // 方法2：通过查找 Finder 窗口中的路径显示元素
        if let pathFromElement = getPathFromFinderWindowElement(window) {
            return pathFromElement
        }
        
        return nil
    }
    
    /// 通过 Finder 窗口元素获取路径
    private func getPathFromFinderWindowElement(_ window: AXUIElement) -> String? {
        
        // 查找窗口中的路径显示元素
        var children: CFTypeRef?
        let childrenResult = AXUIElementCopyAttributeValue(window, kAXChildrenAttribute as CFString, &children)
        
        if childrenResult == .success, let childrenArray = children as? [AXUIElement] {
            
            for (index, child) in childrenArray.enumerated() {
                
                // 获取子元素的角色
                var role: CFTypeRef?
                let roleResult = AXUIElementCopyAttributeValue(child, kAXRoleAttribute as CFString, &role)
                
                if roleResult == .success, let roleString = role as? String {
                    
                    // 查找路径相关的元素
                    if roleString == "AXStaticText" || roleString == "AXTextField" {
                        // 获取元素的值
                        var value: CFTypeRef?
                        let valueResult = AXUIElementCopyAttributeValue(child, kAXValueAttribute as CFString, &value)
                        
                        if valueResult == .success, let valueString = value as? String {
                    
                    // 检查是否包含路径信息
                            if valueString.contains("/") && (valueString.contains("iCloud") || valueString.contains("OneDrive") || valueString.contains("Google Drive") || valueString.contains("Dropbox")) {
                                return valueString
                            }
                        }
                    }
                }
            }
        }
        
        return nil
    }
    
    /// 通过检查 Finder 窗口中的文件列表检测云存储
    private func isCloudStorageByFileList(_ window: AXUIElement) -> Bool {
        
        // 查找窗口中的文件列表
        if let fileList = findFileListInWindow(window) {
            
            // 检查文件列表中的文件路径
            for filePath in fileList {
                if isCloudStoragePath(filePath) {
                    return true
                }
            }
        }
        
        return false
    }
    
    /// 在窗口中查找文件列表
    private func findFileListInWindow(_ window: AXUIElement) -> [String]? {
        
        var filePaths: [String] = []
        
        // 递归查找文件列表
        findFileListRecursively(window, filePaths: &filePaths, depth: 0, maxDepth: 5)
        
        if !filePaths.isEmpty {
            return filePaths
        }
        
        return nil
    }
    
    /// 递归查找文件列表
    private func findFileListRecursively(_ element: AXUIElement, filePaths: inout [String], depth: Int, maxDepth: Int) {
        if depth > maxDepth {
            return
        }
        
        // 获取元素角色
        var role: CFTypeRef?
        let roleResult = AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &role)
        
        if roleResult == .success, let roleString = role as? String {
            // 如果是列表或表格，检查其中的项目
            if roleString == "AXList" || roleString == "AXTable" || roleString == "AXOutline" {
                
                // 获取子元素
                var children: CFTypeRef?
                let childrenResult = AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &children)
                
                if childrenResult == .success, let childrenArray = children as? [AXUIElement] {
                    
                    for child in childrenArray {
                        // 检查子元素是否为文件项
                        if let filePath = getFilePathFromElement(child) {
                            filePaths.append(filePath)
                        }
                        
                        // 递归检查子元素
                        findFileListRecursively(child, filePaths: &filePaths, depth: depth + 1, maxDepth: maxDepth)
                    }
                }
            }
        }
        
        // 获取子元素并递归检查
        var children: CFTypeRef?
        let childrenResult = AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &children)
        
        if childrenResult == .success, let childrenArray = children as? [AXUIElement] {
            for child in childrenArray {
                findFileListRecursively(child, filePaths: &filePaths, depth: depth + 1, maxDepth: maxDepth)
            }
        }
    }
    
    /// 从元素获取文件路径
    private func getFilePathFromElement(_ element: AXUIElement) -> String? {
        // 尝试获取元素的 URL 属性
        var url: CFTypeRef?
        let urlResult = AXUIElementCopyAttributeValue(element, "AXURL" as CFString, &url)
        
        if urlResult == .success, let urlString = url as? String {
            return urlString
        }
        
        // 尝试获取元素的值
                var value: CFTypeRef?
        let valueResult = AXUIElementCopyAttributeValue(element, kAXValueAttribute as CFString, &value)
        
        if valueResult == .success, let valueString = value as? String {
            // 检查是否包含路径信息
            if valueString.contains("/") && (valueString.contains("iCloud") || valueString.contains("OneDrive") || valueString.contains("Google Drive") || valueString.contains("Dropbox")) {
                        return valueString
                    }
                }
                
        return nil
    }
    
    /// 通过检查当前活跃应用检测云存储
    private func isCloudStorageByActiveApp() -> Bool {
        
        // 检查当前活跃应用是否为 Finder
        guard let frontmostApp = NSWorkspace.shared.frontmostApplication,
              frontmostApp.bundleIdentifier == "com.apple.finder" else {
            return false
        }
        
        
        // 检查桌面路径是否为云存储
        let desktopPath = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first?.path ?? ""
        
        if isCloudStoragePath(desktopPath) {
            return true
        }
        
        // 检查文档路径是否为云存储
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?.path ?? ""
        
        if isCloudStoragePath(documentsPath) {
            return true
        }
        
        // 检查用户主目录是否为云存储
        let homePath = FileManager.default.homeDirectoryForCurrentUser.path
        
        if isCloudStoragePath(homePath) {
            return true
        }
        
        return false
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
    
    /// 获取应用程序的 Bundle Identifier
    private func getApplicationBundleIdentifier(from window: AXUIElement) -> String? {
        // 方法1：通过窗口的父元素（应用程序）
        var app: CFTypeRef?
        let appResult = AXUIElementCopyAttributeValue(window, kAXParentAttribute as CFString, &app)
        
        
        if appResult == .success, let application = app {
            let axApplication = application as! AXUIElement
            
            // 获取 Bundle Identifier
            var bundleId: CFTypeRef?
            let bundleIdResult = AXUIElementCopyAttributeValue(axApplication, "AXBundleIdentifier" as CFString, &bundleId)
            
            
            if bundleIdResult == .success, let bundleIdString = bundleId as? String {
                return bundleIdString
            }
        }
        
        // 方法2：通过窗口的进程ID获取
        var pid: CFTypeRef?
        let pidResult = AXUIElementCopyAttributeValue(window, "AXPid" as CFString, &pid)
        
        
        if pidResult == .success, let pidNumber = pid as? NSNumber {
            let processId = pidNumber.int32Value
            
            // 通过进程ID获取运行中的应用
            if let runningApp = NSRunningApplication(processIdentifier: processId) {
                let bundleId = runningApp.bundleIdentifier
                return bundleId
            }
        }
        
        return nil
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
    
    /// 获取 Finder 窗口的文件夹路径
    private func getFinderWindowPath(window: AXUIElement) -> String? {
        
        // 获取窗口的标题，通常包含当前路径
        var title: CFTypeRef?
        let titleResult = AXUIElementCopyAttributeValue(window, kAXTitleAttribute as CFString, &title)
        
        
        if titleResult == .success,
           let titleString = title as? String {
            
            // 尝试从标题中提取路径
            if let path = extractPathFromTitle(titleString) {
                return path
            } else {
            }
        } else {
        }
        
        // 如果无法从标题获取，尝试其他方法
        return getPathFromFinderWindow(window)
    }
    
    /// 从标题中提取路径
    private func extractPathFromTitle(_ title: String) -> String? {
        
        // 检查是否包含云存储标识
        let cloudIdentifiers = [
            "iCloud", "iCloud Drive", "iCloud 云盘",
            "OneDrive", "OneDrive - Personal", 
            "Google Drive", "Google Drive - My Drive",
            "Dropbox", "Box"
        ]
        
        for identifier in cloudIdentifiers {
            if title.contains(identifier) {
                
                // 尝试多种可能的路径
                let homePath = FileManager.default.homeDirectoryForCurrentUser.path
                let possiblePaths = [
                    "\(homePath)/\(identifier)",
                    "\(homePath)/Library/Mobile Documents/com~apple~CloudDocs",
                    "\(homePath)/iCloud Drive",
                    "\(homePath)/OneDrive",
                    "\(homePath)/Google Drive",
                    "\(homePath)/Dropbox"
                ]
                
                for possiblePath in possiblePaths {
                    if FileManager.default.fileExists(atPath: possiblePath) {
                        return possiblePath
                    }
                }
                
                // 如果找不到确切路径，但标题包含云存储标识，也返回一个标识
                return "\(homePath)/\(identifier)"
            }
        }
        
        return nil
    }
    
    /// 从 Finder 窗口获取路径的其他方法
    private func getPathFromFinderWindow(_ window: AXUIElement) -> String? {
        
        // 方法1：通过 Finder 窗口的 URL 属性
        if let url = getFinderWindowURL(window) {
            return url
        }
        
        // 方法2：通过检查当前工作目录
        if let currentPath = getCurrentWorkingDirectory() {
            return currentPath
        }
        
        // 方法3：通过检查 Finder 的当前选择
        if let selectedPath = getFinderSelectedPath(window) {
            return selectedPath
        }
        
        return nil
    }
    
    /// 获取 Finder 窗口的 URL 属性
    private func getFinderWindowURL(_ window: AXUIElement) -> String? {
        
        var url: CFTypeRef?
        let urlResult = AXUIElementCopyAttributeValue(window, "AXURL" as CFString, &url)
        
        
        if urlResult == .success, let urlString = url as? String {
            return urlString
        }
        
        return nil
    }
    
    /// 获取当前工作目录
    private func getCurrentWorkingDirectory() -> String? {
        
        let fileManager = FileManager.default
        let currentPath = fileManager.currentDirectoryPath
        
        return currentPath
    }
    
    /// 获取 Finder 当前选中的路径
    private func getFinderSelectedPath(_ window: AXUIElement) -> String? {
        
        // 获取选中的项目
        var selectedItems: CFTypeRef?
        let selectedResult = AXUIElementCopyAttributeValue(window, kAXSelectedChildrenAttribute as CFString, &selectedItems)
        
        if selectedResult == .success, let items = selectedItems as? [AXUIElement] {
            
            for (index, item) in items.enumerated() {
                
                // 获取项目的 URL
                var itemURL: CFTypeRef?
                let urlResult = AXUIElementCopyAttributeValue(item, "AXURL" as CFString, &itemURL)
                
                if urlResult == .success, let urlString = itemURL as? String {
                    
                    // 获取父目录
                    let parentURL = URL(fileURLWithPath: urlString).deletingLastPathComponent()
                    return parentURL.path
                }
            }
        } else {
        }
        
        return nil
    }
    
    /// 检查路径是否为云存储
    private func isCloudStoragePath(_ path: String) -> Bool {
        
        // 方法1：通过路径标识检测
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
                return true
            }
        }
        
        // 方法2：通过文件系统属性检测
        if isCloudStorageByFileSystem(path) {
            return true
        }
        
        // 方法3：通过检查父目录
        if isCloudStorageByParentDirectory(path) {
            return true
        }
        
        // 方法4：检查是否为 iCloud 同步的桌面
        if isICloudDesktop(path) {
            return true
        }
        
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
        
        let fileManager = FileManager.default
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
    
    
    /// 通过 AppleScript 获取 Finder 窗口路径
    private func getFinderWindowPathByAppleScript() -> String? {
        // 首先检查自动化权限
        guard AutomationPermissionManager.shared.hasFinderAutomationPermission() else {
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
            
            if let error = error {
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
        
        if filenameResult == .success, let filenameString = filename as? String {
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
        guard AutomationPermissionManager.shared.hasFinderAutomationPermission() else {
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
            
            if let error = error {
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
        
        if let clickedItem = clickedItem {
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
    
}

// MARK: - 点击区域类型枚举

enum ClickAreaType: String {
    case blankArea = "空白区域"
    case fileOrFolder = "文件或文件夹"
    case unknown = "未知"
}
