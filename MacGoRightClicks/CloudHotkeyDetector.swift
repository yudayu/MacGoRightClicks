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
        print("🔍 开始检查鼠标位置是否在 Finder 窗口中...")
        
        // 首先检查是否在 Finder 窗口中
        let isInFinderWindow = cloudStorageDetector.isMouseInFinderWindow(at: mouseLocation)
        
        if isInFinderWindow {
            print("✅ 鼠标位置在 Finder 窗口中")
            
            // 进一步检查是否为云存储 Finder
            if cloudStorageDetector.isMouseInCloudStorageFinder(at: mouseLocation) {
                print("☁️ 用户按下热键，且鼠标在云存储 Finder 中！")
                print("   位置: \(mouseLocation)")
                print("   时间: \(Date())")
                
                // 检测鼠标点击的区域和选中的项目
                cloudStorageDetector.analyzeClickAreaAndSelection(at: mouseLocation)
            } else {
                print("📁 用户按下热键，鼠标在 Finder 窗口中，但不是云存储")
            }
        } else {
            print("❌ 用户按下热键，但鼠标不在 Finder 窗口中")
            print("   位置: \(mouseLocation)")
            print("   时间: \(Date())")
        }
    }
}

// MARK: - 云存储检测器

class CloudStorageDetector {
    
    /// 检查鼠标是否在 Finder 窗口中（不区分是否为云存储）
    func isMouseInFinderWindow(at location: CGPoint) -> Bool {
        print("🔍 开始检查鼠标位置是否在 Finder 窗口中: \(location)")
        
        // 1. 检查是否在 Finder 窗口中
        print("🔍 步骤1: 检查是否在 Finder 窗口中...")
        guard let finderWindow = getFinderWindowAt(location: location) else {
            print("❌ 鼠标位置不在 Finder 窗口中")
            return false
        }
        print("✅ 找到 Finder 窗口")
        
        // 获取窗口信息用于日志
        if let windowTitle = getWindowTitle(finderWindow) {
            print("🔍 Finder 窗口标题: \(windowTitle)")
        }
        
        // 尝试获取窗口路径（通过 AppleScript）
        if let windowPath = getFinderWindowPathByAppleScript() {
            print("🔍 Finder 窗口路径: \(windowPath)")
        } else {
            print("ℹ️ 无法获取 Finder 窗口路径（可能需要自动化权限）")
        }
        
        return true
    }
    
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
        
        // 方法1：通过 AppleScript 获取 Finder 窗口路径（最可靠的方法）
        if let windowPath = getFinderWindowPathByAppleScript() {
            print("🔍 通过 AppleScript 获取的 Finder 窗口路径: \(windowPath)")
            if isCloudStoragePath(windowPath) {
                print("✅ Finder 窗口路径是云存储: \(windowPath)")
                return true
        } else {
                print("📂 Finder 窗口路径不是云存储: \(windowPath)")
                return false
            }
        }
        
        // 方法2：通过 AXDocument 属性获取窗口 URL（备用方法）
        if let documentURL = getFinderWindowDocumentURL(window) {
            print("🔍 Finder 窗口文档 URL: \(documentURL)")
            if isCloudStoragePath(documentURL) {
                print("✅ 窗口文档 URL 是云存储")
                return true
            }
        }
        
        // 方法3：通过窗口标题检测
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
    
    /// 获取窗口标题
    private func getWindowTitle(_ window: AXUIElement) -> String? {
        var title: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(window, kAXTitleAttribute as CFString, &title)
        
        if result == .success, let titleString = title as? String {
            return titleString
        }
        
        return nil
    }
    
    /// 通过 AppleScript 获取 Finder 窗口路径
    private func getFinderWindowPathByAppleScript() -> String? {
        // 首先检查自动化权限
        guard AutomationPermissionManager.shared.hasFinderAutomationPermission() else {
            print("    ❌ 缺少对 Finder 的自动化权限")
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
                print("    ❌ AppleScript 执行失败: \(error)")
                return nil
            }
            
            if let path = result.stringValue, !path.isEmpty {
                print("    ✅ 成功获取 Finder 窗口路径: \(path)")
                return path
            } else {
                print("    ℹ️ Finder 窗口路径为空")
                return nil
            }
        }
        
        return nil
    }
    
    /// 分析鼠标点击的区域和选中的项目
    func analyzeClickAreaAndSelection(at location: CGPoint) {
        print("🔍 开始分析鼠标点击区域和选中项目...")
        print("   鼠标位置: \(location)")
        
        // 1. 获取鼠标位置下的元素
        guard let targetElement = getElementAtPosition(location) else {
            print("❌ 无法获取鼠标位置下的元素")
            return
        }
        
        // 2. 判断点击的是空白区域还是文件/文件夹
        let clickArea = determineClickArea(targetElement)
        print("🎯 点击区域类型: \(clickArea)")
        
        // 3. 获取被点击的 item 信息
        if let clickedItemInfo = getClickedItemInfo(targetElement) {
            print("🎯 被点击的 item 信息:")
            print("   名称: \(clickedItemInfo.name ?? "无")")
            print("   路径: \(clickedItemInfo.path ?? "无")")
            print("   是文件: \(clickedItemInfo.isFile)")
        } else {
            print("🎯 无法获取被点击的 item 信息")
        }
        
        // 4. 获取所有选中的项目
        let selectedItems = getSelectedItems()
        print("📋 选中的项目数量: \(selectedItems.count)")
        
        if !selectedItems.isEmpty {
            print("📋 选中的项目列表:")
            for (index, item) in selectedItems.enumerated() {
                print("   \(index + 1). \(item)")
            }
            print("📋 选中项目的完整路径:")
            for (index, item) in selectedItems.enumerated() {
                print("   \(index + 1). \(item)")
            }
        } else {
            print("📋 没有选中的项目")
        }
        
        // 5. 根据点击区域和选中项目进行相应处理
        let clickedItemInfo = getClickedItemInfo(targetElement)
        handleClickAreaAndSelection(clickArea: clickArea, selectedItems: selectedItems, clickedItem: clickedItemInfo, location: location)
    }
    
    /// 获取鼠标位置下的元素
    private func getElementAtPosition(_ location: CGPoint) -> AXUIElement? {
        print("🔍 获取鼠标位置下的元素: \(location)")
        
        let systemWide = AXUIElementCreateSystemWide()
        var element: AXUIElement?
        let result = AXUIElementCopyElementAtPosition(systemWide, Float(location.x), Float(location.y), &element)
        
        if result == .success, let targetElement = element {
            print("✅ 成功获取鼠标位置下的元素")
            return targetElement
        } else {
            print("❌ 无法获取鼠标位置下的元素，结果: \(result.rawValue)")
            return nil
        }
    }
    
    /// 判断点击区域类型
    private func determineClickArea(_ element: AXUIElement) -> ClickAreaType {
        print("🔍 判断点击区域类型...")
        
        // 获取元素角色
        var role: CFTypeRef?
        let roleResult = AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &role)
        
        if roleResult == .success, let roleString = role as? String {
            print("🔍 元素角色: \(roleString)")
            
            // 检查是否为文件或文件夹
            if isFileOrFolderElement(element) {
                print("📁 点击的是文件或文件夹")
                return .fileOrFolder
            }
            
            // 检查是否为列表项
            if roleString == kAXRowRole || roleString == kAXCellRole {
                print("📄 点击的是列表项")
                return .fileOrFolder
            }
            
            // 检查是否为空白区域
            if isBlankAreaElement(element) {
                print("⬜ 点击的是空白区域")
                return .blankArea
            }
        }
        
        // 向上查找，看是否在文件列表中
        if isInFileList(element) {
            print("📁 点击在文件列表中")
            return .fileOrFolder
        }
        
        print("❓ 未知的点击区域类型")
        return .unknown
    }
    
    /// 检查元素是否为文件或文件夹
    private func isFileOrFolderElement(_ element: AXUIElement) -> Bool {
        // 检查元素是否有文件名属性
        var filename: CFTypeRef?
        let filenameResult = AXUIElementCopyAttributeValue(element, kAXFilenameAttribute as CFString, &filename)
        
        if filenameResult == .success, let filenameString = filename as? String {
            print("🔍 找到文件名: \(filenameString)")
            return true
        }
        
        // 检查元素是否有描述属性（可能包含文件信息）
        var description: CFTypeRef?
        let descriptionResult = AXUIElementCopyAttributeValue(element, kAXDescriptionAttribute as CFString, &description)
        
        if descriptionResult == .success, let descriptionString = description as? String {
            print("🔍 元素描述: \(descriptionString)")
            // 如果描述包含文件扩展名，可能是文件
            if descriptionString.contains(".") && !descriptionString.contains(" ") {
                return true
            }
        }
        
        return false
    }
    
    /// 获取被点击的 item 信息
    private func getClickedItemInfo(_ element: AXUIElement) -> (name: String?, path: String?, isFile: Bool)? {
        print("🔍 获取被点击的 item 信息...")
        
        var itemName: String?
        var itemPath: String?
        var isFile = false
        
        // 1. 获取文件名
        var filename: CFTypeRef?
        let filenameResult = AXUIElementCopyAttributeValue(element, kAXFilenameAttribute as CFString, &filename)
        
        if filenameResult == .success, let filenameString = filename as? String {
            itemName = filenameString
            print("🔍 点击的 item 名称: \(filenameString)")
        }
        
        // 2. 获取文件路径（如果可能）
        var path: CFTypeRef?
        let pathResult = AXUIElementCopyAttributeValue(element, kAXFilenameAttribute as CFString, &path)
        
        if pathResult == .success, let pathString = path as? String {
            // 检查是否是完整路径
            if pathString.hasPrefix("/") {
                itemPath = pathString
                print("🔍 点击的 item 完整路径: \(pathString)")
            } else if let itemName = itemName {
                // 如果是相对路径，尝试构建完整路径
                if let windowPath = getFinderWindowPathByAppleScript() {
                    itemPath = windowPath.hasSuffix("/") ? windowPath + itemName : windowPath + "/" + itemName
                    print("🔍 构建的完整路径: \(itemPath!)")
                }
            }
        }
        
        // 3. 检查是否为文件
        var role: CFTypeRef?
        let roleResult = AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &role)
        
        if roleResult == .success, let roleString = role as? String {
            print("🔍 点击的 item 角色: \(roleString)")
            // 检查是否为文件相关的角色
            let fileRoles = [kAXRowRole, kAXCellRole, "AXList"]
            isFile = fileRoles.contains(roleString)
        }
        
        // 4. 通过描述属性进一步判断
        var description: CFTypeRef?
        let descriptionResult = AXUIElementCopyAttributeValue(element, kAXDescriptionAttribute as CFString, &description)
        
        if descriptionResult == .success, let descriptionString = description as? String {
            print("🔍 点击的 item 描述: \(descriptionString)")
            // 如果描述包含文件扩展名，可能是文件
            if descriptionString.contains(".") && !descriptionString.contains(" ") {
                isFile = true
            }
        }
        
        if itemName != nil || itemPath != nil {
            print("✅ 成功获取点击的 item 信息 - 名称: \(itemName ?? "无"), 路径: \(itemPath ?? "无"), 是文件: \(isFile)")
            return (name: itemName, path: itemPath, isFile: isFile)
        }
        
        print("❌ 无法获取点击的 item 信息")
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
                    print("🔍 在文件列表中")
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
        print("🔍 获取所有选中的项目...")
        
        var selectedItems: [String] = []
        
        // 方法1：通过 AppleScript 获取选中的项目路径
        print("🔍 尝试方法1：AppleScript 获取选中项目...")
        print("🔍 准备调用 getSelectedItemsByAppleScript() 方法...")
        let appleScriptResult = getSelectedItemsByAppleScript()
        print("🔍 getSelectedItemsByAppleScript() 调用完成，结果: \(appleScriptResult?.description ?? "nil")")
        if let appleScriptItems = appleScriptResult {
            selectedItems.append(contentsOf: appleScriptItems)
            print("✅ 通过 AppleScript 获取到 \(appleScriptItems.count) 个选中项目")
        } else {
            print("❌ AppleScript 方法返回 nil")
        }
        
        // 方法2：通过 Accessibility API 获取选中的项目
        if let accessibilityItems = getSelectedItemsByAccessibility() {
            selectedItems.append(contentsOf: accessibilityItems)
            print("✅ 通过 Accessibility API 获取到 \(accessibilityItems.count) 个选中项目")
        }
        
        // 方法3：如果前面都失败了，尝试通过 AppleScript 获取选中项目名称
        if selectedItems.isEmpty {
            if let appleScriptNames = getSelectedItemsNamesByAppleScript() {
                selectedItems.append(contentsOf: appleScriptNames)
                print("✅ 通过 AppleScript 获取到 \(appleScriptNames.count) 个选中项目名称")
            }
        }
        
        // 方法4：如果还是为空，尝试简单的 AppleScript 测试
        if selectedItems.isEmpty {
            if let simpleTest = getSelectedItemsSimpleTest() {
                selectedItems.append(contentsOf: simpleTest)
                print("✅ 通过简单测试获取到 \(simpleTest.count) 个选中项目")
            }
        }
        
        // 去重
        let uniqueItems = Array(Set(selectedItems))
        print("🔍 去重后的选中项目数量: \(uniqueItems.count)")
        
        return uniqueItems
    }
    
    /// 通过 AppleScript 获取选中的项目
    private func getSelectedItemsByAppleScript() -> [String]? {
        print("🔍 通过 AppleScript 获取选中的项目...")
        
        // 首先检查自动化权限
        guard AutomationPermissionManager.shared.hasFinderAutomationPermission() else {
            print("❌ 缺少对 Finder 的自动化权限")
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
                print("❌ AppleScript 执行失败: \(error)")
                return nil
            }
            
            // result 是一个 NSAppleEventDescriptor，需要正确解析
            print("🔍 AppleScript 返回结果类型: \(type(of: result))")
            print("🔍 AppleScript 返回结果: \(result)")
            
            // 检查结果是否为列表
            if result.descriptorType == cAEList {
                print("🔍 结果是一个列表，包含 \(result.numberOfItems) 个项目")
                
                if result.numberOfItems == 0 {
                    print("ℹ️ 没有选中的项目")
                    return []
                }
                
                var itemPaths: [String] = []
                for i in 1...result.numberOfItems {
                    if let item = result.atIndex(i), let itemString = item.stringValue {
                        print("🔍 项目 \(i): \(itemString)")
                        itemPaths.append(itemString)
                    }
                }
                
                if !itemPaths.isEmpty {
                    print("✅ AppleScript 获取到选中项目路径: \(itemPaths)")
                    return itemPaths
                } else {
                    print("❌ 列表为空或无法解析项目")
                    return []
                }
            } else if let items = result.stringValue, !items.isEmpty {
                // 备用方法：如果结果是一个字符串
                let itemPaths = items.components(separatedBy: ", ")
                print("✅ AppleScript 获取到选中项目路径（字符串方式）: \(itemPaths)")
                return itemPaths
            }
        }
        
        return nil
    }
    
    /// 通过 AppleScript 获取选中项目的名称（备用方法）
    private func getSelectedItemsNamesByAppleScript() -> [String]? {
        print("🔍 通过 AppleScript 获取选中项目名称（备用方法）...")
        
        // 首先检查自动化权限
        guard AutomationPermissionManager.shared.hasFinderAutomationPermission() else {
            print("❌ 缺少对 Finder 的自动化权限")
            return nil
        }
        
        let script = """
        tell application "Finder"
            try
                set selectedItems to selection
                set itemNames to {}
                if (count of selectedItems) > 0 then
                    repeat with currentItem in selectedItems
                        try
                            set itemName to name of currentItem
                            set end of itemNames to itemName
                        end try
                    end repeat
                end if
                return itemNames
            on error errorMessage
                return {}
            end try
        end tell
        """
        
        if let appleScript = NSAppleScript(source: script) {
            var error: NSDictionary?
            let result = appleScript.executeAndReturnError(&error)
            
            if let error = error {
                print("❌ AppleScript 执行失败: \(error)")
                return nil
            }
            
            if let items = result.stringValue, !items.isEmpty {
                let itemNames = items.components(separatedBy: ", ")
                print("✅ AppleScript 获取到选中项目名称: \(itemNames)")
                return itemNames
            }
        }
        
        return nil
    }
    
    /// 简单的 AppleScript 测试方法
    private func getSelectedItemsSimpleTest() -> [String]? {
        print("🔍 执行简单的 AppleScript 测试...")
        
        // 首先检查自动化权限
        guard AutomationPermissionManager.shared.hasFinderAutomationPermission() else {
            print("❌ 缺少对 Finder 的自动化权限")
            return nil
        }
        
        let script = """
        tell application "Finder"
            try
                set selectedCount to count of selection
                return selectedCount
            on error
                return 0
            end try
        end tell
        """
        
        if let appleScript = NSAppleScript(source: script) {
            var error: NSDictionary?
            let result = appleScript.executeAndReturnError(&error)
            
            if let error = error {
                print("❌ 简单测试 AppleScript 执行失败: \(error)")
                return nil
            }
            
            if let countString = result.stringValue, let count = Int(countString) {
                print("🔍 简单测试 - Finder 中选中项目数量: \(count)")
                if count > 0 {
                    // 如果有选中项目，尝试获取第一个项目的名称
                    let nameScript = """
                    tell application "Finder"
                        try
                            set firstItem to item 1 of selection
                            return name of firstItem
                        on error
                            return "unknown"
                        end try
                    end tell
                    """
                    
                    if let nameScriptObj = NSAppleScript(source: nameScript) {
                        var nameError: NSDictionary?
                        let nameResult = nameScriptObj.executeAndReturnError(&nameError)
                        
                        if let nameError = nameError {
                            print("❌ 获取名称失败: \(nameError)")
                        } else if let name = nameResult.stringValue {
                            print("✅ 简单测试 - 第一个选中项目名称: \(name)")
                            return [name]
                        }
                    }
                }
            }
        }
        
        return nil
    }
    
    /// 通过 Accessibility API 获取选中的项目
    private func getSelectedItemsByAccessibility() -> [String]? {
        print("🔍 通过 Accessibility API 获取选中的项目...")
        
        // 获取 Finder 应用
        guard let finderApp = getFinderApplication() else {
            print("❌ 无法获取 Finder 应用")
            return nil
        }
        
        // 获取所有窗口
        var windows: CFArray?
        let windowsResult = AXUIElementCopyAttributeValues(finderApp, kAXWindowsAttribute as CFString, 0, 100, &windows)
        
        print("🔍 获取 Finder 窗口结果: \(windowsResult.rawValue)")
        
        if windowsResult == .success, let windowArray = windows as? [AXUIElement] {
            print("🔍 找到 \(windowArray.count) 个 Finder 窗口")
            
            for (index, window) in windowArray.enumerated() {
                print("🔍 检查窗口 \(index + 1)...")
                // 获取窗口中的选中项目
                if let selectedItems = getSelectedItemsFromWindow(window) {
                    print("✅ 从窗口 \(index + 1) 获取到选中项目")
                    return selectedItems
                }
            }
        } else {
            print("❌ 无法获取 Finder 窗口，结果: \(windowsResult.rawValue)")
        }
        
        return nil
    }
    
    /// 从窗口获取选中的项目
    private func getSelectedItemsFromWindow(_ window: AXUIElement) -> [String]? {
        print("🔍 从窗口获取选中的项目...")
        
        // 方法1：尝试使用 kAXSelectedChildrenAttribute
        var selectedItems: CFTypeRef?
        let selectedResult = AXUIElementCopyAttributeValue(window, kAXSelectedChildrenAttribute as CFString, &selectedItems)
        
        if selectedResult == .success, let itemsArray = selectedItems as? [AXUIElement] {
            print("✅ 方法1 - 找到 \(itemsArray.count) 个选中项目")
            return processSelectedItems(itemsArray, window: window)
        }
        
        // 方法2：尝试使用 kAXSelectedTextAttribute
        var selectedText: CFTypeRef?
        let textResult = AXUIElementCopyAttributeValue(window, kAXSelectedTextAttribute as CFString, &selectedText)
        
        if textResult == .success, let textString = selectedText as? String, !textString.isEmpty {
            print("✅ 方法2 - 找到选中文本: \(textString)")
            return [textString]
        }
        
        // 方法3：尝试查找窗口中的列表元素
        if let listItems = getSelectedItemsFromList(window) {
            return listItems
        }
        
        // 方法4：尝试使用其他可能的属性
        let alternativeAttributes = [
            "AXSelectedRows",
            "AXSelectedCells", 
            "AXSelectedItems",
            "AXFocusedChildren"
        ]
        
        for attribute in alternativeAttributes {
            var value: CFTypeRef?
            let result = AXUIElementCopyAttributeValue(window, attribute as CFString, &value)
            
            if result == .success, let itemsArray = value as? [AXUIElement] {
                print("✅ 方法4 - 属性 \(attribute) 找到 \(itemsArray.count) 个项目")
                if let processedItems = processSelectedItems(itemsArray, window: window) {
                    return processedItems
                }
            }
        }
        
        print("❌ 所有方法都无法获取选中项目")
        return nil
    }
    
    /// 处理选中项目数组
    private func processSelectedItems(_ itemsArray: [AXUIElement], window: AXUIElement) -> [String]? {
        var itemPaths: [String] = []
        
        for item in itemsArray {
            // 首先尝试获取完整路径
            var path: CFTypeRef?
            let pathResult = AXUIElementCopyAttributeValue(item, kAXFilenameAttribute as CFString, &path)
            
            if pathResult == .success, let pathString = path as? String {
                // 如果获取到的是相对路径，尝试构建完整路径
                let fullPath = buildFullPath(for: pathString, in: window)
                itemPaths.append(fullPath)
            } else {
                // 如果无法获取路径，尝试获取文件名
                var filename: CFTypeRef?
                let filenameResult = AXUIElementCopyAttributeValue(item, kAXFilenameAttribute as CFString, &filename)
                
                if filenameResult == .success, let filenameString = filename as? String {
                    itemPaths.append(filenameString)
                }
            }
        }
        
        if !itemPaths.isEmpty {
            print("✅ 处理完成，获取到选中项目路径: \(itemPaths)")
            return itemPaths
        } else {
            print("❌ 没有有效的选中项目路径")
            return nil
        }
    }
    
    /// 从列表元素中获取选中的项目
    private func getSelectedItemsFromList(_ window: AXUIElement) -> [String]? {
        print("🔍 尝试从列表元素中获取选中的项目...")
        
        // 递归查找 AXOutline 或 AXTable 结构
        return findSelectedItemsInElement(window, depth: 0, maxDepth: 5)
    }
    
    /// 递归查找选中项目
    private func findSelectedItemsInElement(_ element: AXUIElement, depth: Int, maxDepth: Int) -> [String]? {
        if depth > maxDepth {
            return nil
        }
        
        // 获取元素角色
        var role: CFTypeRef?
        let roleResult = AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &role)
        
        if roleResult == .success, let roleString = role as? String {
            // 检查是否为 Finder 的文件列表结构
            if roleString == "AXOutline" || roleString == "AXTable" || roleString == "AXScrollArea" {
                print("🔍 找到 Finder 文件列表结构: \(roleString)")
                
                // 尝试获取选中行
                var selectedRows: CFTypeRef?
                let selectedRowsResult = AXUIElementCopyAttributeValue(element, kAXSelectedRowsAttribute as CFString, &selectedRows)
                
                if selectedRowsResult == .success, let rowsArray = selectedRows as? [AXUIElement] {
                    print("✅ 找到 \(rowsArray.count) 个选中行")
                    return processSelectedRows(rowsArray, depth: depth + 1)
                }
                
                // 如果直接获取选中行失败，尝试获取选中子元素
                var selectedChildren: CFTypeRef?
                let selectedChildrenResult = AXUIElementCopyAttributeValue(element, kAXSelectedChildrenAttribute as CFString, &selectedChildren)
                
                if selectedChildrenResult == .success, let childrenArray = selectedChildren as? [AXUIElement] {
                    print("✅ 找到 \(childrenArray.count) 个选中子元素")
                    return processSelectedRows(childrenArray, depth: depth + 1)
                }
            }
            
            // 如果不是目标结构，继续递归查找子元素
        var children: CFArray?
            let childrenResult = AXUIElementCopyAttributeValues(element, kAXChildrenAttribute as CFString, 0, 20, &children)
        
        if childrenResult == .success, let childrenArray = children as? [AXUIElement] {
            for child in childrenArray {
                    if let result = findSelectedItemsInElement(child, depth: depth + 1, maxDepth: maxDepth) {
                        return result
                    }
                }
            }
        }
        
        return nil
    }
    
    /// 处理选中的行
    private func processSelectedRows(_ rowsArray: [AXUIElement], depth: Int) -> [String]? {
        var itemNames: [String] = []
        
        for row in rowsArray {
            // 尝试获取行的标题（文件名）
                var title: CFTypeRef?
            let titleResult = AXUIElementCopyAttributeValue(row, kAXTitleAttribute as CFString, &title)
            
                if titleResult == .success, let titleString = title as? String {
                print("✅ 获取到文件名: \(titleString)")
                itemNames.append(titleString)
            } else {
                // 如果无法获取标题，尝试查找行中的单元格
                var cells: CFArray?
                let cellsResult = AXUIElementCopyAttributeValues(row, kAXChildrenAttribute as CFString, 0, 10, &cells)
                
                if cellsResult == .success, let cellsArray = cells as? [AXUIElement] {
                    for cell in cellsArray {
                        var cellTitle: CFTypeRef?
                        let cellTitleResult = AXUIElementCopyAttributeValue(cell, kAXTitleAttribute as CFString, &cellTitle)
                        
                        if cellTitleResult == .success, let cellTitleString = cellTitle as? String {
                            print("✅ 从单元格获取到文件名: \(cellTitleString)")
                            itemNames.append(cellTitleString)
                            break // 找到第一个有效的标题就停止
                        }
                    }
                }
            }
        }
        
        if !itemNames.isEmpty {
            print("✅ 处理完成，获取到选中项目: \(itemNames)")
            return itemNames
        } else {
            print("❌ 没有获取到有效的选中项目")
            return nil
        }
    }
    
    /// 构建完整路径
    private func buildFullPath(for itemName: String, in window: AXUIElement) -> String {
        // 获取当前窗口的路径
        if let windowPath = getFinderWindowPathByAppleScript() {
            let fullPath = windowPath.hasSuffix("/") ? windowPath + itemName : windowPath + "/" + itemName
            print("🔍 构建完整路径: \(fullPath)")
            return fullPath
        }
        
        // 如果无法获取窗口路径，返回文件名
        return itemName
    }
    
    /// 获取 Finder 应用
    private func getFinderApplication() -> AXUIElement? {
        let runningApps = NSWorkspace.shared.runningApplications
        for app in runningApps {
            if app.bundleIdentifier == "com.apple.finder" {
                return AXUIElementCreateApplication(app.processIdentifier)
            }
        }
        return nil
    }
    
    /// 处理点击区域和选中项目
    private func handleClickAreaAndSelection(clickArea: ClickAreaType, selectedItems: [String], clickedItem: (name: String?, path: String?, isFile: Bool)?, location: CGPoint) {
        print("🎯 处理点击区域和选中项目...")
        print("   点击区域: \(clickArea)")
        print("   选中项目数量: \(selectedItems.count)")
        print("   鼠标位置: \(location)")
        
        if let clickedItem = clickedItem {
            print("   被点击的 item:")
            print("     名称: \(clickedItem.name ?? "无")")
            print("     路径: \(clickedItem.path ?? "无")")
            print("     是文件: \(clickedItem.isFile)")
        }
        
        switch clickArea {
        case .blankArea:
            print("⬜ 在空白区域点击，准备显示右键菜单")
            // 这里可以添加显示右键菜单的逻辑
            
        case .fileOrFolder:
            print("📁 在文件/文件夹上点击，准备显示右键菜单")
            if let clickedItem = clickedItem {
                if clickedItem.isFile {
                    print("📄 点击的是文件: \(clickedItem.name ?? "未知")")
                } else {
                    print("📁 点击的是文件夹: \(clickedItem.name ?? "未知")")
                }
            }
            // 这里可以添加显示右键菜单的逻辑
            
        case .unknown:
            print("❓ 未知点击区域，准备显示右键菜单")
            // 这里可以添加显示右键菜单的逻辑
        }
    }
}

// MARK: - 点击区域类型枚举

enum ClickAreaType: String {
    case blankArea = "空白区域"
    case fileOrFolder = "文件或文件夹"
    case unknown = "未知"
}
