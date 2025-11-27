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
        
        // 延迟检查并初始化菜单，避免在视图加载时触发递归初始化
        // 首次安装时，这些初始化会访问多个单例，可能导致递归锁定
        DispatchQueue.main.async {
            self.checkAndInitializeMenus()
        }
        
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
        
        // 初始化新安装（延迟执行单例访问，避免在视图加载时触发递归初始化）
        if savedVersion ==  "0.0.0" {
            // 先保存版本号，避免重复执行
            defaults.set(currentVersion, forKey: "LastInitializedVersion")
            
            // 首次安装时保存当前语言设置（不涉及单例，可以立即执行）
            defaults.set(currentLanguageSetting, forKey: "PreviousLanguageSetting")
            sharedDefaults?.set(1, forKey: UserDefaultsKeys.cutOption)
            sharedDefaults?.set(0, forKey: UserDefaultsKeys.deleteOption)
            
            // 延迟执行涉及单例的初始化，避免在视图加载时触发递归初始化
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                
                ContexMenuItems.suppressNotifications = true
                defer {
                    ContexMenuItems.suppressNotifications = false
                    DistributedNotificationCenter.default().postNotificationName(.menuItemsUpdated, object: nil)
                }
                
                // 首次安装时，直接写入 UserDefaults 确保右键菜单功能被启用
                if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                    sharedDefaults.set(true, forKey: UserDefaultsKeys.contexMenuEnable)
                    sharedDefaults.synchronize()
                }
                
                // 同时通过 Manager 设置（双重保险）
                LaunchAtStartupManager.shared.setContexMenuEnable(true)
                StatusBarManager.shared.isEnabled = true
                UserDefaults.standard.set(true, forKey: "autoUpdate")
                
                // 首次安装时自动扫描并初始化打开方式功能
                self.initializeOpenWithFeature()
                
                // 初始化默认脚本
                self.initializeDefaultScripts()
                
//                AppDelegate().requestFullDiskAccess()
            }
            // 首次安装时，继续执行后续检查（利用版本升级逻辑或常规检查来创建默认菜单和设置）
            // 注意：由于 savedVersion 为 0.0.0，后续的版本比较逻辑也会判定为升级，从而执行升级初始化逻辑
            // return
        }
    
        // 延迟执行所有 ContexMenuItems 检查，避免在视图加载时触发递归初始化
        // 这些检查如果返回 false，会执行 createDefaultMenuItems() 等操作
        // 这些操作会发送 DistributedNotificationCenter 通知，可能触发其他组件初始化
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            // 抑制通知
            ContexMenuItems.suppressNotifications = true
            defer {
                ContexMenuItems.suppressNotifications = false
                // 如果有数据变更，这里发送一次通知可能更好，但由于这里是零散的检查，
                // 且通常只有异常情况才会触发写入，所以暂时不强制发送全局刷新，
                // 而是依赖各个 save 方法原本应该发送的通知（现在被抑制了）。
                // 为了保险，如果发生了任何写入，最好还是刷新一下。
                // 简单起见，我们总是发送一次刷新，反正 SharedMenuBuilder 会防抖或开销不大。
                DistributedNotificationCenter.default().postNotificationName(.menuItemsUpdated, object: nil)
            }
            
            let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup)
            
            if ContexMenuItems.checkSharedMenusAvailable() == false {
                ContexMenuItems.createDefaultMenuItems()
                sharedDefaults?.set(true, forKey: UserDefaultsKeys.menuItemIconEnable)
                os_log(.info, "createDefaultMenuItems")
            }
            
            if ContexMenuItems.checkSharedQuickLaunchAvailable() == false {
                ContexMenuItems.saveQuickLaunchItems(ContexMenuItems.defaultQuickLaunchItems())
                sharedDefaults?.set(true, forKey: UserDefaultsKeys.quickLauchIconEnable)
                // 确保 Quick Launch 功能也被启用
                // 注意：UserDefaultsKeys.quickLauchEnable 在 MenuItem.swift 中被注释掉了，
                // 如果需要启用，请确认 key 是否正确。这里假设它是需要的。
                 sharedDefaults?.set(true, forKey: "com.macgo.rightclicks.quickLauchEnable")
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
                ContexMenuItems.saveDuplicateFileCleanupMinSize(FileSizeValue(value: 0, unit: .kb))
                ContexMenuItems.saveDuplicateFileCleanupRemovalMethod(.moveToTrash)
                ContexMenuItems.saveDuplicateFileCleanupTargetFolder("~/Desktop")
                sharedDefaults?.set(true, forKey: UserDefaultsKeys.duplicateFileCleanupEnable)
                sharedDefaults?.set(true, forKey: UserDefaultsKeys.duplicateFileCleanupIconEnable)
                os_log(.info, "createDefaultDuplicateFileCleanupItems")
            }
            
            if ContexMenuItems.checkCustomIconsAvailable() == false {
                ContexMenuItems.saveCustomIconItems(ContexMenuItems.defaultCustomIconItems())
                sharedDefaults?.set(true, forKey: UserDefaultsKeys.customIconsEnable)
                os_log(.info, "createDefaultCustomIconItems")
            }
            
            // 总是检查并初始化默认脚本，确保文件存在且完整
            // (注意：initializeDefaultScripts 内部有去重和存在性检查，开销很小)
            self.initializeDefaultScripts()
            
            if ContexMenuItems.checkOpenWithAvailable() == false {
                ContexMenuItems.saveOpenWithItems(ContexMenuItems.defaultOpenWithItems())
                sharedDefaults?.set(true, forKey: UserDefaultsKeys.openWithEnable)
                os_log(.info, "createDefaultOpenWithItems")
            }
        }
        
        // 版本升级检查（完全异步执行，避免在视图加载时触发递归初始化）
        // 注意：版本升级时会执行大量 ContexMenuItems 操作，这些操作会发送 DistributedNotificationCenter 通知
        // 通知可能会触发其他组件的初始化（如 SharedMenuBuilder），而这些组件的初始化可能会访问单例
        // 因此需要将整个版本升级逻辑都移到异步任务中
        let versionComparison = compareVersions(savedVersion, currentVersion)
        if versionComparison == .orderedAscending {
            // 版本升级，强制初始化所有菜单
            os_log(.info, "Upgrading from version %@ to %@", savedVersion, currentVersion)
            
            // 先保存新版本号（在延迟执行之前保存，避免重复执行）
            defaults.set(currentVersion, forKey: "LastInitializedVersion")
            
            // 将整个版本升级逻辑都移到异步任务中，包括 ContexMenuItems 操作
            // 因为这些操作会发送通知，可能会触发其他组件的初始化
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                
                // 抑制通知发送，避免在批量操作时产生大量通知导致可能的递归锁定或性能问题
                ContexMenuItems.suppressNotifications = true
                defer {
                    ContexMenuItems.suppressNotifications = false
                    // 操作完成后发送一次通知，触发更新
                    DistributedNotificationCenter.default().postNotificationName(.menuItemsUpdated, object: nil)
                }
                
                // 执行不涉及单例的操作
                if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup){
                    // 显式启用右键菜单功能 (直接写入，确保无误)
                    sharedDefaults.set(true, forKey: UserDefaultsKeys.contexMenuEnable)
                    
                    sharedDefaults.set(true, forKey: UserDefaultsKeys.menuItemIconEnable)
                    
                    sharedDefaults.set(true, forKey: "com.macgo.rightclicks.quickLauchEnable")
//                    sharedDefaults.set(true, forKey: UserDefaultsKeys.quickLauchEnable)
                    sharedDefaults.set(true, forKey: UserDefaultsKeys.quickLauchIconEnable)
                    
                    sharedDefaults.set(true, forKey: UserDefaultsKeys.quickAccessEnable)
                    sharedDefaults.set(true, forKey: UserDefaultsKeys.quickAccessIconEnable)
                    
                    sharedDefaults.set(true, forKey: UserDefaultsKeys.copyAndMoveEnable)
                    sharedDefaults.set(true, forKey: UserDefaultsKeys.copyAndMoveIconEnable)
                    
                    sharedDefaults.set(true, forKey: UserDefaultsKeys.newFileEnable)
                    sharedDefaults.set(true, forKey: UserDefaultsKeys.newFileIconEnable)
                    
                    sharedDefaults.set(true, forKey: UserDefaultsKeys.screenCaptureEnable)
                    sharedDefaults.set(true, forKey: UserDefaultsKeys.screenCaptureIconEnable)
                    
                    sharedDefaults.set(true, forKey: UserDefaultsKeys.duplicateFileCleanupEnable)
                    sharedDefaults.set(true, forKey: UserDefaultsKeys.duplicateFileCleanupIconEnable)
                    
                    sharedDefaults.set(true, forKey: UserDefaultsKeys.customIconsEnable)
                }
                
                // 执行 ContexMenuItems 操作（这些操作会发送通知，可能触发其他组件初始化）
                ContexMenuItems.createDefaultMenuItems()
                ContexMenuItems.saveQuickAccessItems(ContexMenuItems.defaultQuickAccessItems())
                ContexMenuItems.saveCopyAndMoveItems(ContexMenuItems.defaultCopyAndMoveItems())
                ContexMenuItems.saveNewFileItems(ContexMenuItems.defaultNewFileItems())
                ContexMenuItems.saveDuplicateFileCleanupItems(ContexMenuItems.defaultDuplicateFileCleanupItems())
                ContexMenuItems.saveDuplicateFileCleanupMinSize(FileSizeValue(value: 0, unit: .kb))
                ContexMenuItems.saveDuplicateFileCleanupRemovalMethod(.moveToTrash)
                ContexMenuItems.saveDuplicateFileCleanupTargetFolder("~/Desktop")
                
                if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
                    sharedDefaults.set(1, forKey: UserDefaultsKeys.cutOption)
                    sharedDefaults.set(0, forKey: UserDefaultsKeys.deleteOption)
                }
                
                // 执行涉及单例的初始化
                LaunchAtStartupManager.shared.setContexMenuEnable(true)
                
                // 初始化默认脚本（如果不存在）
                self.initializeDefaultScripts()
                
                // 初始化打开方式功能（如果不存在）
                self.initializeOpenWithFeature()
                
                os_log(.info, "Menu initialization completed for version %@", currentVersion)
                EventReporter.shared.reportSystemInfo()
            }
        }
        
        // 如果语言设置发生变化，执行相应操作
        if previousLanguageSetting != currentLanguageSetting {
            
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
    
    // 初始化默认脚本
    private func initializeDefaultScripts() {
        logInfo("🚀 开始初始化默认脚本")
        
        guard let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) else {
            logError("❌ 无法访问共享UserDefaults")
            return
        }
        
        var scripts = ContexMenuItems.loadExecuteScriptItems()
        var saveNeeded = false
        var anyScriptInstalled = false
        
        // 辅助函数：检查并安装脚本
        func checkAndInstallScript(name: String, createItem: () -> ExecuteScriptItem) {
            if let index = scripts.firstIndex(where: { $0.name == name }) {
                // 脚本已在列表中，检查文件是否存在
                let item = scripts[index]
                let fileExists = FileManager.default.fileExists(atPath: item.sandboxScriptPath)
                
                if !fileExists {
                    logInfo("⚠️ \(name) 脚本文件缺失，尝试重新安装")
                    do {
                        try ScriptManager.shared.installScript(item)
                        logInfo("✅ \(name) 脚本重新安装成功")
                        anyScriptInstalled = true
                    } catch {
                        logError("❌ \(name) 脚本重新安装失败: \(error.localizedDescription)")
                    }
                } else {
                    logInfo("✅ \(name) 脚本已存在且文件完整")
                }
            } else {
                // 脚本不在列表中，创建并安装
                let item = createItem()
                scripts.append(item)
                saveNeeded = true
                
                logInfo("➕ 添加新脚本: \(name)")
                do {
                    try ScriptManager.shared.installScript(item)
                    logInfo("✅ \(name) 脚本安装成功")
                    anyScriptInstalled = true
                } catch {
                    logError("❌ \(name) 脚本安装失败: \(error.localizedDescription)")
                }
            }
        }
        
        // 检查禁止屏保脚本
        checkAndInstallScript(name: "禁止屏幕保护程序") {
            ExecuteScriptItem(
                name: "禁止屏幕保护程序",
                scriptPath: "",
                scriptType: .shell,
                isEnabled: true,
                isShowInMainMenu: false,
                acceptsFileParameter: false
            )
        }
        
        // 检查恢复屏保脚本
        checkAndInstallScript(name: "恢复屏幕保护程序") {
            ExecuteScriptItem(
                name: "恢复屏幕保护程序",
                scriptPath: "",
                scriptType: .shell,
                isEnabled: true,
                isShowInMainMenu: false,
                acceptsFileParameter: false
            )
        }
        
        // 如果有更变，保存列表并启用功能
        if saveNeeded {
            ContexMenuItems.saveExecuteScriptItems(scripts)
            sharedDefaults.set(true, forKey: UserDefaultsKeys.executeScriptsEnable)
            logInfo("💾 脚本列表已更新并保存")
        }
        
        // 如果安装了任何脚本，可能需要刷新
        if saveNeeded || anyScriptInstalled {
             // 可以在这里发送额外的通知，如果需要的话
        }
        
        logInfo("🎉 默认脚本初始化完成")
    }
    
    // 初始化打开方式功能
    private func initializeOpenWithFeature() {
        logInfo("🚀 开始初始化打开方式功能...")
        
        // 检查是否已经有打开方式数据
        if ContexMenuItems.checkOpenWithAvailable() {
            logInfo("✅ 打开方式功能已存在，跳过初始化")
            return
        }
        
        // 扫描已安装的目录编辑器应用
        let scannedItems = ContexMenuItems.scanInstalledDirectoryEditors()
        
        if scannedItems.isEmpty {
            logInfo("⚠️ 未找到可用的目录编辑器应用")
            return
        }
        
        // 保存扫描到的应用
        ContexMenuItems.saveOpenWithItems(scannedItems)
        
        // 启用打开方式功能
        if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup) {
            sharedDefaults.set(true, forKey: UserDefaultsKeys.openWithEnable)
            sharedDefaults.set(true, forKey: UserDefaultsKeys.openWithIconEnable)
            sharedDefaults.synchronize()
        }
        
        logInfo("✅ 打开方式功能初始化完成，找到 \(scannedItems.count) 个应用")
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

