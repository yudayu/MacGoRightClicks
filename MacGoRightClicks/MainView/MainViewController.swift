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
        
        let isExtensionEnabled = RightClickMenuKit.checkExtensionEnabled()
        if isExtensionEnabled == true {
            os_log(.info, "isExtensionEnabled")
        } else {
            self.installEnableScript()
            os_log(.info, "installEnableScript")
        }
        
        //初始化菜单....
        if ContexMenuItems.checkSharedMenusAvailable() == false {
            ContexMenuItems.createDefaultMenuItems()
            os_log(.info, "createDefaultMenuItems")
        }
        if ContexMenuItems.checkSharedQuickAccessAvailable() == false {
            ContexMenuItems.saveQuickAccessItems(ContexMenuItems.defaultQuickAccessItems())
            os_log(.info, "createDefaultMenuItems")
        }
        if ContexMenuItems.checkSharedCopyAndMoveAvailable() == false {
            ContexMenuItems.saveCopyAndMoveItems(ContexMenuItems.defaultCopyAndMoveItems())
            os_log(.info, "createDefaultMenuItems")
        }
    }
    
    private func installEnableScript() {
//        RightClickMenuKit.runShellScript(command: "pluginkit -e 'use' -i dayu.MacGoRightClicks.MacGoFinderSync;killall Finder")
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
