//
//  MenuItem.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/2/20.
//

import Cocoa
import Foundation
import UniformTypeIdentifiers

extension Notification.Name {
    static let menuItemsUpdated = Notification.Name("menuItemsUpdated")
    static let quickLaunchItemsUpdated = Notification.Name("quickLaunchItemsUpdated")
    static let quickAccessItemsUpdated = Notification.Name("quickAccessItemsUpdated")
    static let copyAndMoveItemsUpdated = Notification.Name("copyAndMoveItemsUpdated")
    static let newFileItemsUpdated = Notification.Name("newFileItemsUpdated")
    static let screenCaptureItemsUpdated = Notification.Name("screenCaptureItemsUpdated")
    static let duplicateFileCleanupItemsUpdated = Notification.Name("duplicateFileCleanupItemsUpdated")
    static let customIconsUpdated = Notification.Name("customIconsUpdated")
    
    //语言切换事件
    static let languageChanged = Notification.Name("languageChanged")
    //外置硬盘挂接事件
    static let observeVolumePath = Notification.Name("observeVolumePath")
    static let stopObserveVolumePath = Notification.Name("stopObserveVolumePath")
    
    static let contexMunuEnable = Notification.Name("contexMunuEnable")
    
    static let macGOEcho = Notification.Name("macGOEcho")
    static let finderSyncEcho = Notification.Name("finderSyncEcho")
}

// 添加 UserDefaults keys
struct UserDefaultsKeys {
    static let appGroup = "group.32PM2B225A.MacGo.RightMenu" //group.32PM2B225A.MacGo.RightMenu group.32PM2B225A.RightMenu
    
    static let contexMenuEnable = "com.macgo.rightclicks.contexMenuEnable"
    static let appEnable = "com.macgo.rightclicks.appEnable"
    
    static let menuItems = "com.macgo.rightclicks.menuItems"
    static let menuItemIconEnable = "com.macgo.rightclicks.menuItemIconEnable"
    static let mergeMenuItems = "com.macgo.rightclicks.mergeMenuItems"
    
    static let quickLauchItems = "com.macgo.rightclicks.quickLauchItems"
    //static let quickLauchEnable = "com.macgo.rightclicks.quickLauchEnable"
    static let quickLauchIconEnable = "com.macgo.rightclicks.quickLauchIconEnable"
    
    static let quickAccessItems = "com.macgo.rightclicks.quickAccessItems"
    static let quickAccessEnable = "com.macgo.rightclicks.quickAccessEnable"
    static let quickAccessIconEnable = "com.macgo.rightclicks.quickAccessIconEnable"
    
    static let copyAndMoveItems = "com.macgo.rightclicks.copyAndMoveItems"
    static let copyAndMoveEnable = "com.macgo.rightclicks.copyAndMoveEnable"
    static let copyAndMoveIconEnable = "com.macgo.rightclicks.copyAndMoveIconEnable"
    
    static let newFileItems = "com.macgo.rightclicks.newFileItems"
    static let newFileEnable = "com.macgo.rightclicks.newFileEnable"
    static let newFileIconEnable = "com.macgo.rightclicks.newFileIconEnable"
    static let newFileAutoOpenEnable = "com.macgo.rightclicks.newFileAutoOpenEnable"
    
    // 录屏/截屏相关
    static let screenCaptureItems = "com.macgo.rightclicks.screenCaptureItems"
    static let screenCaptureEnable = "com.macgo.rightclicks.screenCaptureEnable"
    static let screenCaptureIconEnable = "com.macgo.rightclicks.screenCaptureIconEnable"
    
    static let screencapturePath = "com.macgo.rightclicks.screencapturePath"
    static let screenRecordingPath = "com.macgo.rightclicks.screenRecordingPath"
    
    // 重复文件清理相关
    static let duplicateFileCleanupItems = "com.macgo.rightclicks.duplicateFileCleanupItems"
    static let duplicateFileCleanupEnable = "com.macgo.rightclicks.duplicateFileCleanupEnable"
    static let duplicateFileCleanupIconEnable = "com.macgo.rightclicks.duplicateFileCleanupIconEnable"
    static let duplicateFileCleanupMinSize = "com.macgo.rightclicks.duplicateFileCleanupMinSize"
    static let duplicateFileCleanupRemovalMethod = "com.macgo.rightclicks.duplicateFileCleanupRemovalMethod"
    static let duplicateFileCleanupTargetFolder = "com.macgo.rightclicks.duplicateFileCleanupTargetFolder"
    
    // 自定义图标相关
    static let customIcons = "com.macgo.rightclicks.customIcons"
    static let customIconsEnable = "com.macgo.rightclicks.customIconsEnable"
    
    // 执行脚本相关
    static let executeScripts = "com.macgo.rightclicks.executeScripts"
    static let executeScriptsEnable = "com.macgo.rightclicks.executeScriptsEnable"
    
    // 打开方式相关
    static let openWithItems = "com.macgo.rightclicks.openWithItems"
    static let openWithEnable = "com.macgo.rightclicks.openWithEnable"
    static let openWithIconEnable = "com.macgo.rightclicks.openWithIconEnable"
    
    static let appsLocalizedTitle = "com.macgo.rightclicks.appsLocalizedTitle"
    static let forderLocalizedTitle = "com.macgo.rightclicks.forderLocalizedTitle"
    
    static let cutOption = "com.macgo.rightclicks.cutOption"
    static let deleteOption = "com.macgo.rightclicks.deleteOption"
}

public enum MainAppCommand: String {
    case confirmDelete = "confirmDelete"
    case MD5 = "md5"
    case SHA1 = "sha1"
    case SHA256 = "sha256"
    case SHA512 = "sha512"
    case openWith = "openWith"
    case airDrop = "airDrop"
    case newFile = "newFile"
    case video2folder = "video2folder"
    case stopScreenRecording = "stopScreenRecording"
    case screenshotSaveAs = "screenshotSaveAs"
    
    // 重复文件清理相关命令
    case duplicateFileCleanup = "duplicateFileCleanup"
    case duplicateFileCleanupAll = "duplicateFileCleanupAll"
    case duplicateFileCleanupImages = "duplicateFileCleanupImages"
    case duplicateFileCleanupVideos = "duplicateFileCleanupVideos"
    case duplicateFileCleanupDocuments = "duplicateFileCleanupDocuments"
    case duplicateFileCleanupArchives = "duplicateFileCleanupArchives"
    
    // 脚本执行相关命令
    case executeScript = "executeScript"
    
    case showTrialExpiredPanel = "showTrialExpiredPanel"
    case requestAuthorization = "requestAuthorization"
    case showPathNotFoundAlert = "showPathNotFoundAlert"
}

enum MenuItemType: String, Codable {
    case regular
    case withDropdown
    case withButton
    case withSubMenu
    case withRadioButtons
}


// 定义动作处理器类型
typealias ActionHandler = (URL, [URL], MenuItem?) -> Void

public enum MenuItemActionType: Int, Codable {
    case none
    case sendToDesktop
    case airdrop
    case fileInfo
    case screencapture
    case copyName
    case createFolder
    case cut
    case paste
    case copyPath
    case addToQuickAccess
    case delete
    case authorize
    case showHiddenFiles
    case hideFiles
    case openTerminal
    case convertToJPG
    case convertToHEIC
    case convertToPNG
    case convertToICNS
    case convertToMacIconSet
    case convertToIOSIconSet
    case compressTo7z
    case compressToZip
    case extract
    case convertToQR
    case md5Hash
    case sha1Hash
    case sha256Hash
    case sha512Hash
    case openWith
    case screenshot2clipboard
    case screenshot2desktop
    case screenshot2folder
    case screenshotSaveAs
    case video2folder
    case executeScript
    case duplicateFileCleanup
    case duplicateFileCleanupAll
    case duplicateFileCleanupImages
    case duplicateFileCleanupVideos
    case duplicateFileCleanupDocuments
    case duplicateFileCleanupArchives
}

enum ImageFormat {
    case jpg
    case png
    case heic
    // 可以根据需要添加其他格式
}

indirect enum MenuItemDisplayCondition: Codable, Hashable {
    case file
    case folder
    case image
    case archive
    case volumes
    case emptySpace
    case multiple
    case single
    case any
    case hasCutFiles
    case and([MenuItemDisplayCondition])
    case or([MenuItemDisplayCondition])
    case not(MenuItemDisplayCondition)
    case imageFormat(String)
    
    // 实现 Hashable 协议
    func hash(into hasher: inout Hasher) {
        switch self {
        case .file:
            hasher.combine(0)
        case .folder:
            hasher.combine(1)
        case .image:
            hasher.combine(2)
        case .archive:
            hasher.combine(3)
        case .volumes:
            hasher.combine(4)
        case .emptySpace:
            hasher.combine(5)
        case .multiple:
            hasher.combine(6)
        case .single:
            hasher.combine(7)
        case .any:
            hasher.combine(8)
        case .hasCutFiles:
            hasher.combine(9)
        case .and(let conditions):
            hasher.combine(10)
            hasher.combine(conditions)
        case .or(let conditions):
            hasher.combine(11)
            hasher.combine(conditions)
        case .not(let condition):
            hasher.combine(12)
            hasher.combine(condition)
        case .imageFormat(let format):
            hasher.combine(13)
            hasher.combine(format)
        }
    }
}


// 定义菜单项协议，用于统一处理不同类型的菜单项
public protocol MenuItemProtocol {
    var tag: Int { get }
}

// 修改 MenuItem 结构体，添加 Codable 支持
public struct MenuItem: Codable, MenuItemProtocol {
    public let id: UUID
    let icon: String
    let titleKey: String  // 存储本地化键而不是本地化后的字符串
    var isEnabled: Bool
    let actionType: MenuItemActionType
    var selectedOption: String?
    let type: MenuItemType
    let dropdownOptions: [String]?
    var dropdownSelectedIndex: Int?
    let displayConditions: Set<MenuItemDisplayCondition>
    let subMenuItems: [SubMenuItem]?
    let comment: String
    public let tag: Int
    
    // 计算属性：动态获取本地化标题
    public var title: String {
        return LocalizationManager.shared.localizedString(titleKey, comment: comment)
    }
    
    init(icon: NSImage, title: String, isEnabled: Bool, actionType: MenuItemActionType, selectedOption: String?, type: MenuItemType, dropdownOptions: [String]?, dropdownSelectedIndex: Int? = nil, displayConditions: Set<MenuItemDisplayCondition>, subMenuItems: [SubMenuItem]? = nil, comment: String = "") {
        self.id = UUID()
        self.icon = icon.name() ?? ""
        self.titleKey = title  // 存储原始键，不进行本地化
        self.isEnabled = isEnabled
        self.selectedOption = selectedOption
        self.type = type
        self.dropdownOptions = dropdownOptions
        self.dropdownSelectedIndex = dropdownSelectedIndex
        self.actionType = actionType
        self.displayConditions = displayConditions
        self.subMenuItems = subMenuItems
        self.comment = comment
        self.tag = actionType.rawValue
    }
}

// 新增子菜单项结构体
public struct SubMenuItem: Codable, MenuItemProtocol {
    let icon: String?
    let titleKey: String  // 存储本地化键而不是本地化后的字符串
    let actionType: MenuItemActionType
    var isEnabled: Bool
    let comment: String
    public let tag: Int
    
    // 计算属性：动态获取本地化标题
    public var title: String {
        return LocalizationManager.shared.localizedString(titleKey, comment: comment)
    }
    
    init(icon: String?, title: String, actionType: MenuItemActionType, isEnabled: Bool, comment: String = "", tag: Int = 0) {
        self.icon = icon
        self.titleKey = title  // 存储原始键，不进行本地化
        self.actionType = actionType
        self.isEnabled = isEnabled
        self.comment = comment
        self.tag = tag
    }
    
}

public struct QuickLaunchItem : Codable, Equatable {
    let icon: String        // 图标路径
    let title: String      // 应用名称
    let path: String       // 应用路径
    var isEnabled: Bool    // 是否启用
    var isShowInMainMenu: Bool  // 是否在主菜单显示
    
    init(icon: String, title: String, path: String, isEnabled: Bool = true, isShowInMainMenu: Bool = false) {
        self.icon = icon
        self.title = title
        self.path = path
        self.isEnabled = isEnabled
        self.isShowInMainMenu = isShowInMainMenu
    }
    
    init?(path: String, isShowInMainMenu: Bool = false) {
        self.isShowInMainMenu = isShowInMainMenu
        self.isEnabled = true
        self.path = path
        
        let appURL = URL(fileURLWithPath: path)
        
        // 获取应用程序信息
        if let bundle = Bundle(url: appURL) {
            let appPath = appURL.path
            
            // 获取当前系统语言（首选语言）
            let preferredLanguage = Locale.preferredLanguages.first ?? "en"
            
            // 从 bundle.localizedInfoDictionary 读取本地化名称
            var appName: String?
            
            if let localizations = bundle.infoDictionary?["CFBundleLocalizations"] as? [String] {
                // 遍历本地化语言，尝试匹配用户语言
                for language in localizations {
                    if preferredLanguage.hasPrefix(language) {
                        appName = bundle.localizedInfoDictionary?["CFBundleDisplayName"] as? String
                        ?? bundle.localizedInfoDictionary?["CFBundleName"] as? String
                        break
                    }
                }
            }
            
            // 如果找不到本地化名称，则回退到默认方式
            if appName == nil {
                appName = bundle.infoDictionary?["CFBundleDisplayName"] as? String
                ?? bundle.infoDictionary?["CFBundleName"] as? String
                ?? appURL.deletingPathExtension().lastPathComponent
            }

            let appIcon = NSWorkspace.shared.icon(forFile: appPath)
            let resizedIcon = AppHelper.resizeIcon(appIcon, to: NSSize(width: 64, height: 64))
            let iconPath = AppHelper.saveIconToSandbox(resizedIcon, withName: appName ?? "UnknownApp")

            self.title = appName!
            self.icon = iconPath
        } else {
            return nil
        }
    }
}

public enum QuickAccessType: String, Codable {
    case folder
    case webLink
}

public struct QuickAccessItem : Codable, Equatable {
    let icon: String
    var title: String
    let path: String
    let type: QuickAccessType
    var isEnabled: Bool
    
    init(icon: String, title: String, path: String, type: QuickAccessType) {
        self.icon = icon
        self.title = title
        self.path = path
        self.type = type
        self.isEnabled = true
    }
    
    init(path: String) {
        self.path = path
        self.type = .folder
        self.isEnabled = true
        
        let url = URL(fileURLWithPath: NSString(string: path).expandingTildeInPath)
        let folderPath = url.path
        
        var localizedName: String?
        do {
            let resourceValues = try url.resourceValues(forKeys: [.localizedNameKey])
            localizedName = resourceValues.localizedName
        } catch {
            print("Error: \(error)")
        }
        if let localizedName = localizedName {
            title = localizedName
        } else {
            title = url.lastPathComponent
        }
        
        // 获取文件夹图标
        let folderIcon = NSWorkspace.shared.icon(forFile: folderPath)
        let resizedIcon = ContexMenuItems.resizeIcon(folderIcon, to: NSSize(width: 64, height: 64))
        let iconPath = ContexMenuItems.saveIconToSandbox(resizedIcon, withName: title)
        self.icon = iconPath
    }
}

public struct CopyAndMoveItem : Codable, Equatable {
    var isEnabled: Bool
    let icon: String
    let title: String
    let path: String
    
    init(icon: String, title: String, path: String) {
        self.isEnabled = true
        self.icon = icon
        self.title = title
        self.path = path
    }
    
    init(path: String) {
        self.isEnabled = true
        self.path = path
        
        let url = URL(fileURLWithPath: NSString(string: path).expandingTildeInPath)
        let folderPath = url.path
        
        var localizedName: String?
        do {
            let resourceValues = try url.resourceValues(forKeys: [.localizedNameKey])
            localizedName = resourceValues.localizedName
        } catch {
            print("Error: \(error)")
        }
        if let localizedName = localizedName {
            title = localizedName
        } else {
            title = url.lastPathComponent
        }
        
        // 获取文件夹图标
        let folderIcon = NSWorkspace.shared.icon(forFile: folderPath)
        let resizedIcon = ContexMenuItems.resizeIcon(folderIcon, to: NSSize(width: 64, height: 64))
        let iconPath = ContexMenuItems.saveIconToSandbox(resizedIcon, withName: title)
        self.icon = iconPath
    }
}

public enum NewFileType: Int, Codable {
    case newFile
    case TXT
    case RTF
    case Word
    case Excel
    case PPT
    case WPS_Word
    case WPS_Excel
    case WPS_PPT
    case Pages
    case Numbers
    case Keynote
    case AI
    case PSD
    case XML
    case MD
    case Custom
}

public struct NewFileItem : Codable, Equatable {
    public let id: UUID
    var isEnabled: Bool
    var showInMainMenu: Bool
    let icon: String
    let title: String
    let fileType: NewFileType
    let templatePath: String?

    init(fileType: NewFileType, title: String = "", templatePath: String? = nil) {
        self.id = UUID()
        self.fileType = fileType
        self.isEnabled = true
        self.showInMainMenu = false
        self.templatePath = templatePath
    
        switch fileType {
        case .newFile:
            self.icon = "icon_newviawindow"
            self.title = "通过窗口新建文件"//NSLocalizedString("通过窗口新建文件", comment: "Create new file via window")
        case .TXT:
            self.icon = "icon_txt"
            self.title = "TXT"
        case .RTF:
            self.icon = "icon_rtf"
            self.title = "RTF"
        case .Word:
            self.icon = "icon_word"
            self.title = "Word"
        case .Excel:
            self.icon = "icon_excel"
            self.title = "Excel"
        case .PPT:
            self.icon = "icon_ppt"
            self.title = "PPT"
        case .WPS_Word:
            self.icon = "icon_wps_word"
            self.title = "WPS文字"//NSLocalizedString("WPS 文字", comment: "WPS Word")
        case .WPS_Excel:
            self.icon = "icon_wps_excel"
            self.title = "WPS表格"//NSLocalizedString("WPS 表格", comment: "WPS Excel")
        case .WPS_PPT:
            self.icon = "icon_wps_ppt"
            self.title = "WPS PPT"
        case .Pages:
            self.icon = "icon_pages"
            self.title = "Pages"
        case .Numbers:
            self.icon = "icon_numbers"
            self.title = "Numbers"
        case .Keynote:
            self.icon = "icon_keynote"
            self.title = "Keynote"
        case .AI:
            self.icon = "icon_ai"
            self.title = "AI"
        case .PSD:
            self.icon = "icon_psd"
            self.title = "PSD"
        case .XML:
            self.icon = "icon_xml"
            self.title = "XML"
        case .MD:
            self.icon = "icon_md"
            self.title = "Markdown"
        case .Custom:
            // 根据文件类型获取系统默认图标
            if let templatePath = templatePath {
                // 从模板路径获取文件扩展名
                let fileURL = URL(fileURLWithPath: templatePath)
                let fileExtension = fileURL.pathExtension.lowercased()
                
                // 获取系统默认图标
                let systemIcon: NSImage
                if !fileExtension.isEmpty {
                    // 直接使用文件扩展名获取系统图标（NSWorkspace 支持直接使用扩展名）
                    systemIcon = NSWorkspace.shared.icon(forFileType: fileExtension)
                } else {
                    // 如果没有扩展名，使用通用文档图标
                    systemIcon = NSWorkspace.shared.icon(forFileType: "public.data")
                }
                
                // 调整图标大小并保存到沙盒
                let resizedIcon = ContexMenuItems.resizeIcon(systemIcon, to: NSSize(width: 64, height: 64))
                let iconName = "custom_file_\(fileExtension.isEmpty ? "unknown" : fileExtension)"
                let iconPath = ContexMenuItems.saveIconToSandbox(resizedIcon, withName: iconName)
                
                // 如果保存成功，使用保存的路径；否则使用默认图标名称
                self.icon = iconPath.isEmpty ? "empty_file" : iconPath
            } else {
                self.icon = "empty_file"
            }
            self.title = title
        }
    }
}

extension URL {
    var isFile: Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: self.path, isDirectory: &isDirectory) && !isDirectory.boolValue
    }
    
    var isDirectory: Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: self.path, isDirectory: &isDirectory) && isDirectory.boolValue && !isVolumes
    }
    
    var isImage: Bool {
        guard let type = try? self.resourceValues(forKeys: [.contentTypeKey]).contentType else {
            return false
        }
        return type.conforms(to: .image)
    }
    
    var isVolumes: Bool {
        let components = self.pathComponents.filter { $0 != "/" }
        return self.path.hasPrefix("/Volumes/") && components.count == 2
    }
    
    var isArchive: Bool {
        // 常见压缩文件扩展名
        let archiveExtensions = ["zip", "7z", "rar", "tar", "gz", "bz2", "xz", "tgz"]
        let fileExtension = self.pathExtension.lowercased()
        
        // 首先检查扩展名
        if archiveExtensions.contains(fileExtension) {
            return true
        }
        
        // 然后检查UTType
        guard let type = try? self.resourceValues(forKeys: [.contentTypeKey]).contentType else {
            return false
        }
        
        // 检查是否为压缩文件类型
        return type.conforms(to: UTType("public.archive")!) ||
               type.conforms(to: UTType("public.zip-archive")!) ||
               type.conforms(to: UTType("org.7-zip.7-zip-archive")!) ||
               type.conforms(to: UTType("com.pkware.zip-archive")!)
    }
}

class AppHelper {
    // 辅助方法：缩放图标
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
        
        // 目标尺寸 64x64，高质量重绘后保存为 PNG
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
            // 设置绘制大小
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

}

// MARK: - 重复文件清理相关数据模型

// 重复文件清理项目
public struct DuplicateFileCleanupItem: Codable, Equatable {
    public let id: UUID
    let icon: String
    let titleKey: String  // 存储本地化键而不是本地化后的字符串
    var isEnabled: Bool
    var showInMainMenu: Bool
    let actionType: DuplicateFileCleanupActionType
    let comment: String
    let tag: Int
    
    // 计算属性：动态获取本地化标题
    public var title: String {
        return LocalizationManager.shared.localizedString(titleKey, comment: comment)
    }
    
    public init(icon: String, title: String, isEnabled: Bool, showInMainMenu: Bool, actionType: DuplicateFileCleanupActionType, comment: String = "", tag: Int = 0) {
        self.id = UUID()
        self.icon = icon
        self.titleKey = title  // 存储原始键，不进行本地化
        self.isEnabled = isEnabled
        self.showInMainMenu = showInMainMenu
        self.actionType = actionType
        self.comment = comment
        self.tag = tag
    }
}

// 重复文件清理操作类型
public enum DuplicateFileCleanupActionType: Int, CaseIterable, Codable {
    case allFiles = 0
    case images = 1
    case videos = 2
    case documents = 3
    case archives = 4
}

// 移除方式枚举
public enum DuplicateFileRemovalMethod: Int, CaseIterable, Codable {
    case moveToTrash = 0
    case moveToFolder = 1
    case permanentlyDelete = 2
    
    var displayName: String {
        switch self {
        case .moveToTrash:
            return NSLocalizedString("移到废纸篓", comment: "Move to Trash")
        case .moveToFolder:
            return NSLocalizedString("移到文件夹", comment: "Move to Folder")
        case .permanentlyDelete:
            return NSLocalizedString("彻底删除", comment: "Permanently Delete")
        }
    }
}

// 文件大小单位
public enum FileSizeUnit: Int, CaseIterable, Codable {
    case bytes = 0
    case kb = 1
    case mb = 2
    case gb = 3
    
    var displayName: String {
        switch self {
        case .bytes:
            return "B"
        case .kb:
            return "KB"
        case .mb:
            return "MB"
        case .gb:
            return "GB"
        }
    }
    
    var multiplier: Int64 {
        switch self {
        case .bytes:
            return 1
        case .kb:
            return 1024
        case .mb:
            return 1024 * 1024
        case .gb:
            return 1024 * 1024 * 1024
        }
    }
}

// 文件大小值
public struct FileSizeValue: Codable, Equatable {
    var value: Int64
    var unit: FileSizeUnit
    
    public init(value: Int64, unit: FileSizeUnit) {
        self.value = value
        self.unit = unit
    }
    
    var bytes: Int64 {
        return value * unit.multiplier
    }
    
    var displayString: String {
        if value == 0 {
            return "0"
        }
        return "\(value)\(unit.displayName)"
    }
    
    static func fromBytes(_ bytes: Int64) -> FileSizeValue {
        if bytes >= FileSizeUnit.gb.multiplier {
            return FileSizeValue(value: bytes / FileSizeUnit.gb.multiplier, unit: .gb)
        } else if bytes >= FileSizeUnit.mb.multiplier {
            return FileSizeValue(value: bytes / FileSizeUnit.mb.multiplier, unit: .mb)
        } else if bytes >= FileSizeUnit.kb.multiplier {
            return FileSizeValue(value: bytes / FileSizeUnit.kb.multiplier, unit: .kb)
        } else {
            return FileSizeValue(value: bytes, unit: .bytes)
        }
    }
}

// MARK: - 自定义图标数据模型
public struct CustomIconItem: Codable, Equatable {
    let id: UUID
    var isEnabled: Bool
    let icon: String  // 图标路径或名称
    let size: String  // 尺寸，如 "128*128"
    var name: String  // 名称，可编辑
    
    public init(icon: String, size: String, name: String, isEnabled: Bool = true) {
        self.id = UUID()
        self.icon = icon
        self.size = size
        self.name = name
        self.isEnabled = isEnabled
    }
}

// MARK: - 执行脚本数据模型
public struct ExecuteScriptItem: Codable, Equatable {
    let id: UUID
    var isEnabled: Bool
    var name: String  // 脚本名称
    let scriptPath: String  // 脚本文件路径
    let scriptType: ScriptType  // 脚本类型
    var isShowInMainMenu: Bool  // 是否在主菜单显示
    var acceptsFileParameter: Bool  // 是否接收文件作为参数
    
    public init(name: String, scriptPath: String, scriptType: ScriptType, isEnabled: Bool = true, isShowInMainMenu: Bool = false, acceptsFileParameter: Bool = false) {
        self.id = UUID()
        self.name = name
        self.scriptPath = scriptPath
        self.scriptType = scriptType
        self.isEnabled = isEnabled
        self.isShowInMainMenu = isShowInMainMenu
        self.acceptsFileParameter = acceptsFileParameter
    }
    
    // 获取脚本在沙盒中的存储路径
    public var sandboxScriptPath: String {
        let scriptsDir = ScriptManager.shared.scriptsDirectory
        return scriptsDir.appendingPathComponent("\(id.uuidString).\(scriptType.fileExtension)").path
    }
    
    // 获取脚本在应用包中的路径
    public var bundledScriptPath: String? {
        // 根据脚本名称映射到对应的脚本文件
        let scriptFileName: String
        switch name {
        case "禁止屏幕保护程序":
            scriptFileName = "disable_screensaver"
        case "恢复屏幕保护程序":
            scriptFileName = "restore_screensaver"
        default:
            return nil
        }
        
        guard let bundlePath = Bundle.main.path(forResource: scriptFileName, ofType: "sh") ??
                Bundle.main.path(forResource: scriptFileName, ofType: "sh", inDirectory: "Scripts") else {
            return nil
        }
        return bundlePath
    }
}

// MARK: - 脚本类型枚举
public enum ScriptType: String, Codable, CaseIterable {
    case shell = "shell"
    case python = "python"
    case appleScript = "applescript"
    case javascript = "javascript"
    
    public var displayName: String {
        switch self {
        case .shell:
            return "Shell"
        case .python:
            return "Python"
        case .appleScript:
            return "AppleScript"
        case .javascript:
            return "JavaScript"
        }
    }
    
    public var fileExtension: String {
        switch self {
        case .shell:
            return "sh"
        case .python:
            return "py"
        case .appleScript:
            return "scpt"
        case .javascript:
            return "js"
        }
    }
}

// MARK: - 打开方式数据模型
public struct OpenWithItem: Codable, Equatable {
    let id: UUID
    var isEnabled: Bool
    let icon: String  // 应用图标路径
    let name: String  // 应用名称
    let bundleIdentifier: String  // 应用Bundle ID
    let path: String  // 应用路径
    var isShowInMainMenu: Bool  // 是否在主菜单显示
    
    public init(icon: String, name: String, bundleIdentifier: String, path: String, isEnabled: Bool = true, isShowInMainMenu: Bool = false) {
        self.id = UUID()
        self.icon = icon
        self.name = name
        self.bundleIdentifier = bundleIdentifier
        self.path = path
        self.isEnabled = isEnabled
        self.isShowInMainMenu = isShowInMainMenu
    }
    
    // 自定义编码：不持久化 id，避免持久化结构含 UUID
    enum CodingKeys: String, CodingKey {
        case isEnabled
        case icon
        case name
        case bundleIdentifier
        case path
        case isShowInMainMenu
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(isEnabled, forKey: .isEnabled)
        try container.encode(icon, forKey: .icon)
        try container.encode(name, forKey: .name)
        try container.encode(bundleIdentifier, forKey: .bundleIdentifier)
        try container.encode(path, forKey: .path)
        try container.encode(isShowInMainMenu, forKey: .isShowInMainMenu)
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = UUID()
        self.isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        self.icon = try container.decode(String.self, forKey: .icon)
        self.name = try container.decode(String.self, forKey: .name)
        self.bundleIdentifier = try container.decode(String.self, forKey: .bundleIdentifier)
        self.path = try container.decode(String.self, forKey: .path)
        self.isShowInMainMenu = try container.decode(Bool.self, forKey: .isShowInMainMenu)
    }
}

