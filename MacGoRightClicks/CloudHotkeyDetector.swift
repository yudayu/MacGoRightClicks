//
//  CloudHotkeyDetector.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/2/13.
//

import Cocoa
import AXSwift
import FinderSync

class CloudHotkeyDetector: NSObject, NSMenuDelegate, MenuActionHandler {
    static let shared = CloudHotkeyDetector()
    
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var isMonitoring = false
    
    // 云存储检测器
    private let cloudStorageDetector = CloudStorageDetector()
    
    // 菜单构建器
    private let menuBuilder = SharedMenuBuilder()
    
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
        
        // 设置菜单构建器的动作处理器
        menuBuilder.actionHandler = self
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
        
        // 获取当前上下文信息（包含点击目标与选中项）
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
        
        // 使用菜单构建器创建菜单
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
            
            // 显示菜单
            menu.popUp(positioning: nil, at: menuLocation, in: nil)
        }
    }
    
    // MARK: - MenuActionHandler 协议实现
    
    func handleMenuAction(actionType: MenuItemActionType, target: URL, urls: [URL], menuItem: MenuItemProtocol?) {
        print("🎯 处理菜单动作: \(actionType)")
        
        // 检查应用是否启用
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           sharedDefaults.bool(forKey: UserDefaultsKeys.appEnable) == false {
//            FinderSync.ensureMainAppRunning(withCommand: .showTrialExpiredPanel, urls: urls) fix later
            return
        }
        
        // 使用 ActionManager 处理动作
        ActionManager.shared.handle(actionType: actionType, target: target, urls: urls, menuItem: menuItem)
    }
    
    func handleQuickLaunchAction(item: QuickLaunchItem) {
        print("🚀 快速启动: \(item.title)")
        
        let appPath = item.path
        let appURL = URL(fileURLWithPath: appPath)
        
        do {
            try NSWorkspace.shared.open(appURL)
        } catch {
            print("Failed to open app: \(error)")
        }
    }
    
    func handleQuickAccessAction(item: QuickAccessItem) {
        print("📁 快速访问: \(item.title)")
        
        switch item.type {
        case .folder:
            var folderURL: URL
            let path = item.path
            
            if path.hasPrefix("~/") {
                if let pw = getpwuid(getuid()) {
                    let homeDir = String(cString: pw.pointee.pw_dir)
                    let relativePath = String(path.dropFirst(2))
                    folderURL = URL(fileURLWithPath: (homeDir as NSString).appendingPathComponent(relativePath))
                } else {
                    folderURL = URL(fileURLWithPath: path)
                }
            } else {
                folderURL = URL(fileURLWithPath: path)
            }
            
            NSWorkspace.shared.open(folderURL)
            
        case .webLink:
            if let url = URL(string: item.path) {
                NSWorkspace.shared.open(url)
            }
        }
    }
    
    func handleCopyToAction(item: CopyAndMoveItem, urls: [URL]) {
        print("📋 复制到: \(item.title)")
        
        // 将相对路径转换为绝对路径
        let absolutePath: String
        if item.path.hasPrefix("~/") {
            if let pw = getpwuid(getuid()) {
                let homeDir = String(cString: pw.pointee.pw_dir)
                let relativePath = String(item.path.dropFirst(2))
                absolutePath = (homeDir as NSString).appendingPathComponent(relativePath)
            } else {
                return
            }
        } else {
            absolutePath = item.path
        }
        
        let destinationURL = URL(fileURLWithPath: absolutePath)
        
        // 使用 FinderSyncAuthorization 执行需要权限的操作
        FinderSyncAuthorization.shared.withSecureAccess(for: destinationURL) {
            let fileManager = FileManager.default
            
            // 确保目标目录存在
            var isDirectory: ObjCBool = false
            if !fileManager.fileExists(atPath: absolutePath, isDirectory: &isDirectory) || !isDirectory.boolValue {
                throw NSError(domain: "CloudHotkeyDetector", code: 404, userInfo: [NSLocalizedDescriptionKey: "目标路径不存在或不是目录"])
            }
            
            // 复制所有选中的文件
            var copiedFiles: [URL] = []
            var errors: [Error] = []
            
            for sourceURL in urls {
                let fileName = sourceURL.lastPathComponent
                let destinationFileURL = destinationURL.appendingPathComponent(fileName)
                
                do {
                    try fileManager.copyItem(at: sourceURL, to: destinationFileURL)
                    copiedFiles.append(destinationFileURL)
                } catch {
                    errors.append(error)
                }
            }
            
            if !errors.isEmpty && copiedFiles.isEmpty {
                throw errors.first!
            }
            
            return copiedFiles
        } completion: { result in
            switch result {
            case .success:
                print("文件复制操作成功完成")
            case .failure(let error):
                print("文件复制操作失败: \(error.localizedDescription)")
            }
        }
    }
    
    func handleMoveToAction(item: CopyAndMoveItem, urls: [URL]) {
        print("📦 移动到: \(item.title)")
        
        // 将相对路径转换为绝对路径
        let absolutePath: String
        if item.path.hasPrefix("~/") {
            if let pw = getpwuid(getuid()) {
                let homeDir = String(cString: pw.pointee.pw_dir)
                let relativePath = String(item.path.dropFirst(2))
                absolutePath = (homeDir as NSString).appendingPathComponent(relativePath)
            } else {
                return
            }
        } else {
            absolutePath = item.path
        }
        
        let destinationURL = URL(fileURLWithPath: absolutePath)
        
        // 使用 FinderSyncAuthorization 执行需要权限的操作
        FinderSyncAuthorization.shared.withSecureAccess(for: destinationURL) {
            let fileManager = FileManager.default
            
            // 确保目标目录存在
            var isDirectory: ObjCBool = false
            if !fileManager.fileExists(atPath: absolutePath, isDirectory: &isDirectory) || !isDirectory.boolValue {
                throw NSError(domain: "CloudHotkeyDetector", code: 404, userInfo: [NSLocalizedDescriptionKey: "目标路径不存在或不是目录"])
            }
            
            // 移动所有选中的文件
            var movedFiles: [URL] = []
            var errors: [Error] = []
            
            for sourceURL in urls {
                let fileName = sourceURL.lastPathComponent
                let destinationFileURL = destinationURL.appendingPathComponent(fileName)
                
                do {
                    try fileManager.moveItem(at: sourceURL, to: destinationFileURL)
                    movedFiles.append(destinationFileURL)
                } catch {
                    errors.append(error)
                }
            }
            
            if !errors.isEmpty && movedFiles.isEmpty {
                throw errors.first!
            }
            
            return movedFiles
        } completion: { result in
            switch result {
            case .success:
                print("文件移动操作成功完成")
            case .failure(let error):
                print("文件移动操作失败: \(error.localizedDescription)")
            }
        }
    }
    
    func handleNewFileAction(item: NewFileItem, targetURL: URL) {
        print("📄 新建文件: \(item.title)")
        
        // 使用 FinderSyncAuthorization 执行需要权限的操作
        FinderSyncAuthorization.shared.withSecureAccess(for: targetURL) {
            // 根据文件类型创建文件
            var templateFile = "EmptyTemplate"
            var templateFileExtension = "txt"
            
            switch item.fileType {
            case .TXT:
                templateFileExtension = "txt"
            case .RTF:
                templateFileExtension = "rtf"
            case .Word:
                templateFile = "Office"
                templateFileExtension = "docx"
            case .Excel:
                templateFile = "Office"
                templateFileExtension = "xlsx"
            case .PPT:
                templateFile = "Office"
                templateFileExtension = "pptx"
            case .WPS_Word:
                templateFile = "WPS"
                templateFileExtension = "docx"
            case .WPS_Excel:
                templateFile = "WPS"
                templateFileExtension = "xlsx"
            case .WPS_PPT:
                templateFile = "WPS"
                templateFileExtension = "pptx"
            case .Pages:
                templateFileExtension = "pages"
            case .Numbers:
                templateFileExtension = "numbers"
            case .Keynote:
                templateFileExtension = "key"
            case .AI:
                templateFileExtension = "ai"
            case .PSD:
                templateFileExtension = "psd"
            case .XML:
                templateFileExtension = "xml"
            case .Custom:
                templateFileExtension = "txt"
            default:
                break
            }
            
            guard let templateURL = Bundle.main.url(forResource: templateFile, withExtension: templateFileExtension) else {
                throw NSError(domain: "CloudHotkeyDetector", code: 404, userInfo: [NSLocalizedDescriptionKey: "未找到模板文件"])
            }
            
            let targetFilename = "未命名." + templateFileExtension
            var targetFileURL = targetURL.appendingPathComponent(targetFilename)
            
            let fileManager = FileManager.default
            if fileManager.fileExists(atPath: targetFileURL.path) {
                let newFileName = "未命名"
                let fileExtension = templateFileExtension
                var counter = 1
                
                repeat {
                    let newFilePath = targetURL.appendingPathComponent("\(newFileName) (\(counter)).\(fileExtension)")
                    if !fileManager.fileExists(atPath: newFilePath.path) {
                        targetFileURL = newFilePath
                        break
                    }
                    counter += 1
                } while true
            }
            
            try fileManager.copyItem(at: templateURL, to: targetFileURL)
            return targetFileURL
        } completion: { result in
            switch result {
            case .success(let fileURL):
                print("文件创建操作成功完成: \(fileURL.path)")
                // 如果设置了自动打开新文件，则打开它
                if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
                   sharedDefaults.bool(forKey: UserDefaultsKeys.newFileAutoOpenEnable) == true {
                    NSWorkspace.shared.open(fileURL)
                }
            case .failure(let error):
                print("文件创建操作失败: \(error.localizedDescription)")
            }
        }
    }
    
    func handleScreenCaptureAction(item: ScreenCaptureItem, targetURL: URL?) {
        print("📸 录屏截屏: \(item.title)")
        
        switch item.actionType {
        case .screenRecording:
            // 录屏功能：打开系统录屏应用
            let screenshotAppURL = URL(fileURLWithPath: "/System/Applications/Utilities/Screenshot.app")
            if FileManager.default.fileExists(atPath: screenshotAppURL.path) {
                NSWorkspace.shared.open(screenshotAppURL)
            }
            
        case .screenshot:
            // 截图功能：根据存储路径执行截图
            if item.storagePath.isEmpty {
                // 保存到剪贴板
                let task = Process()
                task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
                task.arguments = ["-c", "-i"]  // -c: 剪贴板, -i: 交互式
                do {
                    try task.run()
                } catch {
                    print("执行截图命令失败: \(error)")
                }
            } else {
                // 保存到指定路径
                let task = Process()
                task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
                
                // 处理路径（支持 ~ 展开）
                var savePath = item.storagePath
                if savePath.hasPrefix("~/") {
                    if let pw = getpwuid(getuid()) {
                        let homeDir = String(cString: pw.pointee.pw_dir)
                        let relativePath = String(savePath.dropFirst(2))
                        savePath = (homeDir as NSString).appendingPathComponent(relativePath)
                    }
                }
                
                // 确保目标目录存在
                let fileManager = FileManager.default
                let saveDirectory = (savePath as NSString).deletingLastPathComponent
                if !fileManager.fileExists(atPath: saveDirectory) {
                    do {
                        try fileManager.createDirectory(atPath: saveDirectory, withIntermediateDirectories: true, attributes: nil)
                    } catch {
                        print("无法创建目标目录: \(error)")
                        return
                    }
                }
                
                // 生成文件名
                let dateFormatter = DateFormatter()
                dateFormatter.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
                let dateString = dateFormatter.string(from: Date())
                let fileName = "Screenshot \(dateString).png"
                let fullPath = (savePath as NSString).appendingPathComponent(fileName)
                
                task.arguments = ["-i", "-t", "png", fullPath]
                do {
                    try task.run()
                } catch {
                    print("执行截图命令失败: \(error)")
                }
            }
        }
    }
    
    func handleDuplicateFileCleanupAction(item: DuplicateFileCleanupItem, urls: [URL]) {
        print("🧹 重复文件清理: \(item.title)")
        
        // 根据操作类型执行相应的功能
        //fix later
//        switch item.actionType {
//        case .allFiles:
//            FinderSync.ensureMainAppRunning(withCommand: .duplicateFileCleanupAll, urls: urls)
//        case .images:
//            FinderSync.ensureMainAppRunning(withCommand: .duplicateFileCleanupImages, urls: urls)
//        case .videos:
//            FinderSync.ensureMainAppRunning(withCommand: .duplicateFileCleanupVideos, urls: urls)
//        case .documents:
//            FinderSync.ensureMainAppRunning(withCommand: .duplicateFileCleanupDocuments, urls: urls)
//        case .archives:
//            FinderSync.ensureMainAppRunning(withCommand: .duplicateFileCleanupArchives, urls: urls)
//        }
    }
    
    func handleCustomIconAction(item: CustomIconItem, folderURL: URL) {
        print("🎨 自定义图标: \(item.name)")
        
        // 读取图片：优先按资源名，其次按文件路径
        let iconImage: NSImage? = NSImage(named: item.icon) ?? NSImage(contentsOfFile: item.icon)
        guard let image = iconImage else { return }
        
        FinderSyncAuthorization.shared.withSecureAccess(for: folderURL) {
            do {
                try NSWorkspace.shared.setIcon(image, forFile: folderURL.path, options: [])
                return true
            } catch {
                throw error
            }
        } completion: { result in
            switch result {
            case .success:
                print("已设置自定义图标 \(item.name) -> \(folderURL.path)")
            case .failure(let error):
                print("设置自定义图标失败: \(error.localizedDescription)")
            }
        }
    }
    
    func handleOpenWithAction(item: OpenWithItem, folderURL: URL) {
        print("🔧 打开方式: \(item.name)")
        
        let runOpenCommand: () -> Void = { [self] in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
            var args: [String] = []
            var targetPath = folderURL.path
            
            if item.bundleIdentifier == "com.apple.dt.Xcode" {
                // Xcode 更稳妥的做法：优先打开 .xcworkspace 其后 .xcodeproj
                if let candidate = self.findXcodeEntry(in: folderURL) {
                    targetPath = candidate
                }
                args = ["-a", "Xcode", targetPath]
            } else if !item.bundleIdentifier.isEmpty {
                args = ["-b", item.bundleIdentifier, targetPath]
            } else if !item.name.isEmpty {
                args = ["-a", item.name, targetPath]
            } else {
                args = [targetPath]
            }
            
            process.arguments = args
            let cmdLine = "open " + args.map{ "\"\($0)\"" }.joined(separator: " ")
            print("执行 /usr/bin/open 命令: \(cmdLine)")
            
            do {
                try process.run()
                process.waitUntilExit()
                let status = process.terminationStatus
                print("open 退出码: \(status)")
            } catch {
                print("openWith 执行失败: app=\(item.name) bundleId=\(item.bundleIdentifier) path=\(item.path) error=\(error.localizedDescription)")
            }
        }
        
        // 用安全访问包装，以确保对选中文件夹的路径访问在沙盒下可用
        FinderSyncAuthorization.shared.withSecureAccess(for: folderURL) {
            runOpenCommand()
            return true
        } completion: { _ in }
    }
    
    func handleExecuteScriptAction(scriptIndex: Int, targetURL: URL, urls: [URL]) {
        print("📜 执行脚本: \(scriptIndex)")
        
        // 加载脚本列表
        let scriptItems = ContexMenuItems.loadExecuteScriptItems()
        guard scriptIndex >= 0 && scriptIndex < scriptItems.count else {
            print("无效的脚本索引: \(scriptIndex)")
            return
        }
        
        let script = scriptItems[scriptIndex]
        
        // 创建临时的SubMenuItem对象用于传递脚本ID
        let tempMenuItem = SubMenuItem(
            icon: nil,
            title: "",
            actionType: .executeScript,
            isEnabled: true,
            comment: "",
            tag: scriptIndex
        )
        
        // 使用ActionManager执行脚本
        ActionManager.shared.handle(actionType: .executeScript, target: targetURL, urls: urls, menuItem: tempMenuItem as MenuItemProtocol)
    }
    
    // 在选中的目录里寻找可供 Xcode 打开的入口（.xcworkspace 优先，其次 .xcodeproj）
    private func findXcodeEntry(in folderURL: URL) -> String? {
        let fm = FileManager.default
        if let contents = try? fm.contentsOfDirectory(atPath: folderURL.path) {
            if let ws = contents.first(where: { $0.hasSuffix(".xcworkspace") }) {
                return folderURL.appendingPathComponent(ws).path
            }
            if let pj = contents.first(where: { $0.hasSuffix(".xcodeproj") }) {
                return folderURL.appendingPathComponent(pj).path
            }
            if contents.contains("Package.swift") {
                // 对于 Swift Package，Xcode 支持直接打开目录
                return folderURL.path
            }
        }
        return nil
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
    
    /// 收集给菜单使用的上下文（点击的目标、选中的项目、菜单类型）
    func gatherContext(at location: CGPoint) -> (targetURL: URL?, selectedURLs: [URL], menuKind: FIMenuKind) {
        var targetURL: URL? = nil
        var selectedURLs: [URL] = []
        var menuKind: FIMenuKind = .contextualMenuForItems
        
        // 选中项（AppleScript）
        let selectedPaths = getSelectedItems()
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
