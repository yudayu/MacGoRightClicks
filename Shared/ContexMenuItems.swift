//
//  ContexMenuItems.swift
//  MacGo右键
//
//  Created by Yu Dayu on 2025/2/23.
//

import Foundation
import Cocoa
import OSLog

// MARK: - 录屏/截屏操作类型
public enum ScreenCaptureActionType: String, Codable, CaseIterable {
    case screenRecording = "screenRecording"
    case screenshot = "screenshot"
    case screenshotSaveAs = "screenshotSaveAs"
    
    var displayName: String {
        switch self {
        case .screenRecording:
            return "录屏"
        case .screenshot:
            return "截图"
        case .screenshotSaveAs:
            return "截图并保存到..."
        }
    }
    
    var iconName: String {
        switch self {
        case .screenRecording:
            return "video"
        case .screenshot:
            return "camera"
        case .screenshotSaveAs:
            return "camera"
        }
    }
}

// MARK: - 录屏/截屏菜单项
public struct ScreenCaptureItem: Codable, Equatable, Identifiable {
    public var id: UUID
    var isEnabled: Bool
    let titleKey: String  // 存储本地化键而不是本地化后的字符串
    var actionType: ScreenCaptureActionType
    var storagePath: String
    
    // 计算属性：动态获取本地化标题
    public var title: String {
        let localized = LocalizationManager.shared.localizedString(titleKey, comment: "")
        // 支持“截图并保存到 %@”这类格式化文案：当有 storagePath 时，用文件夹名称替换 %@
        if localized.contains("%@"), !storagePath.isEmpty {
            let folderName = ScreenCaptureItem.displayFolderName(for: storagePath)
            // 不依赖 String(format:)（避免格式化资源/locale 异常时仍显示 %@）
            return localized.replacingOccurrences(of: "%@", with: folderName)
        }
        return localized
    }
    
    init(id: UUID = UUID(), isEnabled: Bool = true, title: String, actionType: ScreenCaptureActionType, storagePath: String = "") {
        self.id = id
        self.isEnabled = isEnabled
        self.titleKey = title  // 存储原始键，不进行本地化
        self.actionType = actionType
        self.storagePath = storagePath
    }
    
    // 兼容历史数据：旧版本没有持久化 id，这里做向后兼容
    enum CodingKeys: String, CodingKey {
        case id, isEnabled, titleKey, actionType, storagePath
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = (try? container.decode(UUID.self, forKey: .id)) ?? UUID()
        self.isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        self.titleKey = try container.decode(String.self, forKey: .titleKey)
        self.actionType = try container.decode(ScreenCaptureActionType.self, forKey: .actionType)
        self.storagePath = try container.decode(String.self, forKey: .storagePath)
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(isEnabled, forKey: .isEnabled)
        try container.encode(titleKey, forKey: .titleKey)
        try container.encode(actionType, forKey: .actionType)
        try container.encode(storagePath, forKey: .storagePath)
    }
    
    private static func displayFolderName(for rawPath: String) -> String {
        var path = rawPath
        // 展开 ~/
        if path.hasPrefix("~/"), let pw = getpwuid(getuid()) {
            let homeDir = String(cString: pw.pointee.pw_dir)
            let relative = String(path.dropFirst(2))
            path = (homeDir as NSString).appendingPathComponent(relative)
        }
        
        let url = URL(fileURLWithPath: path)
        do {
            let values = try url.resourceValues(forKeys: [.localizedNameKey])
            if let localizedName = values.localizedName, !localizedName.isEmpty {
                return localizedName
            }
        } catch {
            // ignore
        }
        
        // fallback：最后一级目录名
        let last = url.lastPathComponent
        return last.isEmpty ? path : last
    }
}

class ContexMenuItems {
    
    // 添加通知抑制标志
    public static var suppressNotifications = false
    
    // MARK: NewFile
    public static func defaultNewFileItems() -> [NewFileItem] {
        return [
            //NewFileItem(fileType: .newFile),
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
            NewFileItem(fileType: .MD),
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
                
                if !suppressNotifications {
                    DistributedNotificationCenter.default().postNotificationName(
                        .newFileItemsUpdated,
                        object: nil
                    )
                }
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
                let resizedIcon = resizeIcon(folderIcon, to: NSSize(width: 64, height: 64))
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
                
                if !suppressNotifications {
                    DistributedNotificationCenter.default().postNotificationName(
                        .copyAndMoveItemsUpdated,
                        object: nil
                    )
                }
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
                let resizedIcon = resizeIcon(folderIcon, to: NSSize(width: 64, height: 64))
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
                
                if !suppressNotifications {
                    DistributedNotificationCenter.default().postNotificationName(
                        .quickAccessItemsUpdated,
                        object: nil
                    )
                }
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

//        let screenCaptureSubMenuItem1 = SubMenuItem(icon: "icon_screenshot", title: NSLocalizedString("截图保存到剪贴板", comment: "Screenshot to clipboard menu item"), actionType: .screenshot2clipboard, isEnabled: true)
//        let screenCaptureSubMenuItem2 = SubMenuItem(icon: "icon_screenshot", title: NSLocalizedString("截图保存到桌面", comment: "Screenshot to desktop menu item"), actionType: .screenshot2desktop, isEnabled: true)
//        let screenCaptureSubMenuItem3 = SubMenuItem(icon: "icon_screenshot", title: NSLocalizedString("截图保存到文件夹", comment: "Screenshot to folder menu item"), actionType: .screenshot2folder, isEnabled: true)
//        let screenCaptureSubMenuItem4 = SubMenuItem(icon: "icon_screenrecording", title: NSLocalizedString("录屏保存到桌面", comment: "Screen recording to desktop menu item"), actionType: .video2folder, isEnabled: true)
        
        // 录屏/截屏功能已移至独立管理界面，不再在此处定义
        // let screenCaptureSubMenuItem1 = SubMenuItem(icon: "icon_screenshot", title: "截图保存到剪贴板", actionType: .screenshot2clipboard, isEnabled: true)
        // let screenCaptureSubMenuItem2 = SubMenuItem(icon: "icon_screenshot", title: "截图保存到桌面", actionType: .screenshot2desktop, isEnabled: true)
        // let screenCaptureSubMenuItem3 = SubMenuItem(icon: "icon_screenshot", title: "截图保存到文件夹", actionType: .screenshot2folder, isEnabled: true)
        // let screenCaptureSubMenuItem3 = SubMenuItem(icon: "icon_screenrecording", title: "录屏保存到桌面", actionType: .video2folder, isEnabled: true)

        
#if APP_STORE
        return [
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_sendtodesktop")!,
                title: "发送快捷方式到桌面",
                isEnabled: true,
                actionType: .sendToDesktop,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.single, .or([.file, .folder])])],
                comment: "Send shortcut to desktop menu item"
            ),
            
//            MenuItem(
//                icon: NSImage(named: "icon_modifyopeningmethod")!,
//                title: "打开方式",
//                isEnabled: true,
//                actionType: .openWith,
//                selectedOption: nil,
//                type: .regular,
//                dropdownOptions: nil,
//                displayConditions: [.and([.file, .single])],
//                comment: "Open with menu item"
//            ),
            
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_fileinformation")!,
                title: "文件信息",
                isEnabled: true,
                actionType: .fileInfo,
                selectedOption: nil,
                type: .withSubMenu,
                dropdownOptions: nil,
                displayConditions: [.and([.file, .single])],
                subMenuItems: [subMenuItem1, subMenuItem2, subMenuItem3, subMenuItem4],
                comment: "File info menu item"
            ),
            // 录屏/截屏功能已移至独立管理界面，不再在此处定义
            // MenuItem(
            //     icon: NSImage(named: "screencapture")!,
            //     title: "录屏截屏",
            //     isEnabled: true,
            //     actionType: .screencapture,
            //     selectedOption: nil,
            //     type: .regular,
            //     dropdownOptions: nil,
            //     displayConditions: [.emptySpace],
            //     subMenuItems: [screenCaptureSubMenuItem1, screenCaptureSubMenuItem2, screenCaptureSubMenuItem3],
            //     comment: "Screen capture menu item"
            // ),
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_airdrop")!,
                title: "隔空投送",
                isEnabled: true,
                actionType: .airdrop,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.file, .folder],
                comment: "AirDrop menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_copyname")!,
                title: "拷贝文件（夹）名称",
                isEnabled: true,
                actionType: .copyName,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.single, .or([.file, .folder, .volumes])])],
                comment: "Copy file/folder name menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_createanewfolderbyname")!,
                title: "根据文件名新建文件夹",
                isEnabled: true,
                actionType: .createFolder,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.file, .single])],
                comment: "Create folder from filename menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_cut")!,
                title: "剪切",
                isEnabled: true,
                actionType: .cut,
                selectedOption: nil,
                type: .withRadioButtons,
                dropdownOptions: [
                    "不隐藏",
                    "隐藏",
//                    NSLocalizedString("不隐藏", comment: ""),
//                    NSLocalizedString("隐藏", comment: ""),
                ],
                dropdownSelectedIndex: 1,
                displayConditions: [.file, .folder],
                comment: "Cut menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "icon_paste")!,
                title: "粘贴",
                isEnabled: true,
                actionType: .paste,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.emptySpace, .hasCutFiles])],
                comment: "Paste menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "拷贝文件夹路径")!,
                title: "拷贝文件（夹）路径",
                isEnabled: true,
                actionType: .copyPath,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.single, .or([.file, .folder, .volumes])])],
                comment: "Copy file/folder path menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "添加到快速访问")!,
                title: "添加到快速访问",
                isEnabled: true,
                actionType: .addToQuickAccess,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.single, .or([.file, .folder, .volumes])])],
                comment: "Add to quick access menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_del")!,
                title: "彻底删除",
                isEnabled: true,
                actionType: .delete,
                selectedOption: nil,
                type: .withRadioButtons,
                dropdownOptions: [
                    "需要再次确认",
                    "不需要再次确认"
//                    NSLocalizedString("需要确认", comment: ""),
//                    NSLocalizedString("不需要确认", comment: "")
                ],
                dropdownSelectedIndex: 0,
                displayConditions: [.file, .folder, .multiple],
                comment: "Delete permanently menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_Authorize")!,
                title: "授予选择的文件写入权限",
                isEnabled: true,
                actionType: .authorize,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.file, .folder],
                comment: "Grant write permission menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_show")!,
                title: "取消隐藏所有文件",
                isEnabled: true,
                actionType: .showHiddenFiles,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.emptySpace],
                comment: "Show all hidden files menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_hide")!,
                title: "隐藏所有文件",
                isEnabled: true,
                actionType: .hideFiles,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.emptySpace],
                comment: "Hide all files menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_enterterminal")!,
                title: "打开终端",
                isEnabled: true,
                actionType: .openTerminal,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.emptySpace],
                comment: "Open terminal menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "heic")!,
                title: "转为jpg格式图片",
                isEnabled: true,
                actionType: .convertToJPG,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.single, .image, .not(.imageFormat("jpg"))])],
                comment: "Convert to JPG menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "heic")!,
                title: "转为heic格式图片",
                isEnabled: true,
                actionType: .convertToHEIC,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.single, .image, .not(.imageFormat("heic"))])],
                comment: "Convert to HEIC menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "heic")!,
                title: "转为png格式图片",
                isEnabled: true,
                actionType: .convertToPNG,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.single, .image, .not(.imageFormat("png"))])],
                comment: "Convert to PNG menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "right_icon_convertformaticons")!,
                title: "转为icns格式",
                isEnabled: true,
                actionType: .convertToICNS,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.single, .image, .imageFormat("png")])],
                comment: "Convert to ICNS menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "right_icon_macicons")!,
                title: "转为Mac的图标集",
                isEnabled: true,
                actionType: .convertToMacIconSet,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.single, .image, .imageFormat("png")])],
                comment: "Convert to Mac icon set menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "转为 iOS的图标集")!,
                title: "转为iOS的图标集",
                isEnabled: true,
                actionType: .convertToIOSIconSet,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.single, .image, .imageFormat("png")])],
                comment: "Convert to iOS icon set menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "压缩为 zip")!,
                title: "压缩为zip",
                isEnabled: true,
                actionType: .compressToZip,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.file, .folder],
                comment: "Compress to ZIP menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "解压到当前文件夹")!,
                title: "解压到当前文件夹",
                isEnabled: true,
                actionType: .extract,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.archive, .single])],
                comment: "Extract here menu item"
            )
        ]
        #else
        return [
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_sendtodesktop")!,
                title: "发送快捷方式到桌面",
                isEnabled: true,
                actionType: .sendToDesktop,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.single, .or([.file, .folder])])],
                comment: "Send shortcut to desktop menu item"
            ),
            
//            MenuItem(
//                icon: NSImage(named: "icon_modifyopeningmethod")!,
//                title: "打开方式",
//                isEnabled: true,
//                actionType: .openWith,
//                selectedOption: nil,
//                type: .regular,
//                dropdownOptions: nil,
//                displayConditions: [.and([.file, .single])],
//                comment: "Open with menu item"
//            ),
            
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_fileinformation")!,
                title: "文件信息",
                isEnabled: true,
                actionType: .fileInfo,
                selectedOption: nil,
                type: .withSubMenu,
                dropdownOptions: nil,
                displayConditions: [.and([.file, .single])],
                subMenuItems: [subMenuItem1, subMenuItem2, subMenuItem3, subMenuItem4],
                comment: "File info menu item"
            ),
            // 录屏/截屏功能已移至独立管理界面，不再在此处定义
            // MenuItem(
            //     icon: NSImage(named: "screencapture")!,
            //     title: "录屏截屏",
            //     isEnabled: true,
            //     actionType: .screencapture,
            //     selectedOption: nil,
            //     type: .regular,
            //     dropdownOptions: nil,
            //     displayConditions: [.emptySpace],
            //     subMenuItems: [screenCaptureSubMenuItem1, screenCaptureSubMenuItem2, screenCaptureSubMenuItem3],
            //     comment: "Screen capture menu item"
            // ),
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_airdrop")!,
                title: "隔空投送",
                isEnabled: true,
                actionType: .airdrop,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.file, .folder],
                comment: "AirDrop menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_copyname")!,
                title: "拷贝文件（夹）名称",
                isEnabled: true,
                actionType: .copyName,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.single, .or([.file, .folder, .volumes])])],
                comment: "Copy file/folder name menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_createanewfolderbyname")!,
                title: "根据文件名新建文件夹",
                isEnabled: true,
                actionType: .createFolder,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.file, .single])],
                comment: "Create folder from filename menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_cut")!,
                title: "剪切",
                isEnabled: true,
                actionType: .cut,
                selectedOption: nil,
                type: .withRadioButtons,
                dropdownOptions: [
                    "不隐藏",
                    "隐藏",
//                    NSLocalizedString("不隐藏", comment: ""),
//                    NSLocalizedString("隐藏", comment: ""),
                ],
                dropdownSelectedIndex: 1,
                displayConditions: [.file, .folder],
                comment: "Cut menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "icon_paste")!,
                title: "粘贴",
                isEnabled: true,
                actionType: .paste,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.emptySpace, .hasCutFiles])],
                comment: "Paste menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "拷贝文件夹路径")!,
                title: "拷贝文件（夹）路径",
                isEnabled: true,
                actionType: .copyPath,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.single, .or([.file, .folder, .volumes])])],
                comment: "Copy file/folder path menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "添加到快速访问")!,
                title: "添加到快速访问",
                isEnabled: true,
                actionType: .addToQuickAccess,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.single, .or([.file, .volumes])])],
                comment: "Add to quick access menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_del")!,
                title: "彻底删除",
                isEnabled: true,
                actionType: .delete,
                selectedOption: nil,
                type: .withRadioButtons,
                dropdownOptions: [
                    "需要再次确认",
                    "不需要再次确认"
//                    NSLocalizedString("需要确认", comment: ""),
//                    NSLocalizedString("不需要确认", comment: "")
                ],
                dropdownSelectedIndex: 0,
                displayConditions: [.file, .folder, .multiple],
                comment: "Delete permanently menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_Authorize")!,
                title: "授予选择的文件写入权限",
                isEnabled: true,
                actionType: .authorize,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.file, .folder],
                comment: "Grant write permission menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_show")!,
                title: "取消隐藏所有文件",
                isEnabled: true,
                actionType: .showHiddenFiles,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.emptySpace],
                comment: "Show all hidden files menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_hide")!,
                title: "隐藏所有文件",
                isEnabled: true,
                actionType: .hideFiles,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.emptySpace],
                comment: "Hide all files menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "rightclicksettings_icon_enterterminal")!,
                title: "打开终端",
                isEnabled: true,
                actionType: .openTerminal,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.emptySpace],
                comment: "Open terminal menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "heic")!,
                title: "转为jpg格式图片",
                isEnabled: true,
                actionType: .convertToJPG,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.single, .image, .not(.imageFormat("jpg"))])],
                comment: "Convert to JPG menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "heic")!,
                title: "转为heic格式图片",
                isEnabled: true,
                actionType: .convertToHEIC,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.single, .image, .not(.imageFormat("heic"))])],
                comment: "Convert to HEIC menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "heic")!,
                title: "转为png格式图片",
                isEnabled: true,
                actionType: .convertToPNG,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.single, .image, .not(.imageFormat("png"))])],
                comment: "Convert to PNG menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "right_icon_convertformaticons")!,
                title: "转为icns格式",
                isEnabled: true,
                actionType: .convertToICNS,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.single, .image, .imageFormat("png")])],
                comment: "Convert to ICNS menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "right_icon_macicons")!,
                title: "转为Mac的图标集",
                isEnabled: true,
                actionType: .convertToMacIconSet,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.single, .image, .imageFormat("png")])],
                comment: "Convert to Mac icon set menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "转为 iOS的图标集")!,
                title: "转为iOS的图标集",
                isEnabled: true,
                actionType: .convertToIOSIconSet,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.single, .image, .imageFormat("png")])],
                comment: "Convert to iOS icon set menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "压缩为 zip")!,
                title: "压缩为zip",
                isEnabled: true,
                actionType: .compressToZip,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.file, .folder],
                comment: "Compress to ZIP menu item"
            ),
            
            MenuItem(
                icon: NSImage(named: "解压到当前文件夹")!,
                title: "解压到当前文件夹",
                isEnabled: true,
                actionType: .extract,
                selectedOption: nil,
                type: .regular,
                dropdownOptions: nil,
                displayConditions: [.and([.archive, .single])],
                comment: "Extract here menu item"
            )
        ]

        #endif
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
    
    public static func checkSharedDuplicateFileCleanupAvailable() -> Bool {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
              let _ = sharedDefaults.data(forKey: UserDefaultsKeys.duplicateFileCleanupItems) else {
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
                
                if !suppressNotifications {
                    DistributedNotificationCenter.default().postNotificationName(
                        .menuItemsUpdated,
                        object: nil
                    )
                }
                
            }
        } catch {
            print(NSLocalizedString("保存菜单项失败: %@", comment: "Save menu items failed"), error)
        }
    }
    
    // MARK: ScreenCaptureItems
    public static func defaultScreenCaptureItems() -> [ScreenCaptureItem] {
        return [
            ScreenCaptureItem(
                title: "屏幕录制",
                actionType: .screenRecording,
                storagePath: ""
            ),
            ScreenCaptureItem(
                title: "截图并复制到剪贴版",
                actionType: .screenshot,
                storagePath: ""
            ),
            ScreenCaptureItem(
                title: "截图并保存到桌面",
                actionType: .screenshot,
                storagePath: "~/Desktop"
            ),
            ScreenCaptureItem(
                title: "截图并保存到...",
                actionType: .screenshotSaveAs,
                storagePath: ""
            )
        ]
    }
    
    public static func loadScreenCaptureItems() -> [ScreenCaptureItem] {
        // 使用 App Group 的 UserDefaults
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
              let data = sharedDefaults.data(forKey: UserDefaultsKeys.screenCaptureItems) else {
            return defaultScreenCaptureItems()  // 返回默认菜单项
        }
        
        do {
            let decoder = JSONDecoder()
            return try decoder.decode([ScreenCaptureItem].self, from: data)
        } catch {
            print(NSLocalizedString("加载录屏/截屏菜单项失败: %@", comment: "Load screen capture menu items failed"), error)
            return defaultScreenCaptureItems()
        }
    }
    
    public static func saveScreenCaptureItems(_ menuItems: [ScreenCaptureItem]) {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(menuItems)
            // 使用 App Group 的 UserDefaults
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                sharedDefaults.set(data, forKey: UserDefaultsKeys.screenCaptureItems)
                sharedDefaults.synchronize() // 确保立即写入
                
                if !suppressNotifications {
                    DistributedNotificationCenter.default().postNotificationName(
                        .screenCaptureItemsUpdated,
                        object: nil
                    )
                }
            }
        } catch {
            print(NSLocalizedString("保存录屏/截屏菜单项失败: %@", comment: "Save screen capture menu items failed"), error)
        }
    }
    
    public static func checkSharedScreenCaptureAvailable() -> Bool {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
              let _ = sharedDefaults.data(forKey: UserDefaultsKeys.screenCaptureItems) else {
            return false
        }
        return true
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
            let resizedIcon = resizeIcon(appIcon, to: NSSize(width: 64, height: 64))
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
                
                if !suppressNotifications {
                    DistributedNotificationCenter.default().postNotificationName(
                        .quickLaunchItemsUpdated,
                        object: nil
                    )
                }
            }
        } catch {
            print("保存菜单项失败: \(error)")
        }
    }
    
    // MARK: - 重复文件清理相关方法
    
    public static func defaultDuplicateFileCleanupItems() -> [DuplicateFileCleanupItem] {
        return [
            DuplicateFileCleanupItem(
                icon: "menuDuplicateAllfiles",
                title: "查找所有重复文件",  // 存储原始键，不进行本地化
                isEnabled: true,
                showInMainMenu: false,
                actionType: .allFiles,
                comment: "扫描所有类型的重复文件"
            ),
            DuplicateFileCleanupItem(
                icon: "menuDuplicatePhotos",
                title: "查找重复图片",  // 存储原始键，不进行本地化
                isEnabled: true,
                showInMainMenu: false,
                actionType: .images,
                comment: "扫描图片格式的重复文件"
            ),
            DuplicateFileCleanupItem(
                icon: "menuDuplicateMedias",
                title: "查找重复视频",  // 存储原始键，不进行本地化
                isEnabled: true,
                showInMainMenu: false,
                actionType: .videos,
                comment: "扫描视频格式的重复文件"
            ),
            DuplicateFileCleanupItem(
                icon: "menuDuplicateDocuments",
                title: "查找重复文稿",  // 存储原始键，不进行本地化
                isEnabled: true,
                showInMainMenu: false,
                actionType: .documents,
                comment: "扫描文档格式的重复文件"
            ),
            DuplicateFileCleanupItem(
                icon: "menuDuplicateArchives",
                title: "查找重复存档",  // 存储原始键，不进行本地化
                isEnabled: true,
                showInMainMenu: false,
                actionType: .archives,
                comment: "扫描压缩包格式的重复文件"
            )
        ]
    }
    
    public static func loadDuplicateFileCleanupItems() -> [DuplicateFileCleanupItem] {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
              let data = sharedDefaults.data(forKey: UserDefaultsKeys.duplicateFileCleanupItems) else {
            return defaultDuplicateFileCleanupItems()
        }
        
        do {
            let decoder = JSONDecoder()
            return try decoder.decode([DuplicateFileCleanupItem].self, from: data)
        } catch {
            print("加载重复文件清理项目失败: \(error)")
            return defaultDuplicateFileCleanupItems()
        }
    }
    
    public static func saveDuplicateFileCleanupItems(_ items: [DuplicateFileCleanupItem]) {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(items)
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                sharedDefaults.set(data, forKey: UserDefaultsKeys.duplicateFileCleanupItems)
                sharedDefaults.synchronize()
            }
        } catch {
            print("保存重复文件清理项目失败: \(error)")
        }
    }
    
    public static func loadDuplicateFileCleanupMinSize() -> FileSizeValue {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup),
              let data = sharedDefaults.data(forKey: UserDefaultsKeys.duplicateFileCleanupMinSize) else {
            return FileSizeValue(value: 0, unit: .kb) // 默认0KB
        }
        
        do {
            let decoder = JSONDecoder()
            return try decoder.decode(FileSizeValue.self, from: data)
        } catch {
            print("加载最小文件大小设置失败: \(error)")
            return FileSizeValue(value: 0, unit: .kb)
        }
    }
    
    public static func saveDuplicateFileCleanupMinSize(_ size: FileSizeValue) {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(size)
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                sharedDefaults.set(data, forKey: UserDefaultsKeys.duplicateFileCleanupMinSize)
                sharedDefaults.synchronize()
            }
        } catch {
            print("保存最小文件大小设置失败: \(error)")
        }
    }
    
    public static func loadDuplicateFileCleanupRemovalMethod() -> DuplicateFileRemovalMethod {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) else {
            return .moveToTrash
        }
        
        let rawValue = sharedDefaults.integer(forKey: UserDefaultsKeys.duplicateFileCleanupRemovalMethod)
        return DuplicateFileRemovalMethod(rawValue: rawValue) ?? .moveToTrash
    }
    
    public static func saveDuplicateFileCleanupRemovalMethod(_ method: DuplicateFileRemovalMethod) {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(method.rawValue, forKey: UserDefaultsKeys.duplicateFileCleanupRemovalMethod)
            sharedDefaults.synchronize()
        }
    }
    
    public static func loadDuplicateFileCleanupTargetFolder() -> String {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) else {
            return "~/Desktop"
        }
        
        return sharedDefaults.string(forKey: UserDefaultsKeys.duplicateFileCleanupTargetFolder) ?? "~/Desktop"
    }
    
    public static func saveDuplicateFileCleanupTargetFolder(_ folder: String) {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(folder, forKey: UserDefaultsKeys.duplicateFileCleanupTargetFolder)
            sharedDefaults.synchronize()
        }
    }
    
    public static func resetContextMenu(){
        saveMenuItems(defaultMenuItems())
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(true, forKey: UserDefaultsKeys.menuItemIconEnable)
        }
    }
    
    public static func createDefaultMenuItems() {
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(true, forKey: UserDefaultsKeys.menuItemIconEnable)
//            sharedDefaults.set(true, forKey: UserDefaultsKeys.quickLauchEnable)
            sharedDefaults.set(true, forKey: UserDefaultsKeys.quickLauchIconEnable)
            
            sharedDefaults.set(true, forKey: UserDefaultsKeys.quickAccessEnable)
            sharedDefaults.set(true, forKey: UserDefaultsKeys.quickAccessIconEnable)
            
            sharedDefaults.set(true, forKey: UserDefaultsKeys.copyAndMoveEnable)
            sharedDefaults.set(true, forKey: UserDefaultsKeys.copyAndMoveIconEnable)
            
            sharedDefaults.set(true, forKey: UserDefaultsKeys.newFileEnable)
            sharedDefaults.set(true, forKey: UserDefaultsKeys.newFileIconEnable)
            
            
            // 重复文件清理相关设置
            sharedDefaults.set(true, forKey: UserDefaultsKeys.duplicateFileCleanupEnable)
            sharedDefaults.set(true, forKey: UserDefaultsKeys.duplicateFileCleanupIconEnable)

            // 自定义图标相关设置
            sharedDefaults.set(true, forKey: UserDefaultsKeys.customIconsEnable)
            
            // 打开方式相关设置
            sharedDefaults.set(true, forKey: UserDefaultsKeys.openWithEnable)
            sharedDefaults.set(true, forKey: UserDefaultsKeys.openWithIconEnable)
            
        }
            
        saveMenuItems(defaultMenuItems())
        saveQuickLaunchItems(defaultQuickLaunchItems())
        saveQuickAccessItems(defaultQuickAccessItems())
        saveCopyAndMoveItems(defaultCopyAndMoveItems())
        saveNewFileItems(defaultNewFileItems())
        saveScreenCaptureItems(defaultScreenCaptureItems())
        createDefaultCustomIconItems()
        
    }
    
    public static func resizeIcon(_ icon: NSImage, to size: NSSize) -> NSImage {
        // 以像素为单位创建 bitmap
        let pixelWidth = Int(size.width)
        let pixelHeight = Int(size.height)
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: pixelWidth,
            pixelsHigh: pixelHeight,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else {
            return icon
        }

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        // 这里用像素为单位绘制
        icon.draw(in: NSRect(x: 0, y: 0, width: size.width, height: size.height),
                  from: NSRect(origin: .zero, size: icon.size),
                  operation: .sourceOver,
                  fraction: 1.0)
        NSGraphicsContext.restoreGraphicsState()

        let resizedImage = NSImage(size: size)
        resizedImage.addRepresentation(rep)
        return resizedImage
    }
    
    // 辅助方法：保存图标到沙盒
    public static func saveIconToSandbox(_ icon: NSImage, withName name: String) -> String {
        let fileManager = FileManager.default
        // 使用 App Group 容器，供主应用与 Finder 扩展共享
        guard let containerURL = fileManager.containerURL(forSecurityApplicationGroupIdentifier: UserDefaultsKeys.appGroup) else {
            return ""
        }
        let appDirectory = containerURL.appendingPathComponent("Icons")
        try? fileManager.createDirectory(at: appDirectory, withIntermediateDirectories: true)
        
        // 固定文件名：仅使用应用名，避免产生大量垃圾文件
        let sanitizedName = name
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: ":", with: "_")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let fileName = "\(sanitizedName).png"
        let fileURL = appDirectory.appendingPathComponent(fileName)

        // 统一保存为 64x64，高质量重绘后保存为 PNG
        let targetSize = NSSize(width: 64, height: 64)
        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(targetSize.width),
            pixelsHigh: Int(targetSize.height),
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        )

        NSGraphicsContext.saveGraphicsState()
        if let rep = rep, let context = NSGraphicsContext(bitmapImageRep: rep) {
            NSGraphicsContext.current = context
            let sourceIcon = icon
            sourceIcon.size = targetSize
            sourceIcon.draw(
                in: NSRect(origin: .zero, size: targetSize),
                from: .zero,
                operation: .copy,
                fraction: 1.0
            )
            context.flushGraphics()
            NSGraphicsContext.current = nil
        }
        NSGraphicsContext.restoreGraphicsState()

        if let data = rep?.representation(using: .png, properties: [:]) {
            try? data.write(to: fileURL)
            return fileURL.path
        }

        return ""
    }

    // 使用 bundleIdentifier 直接渲染清晰图标并保存到沙盒（调用 saveAppIcon）
    public static func saveAppIconToSandbox(bundleIdentifier: String, name: String, targetSize: NSSize = NSSize(width: 64, height: 64)) -> String {
        let fileManager = FileManager.default
        guard let containerURL = fileManager.containerURL(forSecurityApplicationGroupIdentifier: UserDefaultsKeys.appGroup) else {
            return ""
        }
        let appDirectory = containerURL.appendingPathComponent("Icons")
        try? fileManager.createDirectory(at: appDirectory, withIntermediateDirectories: true)

        let sanitizedName = name
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: ":", with: "_")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let fileURL = appDirectory.appendingPathComponent("\(sanitizedName).png")

        // 直接按 bundle id 获取应用 URL 与图标并以 targetSize 渲染保存（避免跨 target 依赖）
        guard let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) else {
            return ""
        }
        let icon = NSWorkspace.shared.icon(forFile: appURL.path)
        let iconToDraw = icon
        iconToDraw.size = targetSize

        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(targetSize.width),
            pixelsHigh: Int(targetSize.height),
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        )

        NSGraphicsContext.saveGraphicsState()
        if let rep = rep, let context = NSGraphicsContext(bitmapImageRep: rep) {
            NSGraphicsContext.current = context
            iconToDraw.draw(
                in: NSRect(origin: .zero, size: targetSize),
                from: .zero,
                operation: .copy,
                fraction: 1.0
            )
            context.flushGraphics()
            NSGraphicsContext.current = nil
        }
        NSGraphicsContext.restoreGraphicsState()

        if let data = rep?.representation(using: .png, properties: [:]) {
            try? data.write(to: fileURL)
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

// MARK: - 自定义图标数据管理
extension ContexMenuItems {
    /// 确保将工程内置 PNG 图标复制到 App Group 目录，并返回文件路径
    /// - Parameters:
    ///   - resourceName: 工程中已有的 PNG 资源名（不含扩展名），如 "FolderIcon1"
    ///   - baseName: 要在 App Group 中保存的基础文件名（不含扩展名）
    /// - Returns: App Group 下 PNG 的绝对路径；若复制失败，返回原始资源名用于回退 NSImage(named:)
    private static func ensureDefaultIconPath(resourceName: String, baseName: String) -> String {
        let fm = FileManager.default
        guard let container = fm.containerURL(forSecurityApplicationGroupIdentifier: UserDefaultsKeys.appGroup) else {
            return resourceName
        }
        let dir = container.appendingPathComponent("CustomIcons", isDirectory: true)
        if !fm.fileExists(atPath: dir.path) {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        let url = dir.appendingPathComponent("\(baseName).png")

        if !fm.fileExists(atPath: url.path) {
            // 优先从当前 bundle 取资源
            let image: NSImage? = NSImage(named: resourceName) ?? {
                if let path = Bundle.main.path(forResource: resourceName, ofType: "png") {
                    return NSImage(contentsOfFile: path)
                }
                return nil
            }()
            if let image = image,
               let tiff = image.tiffRepresentation,
               let rep = NSBitmapImageRep(data: tiff),
               let data = rep.representation(using: .png, properties: [:]) {
                try? data.write(to: url)
            } else {
                // 未能找到 bundle 资源，返回资源名以便 UI 走 NSImage(named:)
                return resourceName
            }
        }
        return url.path
    }
    // 统一维护可作为目录编辑器的应用 Bundle ID 列表
    private static let directoryEditorBundleIDSet: Set<String> = [
        "com.microsoft.VSCode",
        "com.apple.dt.Xcode",
        "com.apple.TextEdit",
        "com.apple.Preview",
        "com.todesktop.230313mzl4w4u92", // Cursor
        "io.dcloud.HBuilderX",
        "com.trae.app", // Trea
        "com.github.GitHubClient",
        "dev.warp.Warp-Stable",
        "com.google.android.studio",
        "com.sublimetext.4",
        "com.jetbrains.WebStorm",
        "com.jetbrains.IntelliJ-IDEA-Ultimate",
        "com.jetbrains.IntelliJ-IDEA-Community",
        "com.jetbrains.PyCharm",
        "com.jetbrains.PhpStorm",
        "com.jetbrains.RubyMine",
        "com.jetbrains.CLion",
        "com.jetbrains.DataGrip",
        "com.jetbrains.Goland",
        "com.jetbrains.Rider",
        "com.visualstudio.code",
        "com.github.atom",
        "com.panic.Nova",
        "com.barebones.bbedit",
        "com.macromates.TextMate",
        "com.vim.VimR",
        "com.ultimaker.cura",
        "com.sketch.Sketch",
        "com.adobe.Photoshop",
        "com.adobe.Illustrator",
        "com.adobe.InDesign",
        "com.adobe.AfterEffects",
        "com.adobe.PremierePro",
        "com.blackmagicdesign.DaVinciResolve",
    ]
    // 检查自定义图标功能是否可用
    public static func checkCustomIconsAvailable() -> Bool {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) else { return false }
        return sharedDefaults.object(forKey: UserDefaultsKeys.customIcons) != nil
    }
    
    // 获取默认自定义图标列表（空列表）
    public static func defaultCustomIconItems() -> [CustomIconItem] {
        // 为 FinderSync 和主 App 统一提供文件路径（若复制失败则回退资源名）
        // 使用工程已有的 PNG：FolderIcon1.png（傻瓜）、FolderIcon2.png（外星人）
        let clownPath = ensureDefaultIconPath(resourceName: "FolderIcon1", baseName: "default_clown")
        let alienPath = ensureDefaultIconPath(resourceName: "FolderIcon2", baseName: "default_alien")

        return [
            CustomIconItem(
                icon: clownPath,
                size: "128*128",
                name: "傻瓜",
                isEnabled: true
            ),
            CustomIconItem(
                icon: alienPath,
                size: "128*128",
                name: "外星人",
                isEnabled: true
            )
        ]
    }
    
    // 加载自定义图标列表
    public static func
    loadCustomIconItems() -> [CustomIconItem] {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) else {
            return defaultCustomIconItems()
        }

        guard let data = sharedDefaults.data(forKey: UserDefaultsKeys.customIcons),
              var items = try? JSONDecoder().decode([CustomIconItem].self, from: data) else {
            return defaultCustomIconItems()
        }

        // 迁移旧数据：将无效的 Bundle 图像名（如 FolderIcon1/FolderIcon2）替换为可读文件路径
        var changed = false
        let fm = FileManager.default
        var migrated: [CustomIconItem] = []
        for item in items {
            let isFilePath = fm.fileExists(atPath: item.icon)
            let canLoadByName = NSImage(named: item.icon) != nil
            if !isFilePath && !canLoadByName {
                // 针对历史默认项或无效图标名进行修复（构造新条目以避免修改 let 属性）
                if item.name == "外星人" || item.icon == "FolderIcon2" {
                    let path = ensureDefaultIconPath(resourceName: "FolderIcon2", baseName: "default_alien")
                    migrated.append(CustomIconItem(icon: path, size: item.size, name: item.name, isEnabled: item.isEnabled))
                    changed = true
                    continue
                } else if item.name == "傻瓜" || item.icon == "FolderIcon1" {
                    let path = ensureDefaultIconPath(resourceName: "FolderIcon1", baseName: "default_clown")
                    migrated.append(CustomIconItem(icon: path, size: item.size, name: item.name, isEnabled: item.isEnabled))
                    changed = true
                    continue
                }
            }
            migrated.append(item)
        }
        items = migrated

        if changed {
            saveCustomIconItems(items)
        }

        return items
    }
    
    // 保存自定义图标列表
    public static func saveCustomIconItems(_ items: [CustomIconItem]) {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) else { return }
        
        if let data = try? JSONEncoder().encode(items) {
            sharedDefaults.set(data, forKey: UserDefaultsKeys.customIcons)
            // 通知 FinderSync 刷新自定义图标菜单
            if !suppressNotifications {
                DistributedNotificationCenter.default().postNotificationName(
                    .customIconsUpdated,
                    object: nil
                )
            }
        }
    }

    // 创建并写入缺省的自定义图标列表
    public static func createDefaultCustomIconItems() {
        // 确保默认图标素材一次性就绪（idempotent）
        _ = ensureDefaultIconPath(resourceName: "FolderIcon1", baseName: "default_clown")
        _ = ensureDefaultIconPath(resourceName: "FolderIcon2", baseName: "default_alien")
        let defaults = defaultCustomIconItems()
        saveCustomIconItems(defaults)
    }
}

// MARK: - 执行脚本数据管理
extension ContexMenuItems {
    // 检查执行脚本功能是否可用
    public static func checkExecuteScriptsAvailable() -> Bool {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) else { return false }
        return sharedDefaults.object(forKey: UserDefaultsKeys.executeScripts) != nil
    }
    
    // 获取默认执行脚本列表（空列表）
    public static func defaultExecuteScriptItems() -> [ExecuteScriptItem] {
        return []
    }
    
    // 加载执行脚本列表
    public static func loadExecuteScriptItems() -> [ExecuteScriptItem] {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) else {
            return defaultExecuteScriptItems()
        }
        
        guard let data = sharedDefaults.data(forKey: UserDefaultsKeys.executeScripts),
              let items = try? JSONDecoder().decode([ExecuteScriptItem].self, from: data) else {
            return defaultExecuteScriptItems()
        }
        
        return items
    }
    
    // 保存执行脚本列表
    public static func saveExecuteScriptItems(_ items: [ExecuteScriptItem]) {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) else { return }
        
        if let data = try? JSONEncoder().encode(items) {
            sharedDefaults.set(data, forKey: UserDefaultsKeys.executeScripts)
        }
    }
}

// MARK: - 打开方式数据管理
extension ContexMenuItems {
    // 检查打开方式功能是否可用
    public static func checkOpenWithAvailable() -> Bool {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) else { return false }
        return sharedDefaults.object(forKey: UserDefaultsKeys.openWithItems) != nil
    }
    
    // 获取默认打开方式列表（不再提供 QuickLaunch 风格的系统应用，保持为空）
    public static func defaultOpenWithItems() -> [OpenWithItem] {
        return []
    }
    
    // 加载打开方式列表
    public static func loadOpenWithItems() -> [OpenWithItem] {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) else {
            return scanInstalledDirectoryEditors()
        }
        
        guard let data = sharedDefaults.data(forKey: UserDefaultsKeys.openWithItems),
              let items = try? JSONDecoder().decode([OpenWithItem].self, from: data) else {
            // 如果没有保存的数据，扫描已安装的目录编辑器
            return scanInstalledDirectoryEditors()
        }
        return items
    }
    
    // 保存打开方式列表
    public static func saveOpenWithItems(_ items: [OpenWithItem]) {
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) else { return }
        
        if let data = try? JSONEncoder().encode(items) {
            sharedDefaults.set(data, forKey: UserDefaultsKeys.openWithItems)
            sharedDefaults.synchronize()
        }
    }
    
    // MARK: - 自动扫描已安装的文件和目录编辑器
    public static func scanInstalledDirectoryEditors() -> [OpenWithItem] {
        var items: [OpenWithItem] = []
        
        // 使用统一集合
        let directoryEditorBundleIDs = directoryEditorBundleIDSet
        
        // 扫描 /Applications 目录
        let applicationsURL = URL(fileURLWithPath: "/Applications")
        let fileManager = FileManager.default
        
        do {
            let appURLs = try fileManager.contentsOfDirectory(
                at: applicationsURL,
                includingPropertiesForKeys: [.isApplicationKey, .localizedNameKey],
                options: [.skipsHiddenFiles, .skipsSubdirectoryDescendants]
            )
            
            for appURL in appURLs {
                // 检查是否为应用程序
                let resourceValues = try appURL.resourceValues(forKeys: [.isApplicationKey])
                guard resourceValues.isApplication == true else { continue }
                
                // 获取 Bundle 信息
                guard let bundle = Bundle(url: appURL) else { continue }
                let bundleID = bundle.bundleIdentifier ?? ""
                
                // 检查是否在预定义列表中
                guard directoryEditorBundleIDs.contains(bundleID) else { continue }
                
                // 获取应用信息
                let appPath = appURL.path
                let appName = bundle.infoDictionary?["CFBundleDisplayName"] as? String
                    ?? bundle.infoDictionary?["CFBundleName"] as? String
                    ?? appURL.deletingPathExtension().lastPathComponent
                
                // 获取应用图标
                // 优先用 bundle id 生成清晰图标
                let iconPath = saveAppIconToSandbox(bundleIdentifier: bundleID, name: appName, targetSize: NSSize(width: 64, height: 64))
                
                let item = OpenWithItem(
                    icon: iconPath,
                    name: appName,
                    bundleIdentifier: bundleID,
                    path: appPath,
                    isEnabled: true,
                    isShowInMainMenu: false
                )
                
                items.append(item)
            }
        } catch {
            print("扫描应用程序失败: \(error)")
        }
        
        // 扫描 /System/Applications 目录（系统应用）
        let systemApplicationsURL = URL(fileURLWithPath: "/System/Applications")
        
        do {
            let systemAppURLs = try fileManager.contentsOfDirectory(
                at: systemApplicationsURL,
                includingPropertiesForKeys: [.isApplicationKey, .localizedNameKey],
                options: [.skipsHiddenFiles, .skipsSubdirectoryDescendants]
            )
            
            for appURL in systemAppURLs {
                let resourceValues = try appURL.resourceValues(forKeys: [.isApplicationKey])
                guard resourceValues.isApplication == true else { continue }
                
                guard let bundle = Bundle(url: appURL) else { continue }
                let bundleID = bundle.bundleIdentifier ?? ""
                
                // 系统应用中的目录编辑器
                let systemDirectoryEditors = [
                    "com.apple.TextEdit",
                    "com.apple.Preview"
                ]
                
                guard systemDirectoryEditors.contains(bundleID) else { continue }
                
                let appPath = appURL.path
                let appName = bundle.infoDictionary?["CFBundleDisplayName"] as? String
                    ?? bundle.infoDictionary?["CFBundleName"] as? String
                    ?? appURL.deletingPathExtension().lastPathComponent
                
                let iconPath = saveAppIconToSandbox(bundleIdentifier: bundleID, name: appName, targetSize: NSSize(width: 48, height: 48))
                
                let item = OpenWithItem(
                    icon: iconPath,
                    name: appName,
                    bundleIdentifier: bundleID,
                    path: appPath,
                    isEnabled: true,
                    isShowInMainMenu: false
                )
                
                items.append(item)
            }
        } catch {
            print("扫描系统应用程序失败: \(error)")
        }
        
        return items
    }
    
    // 检查应用是否支持打开文件和目录
    public static func canAppOpenDirectory(_ bundleID: String) -> Bool {
        // 使用统一集合
        let directoryEditorBundleIDs = directoryEditorBundleIDSet
        
        return directoryEditorBundleIDs.contains(bundleID)
    }
}

