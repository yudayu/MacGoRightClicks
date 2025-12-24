import Cocoa
import UniformTypeIdentifiers
import OSLog

class ActionManager {
    static let shared = ActionManager()
    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.MacGo.RightClicks.FinderSyncExt", category: "ActionManager")
    
    private var cutFiles: [URL] = [] // 记录被剪切的文件
        
        // 添加一个方法来检查是否有剪切的文件
    public var hasCutFiles: Bool {
        return !cutFiles.isEmpty
    }
    
    private var actionHandlers: [MenuItemActionType: (URL, [URL], MenuItemProtocol?) -> Void] = [:]
    
    private init() {
        setupActionHandlers()
    }
    
    private func setupActionHandlers() {
        //创建快捷方式
        actionHandlers[.sendToDesktop] = { [weak self] _, urls, _ in
            Self.logger.error("🧩 📤 sendToDesktop 开始，文件数量: \(urls.count)")
            for (index, url) in urls.enumerated() {
                Self.logger.error("🧩 📄 文件 \(index + 1): \(url.path)")
            }
            
            let fileManager = FileManager.default
            
            #if STANDALONE
            guard let realDesktopURL = fileManager.urls(for: .desktopDirectory, in: .userDomainMask).first else {
                NSLog("无法获取桌面路径")
                return
            }
            #else
            
            // 使用 getpwuid 获取真实的用户主目录
            guard let pw = getpwuid(getuid()) else {
                NSLog("❌ 无法获取用户信息")
                return
            }
            
            let homeDir = String(cString: pw.pointee.pw_dir)
            let realDesktopURL = URL(fileURLWithPath: homeDir).appendingPathComponent("Desktop")
            
            guard FileManager.default.fileExists(atPath: realDesktopURL.path) else {
                NSLog("❌ 无法访问桌面路径: \(realDesktopURL.path)")
                return
            }
            
            NSLog("✅ 使用真实桌面路径: \(realDesktopURL.path)")
            NSLog("👤 用户: \(String(cString: pw.pointee.pw_name))")
            NSLog("🏠 主目录: \(homeDir)")
            #endif
            
            Self.logger.error("🧩 🖥 桌面路径: \(realDesktopURL.path)")
            
            // 按源目录分组文件
            let filesBySourceDirectory = Dictionary(grouping: urls) { url -> URL in
                return url.deletingLastPathComponent()
            }
            
            Self.logger.error("🧩 开始创建快捷方式，源文件分布在 \(filesBySourceDirectory.count) 个目录中")
            for (sourceDir, files) in filesBySourceDirectory {
                Self.logger.error("🧩 📂 源目录: \(sourceDir.path), 文件数量: \(files.count)")
            }
            
            // 为每个源目录单独处理，使用 withSecureAccess 自动处理权限申请
            for (sourceDirectory, filesInDirectory) in filesBySourceDirectory {
                Self.logger.error("🧩 处理源目录: \(sourceDirectory.path)，文件数量: \(filesInDirectory.count)")
                
                // 如果源目录和桌面目录相同，只需要获取一次权限
                if sourceDirectory.path == realDesktopURL.path {
                    Self.logger.error("🧩 源目录和桌面目录相同，只需获取一次权限")
                    FinderSyncAuthorization.shared.withSecureAccess(for: realDesktopURL) {
                        guard let strongSelf = self else {
                            throw NSError(domain: "com.macgo.rightclicks", code: -1, userInfo: [NSLocalizedDescriptionKey: "ActionManager 已被释放"])
                        }
                        return try strongSelf.createSymbolicLinks(filesInDirectory: filesInDirectory, targetDirectory: realDesktopURL, fileManager: fileManager)
                    } completion: { result in
                        guard let strongSelf = self else { return }
                        strongSelf.handleCreateSymbolicLinksResult(result: result)
                    }
                } else {
                    // 源目录和桌面目录不同，需要分别获取权限
                    // 先获取桌面目录权限（会自动触发权限申请）
                    FinderSyncAuthorization.shared.withSecureAccess(for: realDesktopURL) {
                        Self.logger.error("🧩 ✅ 已获取桌面目录权限")
                        
                        guard let strongSelf = self else {
                            throw NSError(domain: "com.macgo.rightclicks", code: -1, userInfo: [NSLocalizedDescriptionKey: "ActionManager 已被释放"])
                        }
                        
                        // 在桌面目录权限内，获取源目录权限并创建快捷方式
                        // 使用信号量同步等待内层异步操作完成
                        let semaphore = DispatchSemaphore(value: 0)
                        var result: Result<[URL], Error>!
                        
                        FinderSyncAuthorization.shared.withSecureAccess(for: sourceDirectory) {
                            Self.logger.error("🧩 ✅ 已获取源目录权限: \(sourceDirectory.path)")
                            do {
                                let links = try strongSelf.createSymbolicLinks(filesInDirectory: filesInDirectory, targetDirectory: realDesktopURL, fileManager: fileManager)
                                return links
                        } catch {
                                throw error
                            }
                        } completion: { innerResult in
                            result = innerResult
                            semaphore.signal()
                        }
                        
                        // 等待内层操作完成（最多等待30秒）
                        if semaphore.wait(timeout: .now() + 30) == .timedOut {
                            Self.logger.error("🧩 ❌ 等待源目录权限超时")
                            throw NSError(domain: "com.macgo.rightclicks", code: -1, userInfo: [NSLocalizedDescriptionKey: "获取源目录权限超时"])
                        }
                        
                        // 根据结果抛出错误或返回成功
                        switch result! {
                        case .success(let links):
                            return links
                        case .failure(let error):
                            throw error
                        }
            } completion: { result in
                        guard let strongSelf = self else { return }
                        strongSelf.handleCreateSymbolicLinksResult(result: result)
                    }
                }
            }
        }
        
        //
        
        // 创建新文件夹
        actionHandlers[.createFolder] = { [weak self] _, urls, _ in
            guard let self = self, let sourceURL = urls.first else { return }
            
            // 获取源文件所在的目录（如果是目录，则直接使用该目录）
            let parentDirectory = sourceURL.deletingLastPathComponent()
            
            // 使用 FinderSyncAuthorization 执行需要权限的操作
            FinderSyncAuthorization.shared.withSecureAccess(for: parentDirectory) {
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
        
        actionHandlers[.cut] = { [weak self] _, urls, _ in
            guard let self = self else { return }
            
            Self.logger.error("🧩 开始剪切操作，文件数量: \(urls.count)")
            
            var cutOption = 0
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                cutOption = sharedDefaults.integer(forKey: UserDefaultsKeys.cutOption)
            }
            
            Self.logger.error("🧩 剪切选项: \(cutOption == 0 ? "隐藏文件" : "不隐藏文件")")
            
            // 如果有之前剪切的文件，现在恢复它们的可见性
            if !self.cutFiles.isEmpty {
                Self.logger.error("🧩 恢复之前剪切文件的可见性，数量: \(self.cutFiles.count)")
                self.showFiles(self.cutFiles)
            }
            
            // 记录新的剪切文件
            self.cutFiles = urls
            Self.logger.error("🧩 已记录剪切文件: \(urls.map { $0.path }.joined(separator: ", "))")
            
            // 如果需要隐藏文件，则隐藏它们
            if cutOption == 0 {
                Self.logger.error("🧩 开始隐藏文件")
                self.hideFiles(urls)
            }
            
            Self.logger.error("🧩 ✅ 剪切操作完成，已将 \(urls.count) 个文件添加到剪切板")
        }

        actionHandlers[.paste] = { [weak self] _, urls, _ in
            guard let self = self else { return }
            guard let targetDirectory = urls.first else {
                Self.logger.error("🧩 ❌ 粘贴操作失败：目标目录为空")
                return
            }
            
            Self.logger.error("🧩 📋 开始粘贴操作，目标目录: \(targetDirectory.path)")
            Self.logger.error("🧩 📋 目标目录（完整）: \(targetDirectory.absoluteString)")
            
            // 确保有被剪切的文件
            guard !self.cutFiles.isEmpty else {
                Self.logger.error("🧩 ❌ 没有要粘贴的文件")
                return
            }
            
            Self.logger.error("🧩 准备粘贴 \(self.cutFiles.count) 个文件")
            for (index, fileURL) in self.cutFiles.enumerated() {
                Self.logger.error("🧩 📄 待粘贴文件 \(index + 1): \(fileURL.path)")
            }
            
            // 按目录分组源文件，为每个目录单独获取权限
            let filesBySourceDirectory = Dictionary(grouping: self.cutFiles) { url -> URL in
                return url.deletingLastPathComponent()
            }
            
            Self.logger.error("🧩 源文件分布在 \(filesBySourceDirectory.count) 个目录中")
            for (sourceDir, files) in filesBySourceDirectory {
                Self.logger.error("🧩 📂 源目录: \(sourceDir.path), 文件数量: \(files.count)")
            }
            
            // 先获取目标目录的权限
            FinderSyncAuthorization.shared.withSecureAccess(for: targetDirectory) {
            let fileManager = FileManager.default
            var movedFiles: [URL] = [] // 记录成功移动的文件
                var errors: [Error] = []
                
                // 为每个源目录获取权限并移动文件
                for (sourceDirectory, filesInDirectory) in filesBySourceDirectory {
                    Self.logger.error("🧩 处理源目录: \(sourceDirectory.path)，文件数量: \(filesInDirectory.count)")
                    
                    // 如果源目录和目标目录相同，已经获取了权限
                    if sourceDirectory.path == targetDirectory.path {
                        Self.logger.error("🧩 源目录和目标目录相同，已获取权限")
                    } else {
                        // 获取源目录的权限
                        guard FinderSyncAuthorization.shared.checkAndRestoreAccess(for: sourceDirectory) else {
                            Self.logger.error("🧩 ❌ 无法获取源目录权限: \(sourceDirectory.path)")
                            for sourceURL in filesInDirectory {
                                errors.append(NSError(domain: "ActionManager", code: 1, userInfo: [NSLocalizedDescriptionKey: "无法获取源目录权限: \(sourceDirectory.path)"]))
                            }
                            continue
                        }
                        Self.logger.error("🧩 ✅ 已获取源目录权限: \(sourceDirectory.path)")
                    }
                    
                    // 移动该目录下的所有文件
                    for sourceURL in filesInDirectory {
                        Self.logger.error("🧩 📄 处理文件，源路径: \(sourceURL.path)")
                        Self.logger.error("🧩 📄 源路径（完整）: \(sourceURL.absoluteString)")
                        
                let fileName = sourceURL.originalLastPathComponent
                let destinationURL = targetDirectory.appendingPathComponent(fileName)
                Self.logger.error("🧩 🎯 目标路径: \(destinationURL.path)")
                
                // 检查目标位置是否已存在同名文件
                var finalDestinationURL = destinationURL
                var counter = 1
                while fileManager.fileExists(atPath: finalDestinationURL.originalPath) {
                    let fileNameWithoutExt = sourceURL.originalLastPathComponentWithoutExtension
                    let fileExt = sourceURL.originalPathExtension
                    let newName = "\(fileNameWithoutExt) (\(counter))\(fileExt.isEmpty ? "" : ".\(fileExt)")"
                    finalDestinationURL = targetDirectory.appendingPathComponent(newName)
                    Self.logger.error("🧩 🔄 目标文件已存在，使用新名称: \(finalDestinationURL.path)")
                    counter += 1
                }
                
                Self.logger.error("🧩 🎯 最终目标路径: \(finalDestinationURL.path)")
                
                do {
                    // 检查源文件是否存在
                    Self.logger.error("🧩 🔍 检查源文件是否存在: \(sourceURL.originalPath)")
                    guard fileManager.fileExists(atPath: sourceURL.originalPath) else {
                                Self.logger.error("🧩 ❌ 源文件不存在：\(sourceURL.originalPath)")
                        continue
                    }
                    
                    // 检查目标目录是否有写入权限
                    guard fileManager.isWritableFile(atPath: targetDirectory.originalPath) else {
                                Self.logger.error("🧩 ❌ 目标目录没有写入权限：\(targetDirectory.originalPath)")
                        continue
                    }
                    
                            Self.logger.error("🧩 移动文件: \(sourceURL.path) -> \(finalDestinationURL.path)")
                    try fileManager.moveItem(at: sourceURL, to: finalDestinationURL)
                    movedFiles.append(finalDestinationURL)
                            Self.logger.error("🧩 ✅ 成功移动文件到：\(finalDestinationURL.originalPath)")
                } catch {
                            Self.logger.error("🧩 ❌ 移动文件失败：\(error.localizedDescription)")
                            errors.append(error)
                        }
                    }
                    
                    // 释放源目录权限（如果与目标目录不同）
                    if sourceDirectory.path != targetDirectory.path {
                        FinderSyncAuthorization.shared.stopAccessing(for: sourceDirectory)
                }
            }
            
            // 确保移动后的文件可见
            if !movedFiles.isEmpty {
                    Self.logger.error("🧩 确保移动后的文件可见，数量: \(movedFiles.count)")
                self.showFiles(movedFiles)
            }
            
            // 清空剪切文件记录
            self.cutFiles.removeAll()
                
                if !errors.isEmpty && movedFiles.isEmpty {
                    // 如果所有操作都失败，抛出第一个错误
                    throw errors.first!
                }
                
                Self.logger.error("🧩 ✅ 粘贴操作完成，成功移动 \(movedFiles.count) 个文件")
                return movedFiles
            } completion: { result in
                switch result {
                case .success:
                    Self.logger.error("🧩 ✅ 粘贴操作成功完成")
                case .failure(let error):
                    Self.logger.error("🧩 ❌ 粘贴操作失败: \(error.localizedDescription)")
                }
            }
        }
        
        // 压缩为ZIP
        actionHandlers[.compressToZip] = { [weak self] _, urls, _ in
            guard let self = self, let firstURL = urls.first else { return }
            
            Self.logger.error("🧩 开始压缩操作，文件数量: \(urls.count)")
            
            // 获取目标文件夹（始终使用父文件夹）
            let destinationFolder = firstURL.deletingLastPathComponent()
            
            // 创建压缩文件名
            let zipFileName = self.generateZipFileName(for: urls)
            let zipFileURL = destinationFolder.appendingPathComponent(zipFileName)
            
            Self.logger.error("🧩 目标目录: \(destinationFolder.path)")
            Self.logger.error("🧩 压缩文件名: \(zipFileName)")
            
            // 按目录分组源文件
            let filesByDirectory = Dictionary(grouping: urls) { url -> URL in
                return url.deletingLastPathComponent()
            }
            
            Self.logger.error("🧩 源文件分布在 \(filesByDirectory.count) 个目录中")
            
            // 使用 FinderSyncAuthorization 执行需要权限的操作
            FinderSyncAuthorization.shared.withSecureAccess(for: destinationFolder) {
                Self.logger.error("🧩 已获取目标目录权限，开始压缩文件")
                
                // 创建临时目录
                let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
                try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
                Self.logger.error("🧩 创建临时目录: \(tempDir.path)")
                
                // 为每个源目录获取权限并复制文件
                for (sourceDirectory, filesInDirectory) in filesByDirectory {
                    Self.logger.error("🧩 处理源目录: \(sourceDirectory.path)，文件数量: \(filesInDirectory.count)")
                    
                    // 如果源目录和目标目录不同，需要获取源目录权限
                    if sourceDirectory.path != destinationFolder.path {
                        guard FinderSyncAuthorization.shared.checkAndRestoreAccess(for: sourceDirectory) else {
                            Self.logger.error("🧩 ❌ 无法获取源目录权限: \(sourceDirectory.path)")
                            throw NSError(domain: "ActionManager", code: 1, userInfo: [NSLocalizedDescriptionKey: "无法获取源目录权限: \(sourceDirectory.path)"])
                        }
                        Self.logger.error("🧩 ✅ 已获取源目录权限: \(sourceDirectory.path)")
                    }
                    
                    // 复制该目录下的所有文件到临时目录
                    for url in filesInDirectory {
                    let fileName = url.lastPathComponent
                    let destURL = tempDir.appendingPathComponent(fileName)
                    
                        Self.logger.error("🧩 复制文件: \(url.path) -> \(destURL.path)")
                    try FileManager.default.copyItem(at: url, to: destURL)
                }
                    
                    // 释放源目录权限（如果与目标目录不同）
                    if sourceDirectory.path != destinationFolder.path {
                        FinderSyncAuthorization.shared.stopAccessing(for: sourceDirectory)
                    }
                }
                
                Self.logger.error("🧩 所有文件已复制到临时目录，开始压缩")
                
                // 执行压缩
                try self.compressFolder(tempDir, to: zipFileURL)
                
                Self.logger.error("🧩 压缩完成，清理临时目录")
                
                // 清理临时目录
                try FileManager.default.removeItem(at: tempDir)
                
                Self.logger.error("🧩 ✅ 压缩完成: \(zipFileURL.path)")
                return zipFileURL
            } completion: { result in
                switch result {
                case .success(let zipURL):
                    Self.logger.error("🧩 ✅ 压缩操作成功完成: \(zipURL.path)")
                    // 可以在这里添加成功后的操作，如选中新创建的 zip 文件
                    self.selectItemsInFinder(urls: [zipURL])
                case .failure(let error):
                    Self.logger.error("🧩 ❌ 压缩操作失败: \(error.localizedDescription)")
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
        
        actionHandlers[.airdrop] = { _, urls, _ in
            // 统一通过 ensureMainAppRunning 处理，内部会根据环境选择处理方式
            SharedMenuBuilder.ensureMainAppRunning(withCommand: .airDrop, urls: urls)
        }
        
        //解压文件
        actionHandlers[.extract] = { [weak self] _, urls, _ in
            guard let archiveURL = urls.first else { return }
            
            // 获取文件扩展名，确认是压缩文件
            let fileExtension = archiveURL.originalPathExtension.lowercased()
            
            // 目前只支持 zip 格式
            guard fileExtension == "zip" else {
                NSLog("不支持的压缩文件格式：\(fileExtension)")
                return
            }
            
            // 获取目标解压目录（与压缩文件相同目录）
            let parentDirectory = archiveURL.deletingLastPathComponent()
            let archiveName = archiveURL.originalLastPathComponentWithoutExtension
            let extractDirectory = parentDirectory.appendingPathComponent(archiveName)
            
            // 使用 FinderSyncAuthorization 执行需要权限的操作
            FinderSyncAuthorization.shared.withSecureAccess(for: parentDirectory) {
                // 创建解压目标目录
                let fileManager = FileManager.default
                var finalExtractDirectory = extractDirectory
                var counter = 1
                
                // 如果目标目录已存在，添加数字后缀
                while fileManager.fileExists(atPath: finalExtractDirectory.originalPath) {
                    finalExtractDirectory = parentDirectory.appendingPathComponent("\(archiveName) (\(counter))")
                    counter += 1
                }
                
                // 使用 ditto 命令解压文件
                let task = Process()
                task.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
                task.arguments = [
                    "-x",           // 解压
                    "-k",          // 处理 PKZip 格式
                    archiveURL.originalPath,  // 源文件
                    finalExtractDirectory.originalPath  // 目标目录
                ]
                
                let pipe = Pipe()
                task.standardError = pipe
                
                do {
                    try task.run()
                    task.waitUntilExit()
                    
                    if task.terminationStatus == 0 {
                        NSLog("成功解压文件到：\(finalExtractDirectory.originalPath)")
                        return finalExtractDirectory
                    } else {
                        let data = pipe.fileHandleForReading.readDataToEndOfFile()
                        if let error = String(data: data, encoding: .utf8) {
                            NSLog("解压失败：\(error)")
                            throw NSError(domain: "ExtractError", code: 1, userInfo: [NSLocalizedDescriptionKey: "解压失败：\(error)"])
                        }
                        throw NSError(domain: "ExtractError", code: 1, userInfo: [NSLocalizedDescriptionKey: "解压失败：未知错误"])
                    }
                } catch {
                    NSLog("解压操作失败：\(error.localizedDescription)")
                    throw error
                }
            } completion: { result in
                switch result {
                case .success(let extractedURL):
                    if let url = extractedURL as? URL {
                        NSLog("FinderSync: 解压操作成功完成: \(url.path)")
                        // 可以在这里添加成功后的操作，如选中解压后的文件夹
                        // self?.selectItemsInFinder(urls: [url])
                    }
                case .failure(let error):
                    NSLog("FinderSync: 解压操作失败: \(error.localizedDescription)")
                    // 显示错误提示
                    // DispatchQueue.main.async {
                    //     let alert = NSAlert()
                    //     alert.messageText = "解压失败"
                    //     alert.informativeText = error.localizedDescription
                    //     alert.alertStyle = .warning
                    //     alert.addButton(withTitle: "确定")
                    //     alert.runModal()
                    // }
                }
            }
        }
        
        //添加到快捷访问
        actionHandlers[.addToQuickAccess] = { [weak self] _, urls, _ in
            guard let self = self else { return }
            guard let url = urls.first else { return }
            
            //判断 url 是一个目录
            let quickAccessItem = QuickAccessItem(path: url.originalPath)
            var items = ContexMenuItems.loadQuickAccessItems()
            items.append(quickAccessItem)
            ContexMenuItems.saveQuickAccessItems(items)
        }
        
        // 删除文件
        actionHandlers[.delete] = { [weak self] _, urls, menuItem in
            guard let self = self, let firstURL = urls.first else { return }
            
            // 根据MenuItem的dropdownSelectedIndex决定是否显示确认删除对话框
            // dropdownSelectedIndex: 0 = "需要再次确认", 1 = "不需要再次确认"
            var needsConfirmation = true // 默认为需要确认
            
            if let menuItem = menuItem as? MenuItem {
                // 从MenuItem获取设置
                needsConfirmation = (menuItem.dropdownSelectedIndex ?? 0) == 0
            } else {
                // 如果没有MenuItem信息，从UserDefaults获取（向后兼容）
                if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                    let deleteOption = sharedDefaults.integer(forKey: UserDefaultsKeys.deleteOption)
                    needsConfirmation = (deleteOption == 0)
                }
            }
            
            if needsConfirmation {
                // 在主App中删除文件（会显示确认对话框）
                SharedMenuBuilder.ensureMainAppRunning(withCommand: .confirmDelete, urls: urls)
            } else {
                // 获取父目录
                let parentDirectory = firstURL.deletingLastPathComponent()
                
                // 在FinderSync中删除文件
                FinderSyncAuthorization.shared.withSecureAccess(for: parentDirectory) {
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
                        NSLog("FinderSync: 删除操作失败: ")
                        //NSLog("FinderSync: 删除操作失败: \(error.localizedDescription)")
                        // 显示错误提示
//                        DispatchQueue.main.async {
//                            let alert = NSAlert()
//                            alert.messageText = "删除失败"
//                            alert.informativeText = error.localizedDescription
//                            alert.alertStyle = .warning
//                            alert.addButton(withTitle: "确定")
//                            alert.runModal()
//                        }
                    }
                }
            }
        }
        
        // 隐藏文件
        actionHandlers[.hideFiles] = { [weak self] _, urls, _ in
            guard let self = self else { return }
            
            guard let firstURL = urls.first else { return }
           
            FinderSyncAuthorization.shared.withSecureAccess(for: firstURL) {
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
        
        //授予写权限
        actionHandlers[.showHiddenFiles] = { [weak self] _, urls, _ in
        }
        
        // 显示文件
        actionHandlers[.showHiddenFiles] = { [weak self] _, urls, _ in
            guard let self = self else { return }
            
            guard let firstURL = urls.first else { return }
            //let parentDirectory = firstURL.deletingLastPathComponent()
            
            FinderSyncAuthorization.shared.withSecureAccess(for: firstURL) {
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
    
        //打开终端
        actionHandlers[.openTerminal] = { target, urls, _ in
            // 方法1：使用 NSWorkspace 打开 Terminal.app
            let terminalURL = URL(fileURLWithPath: "/System/Applications/Utilities/Terminal.app")
            if FileManager.default.fileExists(atPath: terminalURL.path) {
                let success = NSWorkspace.shared.open(terminalURL)
                if success {
                    return
                }
            }
            
            // 方法2：使用简单的 AppleScript 只激活 Terminal（不执行任何命令）
            let script = """
            tell application "Terminal"
                activate
            end tell
            """
            
            if let appleScript = NSAppleScript(source: script) {
                var error: NSDictionary?
                appleScript.executeAndReturnError(&error)
            }
        }
        
        // 转换为JPG
        actionHandlers[.convertToJPG] = { [weak self] _, urls, _ in
            guard let picURL = urls.first else { return }
            
            // 获取源文件所在目录
            let parentDirectory = picURL.deletingLastPathComponent()
            
            // 使用 FinderSyncAuthorization 执行需要权限的操作
//            FinderSyncAuthorization.shared.performWithFileAccess(for: parentDirectory) {
              FinderSyncAuthorization.shared.withSecureAccess(for: parentDirectory) {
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
            FinderSyncAuthorization.shared.withSecureAccess(for: parentDirectory) {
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
            FinderSyncAuthorization.shared.withSecureAccess(for: parentDirectory) {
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
            FinderSyncAuthorization.shared.withSecureAccess(for: parentDirectory) {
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
            FinderSyncAuthorization.shared.withSecureAccess(for: parentDirectory) {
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
                FinderSyncAuthorization.shared.withSecureAccess(for: directory) {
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
        
        actionHandlers[.screenshot2clipboard] = { target, urls, _ in
            let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.MacGo.RightClicks.FinderSyncExt", category: "Screenshot")
            let logMessage = "✂️ 开始执行截图到剪贴板操作"
            logger.error("\(logMessage)")
            NSLog("%@", logMessage)
            
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            
            // 设置截图参数
            // -c: 将截图保存到剪贴板
            // -i: 交互式截图
            task.arguments = ["-c", "-i"]
            let argsMessage = "✂️ 截图参数: -c -i (保存到剪贴板，交互式)"
            logger.error("\(argsMessage)")
            NSLog("%@", argsMessage)
            
            do {
                let startMessage = "✂️ 开始执行 screencapture 命令"
                logger.error("\(startMessage)")
                NSLog("%@", startMessage)
                try task.run()
                let successMessage = "✂️ ✅ 截图命令已启动"
                logger.error("\(successMessage)")
                NSLog("%@", successMessage)
            } catch let error as NSError {
                let errorMessage = "✂️ ❌ 执行截屏命令失败: \(error.localizedDescription)"
                logger.error("\(errorMessage)")
                NSLog("%@", errorMessage)
            }
        }
        
        actionHandlers[.screenshot2desktop] = { target, urls, _ in
            let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.MacGo.RightClicks.FinderSyncExt", category: "Screenshot")
            let startMessage = "✂️ 开始执行截图保存到桌面操作"
            logger.error("\(startMessage)")
            NSLog("%@", startMessage)
            
            // 目标文件夹路径
            var saveDirectory = "/Desktop/"
            if let pw = getpwuid(getuid()) {
                let homeDir = String(cString: pw.pointee.pw_dir)
                saveDirectory = homeDir + saveDirectory
                let pathMessage = "✂️ 桌面路径: \(saveDirectory)"
                logger.error("\(pathMessage)")
                NSLog("%@", pathMessage)
            } else {
                let errorMessage = "✂️ ❌ 无法获取用户主目录"
                logger.error("\(errorMessage)")
                NSLog("%@", errorMessage)
                print("无法获取用户主目录")
                return
            }
            
            let desktopURL = URL(fileURLWithPath: saveDirectory)
            
            // 使用 FinderSyncAuthorization 确保目录存在（screencapture 命令本身有系统权限，不需要权限作用域）
            let permissionMessage = "✂️ 开始获取桌面访问权限"
            logger.error("\(permissionMessage)")
            NSLog("%@", permissionMessage)
            FinderSyncAuthorization.shared.withSecureAccess(for: desktopURL) {
                // 确保目标文件夹存在
                let fileManager = FileManager.default
                if !fileManager.fileExists(atPath: saveDirectory) {
                    let createMessage = "✂️ 桌面目录不存在，正在创建"
                    logger.error("\(createMessage)")
                    NSLog("%@", createMessage)
                    try fileManager.createDirectory(atPath: saveDirectory, withIntermediateDirectories: true, attributes: nil)
                    let successMessage = "✂️ ✅ 桌面目录创建成功"
                    logger.error("\(successMessage)")
                    NSLog("%@", successMessage)
                } else {
                    let existsMessage = "✂️ 桌面目录已存在"
                    logger.error("\(existsMessage)")
                    NSLog("%@", existsMessage)
                }
                return true
            } completion: { _ in
                let completeMessage = "✂️ 权限获取完成，开始执行截图命令"
                logger.error("\(completeMessage)")
                NSLog("%@", completeMessage)
                
                // 在权限作用域外执行 screencapture 命令（screencapture 有系统权限）
                let dateFormatter = DateFormatter()
                dateFormatter.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
                let dateString = dateFormatter.string(from: Date())
                
                // 构造完整的文件路径
                let fileName = "Screenshot \(dateString).png"
                let savePath = (saveDirectory as NSString).appendingPathComponent(fileName)
                let savePathMessage = "✂️ 保存路径: \(savePath)"
                logger.error("\(savePathMessage)")
                NSLog("%@", savePathMessage)
                
                // 执行截图命令
                let task = Process()
                task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
                task.arguments = ["-i", "-t", "png", savePath]  // 交互式截图，直接保存到指定路径
                let argsMessage = "✂️ 截图参数: -i -t png \(savePath)"
                logger.error("\(argsMessage)")
                NSLog("%@", argsMessage)
                
                do {
                    let runMessage = "✂️ 开始执行 screencapture 命令"
                    logger.error("\(runMessage)")
                    NSLog("%@", runMessage)
                    try task.run()
                    task.waitUntilExit()
                    if task.terminationStatus == 0 {
                        let successMessage = "✂️ ✅ 截图保存到桌面成功: \(savePath)"
                        logger.error("\(successMessage)")
                        NSLog("%@", successMessage)
                    } else {
                        let failMessage = "✂️ ❌ 截图保存到桌面失败，退出状态: \(task.terminationStatus)"
                        logger.error("\(failMessage)")
                        NSLog("%@", failMessage)
                    }
                } catch {
                    let errorMessage = "✂️ ❌ 执行截图命令失败: \(error.localizedDescription)"
                    logger.error("\(errorMessage)")
                    NSLog("%@", errorMessage)
                }
            }
        }
        
        actionHandlers[.screenshot2folder] = { target, urls, _ in
            let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.MacGo.RightClicks.FinderSyncExt", category: "Screenshot")
            let startMessage = "✂️ 开始执行截图保存到预设路径操作"
            logger.error("\(startMessage)")
            NSLog("%@", startMessage)
            
            // 默认目录为 target.originalPath
            var saveDirectory = target.originalPath
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                saveDirectory = sharedDefaults.string(forKey: UserDefaultsKeys.screencapturePath) ?? target.originalPath
            }
            let dirMessage = "✂️ 保存目录: \(saveDirectory)"
            logger.error("\(dirMessage)")
            NSLog("%@", dirMessage)

            let saveDirectoryURL = URL(fileURLWithPath: saveDirectory)
            let fileManager = FileManager.default
            let shouldShowPreview = saveDirectory.isEmpty || !fileManager.fileExists(atPath: saveDirectory)
            let previewMessage = "✂️ 是否需要预览模式: \(shouldShowPreview ? "是" : "否")"
            logger.error("\(previewMessage)")
            NSLog("%@", previewMessage)

            if shouldShowPreview {
                // 进入 macOS 预览模式（不指定路径）
                let previewModeMessage = "✂️ 进入预览模式（不指定路径）"
                logger.error("\(previewModeMessage)")
                NSLog("%@", previewModeMessage)
                let task = Process()
                task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
                task.arguments = ["-i", "-t", "png"]
                let argsMessage = "✂️ 截图参数: -i -t png (预览模式)"
                logger.error("\(argsMessage)")
                NSLog("%@", argsMessage)
                do {
                    let runMessage = "✂️ 开始执行 screencapture 命令"
                    logger.error("\(runMessage)")
                    NSLog("%@", runMessage)
                    try task.run()
                    let successMessage = "✂️ ✅ 截图命令已启动（预览模式）"
                    logger.error("\(successMessage)")
                    NSLog("%@", successMessage)
                } catch let error as NSError {
                    let errorMessage = "✂️ ❌ 执行截屏命令失败: \(error.localizedDescription)"
                    logger.error("\(errorMessage)")
                    NSLog("%@", errorMessage)
                }
            } else {
                // 使用 FinderSyncAuthorization 确保目录存在（screencapture 命令本身有系统权限，不需要权限作用域）
                let permissionMessage = "✂️ 开始获取目录访问权限: \(saveDirectory)"
                logger.error("\(permissionMessage)")
                NSLog("%@", permissionMessage)
                FinderSyncAuthorization.shared.withSecureAccess(for: saveDirectoryURL) {
                    // 确保目标文件夹存在
                    if !fileManager.fileExists(atPath: saveDirectory) {
                        let createMessage = "✂️ 目录不存在，正在创建: \(saveDirectory)"
                        logger.error("\(createMessage)")
                        NSLog("%@", createMessage)
                        try fileManager.createDirectory(atPath: saveDirectory, withIntermediateDirectories: true, attributes: nil)
                        let successMessage = "✂️ ✅ 目录创建成功"
                        logger.error("\(successMessage)")
                        NSLog("%@", successMessage)
                    } else {
                        let existsMessage = "✂️ 目录已存在"
                        logger.error("\(existsMessage)")
                        NSLog("%@", existsMessage)
                    }
                    return true
                } completion: { _ in
                    let completeMessage = "✂️ 权限获取完成，开始执行截图命令"
                    logger.error("\(completeMessage)")
                    NSLog("%@", completeMessage)
                    
                    // 在权限作用域外执行 screencapture 命令（screencapture 有系统权限）
                    let dateFormatter = DateFormatter()
                    dateFormatter.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
                    let dateString = dateFormatter.string(from: Date())

                    // 构造完整的文件路径
                    let fileName = "Screenshot \(dateString).png"
                    let savePath = (saveDirectory as NSString).appendingPathComponent(fileName)
                    let savePathMessage = "✂️ 保存路径: \(savePath)"
                    logger.error("\(savePathMessage)")
                    NSLog("%@", savePathMessage)

                    // 执行截图命令
                    let task = Process()
                    task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
                    task.arguments = ["-i", "-t", "png", savePath]  // 交互式截图，直接保存到指定路径
                    let argsMessage = "✂️ 截图参数: -i -t png \(savePath)"
                    logger.error("\(argsMessage)")
                    NSLog("%@", argsMessage)

                    do {
                        let runMessage = "✂️ 开始执行 screencapture 命令"
                        logger.error("\(runMessage)")
                        NSLog("%@", runMessage)
                        try task.run()
                        task.waitUntilExit()
                        if task.terminationStatus == 0 {
                            let successMessage = "✂️ ✅ 截图保存到预设路径成功: \(savePath)"
                            logger.error("\(successMessage)")
                            NSLog("%@", successMessage)
                        } else {
                            let failMessage = "✂️ ❌ 截图保存到预设路径失败，退出状态: \(task.terminationStatus)"
                            logger.error("\(failMessage)")
                            NSLog("%@", failMessage)
                        }
                    } catch {
                        let errorMessage = "✂️ ❌ 执行截图命令失败: \(error.localizedDescription)"
                        logger.error("\(errorMessage)")
                        NSLog("%@", errorMessage)
                    }
                }
            }
        }
        
        actionHandlers[.screenshotSaveAs] = { target, urls, _ in
            let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.MacGo.RightClicks.FinderSyncExt", category: "Screenshot")
            let startMessage = "✂️ 开始执行截图另存为操作"
            logger.error("\(startMessage)")
            NSLog("%@", startMessage)
            // 截图到临时文件，然后通知主app显示保存面板
            self.screenshotToTempAndNotifyMainApp()
        }
        actionHandlers[.video2folder] = { target, urls, _ in
            // 统一通过 ensureMainAppRunning 处理，内部会根据环境选择处理方式
            SharedMenuBuilder.ensureMainAppRunning(withCommand: .video2folder, urls: [target])
        }
        
        // File Info 处理 - 根据子菜单项确定具体的哈希类型
        actionHandlers[.fileInfo] = { _, urls, menuItem in
            if let subMenuItem = menuItem as? SubMenuItem {
                // 根据 SubMenuItem 的 tag 来确定哈希类型
                switch subMenuItem.tag {
                case 0: // MD5
                    SharedMenuBuilder.ensureMainAppRunning(withCommand: .MD5, urls: urls)
                case 1: // SHA1
                    SharedMenuBuilder.ensureMainAppRunning(withCommand: .SHA1, urls: urls)
                case 2: // SHA256
                    SharedMenuBuilder.ensureMainAppRunning(withCommand: .SHA256, urls: urls)
                case 3: // SHA512
                    SharedMenuBuilder.ensureMainAppRunning(withCommand: .SHA512, urls: urls)
                default:
                    break
                }
            }
        }
        
        // 哈希计算处理 - 统一处理，FinderSync 和主应用都通过这里
        actionHandlers[.md5Hash] = { _, urls, _ in
            print("🦜 ActionManager 处理 MD5 哈希，文件: \(urls.map { $0.path })")
            guard let fileURL = urls.first else { return }
            SharedMenuBuilder.ensureMainAppRunning(withCommand: .MD5, urls: urls)
        }
        
        actionHandlers[.sha1Hash] = { _, urls, _ in
            print("🦜 ActionManager 处理 SHA1 哈希，文件: \(urls.map { $0.path })")
            guard let fileURL = urls.first else { return }
            SharedMenuBuilder.ensureMainAppRunning(withCommand: .SHA1, urls: urls)
        }
        
        actionHandlers[.sha256Hash] = { _, urls, _ in
            print("🦜 ActionManager 处理 SHA256 哈希，文件: \(urls.map { $0.path })")
            guard let fileURL = urls.first else { return }
            SharedMenuBuilder.ensureMainAppRunning(withCommand: .SHA256, urls: urls)
        }
        
        actionHandlers[.sha512Hash] = { _, urls, _ in
            print("🦜 ActionManager 处理 SHA512 哈希，文件: \(urls.map { $0.path })")
            guard let fileURL = urls.first else { return }
            SharedMenuBuilder.ensureMainAppRunning(withCommand: .SHA512, urls: urls)
        }
        
        // 执行脚本
        actionHandlers[.executeScript] = { [weak self] target, urls, menuItem in
            self?.executeScript(target: target, selectedURLs: urls, menuItem: menuItem)
        }
        
    }
    
    // 提取创建符号链接的逻辑到单独方法
    private func createSymbolicLinks(filesInDirectory: [URL], targetDirectory: URL, fileManager: FileManager) throws -> [URL] {
        var createdLinks: [URL] = []
        var errors: [Error] = []
        
        for url in filesInDirectory {
            do {
                let destinationURL = targetDirectory.appendingPathComponent(url.originalLastPathComponent)
                
                // 如果目标位置已存在同名文件，生成新的文件名
                var finalDestinationURL = destinationURL
                var counter = 1
                while fileManager.fileExists(atPath: finalDestinationURL.originalPath) {
                    let newName = "\(url.originalLastPathComponentWithoutExtension) (\(counter))\(url.originalPathExtension.isEmpty ? "" : ".\(url.originalPathExtension)")"
                    finalDestinationURL = targetDirectory.appendingPathComponent(newName)
                    counter += 1
                }
                
                Self.logger.error("🧩 创建快捷方式: \(url.path) -> \(finalDestinationURL.path)")
                
                // 直接使用 FileManager 创建符号链接
                try fileManager.createSymbolicLink(at: finalDestinationURL, withDestinationURL: url)
                Self.logger.error("🧩 ✅ 成功创建快捷方式：\(finalDestinationURL.originalPath)")
                createdLinks.append(finalDestinationURL)
                
            } catch {
                Self.logger.error("🧩 ❌ 使用 FileManager 创建快捷方式失败，尝试使用命令行方式: \(error.localizedDescription)")
                
                do {
                    let destinationURL = targetDirectory.appendingPathComponent(url.originalLastPathComponent)
                    
                    // 如果目标位置已存在同名文件，生成新的文件名
                    var finalDestinationURL = destinationURL
                    var counter = 1
                    while fileManager.fileExists(atPath: finalDestinationURL.originalPath) {
                        let newName = "\(url.originalLastPathComponentWithoutExtension) (\(counter))\(url.originalPathExtension.isEmpty ? "" : ".\(url.originalPathExtension)")"
                        finalDestinationURL = targetDirectory.appendingPathComponent(newName)
                        counter += 1
                    }
                    
                    // 尝试使用命令行方式创建符号链接
                    let task = Process()
                    task.executableURL = URL(fileURLWithPath: "/bin/ln")
                    task.arguments = ["-s", url.originalPath.escapedPath(), finalDestinationURL.originalPath.escapedPath()]
                    
                    let pipe = Pipe()
                    task.standardError = pipe
                    
                    try task.run()
                    task.waitUntilExit()
                    
                    if task.terminationStatus == 0 {
                        Self.logger.error("🧩 ✅ 成功创建快捷方式（使用命令行）：\(finalDestinationURL.originalPath)")
                        createdLinks.append(finalDestinationURL)
                    } else {
                        let data = pipe.fileHandleForReading.readDataToEndOfFile()
                        let errorMessage = String(data: data, encoding: .utf8) ?? "未知错误"
                        let error = NSError(domain: "com.macgo.rightclicks",
                                          code: Int(task.terminationStatus),
                                          userInfo: [NSLocalizedDescriptionKey: errorMessage])
                        errors.append(error)
                        Self.logger.error("🧩 ❌ 命令行创建快捷方式失败：\(errorMessage)")
                    }
                } catch {
                    errors.append(error)
                    Self.logger.error("🧩 ❌ 创建快捷方式失败：\(error.localizedDescription)")
                }
            }
        }
        
        // 如果有错误但也有成功创建的链接，返回成功创建的链接
        if !errors.isEmpty {
            if createdLinks.isEmpty {
                // 如果没有成功创建任何链接，抛出第一个错误
                throw errors.first!
            } else {
                // 如果有部分链接创建成功，记录警告但返回成功创建的链接
                Self.logger.error("🧩 ⚠️ 部分快捷方式创建失败，共 \(errors.count) 个错误")
            }
        }
        
        return createdLinks
    }
    
    // 处理创建符号链接的结果
    private func handleCreateSymbolicLinksResult(result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            if !urls.isEmpty {
                Self.logger.error("🧩 ✅ 创建快捷方式操作成功完成，共创建 \(urls.count) 个快捷方式")
                // 可以在这里添加成功后的操作，如选中创建的快捷方式
                // self?.selectItemsInFinder(urls: urls)
            }
        case .failure(let error):
            Self.logger.error("🧩 ❌ 创建快捷方式操作失败: \(error.localizedDescription)")
        }
    }
    
    func handle(actionType: MenuItemActionType, target:URL, urls: [URL], menuItem: MenuItemProtocol?) {
        handleInFinderSync(actionType: actionType, target: target, urls: urls, menuItem: menuItem)
    }
    
    /// 在 FinderSync 环境中处理菜单动作
    private func handleInFinderSync(actionType: MenuItemActionType, target: URL, urls: [URL], menuItem: MenuItemProtocol?) {
        switch actionType {
        case .fileInfo:
            // File Info 主菜单项，不做任何处理
            break
        case .airdrop:
            SharedMenuBuilder.ensureMainAppRunning(withCommand: .airDrop, urls: urls)
        case .delete:
            // 使用actionHandlers来处理删除，这样可以正确检查MenuItem的dropdownSelectedIndex
            if let handler = actionHandlers[.delete] {
                handler(target, urls, menuItem)
            }
        case .duplicateFileCleanup:
            SharedMenuBuilder.ensureMainAppRunning(withCommand: .duplicateFileCleanup, urls: urls)
        case .duplicateFileCleanupAll:
            SharedMenuBuilder.ensureMainAppRunning(withCommand: .duplicateFileCleanupAll, urls: urls)
        case .duplicateFileCleanupImages:
            SharedMenuBuilder.ensureMainAppRunning(withCommand: .duplicateFileCleanupImages, urls: urls)
        case .duplicateFileCleanupVideos:
            SharedMenuBuilder.ensureMainAppRunning(withCommand: .duplicateFileCleanupVideos, urls: urls)
        case .duplicateFileCleanupDocuments:
            SharedMenuBuilder.ensureMainAppRunning(withCommand: .duplicateFileCleanupDocuments, urls: urls)
        case .duplicateFileCleanupArchives:
            SharedMenuBuilder.ensureMainAppRunning(withCommand: .duplicateFileCleanupArchives, urls: urls)
        case .video2folder:
            SharedMenuBuilder.ensureMainAppRunning(withCommand: .video2folder, urls: [target])
        default:
            // 其他动作（包括 hash 相关）使用 actionHandlers
            if let handler = actionHandlers[actionType] {
                handler(target, urls, menuItem)
            }
        }
    }
    
    /// 在主应用环境中处理菜单动作
    private func handleInMainApp(actionType: MenuItemActionType, target: URL, urls: [URL], menuItem: MenuItemProtocol?) {
        if let handler = actionHandlers[actionType] {
            handler(target, urls, menuItem)
        }
    }
    
    // MARK: - 脚本执行
    
    /// 执行脚本
    private func executeScript(target: URL, selectedURLs: [URL], menuItem: MenuItemProtocol?) {
        logInfo("🚀 开始执行脚本")
        logInfo("📁 目标路径: \(target.path)")
        logInfo("📄 选中文件数量: \(selectedURLs.count)")
        
        // 获取脚本ID（从menuItem的tag中获取）
        guard let scriptId = menuItem?.tag,
              scriptId >= 0 else {
            logError("❌❌😂 无效的脚本ID - menuItem?.tag = \(menuItem?.tag ?? -1)")
            return
        }
        
        logInfo("🆔 脚本ID: \(scriptId)")
        
        // 加载脚本列表
        let scriptItems = ContexMenuItems.loadExecuteScriptItems()
        logInfo("📋 加载到的脚本数量: \(scriptItems.count)")
        
        // 详细调试脚本列表
        for (index, item) in scriptItems.enumerated() {
            logInfo("📄 脚本[\(index)]: \(item.name) - 启用: \(item.isEnabled) - ID: \(item.id)")
            logInfo("📁 脚本路径: \(item.scriptPath)")
            logInfo("📦 沙盒路径: \(item.sandboxScriptPath)")
            
            // 检查脚本文件是否存在
            let fileManager = FileManager.default
            let scriptPath = item.sandboxScriptPath
            let scriptURL = URL(fileURLWithPath: scriptPath)
            
            if fileManager.fileExists(atPath: scriptPath) {
                logInfo("✅ 脚本文件存在: \(scriptPath)")
                
                // 获取文件大小
                do {
                    let attributes = try fileManager.attributesOfItem(atPath: scriptPath)
                    let fileSize = attributes[.size] as? Int64 ?? 0
                    logInfo("📊 文件大小: \(fileSize) 字节")
                } catch {
                    logError("❌ 获取文件大小失败: \(error.localizedDescription)")
                }
                
                // 检查文件是否可执行
                let isExecutable = fileManager.isExecutableFile(atPath: scriptPath)
                logInfo("🔧 文件可执行: \(isExecutable)")
                
                // 尝试读取文件内容（前100个字符）
                do {
                    let content = try String(contentsOf: scriptURL, encoding: .utf8)
                    let preview = String(content.prefix(100))
                    logInfo("📝 文件内容预览: \(preview)")
                } catch {
                    logError("❌ 读取文件内容失败: \(error.localizedDescription)")
                }
                
                // 检查App Group目录权限
                if let appGroupURL = fileManager.containerURL(forSecurityApplicationGroupIdentifier: "group.32PM2B225A.MacGo.RightMenu") {
                    logInfo("📁 App Group目录: \(appGroupURL.path)")
                    let scriptsDir = appGroupURL.appendingPathComponent("Scripts")
                    logInfo("📁 Scripts目录: \(scriptsDir.path)")
                    logInfo("📁 Scripts目录存在: \(fileManager.fileExists(atPath: scriptsDir.path))")
                    logInfo("📁 Scripts目录可读: \(fileManager.isReadableFile(atPath: scriptsDir.path))")
                    logInfo("📁 Scripts目录可写: \(fileManager.isWritableFile(atPath: scriptsDir.path))")
                } else {
                    logError("❌ 无法获取App Group目录")
                }
                
            } else {
                logError("❌ 脚本文件不存在: \(scriptPath)")
                
                // 检查父目录是否存在
                let parentDir = scriptURL.deletingLastPathComponent()
                logInfo("📁 父目录: \(parentDir.path)")
                logInfo("📁 父目录存在: \(fileManager.fileExists(atPath: parentDir.path))")
            }
        }
        
        guard scriptId < scriptItems.count else {
            logError("❌ 脚本ID超出范围: \(scriptId), 总脚本数: \(scriptItems.count)")
            return
        }
        
        let scriptItem = scriptItems[scriptId]
        logInfo("📋 脚本名称: \(scriptItem.name)")
        logInfo("🔧 脚本类型: \(scriptItem.scriptType.displayName)")
        logInfo("📄 脚本路径: \(scriptItem.sandboxScriptPath)")
        
        // 检查脚本是否启用
        guard scriptItem.isEnabled else {
            logWarning("⚠️ 脚本已禁用: \(scriptItem.name)")
            return
        }
        
        logInfo("🔐 开始获取安全访问权限")
        
        // 使用安全访问执行脚本（最小改动：异步执行，扩展内不弹窗）
        FinderSyncAuthorization.shared.withSecureAccess(for: target) {
            logInfo("✅ 已获取安全访问权限，开始执行脚本（后台异步）")
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try ScriptManager.shared.executeScript(scriptItem, targetURL: target, selectedURLs: selectedURLs) { stdout, stderr in
                        if !stdout.isEmpty { logInfo("📤 脚本标准输出: \(stdout)") }
                        if !stderr.isEmpty { logWarning("📥 脚本错误输出: \(stderr)") }
                    }
                    logInfo("✅ 脚本执行成功: \(scriptItem.name)")
                } catch {
                    logError("❌ 脚本执行失败: \(scriptItem.name) - \(error.localizedDescription)")
                }
            }
            return true
        } completion: { result in
            switch result {
            case .success:
                logInfo("✅ 脚本执行完成: \(scriptItem.name)")
            case .failure(let error):
                logError("❌ 脚本执行失败: \(scriptItem.name) - \(error.localizedDescription)")
            }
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
    
    private func hideFiles(_ urls: [URL]) {
        Self.logger.error("🧩 开始隐藏文件，数量: \(urls.count)")
        for url in urls {
            Self.logger.error("🧩 隐藏文件: \(url.path)")
            // 获取文件所在目录
            let parentDirectory = url.deletingLastPathComponent()
            
            // 使用 FinderSyncAuthorization 执行需要权限的操作
            FinderSyncAuthorization.shared.withSecureAccess(for: parentDirectory) {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/bin/bash")
                let escapedPath = url.originalPath.escapedPath()
                process.arguments = ["-c", "chflags hidden \(escapedPath)"]
                
                let pipe = Pipe()
                process.standardError = pipe
                
                do {
                    try process.run()
                    process.waitUntilExit()
                    
                    if process.terminationStatus == 0 {
                        Self.logger.error("🧩 ✅ 成功隐藏文件：\(url.originalPath)")
                        return true
                    } else {
                        let data = pipe.fileHandleForReading.readDataToEndOfFile()
                        let errorMessage = String(data: data, encoding: .utf8) ?? "未知错误"
                        Self.logger.error("🧩 ❌ 隐藏文件失败：\(url.originalPath)，错误：\(errorMessage)")
                        throw NSError(domain: "HideFileError", code: Int(process.terminationStatus), 
                                     userInfo: [NSLocalizedDescriptionKey: "隐藏文件失败：\(errorMessage)"])
                    }
                } catch {
                    Self.logger.error("🧩 ❌ 执行隐藏命令失败: \(error.localizedDescription)")
                    throw error
                }
            } completion: { result in
                switch result {
                case .success:
                    Self.logger.error("🧩 ✅ FinderSync: 隐藏文件操作成功完成")
                case .failure(let error):
                    Self.logger.error("🧩 ❌ FinderSync: 隐藏文件操作失败: \(error.localizedDescription)")
                }
            }
        }
    }
    
    private func showFiles(_ urls: [URL]) {
        Self.logger.error("🧩 开始显示文件，数量: \(urls.count)")
        for url in urls {
            Self.logger.error("🧩 显示文件: \(url.path)")
            // 获取文件所在目录
            let parentDirectory = url.deletingLastPathComponent()
            
            // 使用 FinderSyncAuthorization 执行需要权限的操作
            FinderSyncAuthorization.shared.withSecureAccess(for: parentDirectory) {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/bin/bash")
                let escapedPath = url.originalPath.escapedPath()
                process.arguments = ["-c", "chflags nohidden \(escapedPath)"]
                
                let pipe = Pipe()
                process.standardError = pipe
                
                do {
                    try process.run()
                    process.waitUntilExit()
                    
                    if process.terminationStatus == 0 {
                        Self.logger.error("🧩 ✅ 成功显示文件：\(url.originalPath)")
                        return true
                    } else {
                        let data = pipe.fileHandleForReading.readDataToEndOfFile()
                        let errorMessage = String(data: data, encoding: .utf8) ?? "未知错误"
                        Self.logger.error("🧩 ❌ 显示文件失败：\(url.originalPath)，错误：\(errorMessage)")
                        throw NSError(domain: "ShowFileError", code: Int(process.terminationStatus), 
                                     userInfo: [NSLocalizedDescriptionKey: "显示文件失败：\(errorMessage)"])
                    }
                } catch {
                    Self.logger.error("🧩 ❌ 执行显示命令失败: \(error.localizedDescription)")
                    throw error
                }
            } completion: { result in
                switch result {
                case .success:
                    Self.logger.error("🧩 ✅ FinderSync: 显示文件操作成功完成")
                case .failure(let error):
                    Self.logger.error("🧩 ❌ FinderSync: 显示文件操作失败: \(error.localizedDescription)")
                }
            }
        }
    }
    
    // MARK: - 截图保存到指定位置
    private func screenshotToTempAndNotifyMainApp() {
        let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.MacGo.RightClicks.FinderSyncExt", category: "Screenshot")
        let startMessage = "✂️ 开始执行截图保存为操作（保存到临时文件）"
        logger.error("\(startMessage)")
        NSLog("%@", startMessage)
        
        // 创建临时文件路径
        let tempDir = FileManager.default.temporaryDirectory
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        let fileName = "Screenshot_\(dateFormatter.string(from: Date())).png"
        let tempFilePath = tempDir.appendingPathComponent(fileName)
        let tempPathMessage = "✂️ 临时文件路径: \(tempFilePath.path)"
        logger.error("\(tempPathMessage)")
        NSLog("%@", tempPathMessage)
        
        // 执行截图到临时文件
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        task.arguments = ["-i", "-t", "png", tempFilePath.path]
        let argsMessage = "✂️ 截图参数: -i -t png \(tempFilePath.path)"
        logger.error("\(argsMessage)")
        NSLog("%@", argsMessage)
        
        do {
            let runMessage = "✂️ 开始执行 screencapture 命令"
            logger.error("\(runMessage)")
            NSLog("%@", runMessage)
            try task.run()
            task.waitUntilExit()
            let statusMessage = "✂️ 截图命令执行完成，退出状态: \(task.terminationStatus)"
            logger.error("\(statusMessage)")
            NSLog("%@", statusMessage)
            
            // 检查截图是否成功
            if task.terminationStatus == 0 && FileManager.default.fileExists(atPath: tempFilePath.path) {
                let successMessage = "✂️ ✅ 截图保存到临时文件成功，通知主应用显示保存面板"
                logger.error("\(successMessage)")
                NSLog("%@", successMessage)
                // 通知主app显示保存面板
                SharedMenuBuilder.ensureMainAppRunning(withCommand: .screenshotSaveAs, urls: [tempFilePath])
            } else {
                let failMessage = "✂️ ❌ 截图失败，退出状态: \(task.terminationStatus)，文件存在: \(FileManager.default.fileExists(atPath: tempFilePath.path))"
                logger.error("\(failMessage)")
                NSLog("%@", failMessage)
            }
        } catch {
            let errorMessage = "✂️ ❌ 执行截图命令失败: \(error.localizedDescription)"
            logger.error("\(errorMessage)")
            NSLog("%@", errorMessage)
        }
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
