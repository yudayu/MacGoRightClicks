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
            
            // 获取源文件所在的目录（如果是目录，则直接使用该目录）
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
            guard let self = self, let firstURL = urls.first else { return }
            
            // 获取目标文件夹（第一个文件的父文件夹，如果是目录则直接使用）
            let destinationFolder = firstURL.hasDirectoryPath ? firstURL : firstURL.deletingLastPathComponent()
            
            // 创建压缩文件名
            let zipFileName = self.generateZipFileName(for: urls)
            let zipFileURL = destinationFolder.appendingPathComponent(zipFileName)
            
            // 使用 FinderSyncAuthorization 执行需要权限的操作
            FinderSyncAuthorization.shared.performWithFileAccess(for: destinationFolder) { [weak self] in
                guard let self = self else { throw NSError(domain: "ActionManager", code: 1, userInfo: nil) }
                
                NSLog("FinderSync: 开始压缩文件: \(urls)")
                
                // 创建临时目录
                let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
                try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
                
                // 复制文件到临时目录
                for url in urls {
                    let fileName = url.lastPathComponent
                    let destURL = tempDir.appendingPathComponent(fileName)
                    
                    try FileManager.default.copyItem(at: url, to: destURL)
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
            guard let self = self, let firstURL = urls.first else { return }
            
            // 根据下拉选项决定是否显示确认删除对话框
            var deleteOption = 0
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                deleteOption = sharedDefaults.integer(forKey: UserDefaultsKeys.deleteOption)
            }
            
            if deleteOption == 0 {
                // 在主App中删除文件
                FinderSync.ensureMainAppRunning(withCommand: .confirmDelete, urls: urls)
            } else {
                // 获取父目录
                let parentDirectory = firstURL.deletingLastPathComponent()
                
                // 在FinderSync中删除文件
                FinderSyncAuthorization.shared.performWithFileAccess(for: parentDirectory) {
                    NSLog("FinderSync: 开始删除文件: \(urls)")
                    
                    for url in urls {
                        let task = Process()
                        task.executableURL = URL(fileURLWithPath: "/bin/rm")
                        task.arguments = ["-rf", url.originalPath]
                        
                        let pipe = Pipe()
                        task.standardError = pipe
                        
                        try task.run()
                        task.waitUntilExit()
                        
                        if task.terminationStatus != 0 {
                            let data = pipe.fileHandleForReading.readDataToEndOfFile()
                            let error = String(data: data, encoding: .utf8) ?? "未知错误"
                            throw NSError(domain: "ActionManager", 
                                         code: Int(task.terminationStatus), 
                                         userInfo: [NSLocalizedDescriptionKey: error])
                        }
                    }
                    
                    return urls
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
           
            FinderSyncAuthorization.shared.performWithFileAccess(for: firstURL) {
                NSLog("FinderSync: 开始隐藏文件: \(urls)")
                
                for url in urls {
                    // 为每个文件获取权限
                    let accessGranted = FinderSyncAuthorization.shared.checkAndRestoreAccess(for: url)
                    
                    if accessGranted {
                        let process = Process()
                        process.executableURL = URL(fileURLWithPath: "/bin/bash")
                        let escapedPath = url.originalPath.escapedPath()
                        process.arguments = ["-c", "chflags hidden \(escapedPath)/*"]
                        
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
            //let parentDirectory = firstURL.deletingLastPathComponent()
            
            FinderSyncAuthorization.shared.performWithFileAccess(for: firstURL) {
                NSLog("FinderSync: 开始显示文件: \(urls)")
                
                for url in urls {
                    // 为每个文件获取权限
                    let accessGranted = FinderSyncAuthorization.shared.checkAndRestoreAccess(for: url)
                    
                    if accessGranted {
                        let process = Process()
                        process.executableURL = URL(fileURLWithPath: "/bin/bash")
                        let escapedPath = url.originalPath.escapedPath()
                        process.arguments = ["-c", "chflags nohidden \(escapedPath)/*"]
                        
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
        
        // 转换为JPG
        actionHandlers[.convertToJPG] = { [weak self] _, urls, _ in
            guard let picURL = urls.first else { return }
            
            // 获取源文件所在目录
            let parentDirectory = picURL.deletingLastPathComponent()
            
            // 使用 FinderSyncAuthorization 执行需要权限的操作
//            FinderSyncAuthorization.shared.performWithFileAccess(for: parentDirectory) {
              FinderSyncAuthorization.shared.performWithFileAccess(for: parentDirectory) {
                // 以下是原有的图像处理逻辑
                guard let image = NSImage(contentsOf: picURL) else {
                    NSLog("加载图片失败：\(picURL.originalPath)")
                    return
                }
                
                guard let tiffData = image.tiffRepresentation,
                      let bitmapImage = NSBitmapImageRep(data: tiffData),
                      let jpgData = bitmapImage.representation(using: .jpeg, properties: [.compressionFactor: 0.85]) else {
                    NSLog("转换为JPG失败：\(picURL.originalPath)")
                    return
                }
                
                let fileName = picURL.originalLastPathComponentWithoutExtension
                let jpgURL = parentDirectory.appendingPathComponent("\(fileName).jpg")
                
                do {
                    try jpgData.write(to: jpgURL)
                    NSLog("成功转换为JPG：\(jpgURL.originalPath)")
                    return
                } catch {
                    NSLog("保存JPG文件失败：\(error.localizedDescription)")
                    return
                }
            } completion: { result in
                switch result {
                case .success(let jpgURL):
                    if let jpgURL = jpgURL as? URL {
                        NSLog("FinderSync: 转换为JPG操作成功完成: \(jpgURL.path)")
                        // 选中新创建的JPG文件
                        //self?.selectItemsInFinder(urls: [jpgURL])
                    }
                case .failure(let error):
                    NSLog("FinderSync: 转换为JPG操作失败: \(error.localizedDescription)")
                    // 显示错误提示
//                    DispatchQueue.main.async {
//                        let alert = NSAlert()
//                        alert.messageText = "转换为JPG失败"
//                        alert.informativeText = error.localizedDescription
//                        alert.alertStyle = .warning
//                        alert.addButton(withTitle: "确定")
//                        alert.runModal()
//                    }
                }
            }
        }
        
        // 转换为PNG
        actionHandlers[.convertToPNG] = { [weak self] _, urls, _ in
            guard let picURL = urls.first else { return }
            
            // 获取源文件所在目录
            let parentDirectory = picURL.deletingLastPathComponent()
            
            // 使用 FinderSyncAuthorization 执行需要权限的操作
            FinderSyncAuthorization.shared.performWithFileAccess(for: parentDirectory) {
                // 以下是原有的图像处理逻辑
                guard let image = NSImage(contentsOf: picURL) else {
                    NSLog("加载图片失败：\(picURL.originalPath)")
                    return
                }
                
                guard let tiffData = image.tiffRepresentation,
                      let bitmapImage = NSBitmapImageRep(data: tiffData),
                      let pngData = bitmapImage.representation(using: .png, properties: [:]) else {
                    NSLog("转换为PNG失败：\(picURL.originalPath)")
                    return
                }
                
                let fileName = picURL.originalLastPathComponentWithoutExtension
                let pngURL = parentDirectory.appendingPathComponent("\(fileName).png")
                
                do {
                    try pngData.write(to: pngURL)
                    NSLog("成功转换为PNG：\(pngURL.originalPath)")
                    return
                } catch {
                    NSLog("保存PNG文件失败：\(error.localizedDescription)")
                    return
                }
            } completion: { result in
                switch result {
                case .success(let pngURL):
                    if let pngURL = pngURL as? URL {
                        NSLog("FinderSync: 转换为PNG操作成功完成: \(pngURL.path)")
                        // 选中新创建的PNG文件
                        //self?.selectItemsInFinder(urls: [pngURL])
                    }
                case .failure(let error):
                    NSLog("FinderSync: 转换为PNG操作失败: \(error.localizedDescription)")
                    // 显示错误提示
                    //DispatchQueue.main.async {
                    //    let alert = NSAlert()
                    //    alert.messageText = "转换为PNG失败"
                    //    alert.informativeText = error.localizedDescription
                    //    alert.alertStyle = .warning
                    //    alert.addButton(withTitle: "确定")
                    //    alert.runModal()
                    //}
                }
            }
        }
        
        // 转换为ICNS
        actionHandlers[.convertToICNS] = { [weak self] _, urls, _ in
            guard let sourceURL = urls.first,
                  sourceURL.originalPathExtension.lowercased() == "png" else { return }
            
            // 获取源文件所在目录
            let parentDirectory = sourceURL.deletingLastPathComponent()
            
            // 使用 FinderSyncAuthorization 执行需要权限的操作
            FinderSyncAuthorization.shared.performWithFileAccess(for: parentDirectory) {
                // 以下是原有的图像处理逻辑
                let iconsetName = sourceURL.originalLastPathComponentWithoutExtension + ".iconset"
                let iconsetURL = parentDirectory.appendingPathComponent(iconsetName)
                
                do {
                    // 创建.iconset文件夹
                    try FileManager.default.createDirectory(at: iconsetURL, withIntermediateDirectories: true, attributes: nil)
                    
                    // 读取源图片
                    guard let sourceImage = NSImage(contentsOf: sourceURL) else { 
                        NSLog("加载图片失败：\(sourceURL.originalPath)")
                        return 
                    }
                    
                    // 定义需要生成的图标尺寸 - 保持原有的命名和尺寸定义
                    let iconSizes: [(name: String, size: NSSize)] = [
                        ("icon_16x16", NSSize(width: 16, height: 16)),
                        ("icon_16x16@2x", NSSize(width: 32, height: 32)),
                        ("icon_32x32", NSSize(width: 32, height: 32)),
                        ("icon_32x32@2x", NSSize(width: 64, height: 64)),
                        ("icon_128x128", NSSize(width: 128, height: 128)),
                        ("icon_128x128@2x", NSSize(width: 256, height: 256)),
                        ("icon_256x256", NSSize(width: 256, height: 256)),
                        ("icon_256x256@2x", NSSize(width: 512, height: 512)),
                        ("icon_512x512", NSSize(width: 512, height: 512)),
                        ("icon_512x512@2x", NSSize(width: 1024, height: 1024))
                    ]
                    
                    // 生成各种尺寸的图标 - 使用原有的 resizeIcon 方法
                    for (name, size) in iconSizes {
                        let resizedImage = ContexMenuItems.resizeIcon(sourceImage, to: size)
                        if let pngData = resizedImage.tiffRepresentation,
                           let bitmapImage = NSBitmapImageRep(data: pngData),
                           let pngData = bitmapImage.representation(using: .png, properties: [:]) {
                            let iconURL = iconsetURL.appendingPathComponent(name + ".png")
                            try pngData.write(to: iconURL)
                        }
                    }
                    
                    // 转换.iconset为.icns
                    let icnsURL = sourceURL.deletingPathExtension().appendingPathExtension("icns")
                    let task = Process()
                    task.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
                    task.arguments = ["-c", "icns", iconsetURL.originalPath.escaped()]
                    
                    let pipe = Pipe()
                    task.standardError = pipe
                    
                    try task.run()
                    task.waitUntilExit()
                    
                    // 检查命令是否成功执行
                    if task.terminationStatus != 0 {
                        let data = pipe.fileHandleForReading.readDataToEndOfFile()
                        let error = String(data: data, encoding: .utf8) ?? "未知错误"
                        NSLog("转换为ICNS失败：\(error)")
                        return
                    }
                    
                    NSLog("成功转换为ICNS：\(icnsURL.originalPath)")
                    return
                } catch {
                    NSLog("转换为ICNS失败：\(error.localizedDescription)")
                    return
                }
            } completion: { result in
                switch result {
                case .success:
                    NSLog("FinderSync: 转换为ICNS操作成功完成")
                case .failure(let error):
                    NSLog("FinderSync: 转换为ICNS操作失败: \(error.localizedDescription)")
                }
            }
        }
        
        // 转换为iOS图标集
        actionHandlers[.convertToIOSIconSet] = { [weak self] _, urls, _ in
            guard let sourceURL = urls.first,
                   sourceURL.originalPathExtension.lowercased() == "png" else { return }
            
            // 获取源文件所在目录
            let parentDirectory = sourceURL.deletingLastPathComponent()
            
            // 使用 FinderSyncAuthorization 执行需要权限的操作
            FinderSyncAuthorization.shared.performWithFileAccess(for: parentDirectory) {
                // 以下是原有的图像处理逻辑
                let iconsetName = sourceURL.originalLastPathComponentWithoutExtension + ".iconset"
                let iconsetURL = parentDirectory.appendingPathComponent(iconsetName)
                
                do {
                    // 创建.iconset文件夹
                    try FileManager.default.createDirectory(at: iconsetURL, withIntermediateDirectories: true, attributes: nil)
                    
                    // 读取源图片
                    guard let sourceImage = NSImage(contentsOf: sourceURL) else {
                        NSLog("加载图片失败：\(sourceURL.originalPath)")
                        return
                    }
                    
                    // 定义需要生成的图标尺寸 - 保持原有的定义
                    /*
                     icon_100x100.png    icon_153x153.png    icon_196x196.png    icon_50x50.png        icon_72x72.png
                     icon_114x114.png    icon_160x160.png    icon_29x29.png        icon_55x55.png        icon_76x76.png
                     icon_120x120.png    icon_172x172.png    icon_40x40.png        icon_57x57.png        icon_80x80.png
                     icon_144x144.png    icon_180x180.png    icon_48x48.png        icon_58x58.png        icon_87x87.png
                     */
                    let iconSizes: [(name: String, size: NSSize)] = [
                        ("icon_29x29", NSSize(width: 29, height: 29)),
                        ("icon_40x40", NSSize(width: 40, height: 40)),
                        ("icon_48x48", NSSize(width: 48, height: 48)),
                        ("icon_50x50", NSSize(width: 50, height: 50)),
                        ("icon_55x55", NSSize(width: 55, height: 55)),
                        ("icon_57x57", NSSize(width: 57, height: 57)),
                        ("icon_58x58", NSSize(width: 58, height: 58)),
                        ("icon_72x72", NSSize(width: 72, height: 72)),
                        ("icon_76x76", NSSize(width: 76, height: 76)),
                        ("icon_80x80", NSSize(width: 80, height: 80)),
                        ("icon_87x87", NSSize(width: 87, height: 87)),
                        ("icon_100x100", NSSize(width: 100, height: 100)),
                        ("icon_114x114", NSSize(width: 114, height: 114)),
                        ("icon_120x120", NSSize(width: 120, height: 120)),
                        ("icon_144x144", NSSize(width: 144, height: 144)),
                        ("icon_153x153", NSSize(width: 153, height: 153)),
                        ("icon_160x160", NSSize(width: 160, height: 160)),
                        ("icon_172x172", NSSize(width: 172, height: 172)),
                        ("icon_180x180", NSSize(width: 180, height: 180)),
                        ("icon_196x196", NSSize(width: 196, height: 196))
                    ]
                    
                    // 生成各种尺寸的图标
                    for (name, size) in iconSizes {
                        let resizedImage = ContexMenuItems.resizeIcon(sourceImage, to: size)
                        if let pngData = resizedImage.tiffRepresentation,
                           let bitmapImage = NSBitmapImageRep(data: pngData),
                           let pngData = bitmapImage.representation(using: .png, properties: [:]) {
                            let iconURL = iconsetURL.appendingPathComponent(name + ".png")
                            try pngData.write(to: iconURL)
                        }
                    }
                    
                    NSLog("成功创建iOS图标集：\(iconsetURL.originalPath)")
                    return
                } catch {
                    NSLog("创建iOS图标集失败：\(error.localizedDescription)")
                    return
                }
            } completion: { result in
                switch result {
                case .success:
                    NSLog("FinderSync: 转换为iOS图标集操作成功完成")
                case .failure(let error):
                    NSLog("FinderSync: 转换为iOS图标集操作失败: \(error.localizedDescription)")
                }
            }
        }
        
        // 转换为Mac图标集
        actionHandlers[.convertToMacIconSet] = { [weak self] _, urls, _ in
            guard let sourceURL = urls.first,
                  sourceURL.originalPathExtension.lowercased() == "png" else { return }
            
            // 获取源文件所在目录
            let parentDirectory = sourceURL.deletingLastPathComponent()
            
            // 使用 FinderSyncAuthorization 执行需要权限的操作
            FinderSyncAuthorization.shared.performWithFileAccess(for: parentDirectory) {
                // 以下是原有的图像处理逻辑
                let iconsetName = sourceURL.originalLastPathComponentWithoutExtension + ".iconset"
                let iconsetURL = parentDirectory.appendingPathComponent(iconsetName)
                
                do {
                    // 创建.iconset文件夹
                    try FileManager.default.createDirectory(at: iconsetURL, withIntermediateDirectories: true, attributes: nil)
                    
                    // 读取源图片
                    guard let sourceImage = NSImage(contentsOf: sourceURL) else {
                        NSLog("加载图片失败：\(sourceURL.originalPath)")
                        return
                    }
                    
                    // 定义需要生成的图标尺寸
                    let iconSizes: [(name: String, size: NSSize)] = [
                        ("icon_16x16", NSSize(width: 16, height: 16)),
                        ("icon_16x16@2x", NSSize(width: 32, height: 32)),
                        ("icon_32x32", NSSize(width: 32, height: 32)),
                        ("icon_32x32@2x", NSSize(width: 64, height: 64)),
                        ("icon_128x128", NSSize(width: 128, height: 128)),
                        ("icon_128x128@2x", NSSize(width: 256, height: 256)),
                        ("icon_256x256", NSSize(width: 256, height: 256)),
                        ("icon_256x256@2x", NSSize(width: 512, height: 512)),
                        ("icon_512x512", NSSize(width: 512, height: 512)),
                        ("icon_512x512@2x", NSSize(width: 1024, height: 1024))
                    ]
                    
                    // 生成各种尺寸的图标
                    for (name, size) in iconSizes {
                        let resizedImage = ContexMenuItems.resizeIcon(sourceImage, to: size)
                        if let pngData = resizedImage.tiffRepresentation,
                           let bitmapImage = NSBitmapImageRep(data: pngData),
                           let pngData = bitmapImage.representation(using: .png, properties: [:]) {
                            let iconURL = iconsetURL.appendingPathComponent(name + ".png")
                            try pngData.write(to: iconURL)
                        }
                    }
                    
                    NSLog("成功创建Mac图标集：\(iconsetURL.originalPath)")
                    return
                } catch {
                    NSLog("创建Mac图标集失败：\(error.localizedDescription)")
                    return
                }
            } completion: { result in
                switch result {
                case .success:
                    NSLog("FinderSync: 转换为Mac图标集操作成功完成")
                case .failure(let error):
                    NSLog("FinderSync: 转换为Mac图标集操作失败: \(error.localizedDescription)")
                }
            }
        }
        
        // 转换为HEIC
        actionHandlers[.convertToHEIC] = { [weak self] _, urls, _ in
            guard let self = self else { return }
            
            // 按目录分组处理文件
            let filesByDirectory = Dictionary(grouping: urls) { url -> URL in
                return url.hasDirectoryPath ? url : url.deletingLastPathComponent()
            }
            
            // 为每个目录单独获取权限并处理其中的文件
            for (directory, filesInDirectory) in filesByDirectory {
                FinderSyncAuthorization.shared.performWithFileAccess(for: directory) {
                    NSLog("FinderSync: 开始处理目录中的文件: \(directory.path)")
                    
                    var convertedFiles: [URL] = []
                    
                    for picURL in filesInDirectory {
                        guard picURL.originalPathExtension.lowercased() != "heic" else {
                            NSLog("FinderSync: 跳过已经是HEIC格式的文件: \(picURL.originalPath)")
                            continue
                        }
                        
                        NSLog("FinderSync: 开始转换文件为HEIC: \(picURL.path)")
                        
                        // 加载图片
                        guard let image = NSImage(contentsOf: picURL),
                              let cgImage = self.convertToCGImage(image: image) else {
                            throw NSError(domain: "ActionManager", 
                                         code: 3, 
                                         userInfo: [NSLocalizedDescriptionKey: "无法加载图片: \(picURL.path)"])
                        }
                        
                        // 获取目标文件路径
                        let fileName = picURL.originalLastPathComponentWithoutExtension
                        let heicURL = directory.appendingPathComponent("\(fileName).heic")
                        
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
                        
                        NSLog("FinderSync: 转换完成: \(heicURL.path)")
                        convertedFiles.append(heicURL)
                    }
                    
                    return convertedFiles
                } completion: { result in
                    switch result {
                    case .success(let heicURLs):
                        NSLog("FinderSync: 转换为HEIC操作成功完成")
                        // 可以在这里添加成功后的操作，如选中新创建的HEIC文件
                        if !heicURLs.isEmpty {
                            self.selectItemsInFinder(urls: heicURLs)
                        }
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
