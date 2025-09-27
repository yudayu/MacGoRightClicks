//
//  CloudHotkeyDetector.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/2/13.
//

import Cocoa
import AXSwift

class CloudHotkeyDetector: NSObject {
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
        print("🚀 尝试开始监听云存储热键...")
        
        guard !isMonitoring else { 
            print("ℹ️ 已经在监听中")
            return 
        }
        
        // 检查辅助功能权限
        let hasPermission = AXSwift.checkIsProcessTrusted()
        print("🔍 辅助功能权限检查: \(hasPermission)")
        
        guard hasPermission else {
            print("❌ 需要辅助功能权限才能监听热键")
            return
        }
        
        // 检查是否启用
        print("🔍 功能启用状态: \(isEnabled)")
        guard isEnabled else {
            print("ℹ️ 云存储热键功能未启用")
            return
        }
        
        // 创建事件监听
        print("🔧 设置事件监听...")
        setupEventTap()
        
        isMonitoring = true
        print("✅ 开始监听云存储热键")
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
        print("🛑 停止监听云存储热键")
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
        
        print("📋 加载云存储热键设置:")
        print("   启用: \(isEnabled)")
        print("   修饰键+右键: \(useModifierKey) - \(modifierKeyMapping[selectedModifierKey].name)")
        print("   中键点击: \(useMiddleClick)")
        print("   三指轻拍: \(useThreeFingerTap)")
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
        
        guard let eventTap = eventTap else {
            print("❌ 创建事件监听失败")
            return
        }
        
        // 创建运行循环源
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, eventTap, 0)
        
        guard let runLoopSource = runLoopSource else {
            print("❌ 创建运行循环源失败")
            return
        }
        
        // 添加到运行循环
        CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
        
        print("✅ 事件监听设置完成")
    }
    
    private func handleEvent(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        switch type {
        case .rightMouseDown:
            handleRightMouseDown(event: event)
        case .otherMouseDown:
            handleOtherMouseDown(event: event)
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            print("⚠️ 事件监听被禁用，尝试重新启用")
            DispatchQueue.main.async {
                self.stopMonitoring()
                self.startMonitoring()
            }
        default:
            break
        }
        
        return Unmanaged.passUnretained(event)
    }
    
    private func handleRightMouseDown(event: CGEvent) {
        print("🖱️ 检测到右键点击事件")
        
        // 检查是否启用修饰键+右键
        guard useModifierKey else { 
            print("ℹ️ 修饰键+右键功能未启用")
            return 
        }
        
        // 检查修饰键状态
        let flags = event.flags
        let requiredModifier = getRequiredModifier()
        
        print("🔍 修饰键状态检查: flags=\(flags.rawValue), required=\(requiredModifier.rawValue)")
        
        if flags.contains(requiredModifier) {
            print("✅ 修饰键匹配，开始检查云存储...")
            checkCloudStorageAndLog(event: event)
        } else {
            print("❌ 修饰键不匹配")
        }
    }
    
    private func handleOtherMouseDown(event: CGEvent) {
        print("🖱️ 检测到其他鼠标按键事件")
        
        // 检查是否启用中键点击
        guard useMiddleClick else { 
            print("ℹ️ 中键点击功能未启用")
            return 
        }
        
        let buttonNumber = event.getIntegerValueField(.mouseEventButtonNumber)
        print("🔍 按键编号: \(buttonNumber)")
        
        if buttonNumber == 2 { // 中键
            print("✅ 检测到中键点击，开始检查云存储...")
            checkCloudStorageAndLog(event: event)
        } else {
            print("❌ 不是中键点击")
        }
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
        print("🖱️ 检测到热键，鼠标位置: \(mouseLocation)")
        print("🔍 开始检查是否在云存储 Finder 中...")
        
        // 检查是否在云存储 Finder 中
        if cloudStorageDetector.isMouseInCloudStorageFinder(at: mouseLocation) {
            print("☁️ 用户按下热键，且鼠标在云存储 Finder 中！")
            print("   位置: \(mouseLocation)")
            print("   时间: \(Date())")
        } else {
            print("📁 用户按下热键，但鼠标不在云存储 Finder 中")
        }
    }
}

// MARK: - 云存储检测器

class CloudStorageDetector {
    
    /// 检查鼠标是否在云存储 Finder 中
    func isMouseInCloudStorageFinder(at location: CGPoint) -> Bool {
        print("🔍 开始检查鼠标位置: \(location)")
        
        // 1. 检查是否在 Finder 窗口中
        print("🔍 步骤1: 检查是否在 Finder 窗口中...")
        guard let finderWindow = getFinderWindowAt(location: location) else {
            print("❌ 鼠标位置不在 Finder 窗口中")
            return false
        }
        print("✅ 找到 Finder 窗口")
        
        // 2. 检查这个特定 Finder 窗口是否为云存储
        print("🔍 步骤2: 检查鼠标所在 Finder 窗口的云存储状态...")
        let isCloudStorage = isCloudStorageWindow(finderWindow)
        
        if isCloudStorage {
            print("☁️ 鼠标所在的 Finder 窗口是云存储")
        } else {
            print("📂 鼠标所在的 Finder 窗口是普通文件夹")
        }
        
        return isCloudStorage
    }
    
    /// 检测云存储环境
    private func detectCloudStorageEnvironment() -> Bool {
        print("🔍 开始检测云存储环境...")
        
        // 方法1：检查当前活跃的 Finder 窗口
        if let activeFinderWindow = getActiveFinderWindow() {
            print("🔍 找到活跃的 Finder 窗口")
            if isCloudStorageWindow(activeFinderWindow) {
                print("✅ 活跃窗口是云存储")
                return true
            }
        }
        
        // 方法2：检查所有 Finder 窗口
        if let allFinderWindows = getAllFinderWindows() {
            print("🔍 检查所有 Finder 窗口 (\(allFinderWindows.count) 个)")
            for window in allFinderWindows {
                if isCloudStorageWindow(window) {
                    print("✅ 找到云存储窗口")
                    return true
                }
            }
        }
        
        // 方法3：检查当前工作目录
        let currentPath = FileManager.default.currentDirectoryPath
        print("🔍 当前工作目录: \(currentPath)")
        if isCloudStoragePath(currentPath) {
            print("✅ 当前工作目录是云存储")
            return true
        }
        
        // 方法4：检查桌面路径
        let desktopPath = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first?.path ?? ""
        print("🔍 桌面路径: \(desktopPath)")
        if isCloudStoragePath(desktopPath) {
            print("✅ 桌面是云存储")
            return true
        }
        
        print("❌ 未检测到云存储环境")
        return false
    }
    
    /// 获取当前活跃的 Finder 窗口
    private func getActiveFinderWindow() -> AXUIElement? {
        print("🔍 获取当前活跃的 Finder 窗口...")
        
        // 获取当前活跃应用
        guard let frontmostApp = NSWorkspace.shared.frontmostApplication,
              frontmostApp.bundleIdentifier == "com.apple.finder" else {
            print("❌ 当前活跃应用不是 Finder")
            return nil
        }
        
        print("✅ 当前活跃应用是 Finder")
        
        // 获取 Finder 的窗口
        let finderApp = AXUIElementCreateApplication(frontmostApp.processIdentifier)
        var windows: CFTypeRef?
        let windowsResult = AXUIElementCopyAttributeValue(finderApp, kAXWindowsAttribute as CFString, &windows)
        
        if windowsResult == .success, let windowsArray = windows as? [AXUIElement], !windowsArray.isEmpty {
            print("🔍 找到 \(windowsArray.count) 个 Finder 窗口")
            return windowsArray.first
        }
        
        print("❌ 无法获取 Finder 窗口")
        return nil
    }
    
    /// 获取所有 Finder 窗口
    private func getAllFinderWindows() -> [AXUIElement]? {
        print("🔍 获取所有 Finder 窗口...")
        
        // 获取 Finder 应用
        let finderApp = AXUIElementCreateApplication(NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first?.processIdentifier ?? 0)
        
        var windows: CFTypeRef?
        let windowsResult = AXUIElementCopyAttributeValue(finderApp, kAXWindowsAttribute as CFString, &windows)
        
        if windowsResult == .success, let windowsArray = windows as? [AXUIElement] {
            print("🔍 找到 \(windowsArray.count) 个 Finder 窗口")
            return windowsArray
        }
        
        print("❌ 无法获取 Finder 窗口")
        return nil
    }
    
    /// 检查窗口是否为云存储窗口
    private func isCloudStorageWindow(_ window: AXUIElement) -> Bool {
        print("🔍 检查窗口是否为云存储窗口...")
        
        // 方法1：通过 AXDocument 属性获取窗口 URL（最可靠的方法）
        if let documentURL = getFinderWindowDocumentURL(window) {
            print("🔍 Finder 窗口文档 URL: \(documentURL)")
            if isCloudStoragePath(documentURL) {
                print("✅ 窗口文档 URL 是云存储")
                return true
            }
        }
        
        // 方法2：通过窗口标题检测
        var title: CFTypeRef?
        let titleResult = AXUIElementCopyAttributeValue(window, kAXTitleAttribute as CFString, &title)
        
        if titleResult == .success, let titleString = title as? String {
            print("🔍 窗口标题: \(titleString)")
            
            // 检查标题是否包含云存储标识
            let cloudIdentifiers = [
                "iCloud", "iCloud Drive", "iCloud 云盘",
                "OneDrive", "OneDrive - Personal",
                "Google Drive", "Google Drive - My Drive",
                "Dropbox", "Box"
            ]
            
            for identifier in cloudIdentifiers {
                if titleString.contains(identifier) {
                    print("✅ 窗口标题包含云存储标识: \(identifier)")
                    return true
                }
            }
        } else {
            print("❌ 无法获取窗口标题，结果: \(titleResult.rawValue)")
        }
        
        // 方法3：通过检查当前活跃应用和桌面路径（备用方案）
        if isCloudStorageByActiveApp() {
            print("✅ 通过活跃应用检测到云存储")
            return true
        }
        
        print("❌ 窗口不是云存储")
        return false
    }
    
    /// 通过 AXDocument 属性获取 Finder 窗口的文档 URL
    private func getFinderWindowDocumentURL(_ window: AXUIElement) -> String? {
        print("🔍 尝试通过 AXDocument 属性获取窗口 URL...")
        
        var document: CFTypeRef?
        let documentResult = AXUIElementCopyAttributeValue(window, kAXDocumentAttribute as CFString, &document)
        
        print("🔍 AXDocument 属性获取结果: \(documentResult.rawValue)")
        
        if documentResult == .success, let documentString = document as? String {
            print("✅ 成功获取文档 URL: \(documentString)")
            
            // 转换为文件路径
            if let url = URL(string: documentString) {
                let path = url.path
                print("🔍 转换后的路径: \(path)")
                return path
            }
        } else {
            print("❌ 无法获取 AXDocument 属性")
        }
        
        return nil
    }
    
    /// 获取 Finder 窗口的当前路径
    private func getFinderWindowCurrentPath(_ window: AXUIElement) -> String? {
        print("🔍 尝试获取 Finder 窗口的当前路径...")
        
        // 方法1：通过 Finder 窗口的路径属性
        var path: CFTypeRef?
        let pathResult = AXUIElementCopyAttributeValue(window, "AXPath" as CFString, &path)
        
        if pathResult == .success, let pathString = path as? String {
            print("✅ 通过路径属性获取: \(pathString)")
            return pathString
        }
        
        // 方法2：通过查找 Finder 窗口中的路径显示元素
        if let pathFromElement = getPathFromFinderWindowElement(window) {
            print("✅ 通过窗口元素获取: \(pathFromElement)")
            return pathFromElement
        }
        
        print("❌ 无法获取窗口当前路径")
        return nil
    }
    
    /// 通过 Finder 窗口元素获取路径
    private func getPathFromFinderWindowElement(_ window: AXUIElement) -> String? {
        print("🔍 通过窗口元素查找路径...")
        
        // 查找窗口中的路径显示元素
        var children: CFTypeRef?
        let childrenResult = AXUIElementCopyAttributeValue(window, kAXChildrenAttribute as CFString, &children)
        
        if childrenResult == .success, let childrenArray = children as? [AXUIElement] {
            print("🔍 找到 \(childrenArray.count) 个子元素")
            
            for (index, child) in childrenArray.enumerated() {
                print("🔍 检查第 \(index + 1) 个子元素...")
                
                // 获取子元素的角色
                var role: CFTypeRef?
                let roleResult = AXUIElementCopyAttributeValue(child, kAXRoleAttribute as CFString, &role)
                
                if roleResult == .success, let roleString = role as? String {
                    print("🔍 子元素角色: \(roleString)")
                    
                    // 查找路径相关的元素
                    if roleString == "AXStaticText" || roleString == "AXTextField" {
                        // 获取元素的值
                        var value: CFTypeRef?
                        let valueResult = AXUIElementCopyAttributeValue(child, kAXValueAttribute as CFString, &value)
                        
                        if valueResult == .success, let valueString = value as? String {
                            print("🔍 元素值: \(valueString)")
                            
                            // 检查是否包含路径信息
                            if valueString.contains("/") && (valueString.contains("iCloud") || valueString.contains("OneDrive") || valueString.contains("Google Drive") || valueString.contains("Dropbox")) {
                                print("✅ 找到路径元素: \(valueString)")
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
        print("🔍 通过文件列表检测云存储...")
        
        // 查找窗口中的文件列表
        if let fileList = findFileListInWindow(window) {
            print("🔍 找到文件列表，检查文件路径...")
            
            // 检查文件列表中的文件路径
            for filePath in fileList {
                print("🔍 检查文件路径: \(filePath)")
                if isCloudStoragePath(filePath) {
                    print("✅ 文件路径是云存储: \(filePath)")
                    return true
                }
            }
        }
        
        return false
    }
    
    /// 在窗口中查找文件列表
    private func findFileListInWindow(_ window: AXUIElement) -> [String]? {
        print("🔍 在窗口中查找文件列表...")
        
        var filePaths: [String] = []
        
        // 递归查找文件列表
        findFileListRecursively(window, filePaths: &filePaths, depth: 0, maxDepth: 5)
        
        if !filePaths.isEmpty {
            print("🔍 找到 \(filePaths.count) 个文件路径")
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
                print("🔍 找到列表元素: \(roleString)")
                
                // 获取子元素
                var children: CFTypeRef?
                let childrenResult = AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &children)
                
                if childrenResult == .success, let childrenArray = children as? [AXUIElement] {
                    print("🔍 列表有 \(childrenArray.count) 个子元素")
                    
                    for child in childrenArray {
                        // 检查子元素是否为文件项
                        if let filePath = getFilePathFromElement(child) {
                            filePaths.append(filePath)
                            print("🔍 找到文件路径: \(filePath)")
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
        print("🔍 通过活跃应用检测云存储...")
        
        // 检查当前活跃应用是否为 Finder
        guard let frontmostApp = NSWorkspace.shared.frontmostApplication,
              frontmostApp.bundleIdentifier == "com.apple.finder" else {
            print("❌ 当前活跃应用不是 Finder")
            return false
        }
        
        print("✅ 当前活跃应用是 Finder")
        
        // 检查桌面路径是否为云存储
        let desktopPath = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first?.path ?? ""
        print("🔍 检查桌面路径: \(desktopPath)")
        
        if isCloudStoragePath(desktopPath) {
            print("✅ 桌面路径是云存储")
            return true
        }
        
        // 检查文档路径是否为云存储
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?.path ?? ""
        print("🔍 检查文档路径: \(documentsPath)")
        
        if isCloudStoragePath(documentsPath) {
            print("✅ 文档路径是云存储")
            return true
        }
        
        // 检查用户主目录是否为云存储
        let homePath = FileManager.default.homeDirectoryForCurrentUser.path
        print("🔍 检查用户主目录: \(homePath)")
        
        if isCloudStoragePath(homePath) {
            print("✅ 用户主目录是云存储")
            return true
        }
        
        print("❌ 通过活跃应用未检测到云存储")
        return false
    }
    
    /// 获取指定位置的 Finder 窗口
    private func getFinderWindowAt(location: CGPoint) -> AXUIElement? {
        print("🔍 获取鼠标位置下的元素: \(location)")
        
        // 获取系统范围的辅助功能元素
        let systemWide = AXUIElementCreateSystemWide()
        
        // 获取鼠标位置下的元素
        var element: AXUIElement?
        let result = AXUIElementCopyElementAtPosition(systemWide, Float(location.x), Float(location.y), &element)
        
        print("🔍 AXUIElementCopyElementAtPosition 结果: \(result.rawValue)")
        
        guard result == .success, let targetElement = element else {
            print("❌ 无法获取鼠标位置下的元素，结果: \(result.rawValue)")
            return nil
        }
        
        print("✅ 成功获取鼠标位置下的元素")
        
        // 向上查找 Finder 窗口
        print("🔍 开始向上查找 Finder 窗口...")
        return findFinderWindow(from: targetElement)
    }
    
    /// 从元素向上查找 Finder 窗口
    private func findFinderWindow(from element: AXUIElement) -> AXUIElement? {
        var currentElement = element
        
        print("🔍 开始向上查找 Finder 窗口，最多查找 10 层...")
        
        // 最多向上查找 10 层
        for i in 0..<10 {
            print("🔍 第 \(i+1) 层查找...")
            
            // 获取元素类型
            var role: CFTypeRef?
            let roleResult = AXUIElementCopyAttributeValue(currentElement, kAXRoleAttribute as CFString, &role)
            
            if roleResult == .success,
               let roleString = role as? String {
                print("🔍 当前元素角色: \(roleString)")
                
                if roleString == kAXWindowRole {
                    print("🔍 找到窗口元素，检查是否为 Finder 窗口...")
                    
                    // 检查是否为 Finder 窗口
                    if isFinderWindow(currentElement) {
                        print("✅ 找到 Finder 窗口！")
                        return currentElement
                    } else {
                        print("❌ 不是 Finder 窗口")
                    }
                }
            } else {
                print("❌ 无法获取元素角色，结果: \(roleResult.rawValue)")
            }
            
            // 获取父元素
            var parent: CFTypeRef?
            let parentResult = AXUIElementCopyAttributeValue(currentElement, kAXParentAttribute as CFString, &parent)
            
            if parentResult == .success, let parentElement = parent {
                currentElement = parentElement as! AXUIElement
                print("🔍 向上移动到父元素")
            } else {
                print("❌ 无法获取父元素，结果: \(parentResult.rawValue)")
                break
            }
        }
        
        print("❌ 未找到 Finder 窗口")
        return nil
    }
    
    /// 检查是否为 Finder 窗口
    private func isFinderWindow(_ window: AXUIElement) -> Bool {
        print("🔍 检查是否为 Finder 窗口...")
        
        // 方法1：通过 Bundle Identifier 检测（最可靠）
        if let bundleId = getApplicationBundleIdentifier(from: window) {
            print("🔍 应用程序 Bundle ID: \(bundleId)")
            if bundleId == "com.apple.finder" {
                print("✅ 通过 Bundle ID 确认为 Finder")
                return true
            }
        }
        
        // 方法2：通过进程 ID 检测
        if let pid = getApplicationProcessID(from: window) {
            print("🔍 应用程序进程 ID: \(pid)")
            if isFinderProcess(pid: pid) {
                print("✅ 通过进程 ID 确认为 Finder")
                return true
            }
        }
        
        // 方法3：通过标题检测（作为备用方案）
        if let title = getApplicationTitle(from: window) {
            print("🔍 应用程序标题: \(title)")
            let isFinder = title.lowercased().contains("finder") || 
                          title.contains("访达") ||
                          title.contains("Finder")
            print("🔍 通过标题判断是否为 Finder: \(isFinder)")
            return isFinder
        }
        
        print("❌ 无法确定是否为 Finder 窗口")
        return false
    }
    
    /// 获取应用程序的 Bundle Identifier
    private func getApplicationBundleIdentifier(from window: AXUIElement) -> String? {
        // 获取窗口的应用程序
        var app: CFTypeRef?
        let appResult = AXUIElementCopyAttributeValue(window, kAXParentAttribute as CFString, &app)
        
        guard appResult == .success, let application = app else {
            return nil
        }
        
        let axApplication = application as! AXUIElement
        
        // 获取 Bundle Identifier
        var bundleId: CFTypeRef?
        let bundleIdResult = AXUIElementCopyAttributeValue(axApplication, "AXBundleIdentifier" as CFString, &bundleId)
        
        if bundleIdResult == .success, let bundleIdString = bundleId as? String {
            return bundleIdString
        }
        
        return nil
    }
    
    /// 获取应用程序的进程 ID
    private func getApplicationProcessID(from window: AXUIElement) -> pid_t? {
        // 获取窗口的应用程序
        var app: CFTypeRef?
        let appResult = AXUIElementCopyAttributeValue(window, kAXParentAttribute as CFString, &app)
        
        guard appResult == .success, let application = app else {
            return nil
        }
        
        let axApplication = application as! AXUIElement
        
        // 获取进程 ID
        var pid: CFTypeRef?
        let pidResult = AXUIElementCopyAttributeValue(axApplication, "AXPid" as CFString, &pid)
        
        if pidResult == .success, let pidNumber = pid as? NSNumber {
            return pidNumber.int32Value
        }
        
        return nil
    }
    
    /// 检查进程是否为 Finder
    private func isFinderProcess(pid: pid_t) -> Bool {
        // 通过进程 ID 获取运行中的应用
        if let runningApp = NSRunningApplication(processIdentifier: pid) {
            return runningApp.bundleIdentifier == "com.apple.finder"
        }
        return false
    }
    
    /// 获取应用程序标题（备用方法）
    private func getApplicationTitle(from window: AXUIElement) -> String? {
        // 获取窗口的应用程序
        var app: CFTypeRef?
        let appResult = AXUIElementCopyAttributeValue(window, kAXParentAttribute as CFString, &app)
        
        guard appResult == .success, let application = app else {
            return nil
        }
        
        let axApplication = application as! AXUIElement
        
        // 获取应用程序的标题
        var title: CFTypeRef?
        let titleResult = AXUIElementCopyAttributeValue(axApplication, kAXTitleAttribute as CFString, &title)
        
        if titleResult == .success, let titleString = title as? String {
            return titleString
        }
        
        return nil
    }
    
    /// 获取 Finder 窗口的文件夹路径
    private func getFinderWindowPath(window: AXUIElement) -> String? {
        print("🔍 开始获取 Finder 窗口路径...")
        
        // 获取窗口的标题，通常包含当前路径
        var title: CFTypeRef?
        let titleResult = AXUIElementCopyAttributeValue(window, kAXTitleAttribute as CFString, &title)
        
        print("🔍 获取窗口标题结果: \(titleResult.rawValue)")
        
        if titleResult == .success,
           let titleString = title as? String {
            print("📋 Finder 窗口标题: \(titleString)")
            
            // 尝试从标题中提取路径
            if let path = extractPathFromTitle(titleString) {
                print("✅ 从标题提取到路径: \(path)")
                return path
            } else {
                print("❌ 无法从标题提取路径")
            }
        } else {
            print("❌ 无法获取窗口标题")
        }
        
        // 如果无法从标题获取，尝试其他方法
        print("🔍 尝试其他方法获取路径...")
        return getPathFromFinderWindow(window)
    }
    
    /// 从标题中提取路径
    private func extractPathFromTitle(_ title: String) -> String? {
        print("🔍 分析窗口标题: \(title)")
        
        // 检查是否包含云存储标识
        let cloudIdentifiers = [
            "iCloud", "iCloud Drive", "iCloud 云盘",
            "OneDrive", "OneDrive - Personal", 
            "Google Drive", "Google Drive - My Drive",
            "Dropbox", "Box"
        ]
        
        for identifier in cloudIdentifiers {
            if title.contains(identifier) {
                print("🔍 找到云存储标识: \(identifier)")
                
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
                        print("✅ 找到有效路径: \(possiblePath)")
                        return possiblePath
                    }
                }
                
                // 如果找不到确切路径，但标题包含云存储标识，也返回一个标识
                print("⚠️ 未找到确切路径，但检测到云存储标识")
                return "\(homePath)/\(identifier)"
            }
        }
        
        print("❌ 标题中未找到云存储标识")
        return nil
    }
    
    /// 从 Finder 窗口获取路径的其他方法
    private func getPathFromFinderWindow(_ window: AXUIElement) -> String? {
        print("🔍 尝试通过其他方法获取路径...")
        
        // 方法1：通过 Finder 窗口的 URL 属性
        if let url = getFinderWindowURL(window) {
            print("✅ 通过 URL 属性获取到路径: \(url)")
            return url
        }
        
        // 方法2：通过检查当前工作目录
        if let currentPath = getCurrentWorkingDirectory() {
            print("✅ 通过工作目录获取到路径: \(currentPath)")
            return currentPath
        }
        
        // 方法3：通过检查 Finder 的当前选择
        if let selectedPath = getFinderSelectedPath(window) {
            print("✅ 通过选中项获取到路径: \(selectedPath)")
            return selectedPath
        }
        
        print("❌ 所有方法都无法获取路径")
        return nil
    }
    
    /// 获取 Finder 窗口的 URL 属性
    private func getFinderWindowURL(_ window: AXUIElement) -> String? {
        print("🔍 尝试获取 Finder 窗口 URL 属性...")
        
        var url: CFTypeRef?
        let urlResult = AXUIElementCopyAttributeValue(window, "AXURL" as CFString, &url)
        
        print("🔍 URL 属性获取结果: \(urlResult.rawValue)")
        
        if urlResult == .success, let urlString = url as? String {
            print("🔍 窗口 URL: \(urlString)")
            return urlString
        }
        
        return nil
    }
    
    /// 获取当前工作目录
    private func getCurrentWorkingDirectory() -> String? {
        print("🔍 尝试获取当前工作目录...")
        
        let fileManager = FileManager.default
        let currentPath = fileManager.currentDirectoryPath
        print("🔍 当前工作目录: \(currentPath)")
        
        return currentPath
    }
    
    /// 获取 Finder 当前选中的路径
    private func getFinderSelectedPath(_ window: AXUIElement) -> String? {
        print("🔍 尝试获取 Finder 选中项...")
        
        // 获取选中的项目
        var selectedItems: CFTypeRef?
        let selectedResult = AXUIElementCopyAttributeValue(window, kAXSelectedChildrenAttribute as CFString, &selectedItems)
        
        if selectedResult == .success, let items = selectedItems as? [AXUIElement] {
            print("🔍 找到 \(items.count) 个选中项")
            
            for (index, item) in items.enumerated() {
                print("🔍 检查第 \(index + 1) 个选中项...")
                
                // 获取项目的 URL
                var itemURL: CFTypeRef?
                let urlResult = AXUIElementCopyAttributeValue(item, "AXURL" as CFString, &itemURL)
                
                if urlResult == .success, let urlString = itemURL as? String {
                    print("🔍 选中项 URL: \(urlString)")
                    
                    // 获取父目录
                    let parentURL = URL(fileURLWithPath: urlString).deletingLastPathComponent()
                    print("🔍 父目录: \(parentURL.path)")
                    return parentURL.path
                }
            }
        } else {
            print("❌ 无法获取选中项，结果: \(selectedResult.rawValue)")
        }
        
        return nil
    }
    
    /// 检查路径是否为云存储
    private func isCloudStoragePath(_ path: String) -> Bool {
        print("🔍 检查路径是否为云存储: \(path)")
        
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
                print("✅ 通过路径标识检测到云存储: \(identifier)")
                return true
            }
        }
        
        // 方法2：通过文件系统属性检测
        if isCloudStorageByFileSystem(path) {
            print("✅ 通过文件系统属性检测到云存储")
            return true
        }
        
        // 方法3：通过检查父目录
        if isCloudStorageByParentDirectory(path) {
            print("✅ 通过父目录检测到云存储")
            return true
        }
        
        // 方法4：检查是否为 iCloud 同步的桌面
        if isICloudDesktop(path) {
            print("✅ 检测到 iCloud 同步的桌面")
            return true
        }
        
        print("❌ 未检测到云存储")
        return false
    }
    
    /// 检查是否为 iCloud 同步的桌面
    private func isICloudDesktop(_ path: String) -> Bool {
        print("🔍 检查是否为 iCloud 同步的桌面: \(path)")
        
        // 检查路径是否包含桌面相关标识
        let desktopIdentifiers = ["Desktop", "桌面"]
        let hasDesktopIdentifier = desktopIdentifiers.contains { path.contains($0) }
        
        if hasDesktopIdentifier {
            print("🔍 路径包含桌面标识")
            
            // 检查父目录是否为 iCloud 相关
            let parentPath = URL(fileURLWithPath: path).deletingLastPathComponent().path
            print("🔍 父目录: \(parentPath)")
            
            let iCloudIdentifiers = [
                "com~apple~CloudDocs",
                "Mobile Documents",
                "iCloud Drive",
                "iCloud"
            ]
            
            for identifier in iCloudIdentifiers {
                if parentPath.contains(identifier) {
                    print("✅ 父目录包含 iCloud 标识: \(identifier)")
                    return true
                }
            }
        }
        
        return false
    }
    
    /// 通过文件系统属性检测云存储
    private func isCloudStorageByFileSystem(_ path: String) -> Bool {
        print("🔍 通过文件系统属性检测云存储...")
        
        let fileManager = FileManager.default
        let url = URL(fileURLWithPath: path)
        
        // 检查是否为 iCloud 同步的文件夹
        do {
            let resourceValues = try url.resourceValues(forKeys: [
                .isUbiquitousItemKey
            ])
            
            if let isUbiquitous = resourceValues.isUbiquitousItem, isUbiquitous {
                print("✅ 检测到 iCloud 同步文件夹")
                return true
            }
            
        } catch {
            print("❌ 无法获取文件系统属性: \(error)")
        }
        
        return false
    }
    
    /// 通过检查父目录检测云存储
    private func isCloudStorageByParentDirectory(_ path: String) -> Bool {
        print("🔍 通过父目录检测云存储...")
        
        var currentPath = path
        
        // 向上检查最多 5 层父目录
        for _ in 0..<5 {
            let parentPath = URL(fileURLWithPath: currentPath).deletingLastPathComponent().path
            
            if parentPath == currentPath || parentPath == "/" {
                break
            }
            
            print("🔍 检查父目录: \(parentPath)")
            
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
                    print("✅ 在父目录中检测到云存储标识: \(identifier)")
                    return true
                }
            }
            
            currentPath = parentPath
        }
        
        return false
    }
}
