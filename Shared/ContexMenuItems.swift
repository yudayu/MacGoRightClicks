//
//  ContexMenuItems.swift
//  MacGo右键
//
//  Created by Yu Dayu on 2025/2/23.
//

import Foundation
import Cocoa
import OSLog

class ContexMenuItems {
    
    // MARK: NewFile
    public static func defaultNewFileItems() -> [NewFileItem] {
        return [
            NewFileItem(fileType: .newFile),
            NewFileItem(fileType: .TXT),
            NewFileItem(fileType: .RTF),
            NewFileItem(fileType: .Word),
            NewFileItem(fileType: .Excel),
            NewFileItem(fileType: .PPT),
            NewFileItem(fileType: .WPS_Word),
            NewFileItem(fileType: .WPS_Excel),
            NewFileItem(fileType: .WPS_PPT),
            NewFileItem(fileType: .Pages),
            NewFileItem(fileType: .Numbers),
            NewFileItem(fileType: .Keynote),
            NewFileItem(fileType: .AI),
            NewFileItem(fileType: .PSD),
            NewFileItem(fileType: .XML),
        ]
    }
    
    public static func loadNewFileItems() -> [NewFileItem] {
        // 使用 App Group 的 UserDefaults
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
              let data = sharedDefaults.data(forKey: UserDefaultsKeys.newFileItems) else {
            return defaultNewFileItems()  // 返回默认菜单项
        }
        
        do {
            let decoder = JSONDecoder()
            return try decoder.decode([NewFileItem].self, from: data)
        } catch {
//            os_log(.info, NSLocalizedString("加载菜单项失败: %@", comment: "Load menu items failed"), error)
            return defaultNewFileItems()
        }
    }
    
    public static func saveNewFileItems(_ menuItems :[NewFileItem]) {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(menuItems)
            // 使用 App Group 的 UserDefaults
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                sharedDefaults.set(data, forKey: UserDefaultsKeys.newFileItems)
                sharedDefaults.synchronize() // 确保立即写入
                
                DistributedNotificationCenter.default().postNotificationName(
                    .newFileItemsUpdated,
                    object: nil
                )
            }
        } catch {
            print(NSLocalizedString("保存菜单项失败: %@", comment: "Save menu items failed"), error)
        }
    }
    
    // MARK: CopyAndMoveItems
    public static func defaultCopyAndMoveItems() -> [CopyAndMoveItem] {
        // 创建带有本地化名称的项目
        let paths = ["~/Downloads", "~/Pictures", "~/Music", "~/Movies", "~/Documents", "~/Desktop"]
        var items: [CopyAndMoveItem] = []
        
        for path in paths {
            // 将带波浪号的路径转换为绝对路径
            let absolutePath: String
            
            if path.hasPrefix("~/") {
                // 使用 getpwuid 获取真实的用户主目录
                if let pw = getpwuid(getuid()) {
                    let homeDir = String(cString: pw.pointee.pw_dir)
                    let relativePath = String(path.dropFirst(2)) // 移除 "~/"
                    absolutePath = (homeDir as NSString).appendingPathComponent(relativePath)
                } else {
                    absolutePath = path
                    print(NSLocalizedString("无法获取用户主目录", comment: "Unable to get user home directory"))
                }
            } else {
                absolutePath = path
            }
            
            // 获取文件夹的本地化名称
            let url = URL(fileURLWithPath: absolutePath)
            var localizedName: String?
            do {
                let resourceValues = try url.resourceValues(forKeys: [.localizedNameKey])
                localizedName = resourceValues.localizedName
            } catch {
                print(NSLocalizedString("错误: %@", comment: "Error message"), error)
            }
            
            // 创建项目，使用本地化名称或原始名称
            if let localizedName = localizedName {
                let folderIcon = NSWorkspace.shared.icon(forFile: absolutePath)
                let resizedIcon = resizeIcon(folderIcon, to: NSSize(width: 20, height: 20))
                let iconPath = saveIconToSandbox(resizedIcon, withName: localizedName)
                items.append(CopyAndMoveItem(icon: iconPath, title: localizedName, path: path))
            } else {
                items.append(CopyAndMoveItem(path: path))
            }
        }
        
        return items
    }
    
    public static func loadCopyAndMoveItems() -> [CopyAndMoveItem] {
        // 使用 App Group 的 UserDefaults
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
              let data = sharedDefaults.data(forKey: UserDefaultsKeys.copyAndMoveItems) else {
            return defaultCopyAndMoveItems()  // 返回默认菜单项
        }
        
        do {
            let decoder = JSONDecoder()
            return try decoder.decode([CopyAndMoveItem].self, from: data)
        } catch {
//            os_log(.info, NSLocalizedString("加载菜单项失败: %@", comment: "Load menu items failed"), error)
            return defaultCopyAndMoveItems()
        }
    }
    
    public static func saveCopyAndMoveItems(_ menuItems :[CopyAndMoveItem]) {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(menuItems)
            // 使用 App Group 的 UserDefaults
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                sharedDefaults.set(data, forKey: UserDefaultsKeys.copyAndMoveItems)
                sharedDefaults.synchronize() // 确保立即写入
                
                DistributedNotificationCenter.default().postNotificationName(
                    .copyAndMoveItemsUpdated,
                    object: nil
                )
            }
        } catch {
            print(NSLocalizedString("保存菜单项失败: %@", comment: "Save menu items failed"), error)
        }
    }
    
    // MARK: QuickAccessItems
    public static func defaultQuickAccessItems() -> [QuickAccessItem] {
        // 创建带有本地化名称的文件夹项目
        let folderPaths = ["~/Downloads", "~/Pictures", "~/Music", "~/Movies", "~/Documents", "~/Desktop", "/Applications"]
        var items: [QuickAccessItem] = []
        
        for path in folderPaths {
            // 将带波浪号的路径转换为绝对路径
            let absolutePath: String
            
            if path.hasPrefix("~/") {
                // 使用 getpwuid 获取真实的用户主目录
                if let pw = getpwuid(getuid()) {
                    let homeDir = String(cString: pw.pointee.pw_dir)
                    let relativePath = String(path.dropFirst(2)) // 移除 "~/"
                    absolutePath = (homeDir as NSString).appendingPathComponent(relativePath)
                } else {
                    absolutePath = path
                    print(NSLocalizedString("无法获取用户主目录", comment: "Unable to get user home directory"))
                }
            } else {
                absolutePath = path
            }
            
            // 获取文件夹的本地化名称
            let url = URL(fileURLWithPath: absolutePath)
            var localizedName: String?
            do {
                let resourceValues = try url.resourceValues(forKeys: [.localizedNameKey])
                localizedName = resourceValues.localizedName
            } catch {
                print(NSLocalizedString("错误: %@", comment: "Error message"), error)
            }
            
            // 创建项目，使用本地化名称或原始名称
            if let localizedName = localizedName {
                let folderIcon = NSWorkspace.shared.icon(forFile: absolutePath)
                let resizedIcon = resizeIcon(folderIcon, to: NSSize(width: 20, height: 20))
                let iconPath = saveIconToSandbox(resizedIcon, withName: localizedName)
                items.append(QuickAccessItem(icon: iconPath, title: localizedName, path: path, type: .folder))
            } else {
                items.append(QuickAccessItem(path: path))
            }
        }
        
        // 添加网页链接
        items.append(QuickAccessItem(icon: "", title: "Google", path: "https://google.com", type: .webLink))
        
        return items
    }
    
    public static func loadQuickAccessItems() -> [QuickAccessItem] {
        // 使用 App Group 的 UserDefaults
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
              let data = sharedDefaults.data(forKey: UserDefaultsKeys.quickAccessItems) else {
            return defaultQuickAccessItems()  // 返回默认菜单项
        }
        
        do {
            let decoder = JSONDecoder()
            return try decoder.decode([QuickAccessItem].self, from: data)
        } catch {
//            os_log(.info, NSLocalizedString("加载菜单项失败: %@", comment: "Load menu items failed"), error)
            return defaultQuickAccessItems()
        }
    }
    
    public static func saveQuickAccessItems(_ menuItems :[QuickAccessItem]) {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(menuItems)
            // 使用 App Group 的 UserDefaults
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                sharedDefaults.set(data, forKey: UserDefaultsKeys.quickAccessItems)
                sharedDefaults.synchronize() // 确保立即写入
                
                DistributedNotificationCenter.default().postNotificationName(
                    .quickAccessItemsUpdated,
                    object: nil
                )
            }
        } catch {
            print(NSLocalizedString("保存菜单项失败: %@", comment: "Save menu items failed"), error)
        }
    }
    
    // MARK: ContexMenuItems
    
    public static func defaultMenuItems() -> [MenuItem] {
        let subMenuItem1 = SubMenuItem(icon: nil, title: "MD5", actionType: .md5Hash, isEnabled: true)
        let subMenuItem2 = SubMenuItem(icon: nil, title: "SHA1", actionType: .sha1Hash, isEnabled: true)
        let subMenuItem3 = SubMenuItem(icon: nil, title: "SHA256", actionType: .sha256Hash, isEnabled: true)
        let subMenuItem4 = SubMenuItem(icon: nil, title: "SHA512", actionType: .sha512Hash, isEnabled: true)
        
        let screenCaptureSubMenuItem1 = SubMenuItem(icon: "icon_screenshot", title: NSLocalizedString("截图保存到剪贴板", comment: "Screenshot to clipboard menu item"), actionType: .screenshot2clipboard, isEnabled: true)
        let screenCaptureSubMenuItem2 = SubMenuItem(icon: "icon_screenshot", title: NSLocalizedString("截图保存到桌面", comment: "Screenshot to desktop menu item"), actionType: .screenshot2desktop, isEnabled: true)
        let screenCaptureSubMenuItem3 = SubMenuItem(icon: "icon_screenshot", title: NSLocalizedString("截图保存到文件夹", comment: "Screenshot to folder menu item"), actionType: .screenshot2folder, isEnabled: true)
        let screenCaptureSubMenuItem4 = SubMenuItem(icon: "icon_screenrecording", title: NSLocalizedString("录屏保存到文件夹", comment: "Screen recording to folder menu item"), actionType: .video2folder, isEnabled: true)
        
        return [
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_sendtodesktop")!,
                title: NSLocalizedString("发送快捷方式到桌面", comment: "Send shortcut to desktop menu item"),
                isEnabled: true,
                actionType: .sendToDesktop,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.single, .or([.file, .folder])])]  // (file OR folder) AND single
            ),
            
            MenuItem(
                icon: NSImage(named: "icon_modifyopeningmethod")!,
                title: NSLocalizedString("打开方式", comment: "Open with menu item"),
                isEnabled: true,
                actionType: .openWith,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.file, .single])]// file AND single
            ),
            
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_fileinformation")!,
                title: NSLocalizedString("文件信息", comment: "File info menu item"),
                isEnabled: true,
                actionType: .fileInfo,
                selectedOption: nil,
                type: .withSubMenu,
                dropdownOptions: nil,
                displayConditions: [.and([.file, .single])], // file AND single
                subMenuItems: [subMenuItem1, subMenuItem2, subMenuItem3, subMenuItem4]
            ),
            
            MenuItem(icon: NSImage(named: "screencapture")!, title: NSLocalizedString("录屏截屏", comment: "Screen capture menu item"), isEnabled: true, actionType: .screencapture, selectedOption: nil, type: .withButton, dropdownOptions: nil, displayConditions: [.emptySpace], subMenuItems: [screenCaptureSubMenuItem1, screenCaptureSubMenuItem2, screenCaptureSubMenuItem3, screenCaptureSubMenuItem4]),
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_airdrop")!, title: NSLocalizedString("隔空投送", comment: "AirDrop menu item"), isEnabled: true, actionType: .airdrop, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.file, .folder]),
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_copyname")!, title: NSLocalizedString("拷贝文件（夹）名称", comment: "Copy file/folder name menu item"), isEnabled: true, actionType: .copyName, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.and([.single, .or([.file, .folder])])] ),
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_createanewfolderbyname")!, title: NSLocalizedString("根据文件名新建文件夹", comment: "Create folder from filename menu item"), isEnabled: true, actionType: .createFolder, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.and([.file, .single])]),
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_cut")!, title: NSLocalizedString("剪切", comment: "Cut menu item"), isEnabled: true, actionType: .cut, selectedOption: nil, type: .withDropdown, dropdownOptions: [
                NSLocalizedString("剪切时不隐藏选中的文件", comment: "Do not hide selected files when cutting"),
                NSLocalizedString("剪切时隐藏选中的文件", comment: "Hide selected files when cutting")
            ], dropdownSeletedIndex: 1, displayConditions: [.file, .folder]),
            MenuItem(icon: NSImage(named: "icon_paste")!, title: NSLocalizedString("粘贴", comment: "Paste menu item"), isEnabled: true, actionType: .paste, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.and([.emptySpace, .hasCutFiles])]),
            MenuItem(icon: NSImage(named: "拷贝文件夹路径")!, title: NSLocalizedString("拷贝文件（夹）路径", comment: "Copy file/folder path menu item"), isEnabled: true, actionType: .copyPath, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions:  [.and([.single, .or([.file, .folder])])] ),
            
    
            MenuItem(icon: NSImage(named: "添加到快速访问")!, title: NSLocalizedString("添加到快速访问", comment: "Add to quick access menu item"), isEnabled: true, actionType: .addToQuickAccess, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.and([.folder, .single])]),
            
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_del")!, title: NSLocalizedString("彻底删除", comment: "Delete permanently menu item"), isEnabled: true, actionType: .delete, selectedOption: nil, type: .withDropdown, dropdownOptions: [
                NSLocalizedString("需要再次确认", comment: "Require confirmation"),
                NSLocalizedString("不需要再次确认", comment: "No confirmation required")
            ], dropdownSeletedIndex: 0, displayConditions: [.file, .folder, .multiple]),
             
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_Authorize")!, title: NSLocalizedString("授予选择的文件写入权限", comment: "Grant write permission menu item"), isEnabled: true, actionType: .authorize, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.file, .folder]),
            
            
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_show")!, title: NSLocalizedString("取消隐藏所有文件", comment: "Show all hidden files menu item"), isEnabled: true, actionType: .showHiddenFiles, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.emptySpace]),
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_hide")!, title: NSLocalizedString("隐藏所有文件", comment: "Hide all files menu item"), isEnabled: true, actionType: .hideFiles, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.emptySpace]),
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_enterterminal")!, title: NSLocalizedString("进入终端", comment: "Open terminal menu item"), isEnabled: true, actionType: .openTerminal, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.emptySpace]),
    
            MenuItem(icon: NSImage(named: "heic")!, 
                    title: NSLocalizedString("转为jpg格式图片", comment: "Convert to JPG menu item"), 
                    isEnabled: true, 
                    actionType: .convertToJPG, 
                    selectedOption: nil, 
                    type: .regular, 
                    dropdownOptions: nil, 
                    displayConditions: [.and([.single, .image, .not(.imageFormat("jpg"))])]),
         MenuItem(icon: NSImage(named: "heic")!, 
                 title: NSLocalizedString("转为heic格式图片", comment: "Convert to HEIC menu item"), 
                 isEnabled: true, 
                 actionType: .convertToHEIC, 
                 selectedOption: nil, 
                 type: .regular, 
                 dropdownOptions: nil, 
                 displayConditions: [.and([.single, .image, .not(.imageFormat("heic"))])]),
            MenuItem(icon: NSImage(named: "heic")!,
                    title: NSLocalizedString("转为png格式图片", comment: "Convert to PNG menu item"), 
                    isEnabled: true, 
                    actionType: .convertToPNG, 
                    selectedOption: nil, 
                    type: .regular, 
                    dropdownOptions: nil, 
                    displayConditions: [.and([.single, .image, .not(.imageFormat("png"))])]),
            MenuItem(icon: NSImage(named: "right_icon_convertformaticons")!, title: NSLocalizedString("转为icns格式", comment: "Convert to ICNS menu item"), isEnabled: true, actionType: .convertToICNS, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.and([.single, .image, .imageFormat("png")])]),
            MenuItem(icon: NSImage(named: "right_icon_macicons")!, title: NSLocalizedString("转为Mac的图标集", comment: "Convert to Mac icon set menu item"), isEnabled: true, actionType: .convertToMacIconSet, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.and([.single, .image, .imageFormat("png")])]),
            MenuItem(icon: NSImage(named: "转为 iOS的图标集")!, title: NSLocalizedString("转为iOS的图标集", comment: "Convert to iOS icon set menu item"), isEnabled: true, actionType: .convertToIOSIconSet, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.and([.single, .image, .imageFormat("png")])]),
// 不需要            MenuItem(icon: NSImage(named: "压缩为7z")!, title: "压缩为7z", isEnabled: true, actionType: .compressTo7z, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.file, .folder]),
            MenuItem(icon: NSImage(named: "压缩为 zip")!, title: NSLocalizedString("压缩为zip", comment: "Compress to ZIP menu item"), isEnabled: true, actionType: .compressToZip, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.file, .folder]),
            MenuItem(icon: NSImage(named: "解压到当前文件夹")!, title: NSLocalizedString("解压到当前文件夹", comment: "Extract here menu item"), isEnabled: true, actionType: .extract, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.and([.archive, .single])]),
// 不需要           MenuItem(icon: NSImage(named: "right_icon_Convertqr")!, title: "转成二维码", isEnabled: true, actionType: .convertToQR, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.file, .folder])
        ]
    }
    
    public static func checkSharedMenusAvailable() -> Bool {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
              let _ = sharedDefaults.data(forKey: UserDefaultsKeys.menuItems) else {
            return false
        }
        return true
    }
    
    public static func checkSharedQuickAccessAvailable() -> Bool {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
              let _ = sharedDefaults.data(forKey: UserDefaultsKeys.quickAccessItems) else {
            return false
        }
        return true
    }
    
    public static func checkSharedQuickLaunchAvailable() -> Bool {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
              let _ = sharedDefaults.data(forKey: UserDefaultsKeys.quickLauchItems) else {
            return false
        }
        return true
    }
    
    public static func checkSharedCopyAndMoveAvailable() -> Bool {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
              let _ = sharedDefaults.data(forKey: UserDefaultsKeys.copyAndMoveItems) else {
            return false
        }
        return true
    }
    
    public static func checkSharedNewFileAvailable() -> Bool {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
              let _ = sharedDefaults.data(forKey: UserDefaultsKeys.newFileItems) else {
            return false
        }
        return true
    }
    
    public static func loadMenuItems() -> [MenuItem] {
        // 使用 App Group 的 UserDefaults
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
              let data = sharedDefaults.data(forKey: UserDefaultsKeys.menuItems) else {
            return defaultMenuItems()  // 返回默认菜单项
        }
        
        do {
            let decoder = JSONDecoder()
            return try decoder.decode([MenuItem].self, from: data)
        } catch {
//            os_log(.info, NSLocalizedString("加载菜单项失败: %@", comment: "Load menu items failed"), error)
            return defaultMenuItems()
        }
    }
    
    public static func saveMenuItems(_ menuItems :[MenuItem]) {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(menuItems)
            // 使用 App Group 的 UserDefaults
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                sharedDefaults.set(data, forKey: UserDefaultsKeys.menuItems)
                sharedDefaults.synchronize() // 确保立即写入
                
                DistributedNotificationCenter.default().postNotificationName(
                    .menuItemsUpdated,
                    object: nil
                )
            }
        } catch {
            print(NSLocalizedString("保存菜单项失败: %@", comment: "Save menu items failed"), error)
        }
    }
    
    // MARK: QuickLaunch
    public static var QuickLaunchItems: [QuickLaunchItem] = []
    
    public static func defaultQuickLaunchItems() -> [QuickLaunchItem] {
        // 应用程序路径列表
        let appPaths = [
            "/Applications/Safari.app",
            "/System/Applications/Notes.app",
            "/System/Applications/Mail.app",
            "/System/Applications/Messages.app",
            "/System/Applications/FaceTime.app",
            "/System/Applications/Photos.app",
            "/System/Applications/Calendar.app",
            "/System/Applications/Reminders.app"
        ]
        
        var items: [QuickLaunchItem] = []
        
        for path in appPaths {
            // 获取应用程序的绝对路径
            let absolutePath = path
            
            // 创建 URL 对象
            let url = URL(fileURLWithPath: absolutePath)
            
            // 获取应用程序的本地化名称
            var localizedName: String?
            do {
                let resourceValues = try url.resourceValues(forKeys: [.localizedNameKey])
                localizedName = resourceValues.localizedName
            } catch {
                print("Error: \(error)")
            }
            
            // 如果找不到本地化名称，则使用文件名
            let title = localizedName ?? url.deletingPathExtension().lastPathComponent
            
            // 获取应用图标
            let appIcon = NSWorkspace.shared.icon(forFile: absolutePath)
            let resizedIcon = resizeIcon(appIcon, to: NSSize(width: 20, height: 20))
            let iconPath = saveIconToSandbox(resizedIcon, withName: title)
            
            // 创建带有本地化名称的 QuickLaunchItem
            let item = QuickLaunchItem(
                icon: iconPath,
                title: title,
                path: path,
                isEnabled: true,
                isShowInMainMenu: false
            )
            
            items.append(item)
        }
        
        return items
    }
    
    public static func loadQuickLaunchItems() -> [QuickLaunchItem] {
        // 使用 App Group 的 UserDefaults
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
              let data = sharedDefaults.data(forKey: UserDefaultsKeys.quickLauchItems) else {
            return defaultQuickLaunchItems()
        }
        
        do {
            let decoder = JSONDecoder()
            return try decoder.decode([QuickLaunchItem].self, from: data)
        } catch {
            os_log(.info, "加载菜单项失败: \(error)")
            return defaultQuickLaunchItems()
        }
    }
    
    public static func saveQuickLaunchItems(_ menuItems :[QuickLaunchItem]) {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(menuItems)
            // 使用 App Group 的 UserDefaults
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                sharedDefaults.set(data, forKey: UserDefaultsKeys.quickLauchItems)
                sharedDefaults.synchronize() // 确保立即写入
                
                DistributedNotificationCenter.default().postNotificationName(
                    .quickLaunchItemsUpdated,
                    object: nil
                )
            }
        } catch {
            print("保存菜单项失败: \(error)")
        }
    }
    
    public static func createDefaultMenuItems() {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(true, forKey: UserDefaultsKeys.quickLauchEnable)
            sharedDefaults.set(true, forKey: UserDefaultsKeys.quickLauchIconEnable)
            
            sharedDefaults.set(true, forKey: UserDefaultsKeys.quickAccessEnable)
            sharedDefaults.set(true, forKey: UserDefaultsKeys.quickAccessIconEnable)
            
            sharedDefaults.set(true, forKey: UserDefaultsKeys.copyAndMoveEnable)
            sharedDefaults.set(true, forKey: UserDefaultsKeys.copyAndMoveIconEnable)
            
            sharedDefaults.set(true, forKey: UserDefaultsKeys.newFileEnable)
            sharedDefaults.set(true, forKey: UserDefaultsKeys.newFileIconEnable)
            
        }
            
        saveMenuItems(defaultMenuItems())
        saveQuickLaunchItems(defaultQuickLaunchItems())
        saveQuickAccessItems(defaultQuickAccessItems())
        saveCopyAndMoveItems(defaultCopyAndMoveItems())
        saveNewFileItems(defaultNewFileItems())
        
    }
    
    public static func resizeIcon(_ icon: NSImage, to size: NSSize) -> NSImage {
        let resizedIcon = NSImage(size: size)
        resizedIcon.lockFocus()
        icon.draw(in: NSRect(origin: .zero, size: size),
                  from: NSRect(origin: .zero, size: icon.size),
                  operation: .sourceOver,
                  fraction: 1.0)
        resizedIcon.unlockFocus()
        return resizedIcon
    }
    
    // 辅助方法：保存图标到沙盒
    public static func saveIconToSandbox(_ icon: NSImage, withName name: String) -> String {
        let fileManager = FileManager.default
        guard let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return ""
        }
        
        // 创建应用支持目录
        let appDirectory = appSupport.appendingPathComponent("MacGoRightClicks/Icons")
        try? fileManager.createDirectory(at: appDirectory, withIntermediateDirectories: true)
        
        // 生成唯一的文件名
        let fileName = "\(name)_\(UUID().uuidString).png"
        let fileURL = appDirectory.appendingPathComponent(fileName)
        
        // 将图标保存为PNG
        if let pngData = icon.tiffRepresentation,
           let bitmap = NSBitmapImageRep(data: pngData),
           let pngData = bitmap.representation(using: .png, properties: [:]) {
            try? pngData.write(to: fileURL)
            return fileURL.path
        }
        
        return ""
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

