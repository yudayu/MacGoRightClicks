//
//  MainViewController.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/14.
//

import Cocoa
import OSLog
import ServiceManagement
import Darwin
import SwiftUI

class MainViewController: NSViewController {
    
    // 移除所有UI相关的属性，保持简洁
    // 现在只是一个空白的红色视图
    
    override func loadView() {
        // 使用 SwiftUI 构建视图，并通过 NSHostingController 托管在 AppKit 中
        let hosting = NSHostingController(rootView: SwiftUIMainView())
        self.view = hosting.view
        self.view.frame = NSRect(x: 0, y: 0, width: 238.0, height: 604.0)
        addChild(hosting)
    }
    
    override func viewDidAppear() {
        //做界面，暂时屏蔽
       // AppDelegate().showFinderSyncUnresponsiveAlert()
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // 延迟执行启动设置
        DispatchQueue.main.asyncAfter(deadline: .now() + 20){
            //做界面，暂时屏蔽
//            AppDelegate().showSetLauchAtStartup()
        }
        
        // 检查并初始化菜单（保留核心功能）
        //做界面，暂时屏蔽
        checkAndInitializeMenus()
        
        // 延迟执行Finder同步检查 //做界面，暂时屏蔽
//        DispatchQueue.main.asyncAfter(deadline: .now() + 20.0) {
//            if let appDelegate = NSApplication.shared.delegate as? AppDelegate {
//                appDelegate.echoFinderSync()
//            }
//        }
    }
    
    // 保留核心的菜单初始化功能
    private func checkAndInitializeMenus() {
        let defaults = UserDefaults.standard
        let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let savedVersion = defaults.string(forKey: "LastInitializedVersion") ?? "0.0.0"
        let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup)
        
        // 检查语言设置是否变更
        let previousLanguageSetting = defaults.string(forKey: "PreviousLanguageSetting") ?? "system"
        let currentLanguageSetting: String
        
        if let languages = defaults.array(forKey: "AppleLanguages") as? [String], 
           let firstLanguage = languages.first {
            currentLanguageSetting = firstLanguage
        } else {
            currentLanguageSetting = "system" // 表示使用系统设置
        }
        
        // 初始化新安装
        if savedVersion ==  "0.0.0" {
//            LaunchAtStartupManager.shared.setLaunchAtStartup(enabled: true)
            LaunchAtStartupManager.shared.setContexMenuEnable(true)
            StatusBarManager.shared.isEnabled = true
            UserDefaults.standard.set(true, forKey: "autoUpdate")
            
            // 首次安装时保存当前语言设置
            defaults.set(currentLanguageSetting, forKey: "PreviousLanguageSetting")
            
            sharedDefaults?.set(1, forKey: UserDefaultsKeys.cutOption)
            sharedDefaults?.set(0, forKey: UserDefaultsKeys.deleteOption)
            
            AppDelegate().requestFullDiskAccess()
        }
    
        
        if ContexMenuItems.checkSharedMenusAvailable() == false {
            ContexMenuItems.createDefaultMenuItems()
            sharedDefaults?.set(true, forKey: UserDefaultsKeys.menuItemIconEnable)
            os_log(.info, "createDefaultMenuItems")
        }
        
        if ContexMenuItems.checkSharedQuickLaunchAvailable() == false {
            ContexMenuItems.saveQuickLaunchItems(ContexMenuItems.defaultQuickLaunchItems())
//            sharedDefaults?.set(true, forKey: UserDefaultsKeys.quickLauchEnable)
            sharedDefaults?.set(true, forKey: UserDefaultsKeys.quickLauchIconEnable)
            os_log(.info, "createDefaultQuickLaunchItems")
        }

        if ContexMenuItems.checkSharedQuickAccessAvailable() == false {
            ContexMenuItems.saveQuickAccessItems(ContexMenuItems.defaultQuickAccessItems())
            sharedDefaults?.set(true, forKey: UserDefaultsKeys.quickAccessEnable)
            sharedDefaults?.set(true, forKey: UserDefaultsKeys.quickAccessIconEnable)
            os_log(.info, "createDefaultQuickAccessItems")
        }
        if ContexMenuItems.checkSharedCopyAndMoveAvailable() == false {
            ContexMenuItems.saveCopyAndMoveItems(ContexMenuItems.defaultCopyAndMoveItems())
            sharedDefaults?.set(true, forKey: UserDefaultsKeys.copyAndMoveEnable)
            sharedDefaults?.set(true, forKey: UserDefaultsKeys.copyAndMoveIconEnable)
            os_log(.info, "createDefaultCopyAndMoveItems")
        }
        if ContexMenuItems.checkSharedNewFileAvailable() == false {
            ContexMenuItems.saveNewFileItems(ContexMenuItems.defaultNewFileItems())
            sharedDefaults?.set(true, forKey: UserDefaultsKeys.newFileEnable)
            sharedDefaults?.set(true, forKey: UserDefaultsKeys.newFileIconEnable)
            os_log(.info, "createNewFileItems")
        }
        
        if ContexMenuItems.checkSharedScreenCaptureAvailable() == false {
            ContexMenuItems.saveScreenCaptureItems(ContexMenuItems.defaultScreenCaptureItems())
            sharedDefaults?.set(true, forKey: UserDefaultsKeys.screenCaptureEnable)
            sharedDefaults?.set(true, forKey: UserDefaultsKeys.screenCaptureIconEnable)
            os_log(.info, "createDefaultScreenCaptureItems")
        }
        
        if ContexMenuItems.checkSharedDuplicateFileCleanupAvailable() == false {
            ContexMenuItems.saveDuplicateFileCleanupItems(ContexMenuItems.defaultDuplicateFileCleanupItems())
            ContexMenuItems.saveDuplicateFileCleanupMinSize(FileSizeValue(value: 578, unit: .kb))
            ContexMenuItems.saveDuplicateFileCleanupRemovalMethod(.moveToTrash)
            ContexMenuItems.saveDuplicateFileCleanupTargetFolder("~/Desktop")
            sharedDefaults?.set(true, forKey: UserDefaultsKeys.duplicateFileCleanupEnable)
            os_log(.info, "createDefaultDuplicateFileCleanupItems")
        }
        
        if ContexMenuItems.checkCustomIconsAvailable() == false {
            ContexMenuItems.saveCustomIconItems(ContexMenuItems.defaultCustomIconItems())
            sharedDefaults?.set(true, forKey: UserDefaultsKeys.customIconsEnable)
            os_log(.info, "createDefaultCustomIconItems")
        }
        
        if ContexMenuItems.checkExecuteScriptsAvailable() == false {
            ContexMenuItems.saveExecuteScriptItems(ContexMenuItems.defaultExecuteScriptItems())
            sharedDefaults?.set(true, forKey: UserDefaultsKeys.executeScriptsEnable)
            os_log(.info, "createDefaultExecuteScriptItems")
        }
        
        if ContexMenuItems.checkOpenWithAvailable() == false {
            ContexMenuItems.saveOpenWithItems(ContexMenuItems.defaultOpenWithItems())
            sharedDefaults?.set(true, forKey: UserDefaultsKeys.openWithEnable)
            os_log(.info, "createDefaultOpenWithItems")
        }
        
        // 版本升级检查
        if compareVersions(savedVersion, currentVersion) == .orderedAscending {
            // 版本升级，强制初始化所有菜单
            os_log(.info, "Upgrading from version %@ to %@", savedVersion, currentVersion)
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup){
//                sharedDefaults.set(true, forKey: UserDefaultsKeys.quickLauchEnable)
                sharedDefaults.set(true, forKey: UserDefaultsKeys.quickLauchIconEnable)
                
                sharedDefaults.set(true, forKey: UserDefaultsKeys.quickAccessEnable)
                sharedDefaults.set(true, forKey: UserDefaultsKeys.quickAccessIconEnable)
                
                sharedDefaults.set(true, forKey: UserDefaultsKeys.copyAndMoveEnable)
                sharedDefaults.set(true, forKey: UserDefaultsKeys.copyAndMoveIconEnable)
                
                sharedDefaults.set(true, forKey: UserDefaultsKeys.newFileEnable)
                sharedDefaults.set(true, forKey: UserDefaultsKeys.newFileIconEnable)
                
                sharedDefaults.set(true, forKey: UserDefaultsKeys.screenCaptureEnable)
                sharedDefaults.set(true, forKey: UserDefaultsKeys.screenCaptureIconEnable)
            }
            
            ContexMenuItems.createDefaultMenuItems()
            ContexMenuItems.saveQuickAccessItems(ContexMenuItems.defaultQuickAccessItems())
            ContexMenuItems.saveCopyAndMoveItems(ContexMenuItems.defaultCopyAndMoveItems())
            ContexMenuItems.saveNewFileItems(ContexMenuItems.defaultNewFileItems())
            ContexMenuItems.saveScreenCaptureItems(ContexMenuItems.defaultScreenCaptureItems())
            ContexMenuItems.saveDuplicateFileCleanupItems(ContexMenuItems.defaultDuplicateFileCleanupItems())
            ContexMenuItems.saveDuplicateFileCleanupMinSize(FileSizeValue(value: 578, unit: .kb))
            ContexMenuItems.saveDuplicateFileCleanupRemovalMethod(.moveToTrash)
            ContexMenuItems.saveDuplicateFileCleanupTargetFolder("~/Desktop")
            LaunchAtStartupManager.shared.setContexMenuEnable(true)
            
            sharedDefaults?.set(1, forKey: UserDefaultsKeys.cutOption)
            sharedDefaults?.set(0, forKey: UserDefaultsKeys.deleteOption)
            
            // 保存新版本号
            defaults.set(currentVersion, forKey: "LastInitializedVersion")
            os_log(.info, "Menu initialization completed for version %@", currentVersion)
            EventReporter.shared.reportSystemInfo()
        }
        
        // 如果语言设置发生变化，执行相应操作
        if previousLanguageSetting != currentLanguageSetting {
            NSLog("语言设置已变更: \(previousLanguageSetting) -> \(currentLanguageSetting)")
            
            // 保存当前语言设置以便下次比较
            defaults.set(currentLanguageSetting, forKey: "PreviousLanguageSetting")
            
            if currentLanguageSetting == "system" {
                // 如果切换到系统语言，删除本地化映射
                sharedDefaults?.removeObject(forKey: UserDefaultsKeys.appsLocalizedTitle)
                sharedDefaults?.removeObject(forKey: UserDefaultsKeys.forderLocalizedTitle)
            } else {
                // 更新快速启动应用程序和系统文件夹的本地化名称映射
                updateQuickLaunchMapping()
                updateSystemFolderMapping()
            }
        }
    }
    
    private func compareVersions(_ version1: String, _ version2: String) -> ComparisonResult {
        let components1 = version1.split(separator: ".").compactMap { Int($0) }
        let components2 = version2.split(separator: ".").compactMap { Int($0) }
        
        let length = max(components1.count, components2.count)
        
        for i in 0..<length {
            let num1 = i < components1.count ? components1[i] : 0
            let num2 = i < components2.count ? components2[i] : 0
            
            if num1 < num2 {
                return .orderedAscending
            } else if num1 > num2 {
                return .orderedDescending
            }
        }
        
        return .orderedSame
    }
    
    // 更新快速启动应用程序的本地化名称映射
    private func updateQuickLaunchMapping() {
        let quickLaunchItems = ContexMenuItems.loadQuickLaunchItems()
        var appMapping: [String: String] = [:]
        
        for item in quickLaunchItems {
            if item.path.hasSuffix(".app") {
                // 获取应用程序的绝对路径
                let absolutePath: String
                if item.path.hasPrefix("~/") {
                    if let pw = getpwuid(getuid()) {
                        let homeDir = String(cString: pw.pointee.pw_dir)
                        let relativePath = String(item.path.dropFirst(2))
                        absolutePath = (homeDir as NSString).appendingPathComponent(relativePath)
                    } else {
                        absolutePath = item.path
                        print("无法获取用户主目录")
                        continue
                    }
                } else {
                    absolutePath = item.path
                }
                
                // 获取应用程序的本地化名称
                let url = URL(fileURLWithPath: absolutePath)
                do {
                    let resourceValues = try url.resourceValues(forKeys: [.localizedNameKey])
                    if let localizedName = resourceValues.localizedName {
                        appMapping[item.path] = localizedName
                    }
                } catch {
                    print("Error getting localized name: \(error)")
                }
            }
        }
        
        // 保存映射到 shared defaults
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(appMapping, forKey: UserDefaultsKeys.appsLocalizedTitle)
        }
    }
    
    // 更新系统文件夹的本地化名称映射
    private func updateSystemFolderMapping() {
        let systemFolderPaths = ["~/Downloads", "~/Pictures", "~/Music", "~/Movies", "~/Documents", "~/Desktop", "/Applications"]
        var folderMapping: [String: String] = [:]
        
        for path in systemFolderPaths {
            // 获取文件夹的绝对路径
            let absolutePath: String
            if path.hasPrefix("~/") {
                if let pw = getpwuid(getuid()) {
                    let homeDir = String(cString: pw.pointee.pw_dir)
                    let relativePath = String(path.dropFirst(2))
                    absolutePath = (homeDir as NSString).appendingPathComponent(relativePath)
                } else {
                    absolutePath = path
                    print("无法获取用户主目录")
                    continue
                }
            } else {
                absolutePath = path
            }
            
            // 获取文件夹的本地化名称
            let url = URL(fileURLWithPath: absolutePath)
            do {
                let resourceValues = try url.resourceValues(forKeys: [.localizedNameKey])
                if let localizedName = resourceValues.localizedName {
                    folderMapping[path] = localizedName
                }
            } catch {
                print("Error getting localized name: \(error)")
            }
        }
        
        // 保存映射到 shared defaults
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(folderMapping, forKey: UserDefaultsKeys.forderLocalizedTitle)
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}
