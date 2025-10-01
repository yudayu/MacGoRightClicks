//
//  MenuActionDispatcher.swift
//  Shared
//
//  抽取的菜单动作分发器：主应用与 FinderSync 共用
//

import Cocoa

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
}


