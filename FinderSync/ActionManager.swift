import Cocoa
import UniformTypeIdentifiers

class ActionManager {
    static let shared = ActionManager()
    
    private var cutFiles: [URL] = [] // 记录被剪切的文件
        
        // 添加一个方法来检查是否有剪切的文件
    public var hasCutFiles: Bool {
        return !cutFiles.isEmpty
    }
    
    private var actionHandlers: [MenuItemActionType: (URL, [URL], MenuItem?) -> Void] = [:]
    
    private init() {
        setupActionHandlers()
    }
    
    private func setupActionHandlers() {
        // 创建新文件夹
        actionHandlers[.createFolder] = { [weak self] _, urls, _ in
            guard let self = self, let sourceURL = urls.first else { return }
            
            // 获取源文件所在的目录
            let parentDirectory = sourceURL.deletingLastPathComponent()
            
            // 使用 FinderSyncAuthorization 执行需要权限的操作
            FinderSyncAuthorization.shared.performWithFileAccess(for: parentDirectory) {
                let fileManager = FileManager.default
                
                // 获取源文件所在的目录路径和文件名（不含扩展名）
                let fileName = sourceURL.originalLastPathComponentWithoutExtension
                
                // 创建新文件夹的完整路径
                let newFolderURL = parentDirectory.appendingPathComponent(fileName)
                
                // 检查目标文件夹是否已存在
                var finalFolderURL = newFolderURL
                var counter = 1
                
                while fileManager.fileExists(atPath: finalFolderURL.originalPath) {
                    // 如果文件夹已存在，添加数字后缀
                    finalFolderURL = parentDirectory.appendingPathComponent("\(fileName) (\(counter))")
                    counter += 1
                }
                
                // 创建文件夹
                try fileManager.createDirectory(at: finalFolderURL, 
                                             withIntermediateDirectories: true, 
                                             attributes: nil)
                
                NSLog("FinderSync: 成功创建文件夹：\(finalFolderURL.originalPath)")
                return finalFolderURL
            } completion: { result in
                switch result {
                case .success(let folderURL):
                    NSLog("FinderSync: 文件夹创建操作成功完成: \(folderURL.path)")
                    // 可以在这里添加成功后的操作，如选中新创建的文件夹
                    self.selectItemsInFinder(urls: [folderURL])
                case .failure(let error):
                    NSLog("FinderSync: 文件夹创建操作失败: \(error.localizedDescription)")
                    // 显示错误提示
                    DispatchQueue.main.async {
                        let alert = NSAlert()
                        alert.messageText = "创建文件夹失败"
                        alert.informativeText = error.localizedDescription
                        alert.alertStyle = .warning
                        alert.addButton(withTitle: "确定")
                        alert.runModal()
                    }
                }
            }
        }
        
        // 压缩为ZIP
        actionHandlers[.compressToZip] = { [weak self] _, urls, _ in
            guard let self = self else { return }
            
            // 检查是否有权限访问所有文件
            let authManager = FinderSyncAuthorization.shared
            
            // 获取目标文件夹（第一个文件的父文件夹）
            guard let firstURL = urls.first else { return }
            let destinationFolder = firstURL.deletingLastPathComponent()
            
            // 创建压缩文件名
            let zipFileName = self.generateZipFileName(for: urls)
            let zipFileURL = destinationFolder.appendingPathComponent(zipFileName)
            
            // 使用 FinderSyncAuthorization 执行需要权限的操作
            authManager.performWithFileAccess(for: destinationFolder) { [weak self] in
                guard let self = self else { throw NSError(domain: "ActionManager", code: 1, userInfo: nil) }
                
                NSLog("FinderSync: 开始压缩文件: \(urls)")
                
                // 创建临时目录
                let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
                try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
                
                // 复制文件到临时目录
                for url in urls {
                    // 为每个文件获取权限
                    let accessGranted = authManager.checkAndRestoreAccess(for: url)
                    
                    if accessGranted {
                        let fileName = url.lastPathComponent
                        let destURL = tempDir.appendingPathComponent(fileName)
                        
                        try FileManager.default.copyItem(at: url, to: destURL)
                        
                        // 释放文件的安全作用域资源
                        authManager.stopAccessing(for: url)
                    } else {
                        NSLog("FinderSync: 无法访问文件: \(url.path)")
                        throw NSError(domain: "ActionManager", 
                                     code: 2, 
                                     userInfo: [NSLocalizedDescriptionKey: "无法访问文件: \(url.path)"])
                    }
                }
                
                // 执行压缩
                try self.compressFolder(tempDir, to: zipFileURL)
                
                // 清理临时目录
                try FileManager.default.removeItem(at: tempDir)
                
                NSLog("FinderSync: 压缩完成: \(zipFileURL.path)")
                return zipFileURL
            } completion: { result in
                switch result {
                case .success(let zipURL):
                    NSLog("FinderSync: 压缩操作成功完成: \(zipURL.path)")
                    // 可以在这里添加成功后的操作，如选中新创建的 zip 文件
                    self.selectItemsInFinder(urls: [zipURL])
                case .failure(let error):
                    NSLog("FinderSync: 压缩操作失败: \(error.localizedDescription)")
                    // 显示错误提示
                    DispatchQueue.main.async {
                        let alert = NSAlert()
                        alert.messageText = "压缩失败"
                        alert.informativeText = error.localizedDescription
                        alert.alertStyle = .warning
                        alert.addButton(withTitle: "确定")
                        alert.runModal()
                    }
                }
            }
        }
        
        // 删除文件
        actionHandlers[.delete] = { [weak self] _, urls, _ in
            guard let self = self else { return }
            
            // 根据下拉选项决定是否显示确认删除对话框
            var deleteOption = 0
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                deleteOption = sharedDefaults.integer(forKey: UserDefaultsKeys.deleteOption)
            }
            
            if deleteOption == 0 {
                // 在主App中删除文件
                FinderSync.ensureMainAppRunning(withCommand: .confirmDelete, urls: urls)
            } else {
                // 在FinderSync中删除文件
                guard let firstURL = urls.first else { return }
                let parentDirectory = firstURL.deletingLastPathComponent()
                
                FinderSyncAuthorization.shared.performWithFileAccess(for: parentDirectory) {
                    NSLog("FinderSync: 开始删除文件: \(urls)")
                    
                    for url in urls {
                        // 为每个文件获取权限
                        let accessGranted = FinderSyncAuthorization.shared.checkAndRestoreAccess(for: url)
                        
                        if accessGranted {
                            let task = Process()
                            task.executableURL = URL(fileURLWithPath: "/bin/rm")
                            task.arguments = ["-rf", url.originalPath]
                            
                            let pipe = Pipe()
                            task.standardError = pipe
                            
                            try task.run()
                            task.waitUntilExit()
                            
                            // 释放文件的安全作用域资源
                            FinderSyncAuthorization.shared.stopAccessing(for: url)
                            
                            if task.terminationStatus != 0 {
                                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                                let error = String(data: data, encoding: .utf8) ?? "未知错误"
                                throw NSError(domain: "ActionManager", 
                                             code: Int(task.terminationStatus), 
                                             userInfo: [NSLocalizedDescriptionKey: error])
                            }
                        } else {
                            NSLog("FinderSync: 无法访问文件: \(url.path)")
                            throw NSError(domain: "ActionManager", 
                                         code: 2, 
                                         userInfo: [NSLocalizedDescriptionKey: "无法访问文件: \(url.path)"])
                        }
                    }
                    
                    NSLog("FinderSync: 删除完成")
                    return true
                } completion: { result in
                    switch result {
                    case .success:
                        NSLog("FinderSync: 删除操作成功完成")
                    case .failure(let error):
                        NSLog("FinderSync: 删除操作失败: \(error.localizedDescription)")
                        // 显示错误提示
                        DispatchQueue.main.async {
                            let alert = NSAlert()
                            alert.messageText = "删除失败"
                            alert.informativeText = error.localizedDescription
                            alert.alertStyle = .warning
                            alert.addButton(withTitle: "确定")
                            alert.runModal()
                        }
                    }
                }
            }
        }
        
        // 隐藏文件
        actionHandlers[.hideFiles] = { [weak self] _, urls, _ in
            guard let self = self else { return }
            
            guard let firstURL = urls.first else { return }
            let parentDirectory = firstURL.deletingLastPathComponent()
            
            FinderSyncAuthorization.shared.performWithFileAccess(for: parentDirectory) {
                NSLog("FinderSync: 开始隐藏文件: \(urls)")
                
                for url in urls {
                    // 为每个文件获取权限
                    let accessGranted = FinderSyncAuthorization.shared.checkAndRestoreAccess(for: url)
                    
                    if accessGranted {
                        let process = Process()
                        process.executableURL = URL(fileURLWithPath: "/bin/bash")
                        let escapedPath = url.originalPath.escapedPath()
                        process.arguments = ["-c", "chflags hidden \(escapedPath)"]
                        
                        try process.run()
                        process.waitUntilExit()
                        
                        // 释放文件的安全作用域资源
                        FinderSyncAuthorization.shared.stopAccessing(for: url)
                        
                        if process.terminationStatus != 0 {
                            throw NSError(domain: "ActionManager", 
                                         code: Int(process.terminationStatus), 
                                         userInfo: [NSLocalizedDescriptionKey: "隐藏文件命令执行失败"])
                        }
                    } else {
                        NSLog("FinderSync: 无法访问文件: \(url.path)")
                        throw NSError(domain: "ActionManager", 
                                     code: 2, 
                                     userInfo: [NSLocalizedDescriptionKey: "无法访问文件: \(url.path)"])
                    }
                }
                
                NSLog("FinderSync: 隐藏文件完成")
                return true
            } completion: { result in
                switch result {
                case .success:
                    NSLog("FinderSync: 隐藏文件操作成功完成")
                case .failure(let error):
                    NSLog("FinderSync: 隐藏文件操作失败: \(error.localizedDescription)")
                    // 显示错误提示
                    DispatchQueue.main.async {
                        let alert = NSAlert()
                        alert.messageText = "隐藏文件失败"
                        alert.informativeText = error.localizedDescription
                        alert.alertStyle = .warning
                        alert.addButton(withTitle: "确定")
                        alert.runModal()
                    }
                }
            }
        }
        
        // 显示文件
        actionHandlers[.showHiddenFiles] = { [weak self] _, urls, _ in
            guard let self = self else { return }
            
            guard let firstURL = urls.first else { return }
            let parentDirectory = firstURL.deletingLastPathComponent()
            
            FinderSyncAuthorization.shared.performWithFileAccess(for: parentDirectory) {
                NSLog("FinderSync: 开始显示文件: \(urls)")
                
                for url in urls {
                    // 为每个文件获取权限
                    let accessGranted = FinderSyncAuthorization.shared.checkAndRestoreAccess(for: url)
                    
                    if accessGranted {
                        let process = Process()
                        process.executableURL = URL(fileURLWithPath: "/bin/bash")
                        let escapedPath = url.originalPath.escapedPath()
                        process.arguments = ["-c", "chflags nohidden \(escapedPath)"]
                        
                        try process.run()
                        process.waitUntilExit()
                        
                        // 释放文件的安全作用域资源
                        FinderSyncAuthorization.shared.stopAccessing(for: url)
                        
                        if process.terminationStatus != 0 {
                            throw NSError(domain: "ActionManager", 
                                         code: Int(process.terminationStatus), 
                                         userInfo: [NSLocalizedDescriptionKey: "显示文件命令执行失败"])
                        }
                    } else {
                        NSLog("FinderSync: 无法访问文件: \(url.path)")
                        throw NSError(domain: "ActionManager", 
                                     code: 2, 
                                     userInfo: [NSLocalizedDescriptionKey: "无法访问文件: \(url.path)"])
                    }
                }
                
                NSLog("FinderSync: 显示文件完成")
                return true
            } completion: { result in
                switch result {
                case .success:
                    NSLog("FinderSync: 显示文件操作成功完成")
                case .failure(let error):
                    NSLog("FinderSync: 显示文件操作失败: \(error.localizedDescription)")
                    // 显示错误提示
                    DispatchQueue.main.async {
                        let alert = NSAlert()
                        alert.messageText = "显示文件失败"
                        alert.informativeText = error.localizedDescription
                        alert.alertStyle = .warning
                        alert.addButton(withTitle: "确定")
                        alert.runModal()
                    }
                }
            }
        }
        
        // 复制路径
        actionHandlers[.copyPath] = { _, urls, _ in
            guard let url = urls.first else { return }
            
            let pasteboard = NSPasteboard.general
            pasteboard.clearContents()
            pasteboard.setString(url.originalPath, forType: .string)
            
            NSLog("FinderSync: 已复制路径: \(url.originalPath)")
        }
        
        // 复制文件名
        actionHandlers[.copyName] = { _, urls, _ in
            guard let url = urls.first else { return }
            
            let pasteboard = NSPasteboard.general
            pasteboard.clearContents()
            pasteboard.setString(url.originalLastPathComponent, forType: .string)
            
            NSLog("FinderSync: 已复制文件名: \(url.originalLastPathComponent)")
        }
        
        // 转换为HEIC
        actionHandlers[.convertToHEIC] = { [weak self] _, urls, _ in
            guard let self = self else { return }
            
            for picURL in urls {
                guard picURL.originalPathExtension.lowercased() != "heic" else {
                    NSLog("FinderSync: 跳过已经是HEIC格式的文件: \(picURL.originalPath)")
                    continue
                }
                
                let parentDirectory = picURL.deletingLastPathComponent()
                
                FinderSyncAuthorization.shared.performWithFileAccess(for: parentDirectory) {
                    NSLog("FinderSync: 开始转换文件为HEIC: \(picURL.path)")
                    
                    // 为文件获取权限
                    let accessGranted = FinderSyncAuthorization.shared.checkAndRestoreAccess(for: picURL)
                    
                    guard accessGranted else {
                        NSLog("FinderSync: 无法访问文件: \(picURL.path)")
                        throw NSError(domain: "ActionManager", 
                                     code: 2, 
                                     userInfo: [NSLocalizedDescriptionKey: "无法访问文件: \(picURL.path)"])
                    }
                    
                    // 加载图片
                    guard let image = NSImage(contentsOf: picURL),
                          let cgImage = self.convertToCGImage(image: image) else {
                        throw NSError(domain: "ActionManager", 
                                     code: 3, 
                                     userInfo: [NSLocalizedDescriptionKey: "无法加载图片: \(picURL.path)"])
                    }
                    
                    // 获取目标文件路径
                    let fileName = picURL.originalLastPathComponentWithoutExtension
                    let heicURL = parentDirectory.appendingPathComponent("\(fileName).heic")
                    
                    // 创建 HEIC 格式的图像
                    guard let destination = CGImageDestinationCreateWithURL(heicURL as CFURL, UTType.heic.identifier as CFString, 1, nil) else {
                        throw NSError(domain: "ActionManager", 
                                     code: 4, 
                                     userInfo: [NSLocalizedDescriptionKey: "无法创建 HEIC 图像目标"])
                    }
                    
                    // 添加图像到目标
                    CGImageDestinationAddImage(destination, cgImage, nil)
                    
                    // 写入 HEIC 格式文件
                    if !CGImageDestinationFinalize(destination) {
                        throw NSError(domain: "ActionManager", 
                                     code: 5, 
                                     userInfo: [NSLocalizedDescriptionKey: "保存 HEIC 文件失败"])
                    }
                    
                    // 释放文件的安全作用域资源
                    FinderSyncAuthorization.shared.stopAccessing(for: picURL)
                    
                    NSLog("FinderSync: 转换完成: \(heicURL.path)")
                    return heicURL
                } completion: { result in
                    switch result {
                    case .success(let heicURL):
                        NSLog("FinderSync: 转换为HEIC操作成功完成: \(heicURL.path)")
                        // 可以在这里添加成功后的操作，如选中新创建的HEIC文件
                        self.selectItemsInFinder(urls: [heicURL])
                    case .failure(let error):
                        NSLog("FinderSync: 转换为HEIC操作失败: \(error.localizedDescription)")
                        // 显示错误提示
                        DispatchQueue.main.async {
                            let alert = NSAlert()
                            alert.messageText = "转换为HEIC失败"
                            alert.informativeText = error.localizedDescription
                            alert.alertStyle = .warning
                            alert.addButton(withTitle: "确定")
                            alert.runModal()
                        }
                    }
                }
            }
        }
    }
    
    func handle(actionType: MenuItemActionType, target:URL, urls: [URL], menuItem: MenuItem?) {
        if let handler = actionHandlers[actionType] {
            handler(target, urls, menuItem)
        }
    }
    
    // 辅助方法：生成 ZIP 文件名
    private func generateZipFileName(for urls: [URL]) -> String {
        if urls.count == 1 {
            // 单个文件，使用文件名作为 ZIP 名
            return urls[0].deletingPathExtension().lastPathComponent + ".zip"
        } else {
            // 多个文件，使用当前日期时间
            let dateFormatter = DateFormatter()
            dateFormatter.dateFormat = "yyyyMMdd_HHmmss"
            return "Archive_\(dateFormatter.string(from: Date())).zip"
        }
    }
    
    // 辅助方法：压缩文件夹
    private func compressFolder(_ folderURL: URL, to zipURL: URL) throws {
        // 使用 shell 命令执行压缩
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/zip")
        process.arguments = ["-r", zipURL.path, "."]
        process.currentDirectoryURL = folderURL
        
        try process.run()
        process.waitUntilExit()
        
        if process.terminationStatus != 0 {
            throw NSError(domain: "ActionManager", 
                         code: Int(process.terminationStatus), 
                         userInfo: [NSLocalizedDescriptionKey: "压缩命令执行失败"])
        }
    }
    
    // 辅助方法：在 Finder 中选中项目
    private func selectItemsInFinder(urls: [URL]) {
        let script = """
        tell application "Finder"
            select {POSIX file "\(urls.map { $0.path }.joined(separator: "\", POSIX file \""))"}
        end tell
        """
        
        let appleScript = NSAppleScript(source: script)
        var error: NSDictionary?
        appleScript?.executeAndReturnError(&error)
        
        if let error = error {
            NSLog("FinderSync: 选中文件失败: \(error)")
        }
    }
    
    // 辅助方法：将 NSImage 转换为 CGImage
    private func convertToCGImage(image: NSImage) -> CGImage? {
        var imageRect = NSRect(x: 0, y: 0, width: image.size.width, height: image.size.height)
        
        guard let cgImage = image.cgImage(forProposedRect: &imageRect, context: nil, hints: nil) else {
            // 如果直接获取失败，尝试通过位图表示转换
            guard let bitmapRep = NSBitmapImageRep(
                bitmapDataPlanes: nil,
                pixelsWide: Int(imageRect.width),
                pixelsHigh: Int(imageRect.height),
                bitsPerSample: 8,
                samplesPerPixel: 4,
                hasAlpha: true,
                isPlanar: false,
                colorSpaceName: .deviceRGB,
                bytesPerRow: 0,
                bitsPerPixel: 0
            ) else {
                return nil
            }
            
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmapRep)
            image.draw(in: imageRect)
            NSGraphicsContext.restoreGraphicsState()
            
            return bitmapRep.cgImage
        }
        
        return cgImage
    }
}

// 添加 FilePromiseProvider 类
class FilePromiseProvider: NSObject, NSFilePromiseProviderDelegate {
    let url: URL
    
    init(url: URL) {
        self.url = url
        super.init()
    }
    
    func filePromiseProvider(_ filePromiseProvider: NSFilePromiseProvider, fileNameForType fileType: String) -> String {
        return url.lastPathComponent
    }
    
    func filePromiseProvider(_ filePromiseProvider: NSFilePromiseProvider, writePromiseTo url: URL, completionHandler: @escaping (Error?) -> Void) {
        do {
            try FileManager.default.copyItem(at: self.url, to: url)
            completionHandler(nil)
        } catch {
            completionHandler(error)
        }
    }
}

// 扩展 String 以提供路径转义
extension String {
    func escaped() -> String {
        return self.replacingOccurrences(of: " ", with: "\\ ")
            .replacingOccurrences(of: "(", with: "\\(")
            .replacingOccurrences(of: ")", with: "\\)")
            .replacingOccurrences(of: "$", with: "\\$")
    }
}
