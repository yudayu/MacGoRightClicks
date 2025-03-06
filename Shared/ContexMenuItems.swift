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
            os_log(.info, "加载菜单项失败: \(error)")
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
            print("保存菜单项失败: \(error)")
        }
    }
    
    // MARK: CopyAndMoveItems
    public static func defaultCopyAndMoveItems() -> [CopyAndMoveItem] {
            return [
                CopyAndMoveItem(path: "~/Downloads"),
                CopyAndMoveItem(path: "~/Pictures"),
                CopyAndMoveItem(path: "~/Music"),
                CopyAndMoveItem(path: "~/Movies"),
                CopyAndMoveItem(path: "~/Documents"),
                CopyAndMoveItem(path: "~/Desktop"),
            ]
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
            os_log(.info, "加载菜单项失败: \(error)")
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
            print("保存菜单项失败: \(error)")
        }
    }
    
    // MARK: QuickAccessItems
    public static func defaultQuickAccessItems() -> [QuickAccessItem] {
            return [
                QuickAccessItem(path: "~/Downloads"),
                QuickAccessItem(path: "~/Pictures"),
                QuickAccessItem(path: "~/Music"),
                QuickAccessItem(path: "~/Movies"),
                QuickAccessItem(path: "~/Documents"),
                QuickAccessItem(path: "~/Desktop"),
                QuickAccessItem(path: "/Applications"),
                QuickAccessItem(icon: "", title: "Google", path: "https://google.com", type: .webLink),
            ]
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
            os_log(.info, "加载菜单项失败: \(error)")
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
            print("保存菜单项失败: \(error)")
        }
    }
    
    // MARK: ContexMenuItems
    
    public static func defaultMenuItems() -> [MenuItem] {
        let subMenuItem1 = SubMenuItem(icon: nil, title: "MD5", actionType: .md5Hash, isEnabled: true)
        let subMenuItem2 = SubMenuItem(icon: nil, title: "SHA1", actionType: .sha1Hash, isEnabled: true)
        let subMenuItem3 = SubMenuItem(icon: nil, title: "SHA256", actionType: .sha256Hash, isEnabled: true)
        let subMenuItem4 = SubMenuItem(icon: nil, title: "SHA512", actionType: .sha512Hash, isEnabled: true)
        
        let screenCaptureSubMenuItem1 = SubMenuItem(icon: "icon_screenshot", title: "截图保存到剪贴板", actionType: .screenshot2clipboard, isEnabled: true)
        let screenCaptureSubMenuItem2 = SubMenuItem(icon: "icon_screenshot", title: "截图保存到桌面", actionType: .screenshot2desktop, isEnabled: true)
        let screenCaptureSubMenuItem3 = SubMenuItem(icon: "icon_screenshot", title: "截图保存到文件夹", actionType: .screenshot2folder, isEnabled: true)
        let screenCaptureSubMenuItem4 = SubMenuItem(icon: "icon_screenrecording", title: "录屏保存到文件夹", actionType: .video2folder, isEnabled: true)
        
        return [
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_sendtodesktop")!,
                title: "发送快捷方式到桌面",
                isEnabled: true,
                actionType: .sendToDesktop,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.single, .or([.file, .folder])])]  // (file OR folder) AND single
            ),
            
            MenuItem(
                icon: NSImage(named: "icon_modifyopeningmethod")!,
                title: "打开方式",
                isEnabled: true,
                actionType: .openWith,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.file, .single])]// file AND single
            ),
            
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_fileinformation")!,
                title: "文件信息",
                isEnabled: true,
                actionType: .fileInfo,
                selectedOption: nil,
                type: .withSubMenu,
                dropdownOptions: nil,
                displayConditions: [.and([.file, .single])], // file AND single
                subMenuItems: [subMenuItem1, subMenuItem2, subMenuItem3, subMenuItem4]
            ),
            
            MenuItem(icon: NSImage(named: "screencapture")!, title: "录屏截屏", isEnabled: true, actionType: .screencapture, selectedOption: nil, type: .withButton, dropdownOptions: nil, displayConditions: [.emptySpace], subMenuItems: [screenCaptureSubMenuItem1, screenCaptureSubMenuItem2, screenCaptureSubMenuItem3, screenCaptureSubMenuItem4]),
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_airdrop")!, title: "隔空投送", isEnabled: true, actionType: .airdrop, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.file, .folder]),
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_copyname")!, title: "拷贝文件（夹）名称", isEnabled: true, actionType: .copyName, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.and([.single, .or([.file, .folder])])] ),
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_createanewfolderbyname")!, title: "根据文件名新建文件夹", isEnabled: true, actionType: .createFolder, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.and([.file, .single])]),
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_cut")!, title: "剪切", isEnabled: true, actionType: .cut, selectedOption: nil, type: .withDropdown, dropdownOptions: ["剪切时不隐藏选中的文件", "剪切时隐藏选中的文件"], dropdownSeletedIndex: 1, displayConditions: [.file, .folder]),
            MenuItem(icon: NSImage(named: "icon_paste")!, title: "粘贴", isEnabled: true, actionType: .paste, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.and([.emptySpace, .hasCutFiles])]),
            MenuItem(icon: NSImage(named: "拷贝文件夹路径")!, title: "拷贝文件（夹）路径", isEnabled: true, actionType: .copyPath, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions:  [.and([.single, .or([.file, .folder])])] ),
            
    
            MenuItem(icon: NSImage(named: "添加到快速访问")!, title: "添加到快速访问", isEnabled: true, actionType: .addToQuickAccess, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.and([.folder, .single])]),
            
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_del")!, title: "彻底删除", isEnabled: true, actionType: .delete, selectedOption: nil, type: .withDropdown, dropdownOptions: ["需要再次确认", "不需要再次确认"], dropdownSeletedIndex: 0, displayConditions: [.file, .folder, .multiple]),
             
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_Authorize")!, title: "授予选择的文件写入权限", isEnabled: true, actionType: .authorize, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.file, .folder]),
            
            
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_show")!, title: "取消隐藏所有文件", isEnabled: true, actionType: .showHiddenFiles, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.emptySpace]),
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_hide")!, title: "隐藏所有文件", isEnabled: true, actionType: .hideFiles, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.emptySpace]),
            MenuItem(icon: NSImage(named: "rightclicksettings_icon_enterterminal")!, title: "进入终端", isEnabled: true, actionType: .openTerminal, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.emptySpace]),
    
            MenuItem(icon: NSImage(named: "heic")!, 
                    title: "转为jpg格式图片", 
                    isEnabled: true, 
                    actionType: .convertToJPG, 
                    selectedOption: nil, 
                    type: .regular, 
                    dropdownOptions: nil, 
                    displayConditions: [.and([.single, .image, .not(.imageFormat("jpg"))])]),
         MenuItem(icon: NSImage(named: "heic")!, 
                 title: "转为heic格式图片", 
                 isEnabled: true, 
                 actionType: .convertToHEIC, 
                 selectedOption: nil, 
                 type: .regular, 
                 dropdownOptions: nil, 
                 displayConditions: [.and([.single, .image, .not(.imageFormat("heic"))])]),
            MenuItem(icon: NSImage(named: "heic")!,
                    title: "转为png格式图片", 
                    isEnabled: true, 
                    actionType: .convertToPNG, 
                    selectedOption: nil, 
                    type: .regular, 
                    dropdownOptions: nil, 
                    displayConditions: [.and([.single, .image, .not(.imageFormat("png"))])]),
            MenuItem(icon: NSImage(named: "right_icon_convertformaticons")!, title: "转为icns格式", isEnabled: true, actionType: .convertToICNS, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.and([.single, .image, .imageFormat("png")])]),
            MenuItem(icon: NSImage(named: "right_icon_macicons")!, title: "转为Mac的图标集", isEnabled: true, actionType: .convertToMacIconSet, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.and([.single, .image, .imageFormat("png")])]),
            MenuItem(icon: NSImage(named: "转为 iOS的图标集")!, title: "转为iOS的图标集", isEnabled: true, actionType: .convertToIOSIconSet, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.and([.single, .image, .imageFormat("png")])]),
// 不需要            MenuItem(icon: NSImage(named: "压缩为7z")!, title: "压缩为7z", isEnabled: true, actionType: .compressTo7z, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.file, .folder]),
            MenuItem(icon: NSImage(named: "压缩为 zip")!, title: "压缩为zip", isEnabled: true, actionType: .compressToZip, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.file, .folder]),
            MenuItem(icon: NSImage(named: "解压到当前文件夹")!, title: "解压到当前文件夹", isEnabled: true, actionType: .extract, selectedOption: nil, type: .regular, dropdownOptions: nil, displayConditions: [.and([.archive, .single])]),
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
            os_log(.info, "加载菜单项失败: \(error)")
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
            print("保存菜单项失败: \(error)")
        }
    }
    
    // MARK: QuickLaunch
    public static var QuickLaunchItems: [QuickLaunchItem] = []
    
    public static func defaultQuickLaunchItems() -> [QuickLaunchItem] {
        return [ QuickLaunchItem(path: "/Applications/Safari.app")!,
                 QuickLaunchItem(path: "/System/Applications/Notes.app")!,
                 QuickLaunchItem(path: "/System/Applications/Mail.app")!,
                 QuickLaunchItem(path: "/System/Applications/Messages.app")!,
                 QuickLaunchItem(path: "/System/Applications/FaceTime.app")!,
                 QuickLaunchItem(path: "/System/Applications/Photos.app")!,
                 QuickLaunchItem(path: "/System/Applications/Calendar.app")!,
                 QuickLaunchItem(path: "/System/Applications/Reminders.app")!,
        ]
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
