//
//  MainViewController.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/14.
//

import Cocoa
import OSLog

class MainViewController: NSViewController {
    
    private var mainView: MainView {
        return view as! MainView
    }
    
    override func loadView() {
        self.view = MainView(frame: NSRect(x: 0, y: 0, width: 206.0, height: 660.0))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // 检查并初始化菜单
        checkAndInitializeMenus()
        
        let isExtensionEnabled = RightClickMenuKit.checkExtensionEnabled()
        if isExtensionEnabled == true {
            //self.installEnableScript()
            os_log(.info, "isExtensionEnabled")
        } else {
            self.installEnableScript()
            os_log(.info, "installEnableScript")
        }
    }
    
    private func checkAndInitializeMenus() {
        let defaults = UserDefaults.standard
        let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let savedVersion = defaults.string(forKey: "LastInitializedVersion") ?? "0.0.0"
        let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup)
        
        // 初始化新安装
        if savedVersion ==  "0.0.0" {
            LaunchAtStartupManager.shared.setLaunchAtStartup(enabled: true)
            LaunchAtStartupManager.shared.setContexMenuEnable(true)
            StatusBarManager.shared.isEnabled = true
            UserDefaults.standard.set(true, forKey: "autoUpdate")
        }
        
        if ContexMenuItems.checkSharedMenusAvailable() == false {
            ContexMenuItems.createDefaultMenuItems()
            sharedDefaults?.set(true, forKey: UserDefaultsKeys.quickLauchEnable)
            sharedDefaults?.set(true, forKey: UserDefaultsKeys.quickLauchIconEnable)
            os_log(.info, "createDefaultMenuItems")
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
        
        // 版本升级检查
        if compareVersions(savedVersion, currentVersion) == .orderedAscending {
            // 版本升级，强制初始化所有菜单
            os_log(.info, "Upgrading from version %@ to %@", savedVersion, currentVersion)
            if let sharedDefaults = UserDefaults(suiteName: UserDefaultsKeys.appGroup){
                sharedDefaults.set(true, forKey: UserDefaultsKeys.quickLauchEnable)
                sharedDefaults.set(true, forKey: UserDefaultsKeys.quickLauchIconEnable)
                
                sharedDefaults.set(true, forKey: UserDefaultsKeys.quickAccessEnable)
                sharedDefaults.set(true, forKey: UserDefaultsKeys.quickAccessIconEnable)
                
                sharedDefaults.set(true, forKey: UserDefaultsKeys.copyAndMoveEnable)
                sharedDefaults.set(true, forKey: UserDefaultsKeys.copyAndMoveIconEnable)
                
                sharedDefaults.set(true, forKey: UserDefaultsKeys.newFileEnable)
                sharedDefaults.set(true, forKey: UserDefaultsKeys.newFileIconEnable)
            }
            
            ContexMenuItems.createDefaultMenuItems()
            ContexMenuItems.saveQuickAccessItems(ContexMenuItems.defaultQuickAccessItems())
            ContexMenuItems.saveCopyAndMoveItems(ContexMenuItems.defaultCopyAndMoveItems())
            ContexMenuItems.saveNewFileItems(ContexMenuItems.defaultNewFileItems())
            
            // 保存新版本号
            defaults.set(currentVersion, forKey: "LastInitializedVersion")
            os_log(.info, "Menu initialization completed for version %@", currentVersion)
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
    
    private func installEnableScript() {
        RightClickMenuKit.runShellScript(command: "pluginkit -e 'use' -i dayu.MacGoRightClicks.MacGoFinderSync")
    }
    
    private func runEnableScript() {
        let enableURL = SwiftyMenuScript.enableExtension.scriptURL

        let arguments = [
            "/bin/sh",
            enableURL.path,
            "",
        ]

        do {
            let task = try NSUserUnixTask(url: enableURL)

            task.execute(withArguments: arguments) { error in
                error.map { os_log(.debug, "%@", $0.localizedDescription) }
                os_log(.debug, "complete")
                RightClickMenuKit.showDebugAlert(message: "complete")
            }
        } catch {
            os_log(.debug, "%@", error.localizedDescription)
            RightClickMenuKit.showDebugAlert(message: error.localizedDescription)
        }
    }
    
    deinit {
        // 清理工作（如果需要）
    }
} 
