//
//  ActionManager.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/2/20.
//

import Cocoa
import FinderSync
import ImageIO
import UniformTypeIdentifiers
import Darwin


class ActionManager {
    static let shared = ActionManager()
    
    private var actionHandlers: [MenuItemActionType: ActionHandler] = [:]
    private var cutFiles: [URL] = [] // 记录被剪切的文件
    
    // 添加一个方法来检查是否有剪切的文件
    public var hasCutFiles: Bool {
        return !cutFiles.isEmpty
    }
    
    private init() {
        registerDefaultHandlers()
    }
    
    private func registerDefaultHandlers() {
        // 注册所有处理器
        actionHandlers[.sendToDesktop] = { _, urls, _ in
            let fileManager = FileManager.default
            guard let desktopURL = fileManager.urls(for: .desktopDirectory, in: .userDomainMask).first else {
                NSLog("无法获取桌面路径")
                return
            }
            
            // 检查桌面目录的写入权限
            if !fileManager.isWritableFile(atPath: desktopURL.originalPath) {
                NSLog("没有桌面目录的写入权限")
                
                // 尝试请求访问权限
                do {
                    // 创建一个临时文件来测试写入权限
                    let testURL = desktopURL.appendingPathComponent(".test_write_permission")
                    try "test".write(to: testURL, atomically: true, encoding: .utf8)
                    try fileManager.removeItem(at: testURL)
                } catch {
                    NSLog("请求写入权限失败: \(error.localizedDescription)")
                }
                return
            }
            
            for url in urls {
                do {
                    let destinationURL = desktopURL.appendingPathComponent(url.originalLastPathComponent)
                    
                    // 如果目标位置已存在同名文件，生成新的文件名
                    var finalDestinationURL = destinationURL
                    var counter = 1
                    while fileManager.fileExists(atPath: finalDestinationURL.originalPath) {
                        let newName = "\(url.originalLastPathComponentWithoutExtension) (\(counter))\(url.originalPathExtension.isEmpty ? "" : ".\(url.originalPathExtension)")"
                        finalDestinationURL = desktopURL.appendingPathComponent(newName)
                        counter += 1
                    }
                    
                    // 直接使用 FileManager 创建符号链接
                    try fileManager.createSymbolicLink(at: finalDestinationURL, withDestinationURL: url)
                    NSLog("成功创建快捷方式：\(finalDestinationURL.originalPath)")
                    
                } catch {
                    NSLog("使用 FileManager 创建快捷方式失败，尝试使用命令行方式")
                    
                    do {
                        let destinationURL = desktopURL.appendingPathComponent(url.originalLastPathComponent)
                        let finalDestinationURL = destinationURL
                        // 尝试使用命令行方式创建符号链接
                        let task = Process()
                        task.launchPath = "/bin/ln"
                        task.arguments = ["-s", url.originalPath.escapedPath(), finalDestinationURL.originalPath.escapedPath()]
                        
                        let pipe = Pipe()
                        task.standardError = pipe
                        
                        try task.run()
                        task.waitUntilExit()
                        
                        if task.terminationStatus == 0 {
                            NSLog("成功创建快捷方式（使用命令行）：\(finalDestinationURL.originalPath)")
                        } else {
                            let data = pipe.fileHandleForReading.readDataToEndOfFile()
                            let error = String(data: data, encoding: .utf8) ?? "未知错误"
                            throw NSError(domain: "com.macgo.rightclicks",
                                        code: Int(task.terminationStatus),
                                        userInfo: [NSLocalizedDescriptionKey: error])
                        }
                    } catch {
                        NSLog("创建快捷方式失败：\(error.localizedDescription)")
                        
                        // 显示错误提示
                        DispatchQueue.main.async {
                            let alert = NSAlert()
                            alert.messageText = "创建快捷方式失败"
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
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            
            // 目标文件夹路径
            var saveDirectory = target.originalPath
            if let  sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                saveDirectory = sharedDefaults.string(forKey: UserDefaultsKeys.screencapturePath) ?? target.originalPath
                //sharedDefaults.set(recordPath, forKey: UserDefaultsKeys.screenRecordingPath)
            }
            
            // 确保目标文件夹存在
            let fileManager = FileManager.default
            if !fileManager.fileExists(atPath: saveDirectory) {
                do {
                    try fileManager.createDirectory(atPath: saveDirectory, withIntermediateDirectories: true, attributes: nil)
                } catch {
                    NSLog("无法创建目标目录: %@", error.localizedDescription)
                    return
                }
            }
            
            // 生成当前时间字符串
            let dateFormatter = DateFormatter()
            dateFormatter.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
            let dateString = dateFormatter.string(from: Date())
            
            // 构造完整的文件路径
            let fileName = "Screenshot \(dateString).png"
            let savePath = (saveDirectory as NSString).appendingPathComponent(fileName)
            
            // 设置截图参数
            task.arguments = ["-c", "-i", "png"]
            
            do {
                try task.run()
            } catch let error as NSError {
                NSLog("执行截屏命令失败: %@", error.description as NSString)
            }
        }
        
        actionHandlers[.screenshot2desktop] = { target, urls, _ in
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            
            // 目标文件夹路径
            var saveDirectory = "/Desktop/"
            if let pw = getpwuid(getuid()) {
                let homeDir = String(cString: pw.pointee.pw_dir)
                saveDirectory = homeDir + saveDirectory
            } else {
                print("无法获取用户主目录")
                return
            }
            
            // 确保目标文件夹存在
            let fileManager = FileManager.default
            if !fileManager.fileExists(atPath: saveDirectory) {
                do {
                    try fileManager.createDirectory(atPath: saveDirectory, withIntermediateDirectories: true, attributes: nil)
                } catch {
                    NSLog("无法创建目标目录: %@", error.localizedDescription)
                    return
                }
            }
            
            // 生成当前时间字符串
            let dateFormatter = DateFormatter()
            dateFormatter.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
            let dateString = dateFormatter.string(from: Date())
            
            // 构造完整的文件路径
            let fileName = "Screenshot \(dateString).png"
            let savePath = (saveDirectory as NSString).appendingPathComponent(fileName)
            
            // 设置截图参数
            task.arguments = ["-i", "-t", "png", savePath]  // 交互式截图，直接保存到指定路径
            
            do {
                try task.run()
            } catch let error as NSError {
                NSLog("执行截屏命令失败: %@", error.description as NSString)
            }
        }
        
        actionHandlers[.screenshot2folder] = { target, urls, _ in
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")

            // 默认目录为 target.originalPath
            var saveDirectory = target.originalPath
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                saveDirectory = sharedDefaults.string(forKey: UserDefaultsKeys.screencapturePath) ?? target.originalPath
            }

            let fileManager = FileManager.default

            // 判断 saveDirectory 是否可用
            do {
                try fileManager.createDirectory(atPath: saveDirectory, withIntermediateDirectories: true, attributes: nil)
            } catch {
                NSLog("无法创建目标目录: %@", error.localizedDescription)
            }
            let shouldShowPreview = saveDirectory.isEmpty || !fileManager.fileExists(atPath: saveDirectory)

            if shouldShowPreview {
                // 进入 macOS 预览模式（不指定路径）
                task.arguments = ["-i", "-t", "png"]
            } else {
                // 确保目标文件夹存在
//                do {
//                    try fileManager.createDirectory(atPath: saveDirectory, withIntermediateDirectories: true, attributes: nil)
//                } catch {
//                    NSLog("无法创建目标目录: %@", error.localizedDescription)
//                    return
//                }

                // 生成当前时间字符串
                let dateFormatter = DateFormatter()
                dateFormatter.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
                let dateString = dateFormatter.string(from: Date())

                // 构造完整的文件路径
                let fileName = "Screenshot \(dateString).png"
                let savePath = (saveDirectory as NSString).appendingPathComponent(fileName)

                // 设置截图参数，直接保存到指定路径
                task.arguments = ["-i", "-t", "png", savePath]
            }

            do {
                try task.run()
            } catch let error as NSError {
                NSLog("执行截屏命令失败: %@", error.description as NSString)
            }
        }
        
        actionHandlers[.video2folder] = { target, urls, _ in
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")

            // 目标文件夹路径
            var saveDirectory = target.originalPath
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                saveDirectory = sharedDefaults.string(forKey: UserDefaultsKeys.screencapturePath) ?? target.originalPath
            }

            let fileManager = FileManager.default
            let shouldShowPreview = saveDirectory.isEmpty || !fileManager.fileExists(atPath: saveDirectory)

            if shouldShowPreview {
                NSLog("目标目录无效，无法录制视频")
                return
            }

            // 确保目标文件夹存在
            do {
                try fileManager.createDirectory(atPath: saveDirectory, withIntermediateDirectories: true, attributes: nil)
            } catch {
                NSLog("无法创建目标目录: %@", error.localizedDescription)
                return
            }

            // 生成当前时间字符串
            let dateFormatter = DateFormatter()
            dateFormatter.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
            let dateString = dateFormatter.string(from: Date())

            // 构造完整的文件路径（.mov 格式）
            let fileName = "ScreenRecording \(dateString).mov"
            let savePath = (saveDirectory as NSString).appendingPathComponent(fileName)

            // 设置 `screencapture` 录制视频的参数
            task.arguments = ["-v", savePath]

            do {
                try task.run()
                NSLog("屏幕录制已启动，请手动停止")
            } catch let error as NSError {
                NSLog("执行屏幕录制命令失败: %@", error.description as NSString)
            }
        }
        
        actionHandlers[.openWith] = { _, urls, _ in
            //设计打开方式
            FinderSync.ensureMainAppRunning(withCommand: .openWith, urls: urls)
        }
        
        actionHandlers[.airdrop] = { _, urls, _ in
            
                        // 通过 URL scheme 将 airdrop 操作传递到主app
            FinderSync.ensureMainAppRunning(withCommand: .airDrop, urls: urls)
        }
        
        actionHandlers[.showHiddenFiles] = { _, urls, _ in
            guard let directoryURL = urls.first else { return }
            
            let process = Process()
            process.launchPath = "/bin/bash"
            // 将路径中的空格转换为反斜杠加空格
            let escapedPath = directoryURL.originalPath.escapedPath()
            process.arguments = ["-c", "chflags nohidden " + escapedPath + "/*"]
            
            do {
                try process.run()
                process.waitUntilExit()
                
                if process.terminationStatus == 0 {
                    print("目录下的所有隐藏文件已显示")
                } else {
                    print("显示隐藏文件失败")
                }
            } catch {
                print("执行命令失败: \(error.localizedDescription)")
            }
        }
        
        actionHandlers[.hideFiles] = { _, urls, _ in
            guard let directoryURL = urls.first else { return }
            
            let process = Process()
            process.launchPath = "/bin/bash"
            // 将路径中的空格转换为反斜杠加空格
            let escapedPath = directoryURL.originalPath.escapedPath()
            let hideCommand = "chflags hidden \(escapedPath)" + "/*"
            process.arguments = ["-c", hideCommand]
            
            process.launch()
            process.waitUntilExit()
            
            if process.terminationStatus == 0 {
                print("目录下的所有文件已隐藏")
            } else {
                print("隐藏文件失败")
            }
        }
        
        actionHandlers[.convertToICNS] = { _, urls, _ in
            //这里是生成 macOS的图标文件
            guard let sourceURL = urls.first,
                  sourceURL.originalPathExtension.lowercased() == "png" else { return }
            
            let iconsetName = sourceURL.originalLastPathComponentWithoutExtension + ".iconset"
            let iconsetURL = sourceURL.deletingLastPathComponent().appendingPathComponent(iconsetName)
            
            do {
                // 创建.iconset文件夹
                try FileManager.default.createDirectory(at: iconsetURL, withIntermediateDirectories: true, attributes: nil)
                
                // 读取源图片
                guard let sourceImage = NSImage(contentsOf: sourceURL) else { return }
                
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
                
                // 转换.iconset为.icns
                let icnsURL = sourceURL.deletingPathExtension().appendingPathExtension("icns")
                let task = Process()
                task.launchPath = "/usr/bin/iconutil"
                task.arguments = ["-c", "icns", iconsetURL.originalPath.escapedPath()]
                task.standardOutput = FileHandle.nullDevice
                task.standardError = FileHandle.nullDevice
                try task.run()
                task.waitUntilExit()
                
            } catch {
                print("Error converting to iconset: \(error)")
            }
        }
        
        actionHandlers[.convertToMacIconSet] = { _, urls, _ in
            guard let sourceURL = urls.first,
                  sourceURL.pathExtension.lowercased() == "png" else { return }
            
            let iconsetName = sourceURL.deletingPathExtension().lastPathComponent + ".iconset"
            let iconsetURL = sourceURL.deletingLastPathComponent().appendingPathComponent(iconsetName)
            
            do {
                // 创建.iconset文件夹
                try FileManager.default.createDirectory(at: iconsetURL, withIntermediateDirectories: true, attributes: nil)
                
                // 读取源图片
                guard let sourceImage = NSImage(contentsOf: sourceURL) else { return }
                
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
                
                // 转换.iconset为.icns（可选）
//                let icnsURL = sourceURL.deletingPathExtension().appendingPathExtension("icns")
//                let task = Process()
//                task.launchPath = "/usr/bin/iconutil"
//                task.arguments = ["-c", "icns", iconsetURL.path]
//                task.standardOutput = FileHandle.nullDevice
//                task.standardError = FileHandle.nullDevice
//                try task.run()
//                task.waitUntilExit()
                
            } catch {
                print("Error converting to iconset: \(error)")
            }
        }
        
        actionHandlers[.convertToIOSIconSet] = { _, urls, _ in
            guard let sourceURL = urls.first,
                  sourceURL.pathExtension.lowercased() == "png" else { return }
            
            let iconsetName = sourceURL.deletingPathExtension().lastPathComponent + ".iconset"
            let iconsetURL = sourceURL.deletingLastPathComponent().appendingPathComponent(iconsetName)
            
            do {
                // 创建.iconset文件夹
                try FileManager.default.createDirectory(at: iconsetURL, withIntermediateDirectories: true, attributes: nil)
                
                // 读取源图片
                guard let sourceImage = NSImage(contentsOf: sourceURL) else { return }
                
                // 定义需要生成的图标尺寸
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
            } catch {
                print("Error converting to iconset: \(error)")
            }
        }
        
        actionHandlers[.copyName] = { _, urls, _ in
            // 实现复制文件名的逻辑
            let names = urls.map { $0.originalLastPathComponent }
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(names.joined(separator: "\n"), forType: .string)
        }
        
        actionHandlers[.copyPath] = { _, urls, _ in
            guard let url = urls.first else { return }
            
            // 清空剪贴板内容
            NSPasteboard.general.clearContents()
            
            // 将路径作为字符串设置到剪贴板
            NSPasteboard.general.setString(url.originalPath, forType: .string)
        }
        
        actionHandlers[.addToQuickAccess] = { [weak self] _, urls, _ in
            guard let self = self else { return }
            guard let url = urls.first else { return }
            
            //判断 url 是一个目录
            let quickAccessItem = QuickAccessItem(path: url.originalPath)
            var items = ContexMenuItems.loadQuickAccessItems()
            items.append(quickAccessItem)
            ContexMenuItems.saveQuickAccessItems(items)
        }
        
        actionHandlers[.authorize] = { [weak self] _, urls, _ in
            guard let self = self else { return }
            guard let fileURL = urls.first else { return }
            
            let filePath = fileURL.originalPath
            
            let fileManager = FileManager.default
                
            // 检查文件是否存在
            if fileManager.fileExists(atPath: filePath) {
                do {
                    // 获取当前文件的权限
                    let currentAttributes = try fileManager.attributesOfItem(atPath: filePath)
                    var currentPermissions = currentAttributes[.posixPermissions] as? Int ?? 0
                    
                    // 添加写入权限（对于所有用户）
                    currentPermissions |= 0o200  // 0o200 是文件的写入权限（对应于文件所有者）
                    currentPermissions |= 0o020  // 0o020 是文件的写入权限（对应于用户组）
                    currentPermissions |= 0o002  // 0o002 是文件的写入权限（对应于其他用户）
                    
                    // 设置新的权限
                    try fileManager.setAttributes([.posixPermissions: currentPermissions], ofItemAtPath: filePath)
                    
                    print("已成功为文件添加写入权限: \(filePath)")
                } catch {
                    print("无法为文件设置权限: \(error)")
                }
            } else {
                print("文件不存在: \(filePath)")
            }
        }
        
        actionHandlers[.cut] = { [weak self] _, urls, menuItem in
            guard let self = self else { return }
            let shouldHide = (menuItem.dropdownSeletedIndex == 1)
            
            // 如果有之前剪切的文件，现在恢复它们的可见性
            if !self.cutFiles.isEmpty {
                self.showFiles(self.cutFiles)
            }
            
            // 记录新的剪切文件
            self.cutFiles = urls
            
            // 如果需要隐藏文件，则隐藏它们
            if shouldHide {
                self.hideFiles(urls)
            }
            
            NSLog("已将 \(urls.count) 个文件添加到剪切板")
        }

        actionHandlers[.paste] = { [weak self] _, urls, _ in
            guard let self = self else { return }
            guard let targetDirectory = urls.first else { return }
            
            // 确保有被剪切的文件
            guard !self.cutFiles.isEmpty else {
                NSLog("没有要粘贴的文件")
                return
            }
            
            let fileManager = FileManager.default
            var movedFiles: [URL] = [] // 记录成功移动的文件
            
            // 移动所有剪切的文件到目标目录
            for sourceURL in self.cutFiles {
                let fileName = sourceURL.originalLastPathComponent
                let destinationURL = targetDirectory.appendingPathComponent(fileName)
                
                // 检查目标位置是否已存在同名文件
                var finalDestinationURL = destinationURL
                var counter = 1
                while fileManager.fileExists(atPath: finalDestinationURL.originalPath) {
                    let fileNameWithoutExt = sourceURL.originalLastPathComponentWithoutExtension
                    let fileExt = sourceURL.originalPathExtension
                    let newName = "\(fileNameWithoutExt) (\(counter))\(fileExt.isEmpty ? "" : ".\(fileExt)")"
                    finalDestinationURL = targetDirectory.appendingPathComponent(newName)
                    counter += 1
                }
                
                do {
                    // 检查源文件是否存在
                    guard fileManager.fileExists(atPath: sourceURL.originalPath) else {
                        NSLog("源文件不存在：\(sourceURL.originalPath)")
                        continue
                    }
                    
                    // 检查目标目录是否有写入权限
                    guard fileManager.isWritableFile(atPath: targetDirectory.originalPath) else {
                        NSLog("目标目录没有写入权限：\(targetDirectory.originalPath)")
                        continue
                    }
                    
                    try fileManager.moveItem(at: sourceURL, to: finalDestinationURL)
                    movedFiles.append(finalDestinationURL)
                    NSLog("成功移动文件到：\(finalDestinationURL.originalPath)")
                } catch {
                    NSLog("移动文件失败：\(error.localizedDescription)")
                }
            }
            
            // 确保移动后的文件可见
            if !movedFiles.isEmpty {
                self.showFiles(movedFiles)
            }
            
            // 清空剪切文件记录
            self.cutFiles.removeAll()
        }
        
        actionHandlers[.openTerminal] = { target, urls, _ in
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/bin/open")
            task.arguments = ["-a", "terminal", target.path.escapedPath()]
            
            do {
                try task.run()
            } catch let error as NSError {
                NSLog("Failed to open Terminal.app: %@", error.description as NSString)
            }
        }
        
        actionHandlers[.createFolder] = { _, urls, _ in
            guard let sourceURL = urls.first else { return }
            
            let fileManager = FileManager.default
            
            // 获取源文件所在的目录路径和文件名（不含扩展名）
            let parentDirectory = sourceURL.deletingLastPathComponent()
            let fileName = sourceURL.originalLastPathComponentWithoutExtension
            
            // 创建新文件夹的完整路径
            let newFolderURL = parentDirectory.appendingPathComponent(fileName)
            
            do {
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
                
                NSLog("成功创建文件夹：\(finalFolderURL.originalPath)")
                
            } catch {
                NSLog("创建文件夹失败：\(error.localizedDescription)")
            }
        }
        
        actionHandlers[.compressToZip] = { _, urls, _ in
            guard !urls.isEmpty else { return }

            let fileManager = FileManager.default
            let parentDirectory = urls[0].deletingLastPathComponent()
            
            let archiveName = urls.count == 1 ?
                urls[0].originalLastPathComponentWithoutExtension :
                "Archive"
            
            var zipFileURL = parentDirectory.appendingPathComponent(archiveName).appendingPathExtension("zip")

            var counter = 1
            while fileManager.fileExists(atPath: zipFileURL.originalPath) {
                zipFileURL = parentDirectory.appendingPathComponent("\(archiveName) (\(counter))").appendingPathExtension("zip")
                counter += 1
            }

            let task = Process()
            task.launchPath = "/usr/bin/ditto"
            
            let pipe = Pipe()
            task.standardError = pipe
            
            var tempDirURL: URL?

            do {
                if urls.count == 1 {
                    // 单个文件压缩，避免额外的文件夹
                    //task.arguments = ["-c", "-k", "--sequesterRsrc"] + [urls[0].originalPath.escapedPath(), zipFileURL.originalPath.escapedPath()]
                    task.arguments = ["-c", "-k", "--sequesterRsrc"] + [urls[0].originalPath, zipFileURL.originalPath]
                } else {
                    // 创建临时目录 Archive_xxx
                    tempDirURL = parentDirectory.appendingPathComponent("Archive_\(UUID().uuidString)")
                    let archiveDirURL = tempDirURL!.appendingPathComponent(archiveName) // 需要一个 Archive 文件夹
                    
                    try fileManager.createDirectory(at: archiveDirURL, withIntermediateDirectories: true)
                    
                    for fileURL in urls {
                        let destinationURL = archiveDirURL.appendingPathComponent(fileURL.originalLastPathComponent)
                        try fileManager.copyItem(at: fileURL, to: destinationURL)
                    }
                    
                    // 压缩整个 archiveDirURL
                    task.arguments = ["-c", "-k", "--sequesterRsrc", "--keepParent", archiveDirURL.originalPath, zipFileURL.originalPath]
                }
                
                try task.run()
                task.waitUntilExit()
                
                // 删除临时目录
                if let tempDirURL = tempDirURL {
                    try fileManager.removeItem(at: tempDirURL)
                }
                
                if task.terminationStatus == 0 {
                    NSLog("成功创建压缩文件：\(zipFileURL.originalPath)")
                } else {
                    let data = pipe.fileHandleForReading.readDataToEndOfFile()
                    let error = String(data: data, encoding: .utf8) ?? "未知错误"
                    throw NSError(domain: "com.macgo.rightclicks",
                                  code: Int(task.terminationStatus),
                                  userInfo: [NSLocalizedDescriptionKey: error])
                    
                }
            } catch {
                NSLog("压缩失败：\(error.localizedDescription)")
            }
        }
        
        actionHandlers[.delete] = { _, urls, menuItem in
            // 根据下拉选项决定是否显示确认删除对话框
            if menuItem.dropdownSeletedIndex == 0 {
                //在主App中删除文件
                FinderSync.ensureMainAppRunning(withCommand: .confirmDelete, urls: urls)
            }  else {
                // 在FinderSync中删除文件
                for url in urls {
                    let task = Process()
                    task.executableURL = URL(fileURLWithPath: "/bin/rm")
                    task.arguments = ["-rf", url.originalPath.escapedPath()]
                    
                    let pipe = Pipe()
                    task.standardError = pipe
                    
                    do {
                        try task.run()
                        task.waitUntilExit()
                        
                        if task.terminationStatus == 0 {
                            NSLog("FinderSync: 成功删除文件：\(url.originalPath)")
                        } else {
                            let data = pipe.fileHandleForReading.readDataToEndOfFile()
                            if let error = String(data: data, encoding: .utf8) {
                                NSLog("FinderSync: 删除失败：\(error)")
                            }
                        }
                    } catch {
                        NSLog("FinderSync: 删除操作失败：\(error.localizedDescription)")
                    }
                }
            }
        }
        
        actionHandlers[.extract] = { _, urls, _ in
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
            task.launchPath = "/usr/bin/ditto"
            task.arguments = [
                "-x",           // 解压
                "-k",          // 处理 PKZip 格式
                archiveURL.originalPath.escapedPath(),  // 源文件
                finalExtractDirectory.originalPath.escapedPath()  // 目标目录
            ]
            
            let pipe = Pipe()
            task.standardError = pipe
            
            do {
                try task.run()
                task.waitUntilExit()
                
                if task.terminationStatus == 0 {
                    NSLog("成功解压文件到：\(finalExtractDirectory.originalPath)")
                } else {
                    let data = pipe.fileHandleForReading.readDataToEndOfFile()
                    if let error = String(data: data, encoding: .utf8) {
                        NSLog("解压失败：\(error)")
                        
                        // 显示错误提示
//                        DispatchQueue.main.async {
//                            let alert = NSAlert()
//                            alert.messageText = "解压失败"
//                            alert.informativeText = error
//                            alert.alertStyle = .warning
//                            alert.addButton(withTitle: "确定")
//                            alert.runModal()
//                        }
                    }
                }
            } catch {
                NSLog("解压操作失败：\(error.localizedDescription)")
                
                // 显示错误提示
//                DispatchQueue.main.async {
//                    let alert = NSAlert()
//                    alert.messageText = "解压失败"
//                    alert.informativeText = error.localizedDescription
//                    alert.alertStyle = .warning
//                    alert.addButton(withTitle: "确定")
//                    alert.runModal()
//                }
            }
        }
            
        actionHandlers[.convertToJPG] = { _, urls, menuItem in
            guard let picURL = urls.first else { return }
            
            // 获取文件路径
            let picPath = picURL.originalPath
            
            // 获取文件扩展名，确认是图片文件
            let fileExtension = picURL.originalPathExtension.lowercased()
            
            // 只有图片文件才进行转换
            guard ["png", "jpeg", "jpg", "heic", "gif"].contains(fileExtension) else {
                print("不支持的文件类型：\(fileExtension)")
                return
            }
            
            // 创建一个 NSImage 对象
            if let image = NSImage(contentsOf: picURL) {
                // 确保我们有有效的图像
                guard let tiffData = image.tiffRepresentation,
                      let bitmapRep = NSBitmapImageRep(data: tiffData) else {
                    print("无法从图片创建位图表示")
                    return
                }
                
                // 转换为 JPEG 数据
                let jpgData = bitmapRep.representation(using: .jpeg, properties: [:])
                
                // 确保转换成功
                guard let jpegData = jpgData else {
                    print("无法转换为 JPEG 格式")
                    return
                }
                
                // 获取目标文件路径
                let directory = picURL.deletingLastPathComponent()
                let fileName = picURL.originalLastPathComponentWithoutExtension
                let jpgURL = directory.appendingPathComponent("\(fileName).jpg")
                
                // 将 JPEG 数据写入文件
                do {
                    try jpegData.write(to: jpgURL)
                    print("图片已成功转换为 JPEG 格式并保存到：\(jpgURL.originalPath)")
                } catch {
                    print("保存 JPEG 文件失败：\(error)")
                }
            } else {
                print("无法加载图片：\(picURL.originalPath)")
            }
        }
        
        actionHandlers[.convertToPNG] = { _, urls, menuItem in
            guard let picURL = urls.first else { return }
            
            // 获取文件路径
            let picPath = picURL.originalPath
            
            // 获取文件扩展名，确认是图片文件
            let fileExtension = picURL.originalPathExtension.lowercased()
            
            // 只有图片文件才进行转换
            guard ["png", "jpeg", "jpg", "heic", "gif"].contains(fileExtension) else {
                print("不支持的文件类型：\(fileExtension)")
                return
            }
            
            // 创建一个 NSImage 对象
            if let image = NSImage(contentsOf: picURL) {
                // 确保我们有有效的图像
                guard let tiffData = image.tiffRepresentation,
                      let bitmapRep = NSBitmapImageRep(data: tiffData) else {
                    print("无法从图片创建位图表示")
                    return
                }
                
                // 转换为 PNG 数据
                let pngData = bitmapRep.representation(using: .png, properties: [:])
                
                // 确保转换成功
                guard let pngData = pngData else {
                    print("无法转换为 PNG 格式")
                    return
                }
                
                // 获取目标文件路径
                let directory = picURL.deletingLastPathComponent()
                let fileName = picURL.originalLastPathComponentWithoutExtension
                let pngURL = directory.appendingPathComponent("\(fileName).png")
                
                // 将 PNG 数据写入文件
                do {
                    try pngData.write(to: pngURL)
                    print("图片已成功转换为 PNG 格式并保存到：\(pngURL.originalPath)")
                } catch {
                    print("保存 PNG 文件失败：\(error)")
                }
            } else {
                print("无法加载图片：\(picURL.originalPath)")
            }
        }
        
        actionHandlers[.convertToHEIC] = { _, urls, menuItem in
            guard let picURL = urls.first else { return }
            
            // 获取文件路径
            let picPath = picURL.originalPath
            
            // 获取文件扩展名，确认是图片文件
            let fileExtension = picURL.originalPathExtension.lowercased()
            
            // 只有支持的图片格式才进行转换
            guard ["png", "jpeg", "jpg", "gif"].contains(fileExtension) else {
                print("不支持的文件类型：\(fileExtension)")
                return
            }
            
            // 创建一个 NSImage 对象
            if let image = NSImage(contentsOf: picURL) {
                // 确保我们有有效的图像
                guard let tiffData = image.tiffRepresentation,
                      let bitmapRep = NSBitmapImageRep(data: tiffData),
                      let cgImage = bitmapRep.cgImage else {
                    print("无法从图片创建位图表示")
                    return
                }
                
                // 获取目标文件路径
                let directory = picURL.deletingLastPathComponent()
                let fileName = picURL.originalLastPathComponentWithoutExtension
                let heicURL = directory.appendingPathComponent("\(fileName).heic")
                
                // 创建 HEIC 格式的图像
                guard let destination = CGImageDestinationCreateWithURL(heicURL as CFURL, UTType.heic.identifier as CFString, 1, nil) else {
                    print("无法创建 HEIC 图像目标")
                    return
                }
                
                // 添加图像到目标
                CGImageDestinationAddImage(destination, cgImage, nil)
                
                // 写入 HEIC 格式文件
                if CGImageDestinationFinalize(destination) {
                    print("图片已成功转换为 HEIC 格式并保存到：\(heicURL.originalPath)")
                } else {
                    print("保存 HEIC 文件失败")
                }
            } else {
                print("无法加载图片：\(picURL.originalPath)")
            }
        }
    }
    
    func handle(actionType: MenuItemActionType, target:URL, urls: [URL], menuItem: MenuItem) {
        if let handler = actionHandlers[actionType] {
            handler(target, urls, menuItem)
        }
    }
    
    private func getDropdownSelection(for actionType: MenuItemActionType) -> Int {
        // 从 UserDefaults 获取下拉选项的选择
        return 0
    }
    
    private func hideFiles(_ urls: [URL]) {
        for url in urls {
            let process = Process()
            process.launchPath = "/bin/bash"
            let escapedPath = url.originalPath.escapedPath()
            process.arguments = ["-c", "chflags hidden \(escapedPath)"]
            
            do {
                try process.run()
                process.waitUntilExit()
                
                if process.terminationStatus == 0 {
                    NSLog("成功隐藏文件：\(url.originalPath)")
                } else {
                    NSLog("隐藏文件失败：\(url.originalPath)")
                }
            } catch {
                NSLog("执行隐藏命令失败: \(error.localizedDescription)")
            }
        }
    }
    
    private func showFiles(_ urls: [URL]) {
        for url in urls {
            let process = Process()
            process.launchPath = "/bin/bash"
            let escapedPath = url.originalPath.escapedPath()
            process.arguments = ["-c", "chflags nohidden \(escapedPath)"]
            
            do {
                try process.run()
                process.waitUntilExit()
                
                if process.terminationStatus == 0 {
                    NSLog("成功显示文件：\(url.originalPath)")
                } else {
                    NSLog("显示文件失败：\(url.originalPath)")
                }
            } catch {
                NSLog("执行显示命令失败: \(error.localizedDescription)")
            }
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

extension String {
    func escaped() -> String {
        return self.replacingOccurrences(of: " ", with: "\\ ")
            .replacingOccurrences(of: "(", with: "\\(")
            .replacingOccurrences(of: ")", with: "\\)")
            .replacingOccurrences(of: "$", with: "\\$")
            .replacingOccurrences(of: "&", with: "\\&")
            .replacingOccurrences(of: "|", with: "\\|")
            .replacingOccurrences(of: "\"", with: "\\\"")  // 处理引号
            .replacingOccurrences(of: "\'", with: "\\\'")  // 处理单引号
    }
}

extension URL {
    // 获取原始路径（不进行URL编码）
    var originalPath: String {
        if let decodedPath = path.removingPercentEncoding {
            return decodedPath
        }
        return path
    }
    
    // 获取原始最后一个组件（不进行URL编码）
    var originalLastPathComponent: String {
        if let decodedLastComponent = lastPathComponent.removingPercentEncoding {
            return decodedLastComponent
        }
        return lastPathComponent
    }
    
    // 获取原始路径扩展名（不进行URL编码）
    var originalPathExtension: String {
        if let decodedExtension = pathExtension.removingPercentEncoding {
            return decodedExtension
        }
        return pathExtension
    }
    
    // 获取不含扩展名的原始最后一个组件（不进行URL编码）
    var originalLastPathComponentWithoutExtension: String {
        if let decodedLastComponent = deletingPathExtension().lastPathComponent.removingPercentEncoding {
            return decodedLastComponent
        }
        return deletingPathExtension().lastPathComponent
    }
}

// 扩展String以处理shell命令中的路径
extension String {
    // 已有的escaped()方法...
    
    // 处理路径中的特殊字符（包括中文）
    func escapedPath() -> String {
        return self.replacingOccurrences(of: " ", with: "\\ ")
            .replacingOccurrences(of: "(", with: "\\(")
            .replacingOccurrences(of: ")", with: "\\)")
            .replacingOccurrences(of: "[", with: "\\[")
            .replacingOccurrences(of: "]", with: "\\]")
            .replacingOccurrences(of: "'", with: "\\'")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "&", with: "\\&")
            .replacingOccurrences(of: "|", with: "\\|")
            .replacingOccurrences(of: ";", with: "\\;")
            .replacingOccurrences(of: "<", with: "\\<")
            .replacingOccurrences(of: ">", with: "\\>")
            .replacingOccurrences(of: "$", with: "\\$")
            .replacingOccurrences(of: "`", with: "\\`")
    }
}

