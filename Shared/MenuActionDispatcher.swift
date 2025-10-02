//
//  MenuActionDispatcher.swift
//  Shared
//
//  抽取的菜单动作分发器：主应用与 FinderSync 共用
//

import Cocoa
import FinderSync

public final class MenuActionDispatcher: NSObject, MenuActionHandler {
    public static let shared = MenuActionDispatcher()
    private override init() { }

    // MARK: - 通用主菜单动作
    public func handleMenuAction(actionType: MenuItemActionType, target: URL, urls: [URL], menuItem: MenuItemProtocol?) {
        ActionManager.shared.handle(actionType: actionType, target: target, urls: urls, menuItem: menuItem)
    }

    // MARK: - 快速启动
    public func handleQuickLaunchAction(item: QuickLaunchItem) {
        let appURL = URL(fileURLWithPath: item.path)
        do { try NSWorkspace.shared.open(appURL) } catch { print("Failed to open app: \(error)") }
    }

    // MARK: - 快速访问
    public func handleQuickAccessAction(item: QuickAccessItem) {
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
            if let url = URL(string: item.path) { NSWorkspace.shared.open(url) }
        }
    }

    // MARK: - 复制到
    public func handleCopyToAction(item: CopyAndMoveItem, urls: [URL]) {
        let destPath: String = Self.absolutePath(forTildePath: item.path)
        let destinationURL = URL(fileURLWithPath: destPath)
        FinderSyncAuthorization.shared.withSecureAccess(for: destinationURL) {
            let fm = FileManager.default
            var isDirectory: ObjCBool = false
            if !fm.fileExists(atPath: destPath, isDirectory: &isDirectory) || !isDirectory.boolValue {
                throw NSError(domain: "MenuActionDispatcher", code: 404, userInfo: [NSLocalizedDescriptionKey: "目标路径不存在或不是目录"])
            }
            var copied: [URL] = []
            var errors: [Error] = []
            for src in urls {
                let toURL = destinationURL.appendingPathComponent(src.lastPathComponent)
                do { try fm.copyItem(at: src, to: toURL); copied.append(toURL) } catch { errors.append(error) }
            }
            if !errors.isEmpty && copied.isEmpty { throw errors.first! }
            return copied
        } completion: { _ in }
    }

    // MARK: - 移动到
    public func handleMoveToAction(item: CopyAndMoveItem, urls: [URL]) {
        let destPath: String = Self.absolutePath(forTildePath: item.path)
        let destinationURL = URL(fileURLWithPath: destPath)
        FinderSyncAuthorization.shared.withSecureAccess(for: destinationURL) {
            let fm = FileManager.default
            var isDirectory: ObjCBool = false
            if !fm.fileExists(atPath: destPath, isDirectory: &isDirectory) || !isDirectory.boolValue {
                throw NSError(domain: "MenuActionDispatcher", code: 404, userInfo: [NSLocalizedDescriptionKey: "目标路径不存在或不是目录"])
            }
            var moved: [URL] = []
            var errors: [Error] = []
            for src in urls {
                let toURL = destinationURL.appendingPathComponent(src.lastPathComponent)
                do { try fm.moveItem(at: src, to: toURL); moved.append(toURL) } catch { errors.append(error) }
            }
            if !errors.isEmpty && moved.isEmpty { throw errors.first! }
            return moved
        } completion: { _ in }
    }

    // MARK: - 新建文件
    public func handleNewFileAction(item: NewFileItem, targetURL: URL) {
        FinderSyncAuthorization.shared.withSecureAccess(for: targetURL) {
            var templateFile = "EmptyTemplate"
            var ext = "txt"
            switch item.fileType {
            case .TXT: ext = "txt"
            case .RTF: ext = "rtf"
            case .Word: templateFile = "Office"; ext = "docx"
            case .Excel: templateFile = "Office"; ext = "xlsx"
            case .PPT: templateFile = "Office"; ext = "pptx"
            case .WPS_Word: templateFile = "WPS"; ext = "docx"
            case .WPS_Excel: templateFile = "WPS"; ext = "xlsx"
            case .WPS_PPT: templateFile = "WPS"; ext = "pptx"
            case .Pages: ext = "pages"
            case .Numbers: ext = "numbers"
            case .Keynote: ext = "key"
            case .AI: ext = "ai"
            case .PSD: ext = "psd"
            case .XML: ext = "xml"
            case .Custom: ext = "txt"
            default: break
            }
            guard let templateURL = Bundle.main.url(forResource: templateFile, withExtension: ext) else {
                throw NSError(domain: "MenuActionDispatcher", code: 404, userInfo: [NSLocalizedDescriptionKey: "未找到模板文件"])
            }
            let fm = FileManager.default
            var targetFileURL = targetURL.appendingPathComponent("未命名.\(ext)")
            if fm.fileExists(atPath: targetFileURL.path) {
                let base = "未命名"
                var n = 1
                while true {
                    let tryURL = targetURL.appendingPathComponent("\(base) (\(n)).\(ext)")
                    if !fm.fileExists(atPath: tryURL.path) { targetFileURL = tryURL; break }
                    n += 1
                }
            }
            try fm.copyItem(at: templateURL, to: targetFileURL)
            return targetFileURL
        } completion: { result in
            if case let .success(fileURLAny) = result, let fileURL = fileURLAny as? URL {
                if let shared = UserDefaults(suiteName: UserDefaultsKeys.appGroup), shared.bool(forKey: UserDefaultsKeys.newFileAutoOpenEnable) {
                    NSWorkspace.shared.open(fileURL)
                }
            }
        }
    }

    // MARK: - 录屏/截屏
    public func handleScreenCaptureAction(item: ScreenCaptureItem, targetURL: URL?) {
        switch item.actionType {
        case .screenRecording:
            let appURL = URL(fileURLWithPath: "/System/Applications/Utilities/Screenshot.app")
            if FileManager.default.fileExists(atPath: appURL.path) { NSWorkspace.shared.open(appURL) }
        case .screenshot:
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            if item.storagePath.isEmpty {
                task.arguments = ["-c", "-i"]
                try? task.run()
            } else {
                var savePath = item.storagePath
                if savePath.hasPrefix("~/"), let pw = getpwuid(getuid()) {
                    let homeDir = String(cString: pw.pointee.pw_dir)
                    let relative = String(savePath.dropFirst(2))
                    savePath = (homeDir as NSString).appendingPathComponent(relative)
                }
                let fm = FileManager.default
                let dir = (savePath as NSString).deletingLastPathComponent
                if !fm.fileExists(atPath: dir) { try? fm.createDirectory(atPath: dir, withIntermediateDirectories: true) }
                let df = DateFormatter(); df.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
                let fileName = "Screenshot \(df.string(from: Date())).png"
                let fullPath = (savePath as NSString).appendingPathComponent(fileName)
                task.arguments = ["-i", "-t", "png", fullPath]
                try? task.run()
            }
        }
    }

    // MARK: - 重复文件清理（占位）
    public func handleDuplicateFileCleanupAction(item: DuplicateFileCleanupItem, urls: [URL]) {
        // 留空：由主应用实现具体清理界面/流程
    }

    // MARK: - 自定义图标
    public func handleCustomIconAction(item: CustomIconItem, folderURL: URL) {
        let iconImage: NSImage? = NSImage(named: item.icon) ?? NSImage(contentsOfFile: item.icon)
        guard let image = iconImage else { return }
        FinderSyncAuthorization.shared.withSecureAccess(for: folderURL) {
            try NSWorkspace.shared.setIcon(image, forFile: folderURL.path, options: [])
            return true
        } completion: { _ in }
    }

    // MARK: - 打开方式
    public func handleOpenWithAction(item: OpenWithItem, folderURL: URL) {
        let runOpenCommand: () -> Void = {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
            var args: [String] = []
            var targetPath = folderURL.path
            if item.bundleIdentifier == "com.apple.dt.Xcode" {
                if let candidate = self.findXcodeEntry(in: folderURL) { targetPath = candidate }
                args = ["-a", "Xcode", targetPath]
            } else if !item.bundleIdentifier.isEmpty {
                args = ["-b", item.bundleIdentifier, targetPath]
            } else if !item.name.isEmpty {
                args = ["-a", item.name, targetPath]
            } else {
                args = [targetPath]
            }
            process.arguments = args
            try? process.run(); process.waitUntilExit()
        }
        FinderSyncAuthorization.shared.withSecureAccess(for: folderURL) { runOpenCommand(); return true } completion: { _ in }
    }

    // MARK: - 执行脚本
    public func handleExecuteScriptAction(scriptIndex: Int, targetURL: URL, urls: [URL]) {
        let scriptItems = ContexMenuItems.loadExecuteScriptItems()
        guard scriptIndex >= 0 && scriptIndex < scriptItems.count else { return }
        let tempMenuItem = SubMenuItem(icon: nil, title: "", actionType: .executeScript, isEnabled: true, comment: "", tag: scriptIndex)
        ActionManager.shared.handle(actionType: .executeScript, target: targetURL, urls: urls, menuItem: tempMenuItem as MenuItemProtocol)
    }

    // MARK: - Helpers
    private static func absolutePath(forTildePath path: String) -> String {
        if path.hasPrefix("~/"), let pw = getpwuid(getuid()) {
            let homeDir = String(cString: pw.pointee.pw_dir)
            let relative = String(path.dropFirst(2))
            return (homeDir as NSString).appendingPathComponent(relative)
        }
        return path
    }

    private func findXcodeEntry(in folderURL: URL) -> String? {
        let fm = FileManager.default
        if let contents = try? fm.contentsOfDirectory(atPath: folderURL.path) {
            if let ws = contents.first(where: { $0.hasSuffix(".xcworkspace") }) { return folderURL.appendingPathComponent(ws).path }
            if let pj = contents.first(where: { $0.hasSuffix(".xcodeproj") }) { return folderURL.appendingPathComponent(pj).path }
            if contents.contains("Package.swift") { return folderURL.path }
        }
        return nil
    }
    
    // MARK: - @IBAction 方法（从 FinderSync 迁移）
    
    @IBAction func sampleAction(_ sender: AnyObject?) {
        guard let menuItem = sender as? NSMenuItem,
              let target = FIFinderSyncController.default().targetedURL(),
              let items = FIFinderSyncController.default().selectedItemURLs() else {
            return
        }
        
        //appEnable 表示app是否可用。如果试用期已过未激活，则 appEnable = false
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           sharedDefaults.bool(forKey: UserDefaultsKeys.appEnable) == false {
            FinderSync.ensureMainAppRunning(withCommand:.showTrialExpiredPanel , urls: items)
            return
        }
        
        // 找到对应的 MenuItem
        if let actionType = MenuItemActionType(rawValue: menuItem.tag),
           let menuItemData = menuItems.first(where: { $0.actionType.rawValue == menuItem.tag }){
            
            // 使用统一的动作分发器
            handleMenuAction(actionType: actionType, target: target, urls: items, menuItem: menuItemData)
        }
    }
    
    @IBAction func executeScript(_ sender: AnyObject?) {
        guard let menuItem = sender as? NSMenuItem,
              let targetURL = FIFinderSyncController.default().targetedURL(),
              let selectedURLs = FIFinderSyncController.default().selectedItemURLs() else {
            logError("❌ executeScript: 无法获取必要参数")
            return
        }
        
        logInfo("🔍 executeScript: menuItem.tag = \(menuItem.tag)")
        logInfo("🔍 executeScript: menuItem.title = \(menuItem.title)")
        logInfo("🔍 executeScript: menuItem类型 = \(type(of: menuItem))")
        logInfo("🔍 executeScript: menuItem.action = \(String(describing: menuItem.action))")
        
        // 使用统一的动作分发器
        handleExecuteScriptAction(scriptIndex: menuItem.tag, targetURL: targetURL, urls: selectedURLs)
    }
    
    @IBAction func openWithApp(_ sender: AnyObject?) {
        guard let menuItem = sender as? NSMenuItem,
              let items = FIFinderSyncController.default().selectedItemURLs(),
              items.count == 1 else {
            return
        }
        let folderURL = items[0]
        guard folderURL.isDirectory else { return }
        let index = menuItem.tag
        guard index >= 0 && index < currentOpenWithMenuItems.count else { return }
        let app = currentOpenWithMenuItems[index]
        
        // 使用统一的动作分发器
        handleOpenWithAction(item: app, folderURL: folderURL)
    }
    
    @IBAction func fileInfo(_ sender: AnyObject?) {
        guard let menuItem = sender as? NSMenuItem,
              let target = FIFinderSyncController.default().targetedURL(),
              let items = FIFinderSyncController.default().selectedItemURLs() else {
            return
        }
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           sharedDefaults.bool(forKey: UserDefaultsKeys.appEnable) == false {
            FinderSync.ensureMainAppRunning(withCommand:.showTrialExpiredPanel , urls: items)
            return
        }
        
        if menuItem.tag == MenuItemActionType.md5Hash.rawValue {
            FinderSync.ensureMainAppRunning(withCommand:.MD5 , urls: items)
            return
        }
        if menuItem.tag == MenuItemActionType.sha1Hash.rawValue {
            FinderSync.ensureMainAppRunning(withCommand:.SHA1 , urls: items)
            return
        }
        if menuItem.tag == MenuItemActionType.sha256Hash.rawValue {
            FinderSync.ensureMainAppRunning(withCommand:.SHA256 , urls: items)
            return
        }
        if menuItem.tag == MenuItemActionType.sha512Hash.rawValue {
            FinderSync.ensureMainAppRunning(withCommand:.SHA512 , urls: items)
            return
        }
        
        let subMenuItem = sender as! NSMenuItem
        if let actionType = MenuItemActionType(rawValue: subMenuItem.tag){
            ActionManager.shared.handle(actionType:actionType, target:target, urls: items, menuItem: nil)
        }
    }
    
    @IBAction func quickLauch(_ sender: AnyObject?) {
        guard let menuItem = sender as? NSMenuItem,
              let _ = FIFinderSyncController.default().targetedURL(),
              let _ = FIFinderSyncController.default().selectedItemURLs() else {
            return
        }
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
            sharedDefaults.bool(forKey: UserDefaultsKeys.appEnable) == false {
            FinderSync.ensureMainAppRunning(withCommand:.showTrialExpiredPanel , urls: [])
            return
        }
        
        let menuItemData = quickLaunchItems[menuItem.tag]
        
        // 使用统一的动作分发器
        handleQuickLaunchAction(item: menuItemData)
    }
    
    @IBAction func quickAccess(_ sender: AnyObject?) {
        guard let menuItem = sender as? NSMenuItem else { return }
        
        let index = menuItem.tag
        guard index >= 0 && index < quickAccessItems.count else { return }
        
        let item = quickAccessItems[index]
        
        // 使用统一的动作分发器
        handleQuickAccessAction(item: item)
    }
    
    @IBAction func setFolderIcon(_ sender: AnyObject?) {
        guard let _ = sender as? NSMenuItem,
              let urls = FIFinderSyncController.default().selectedItemURLs(),
              urls.count == 1 else {
            return
        }
        let folderURL = urls[0]
        guard folderURL.isDirectory else { return }

        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           sharedDefaults.bool(forKey: UserDefaultsKeys.appEnable) == false {
            FinderSync.ensureMainAppRunning(withCommand:.showTrialExpiredPanel , urls: urls)
            return
        }

        guard let image = NSImage(named: "bird") else {
            NSLog("未找到资源图标：bird")
            return
        }

        FinderSyncAuthorization.shared.withSecureAccess(for: folderURL) {
            do {
                try NSWorkspace.shared.setIcon(image, forFile: folderURL.path, options: [])
                NSLog("FinderSync: 成功为文件夹设置图标：\(folderURL.path)")
                return true
            } catch {
                NSLog("FinderSync: 设置图标失败：\(error.localizedDescription)")
                throw error
            }
        } completion: { result in
            switch result {
            case .success:
                // 请求 Finder 刷新以显示新图标
                DistributedNotificationCenter.default().post(
                    name: Notification.Name("com.apple.finder.SyncExtensionsRequestsReload"),
                    object: nil
                )
            case .failure(let error):
                NSLog("FinderSync: 设置文件夹图标操作失败: \(error.localizedDescription)")
            }
        }
    }
    
    @IBAction func copyTo(_ sender: AnyObject?) {
        guard let menuItem = sender as? NSMenuItem,
              let _ = FIFinderSyncController.default().targetedURL(),
              let URLs = FIFinderSyncController.default().selectedItemURLs() else {
            return
        }
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           sharedDefaults.bool(forKey: UserDefaultsKeys.appEnable) == false {
            FinderSync.ensureMainAppRunning(withCommand:.showTrialExpiredPanel , urls: [])
            return
        }

        let destPath = copyAndMoveItems[menuItem.tag].path

        // 将相对路径转换为绝对路径
        let absolutePath: String
        if destPath.hasPrefix("~/") {
            if let pw = getpwuid(getuid()) {
                let homeDir = String(cString: pw.pointee.pw_dir)
                let relativePath = String(destPath.dropFirst(2)) // 移除 "~/"
                absolutePath = (homeDir as NSString).appendingPathComponent(relativePath)
            } else {
                NSLog("无法获取用户主目录")
                return
            }
        } else {
            absolutePath = destPath
        }
        
        let destinationURL = URL(fileURLWithPath: absolutePath)
        
        // 使用 FinderSyncAuthorization 执行需要权限的操作
        FinderSyncAuthorization.shared.withSecureAccess(for: destinationURL) {
            let fileManager = FileManager.default
            
            // 确保目标目录存在
            var isDirectory: ObjCBool = false
            if !fileManager.fileExists(atPath: absolutePath, isDirectory: &isDirectory) || !isDirectory.boolValue {
                NSLog("FinderSync: 目标路径不存在或不是目录：\(absolutePath)")
                throw NSError(domain: "FinderSync", code: 404, userInfo: [NSLocalizedDescriptionKey: "目标路径不存在或不是目录"])
            }
            
            // 复制所有选中的文件
            var copiedFiles: [URL] = []
            var errors: [Error] = []
            
            for sourceURL in URLs {
                // 获取源文件所在目录
                let sourceDirectory = sourceURL.deletingLastPathComponent()
                
                let fileName = sourceURL.lastPathComponent
                let destinationFileURL = destinationURL.appendingPathComponent(fileName)
                
                do {
                    try fileManager.copyItem(at: sourceURL, to: destinationFileURL)
                    NSLog("FinderSync: 成功复制文件：\(sourceURL.path) 到 \(destinationFileURL.path)")
                    copiedFiles.append(destinationFileURL)
                } catch {
                    NSLog("FinderSync: 复制文件失败：\(error.localizedDescription)")
                    errors.append(error)
                }
            }
            
            // 如果有错误但也有成功复制的文件，返回成功复制的文件
            if !errors.isEmpty {
                if copiedFiles.isEmpty {
                    // 如果没有成功复制任何文件，抛出第一个错误
                    throw errors.first!
                } else {
                    // 如果有部分文件复制成功，记录警告但返回成功复制的文件
                    NSLog("FinderSync: 部分文件复制失败，共 \(errors.count) 个错误")
                }
            }
            
            return copiedFiles
        } completion: { result in
            switch result {
            case .success(let copiedURLs):
                if let urls = copiedURLs as? [URL], !urls.isEmpty {
                    NSLog("FinderSync: 文件复制操作成功完成，共复制 \(urls.count) 个文件")
                    // 可以在这里添加成功后的操作，如选中复制后的文件
                    // ActionManager.shared.selectItemsInFinder(urls: urls)
                }
            case .failure(let error):
                NSLog("FinderSync: 文件复制操作失败: \(error.localizedDescription)")
                // 显示错误提示
                // DispatchQueue.main.async {
                //     let alert = NSAlert()
                //     alert.messageText = "复制文件失败"
                //     alert.informativeText = error.localizedDescription
                //     alert.alertStyle = .warning
                //     alert.addButton(withTitle: "确定")
                //     alert.runModal()
                // }
            }
        }
    }
    
    @IBAction func newFile(_ sender: AnyObject?) {
        guard let menuItem = sender as? NSMenuItem,
              let targetURL = FIFinderSyncController.default().targetedURL(),
              let URLs = FIFinderSyncController.default().selectedItemURLs() else {
            return
        }
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           sharedDefaults.bool(forKey: UserDefaultsKeys.appEnable) == false {
            FinderSync.ensureMainAppRunning(withCommand:.showTrialExpiredPanel , urls: [])
            return
        }
        
        // 获取菜单项对应的NewFileItem
        let newFileItems = ContexMenuItems.loadNewFileItems()
        let selectedItem = newFileItems.first { $0.fileType.rawValue == menuItem.tag }
        
        // 如果是自定义模板且有模板路径
        if let selectedItem = selectedItem,
           selectedItem.fileType == .Custom,
           let templatePath = selectedItem.templatePath {
            do {
                let templateURL = URL(fileURLWithPath: templatePath)
                let fileName = templateURL.lastPathComponent
                var newFileName = fileName
                var counter = 1
                
                // 检查文件是否已存在，如果存在则添加数字后缀
                while FileManager.default.fileExists(atPath: targetURL.appendingPathComponent(newFileName).path) {
                    let fileNameWithoutExtension = (fileName as NSString).deletingPathExtension
                    let fileExtension = (fileName as NSString).pathExtension
                    newFileName = "\(fileNameWithoutExtension) \(counter).\(fileExtension)"
                    counter += 1
                }
                
                let destinationURL = targetURL.appendingPathComponent(newFileName)
                
                // 复制模板文件到目标位置
                try FileManager.default.copyItem(at: templateURL, to: destinationURL)
                
                // 如果启用了自动打开
                if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
                   sharedDefaults.bool(forKey: UserDefaultsKeys.newFileAutoOpenEnable) {
                    NSWorkspace.shared.open(destinationURL)
                }
                
                return
            } catch {
                print("Error creating file from template: \(error)")
                return
            }
        }
        
        var templateFile = "EmptyTemplate"
        var templateFileExtension = "txt"
        let fileType = NewFileType(rawValue: menuItem.tag)
        switch fileType {
        case .newFile:
            //转主app
            FinderSync.ensureMainAppRunning(withCommand:.newFile , urls: URLs)
            return
        case .TXT:
            templateFileExtension =  "txt"
            break
        case .RTF:
            templateFileExtension =  "rtf"
            break
        case .Word:
            templateFile = "Office"
            templateFileExtension =  "docx"
            break
        case .Excel:
            templateFile = "Office"
            templateFileExtension =  "xlsx"
            break
        case .PPT:
            templateFile = "Office"
            templateFileExtension =  "pptx"
            break
        case .WPS_Word:
            templateFile = "WPS"
            templateFileExtension =  "docx"
            break
        case .WPS_Excel:
            templateFile = "WPS"
            templateFileExtension =  "xlsx"
            break
        case .WPS_PPT:
            templateFile = "WPS"
            templateFileExtension =  "pptx"
            break
        case .Pages:
            templateFileExtension =  "pages"
            break
        case .Numbers:
            templateFileExtension =  "numbers"
            break
        case .Keynote:
            templateFileExtension =  "key"
            break
        case .AI:
            templateFileExtension =  "ai"
            break
        case .PSD:
            templateFileExtension =  "psd"
            break
        case .XML:
            templateFileExtension =  "xml"
            break
        case .Custom:
            templateFileExtension =  "txt"
            break
        case .none:
            break
        }
        
        guard let templateURL = Bundle.main.url(forResource: templateFile, withExtension: templateFileExtension) else {
            print("未找到 模板文件")
            return
        }
        
        let targetFolder = URLs.first!
        
        // 确定目标目录（如果选中的是文件，则使用其所在目录；如果是目录，则直接使用）
        let targetDirectory = targetFolder.hasDirectoryPath ? targetFolder : targetFolder.deletingLastPathComponent()
        
        // 使用 FinderSyncAuthorization 执行需要权限的操作
        FinderSyncAuthorization.shared.withSecureAccess(for: targetDirectory) {
            let targetFilename = "未命名." + templateFileExtension
            var targetURL = targetDirectory.appendingPathComponent(targetFilename)
            
            let fileManager = FileManager.default
            // 复制文件到目标位置
            if fileManager.fileExists(atPath: targetURL.path) {
                let newFileName = "未命名"
                let fileExtension = templateFileExtension
                var counter = 1
                
                // 生成新的文件名，直到找到一个不重复的文件名
                repeat {
                    let newFilePath = targetDirectory.appendingPathComponent("\(newFileName) (\(counter)).\(fileExtension)")
                    if !fileManager.fileExists(atPath: newFilePath.path) {
                        targetURL = newFilePath // 更新目标 URL
                        break
                    }
                    counter += 1
                } while true
            }
            
            try fileManager.copyItem(at: templateURL, to: targetURL)
            NSLog("FinderSync: 成功创建新文件：\(targetURL.path)")
            
            return targetURL
        } completion: { result in
            switch result {
            case .success(let fileURL):
                NSLog("FinderSync: 文件创建操作成功完成: \(fileURL.path)")
                // 如果设置了自动打开新文件，则打开它
                if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
                   sharedDefaults.bool(forKey: UserDefaultsKeys.newFileAutoOpenEnable) == true {
                    NSWorkspace.shared.open(fileURL)
                } else {
                    // 否则选中新创建的文件
//                    ActionManager.shared.selectItemsInFinder(urls: [fileURL])
                }
            case .failure(let error):
                NSLog("FinderSync: 文件创建操作失败: \(error.localizedDescription)")
                // 显示错误提示
                // DispatchQueue.main.async {
                //     let alert = NSAlert()
                //     alert.messageText = "创建文件失败"
                //     alert.informativeText = error.localizedDescription
                //     alert.alertStyle = .warning
                //     alert.addButton(withTitle: "确定")
                //     alert.runModal()
                // }
            }
        }
    }
    
    @IBAction func screenCapture(_ sender: AnyObject?) {
        guard let menuItem = sender as? NSMenuItem,
              let target = FIFinderSyncController.default().targetedURL() else {
            return
        }
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           sharedDefaults.bool(forKey: UserDefaultsKeys.appEnable) == false {
            FinderSync.ensureMainAppRunning(withCommand:.showTrialExpiredPanel , urls: [])
            return
        }
        
        // 获取选中的录屏/截屏菜单项
        let index = menuItem.tag
        guard index >= 0 && index < screenCaptureItems.count else { return }
        
        let item = screenCaptureItems[index]
        
        // 根据操作类型执行相应的功能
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
                    NSLog("执行截图命令失败: \(error)")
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
                        NSLog("无法创建目标目录: \(error)")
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
                    NSLog("执行截图命令失败: \(error)")
                }
            }
        }
    }
    
    @IBAction func duplicateFileCleanup(_ sender: AnyObject?) {
        guard let menuItem = sender as? NSMenuItem,
              let target = FIFinderSyncController.default().targetedURL(),
              let items = FIFinderSyncController.default().selectedItemURLs() else {
            return
        }
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           sharedDefaults.bool(forKey: UserDefaultsKeys.appEnable) == false {
            FinderSync.ensureMainAppRunning(withCommand:.showTrialExpiredPanel , urls: items)
            return
        }
        
        // 获取选中的重复文件清理菜单项
        let index = menuItem.tag
        guard index >= 0 && index < duplicateFileCleanupItems.count else { return }
        
        let item = duplicateFileCleanupItems[index]
        
        // 根据操作类型执行相应的功能
        switch item.actionType {
        case .allFiles:
            FinderSync.ensureMainAppRunning(withCommand: .duplicateFileCleanupAll, urls: items)
        case .images:
            FinderSync.ensureMainAppRunning(withCommand: .duplicateFileCleanupImages, urls: items)
        case .videos:
            FinderSync.ensureMainAppRunning(withCommand: .duplicateFileCleanupVideos, urls: items)
        case .documents:
            FinderSync.ensureMainAppRunning(withCommand: .duplicateFileCleanupDocuments, urls: items)
        case .archives:
            FinderSync.ensureMainAppRunning(withCommand: .duplicateFileCleanupArchives, urls: items)
        }
    }
    
    @IBAction func moveTo(_ sender: AnyObject?) {
        guard let menuItem = sender as? NSMenuItem,
              let _ = FIFinderSyncController.default().targetedURL(),
              let URLs = FIFinderSyncController.default().selectedItemURLs() else {
            return
        }
        
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
           sharedDefaults.bool(forKey: UserDefaultsKeys.appEnable) == false {
            FinderSync.ensureMainAppRunning(withCommand:.showTrialExpiredPanel , urls: [])
            return
        }

        let destPath = copyAndMoveItems[menuItem.tag].path
        
        // 将相对路径转换为绝对路径
        let absolutePath: String
        if destPath.hasPrefix("~/") {
            if let pw = getpwuid(getuid()) {
                let homeDir = String(cString: pw.pointee.pw_dir)
                let relativePath = String(destPath.dropFirst(2)) // 移除 "~/"
                absolutePath = (homeDir as NSString).appendingPathComponent(relativePath)
            } else {
                NSLog("无法获取用户主目录")
                return
            }
        } else {
            absolutePath = destPath
        }
        
        let destinationURL = URL(fileURLWithPath: absolutePath)
        
        // 使用 FinderSyncAuthorization 执行需要权限的操作
        FinderSyncAuthorization.shared.withSecureAccess(for: destinationURL) {
            let fileManager = FileManager.default
            
            // 确保目标目录存在
            var isDirectory: ObjCBool = false
            if !fileManager.fileExists(atPath: absolutePath, isDirectory: &isDirectory) || !isDirectory.boolValue {
                NSLog("FinderSync: 目标路径不存在或不是目录：\(absolutePath)")
                throw NSError(domain: "FinderSync", code: 404, userInfo: [NSLocalizedDescriptionKey: "目标路径不存在或不是目录"])
            }
            
            // 移动所有选中的文件
            var movedFiles: [URL] = []
            var errors: [Error] = []
            
            for sourceURL in URLs {
                // 获取源文件所在目录
                let sourceDirectory = sourceURL.deletingLastPathComponent()
                
                let fileName = sourceURL.lastPathComponent
                let destinationFileURL = destinationURL.appendingPathComponent(fileName)
                
                do {
                    try fileManager.moveItem(at: sourceURL, to: destinationFileURL)
                    NSLog("FinderSync: 成功移动文件：\(sourceURL.path) 到 \(destinationFileURL.path)")
                    movedFiles.append(destinationFileURL)
                } catch {
                    NSLog("FinderSync: 移动文件失败：\(error.localizedDescription)")
                    errors.append(error)
                }
            }
            
            // 如果有错误但也有成功移动的文件，返回成功移动的文件
            if !errors.isEmpty {
                if movedFiles.isEmpty {
                    // 如果没有成功移动任何文件，抛出第一个错误
                    throw errors.first!
                } else {
                    // 如果有部分文件移动成功，记录警告但返回成功移动的文件
                    NSLog("FinderSync: 部分文件移动失败，共 \(errors.count) 个错误")
                }
            }
            
            return movedFiles
        } completion: { result in
            switch result {
            case .success(let movedURLs):
                if let urls = movedURLs as? [URL], !urls.isEmpty {
                    NSLog("FinderSync: 文件移动操作成功完成，共移动 \(urls.count) 个文件")
                    // 可以在这里添加成功后的操作，如选中移动后的文件
                    // ActionManager.shared.selectItemsInFinder(urls: urls)
                }
            case .failure(let error):
                NSLog("FinderSync: 文件移动操作失败: \(error.localizedDescription)")
                // 显示错误提示
                // DispatchQueue.main.async {
                //     let alert = NSAlert()
                //     alert.messageText = "移动文件失败"
                //     alert.informativeText = error.localizedDescription
                //     alert.alertStyle = .warning
                //     alert.addButton(withTitle: "确定")
                //     alert.runModal()
                // }
            }
        }
    }
    
    @IBAction private func applyCustomIcon(_ sender: AnyObject?) {
        guard let menuItem = sender as? NSMenuItem,
              let urls = FIFinderSyncController.default().selectedItemURLs(),
              urls.count == 1 else { return }

        let folderURL = urls[0]
        guard folderURL.isDirectory else { return }

        let enabledItems = customIconItems.filter { $0.isEnabled }
        let index = menuItem.tag
        guard index >= 0 && index < enabledItems.count else { return }
        let item = enabledItems[index]

        // 读取图片：优先按资源名，其次按文件路径
        let iconImage: NSImage? = NSImage(named: item.icon) ?? NSImage(contentsOfFile: item.icon)
        guard let image = iconImage else { return }

        FinderSyncAuthorization.shared.withSecureAccess(for: folderURL) {
            do {
                try NSWorkspace.shared.setIcon(image, forFile: folderURL.path, options: [])
                NSLog("FinderSync: 已设置自定义图标 \(item.name) -> \(folderURL.path)")
                return true
            } catch {
                NSLog("FinderSync: 设置自定义图标失败：\(error.localizedDescription)")
                throw error
            }
        } completion: { result in
            switch result {
            case .success:
                DistributedNotificationCenter.default().post(
                    name: Notification.Name("com.apple.finder.SyncExtensionsRequestsReload"),
                    object: nil
                )
            case .failure(let error):
                NSLog("FinderSync: 设置图标操作失败: \(error.localizedDescription)")
            }
        }
    }
    
    @IBAction private func resetFolderIcon(_ sender: AnyObject?) {
        guard let _ = sender as? NSMenuItem,
              let urls = FIFinderSyncController.default().selectedItemURLs(),
              urls.count == 1 else { return }

        let folderURL = urls[0]
        guard folderURL.isDirectory else { return }

        FinderSyncAuthorization.shared.withSecureAccess(for: folderURL) {
            do {
                try NSWorkspace.shared.setIcon(nil, forFile: folderURL.path, options: [])
                NSLog("FinderSync: 已恢复原始图标 -> \(folderURL.path)")
                return true
            } catch {
                NSLog("FinderSync: 恢复原图标失败：\(error.localizedDescription)")
                throw error
            }
        } completion: { result in
            switch result {
            case .success:
                DistributedNotificationCenter.default().post(
                    name: Notification.Name("com.apple.finder.SyncExtensionsRequestsReload"),
                    object: nil
                )
            case .failure(let error):
                NSLog("FinderSync: 恢复原图标操作失败: \(error.localizedDescription)")
            }
        }
    }
}


