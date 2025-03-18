//
//  RightClickMenuKit.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/2/21.
//


import AppKit
import FinderSync
import Foundation
import OSLog


public enum RightClickMenuKit {

    fileprivate static var mainScriptsDirectory: URL = {
        let manager = FileManager.default
        var scriptsFolder: URL!

        do {
            scriptsFolder = try manager.url(
                for: .applicationScriptsDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            )
        } catch {
            scriptsFolder = manager.urls(
                for: .applicationScriptsDirectory,
                in: .userDomainMask
            ).first!
        }

        return scriptsFolder
    }()

    public static func installScript(
        script: MacGoScript,
        completionHandler: @escaping (Bool) -> Void
    ) {
        do {
            if !FileManager.default.fileExists(atPath: script.dir.path) {
                try FileManager.default.createDirectory(
                    at: script.dir,
                    withIntermediateDirectories: false,
                    attributes: nil
                )
            }
        } catch {
            os_log(.debug, "Failed to create script folder %@", error.localizedDescription)
            completionHandler(false)
            return
        }
        
        let data = script.rawValue.data(using: .utf8)
        
        if !FileManager.default.fileExists(atPath: script.scriptURL.path) {
            // It requires 0700 to execute
            if FileManager.default.createFile(atPath: script.scriptURL.path, contents: data, attributes: [
                FileAttributeKey.posixPermissions: 0o755,
            ]) {
                // Clear the quarantine attribute
                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/usr/bin/xattr")
                process.arguments = ["-c", script.scriptURL.path]
                try? process.run()
                process.waitUntilExit()
                
                completionHandler(true)
            } else {
                completionHandler(false)
            }
        } else {
            completionHandler(true)
        }
    }
    
    public static func checkExtensionEnabled() -> Bool {
        return FIFinderSyncController.isExtensionEnabled
    }

    public static func showExtensionPreferences() {
        FIFinderSyncController.showExtensionManagementInterface()
    }

    public static func checkScriptInstallation(script: MacGoScript) -> Bool {
        do {
            if FileManager.default.fileExists(atPath: script.scriptURL.path) {
                if try FileManager.default.attributesOfItem(atPath: script.scriptURL.path)
                    .contains(where: {
                        $0.key == .posixPermissions && ($0.value as? Int) ?? 0 > 0o700
                    })
                {
                    return true
                } else {
                    try FileManager.default.removeItem(at: script.scriptURL)
                }
            }
        } catch {
            os_log(
                .debug,
                "failed to remove runner: %@ %@",
                script.scriptURL.path,
                error.localizedDescription
            )
        }

        return false
    }

    
    public static func showMainApp(
        completionHandler: ((NSRunningApplication?, Error?) -> Void)? = nil
    ) {
        let appURL = Bundle.appRootURL

        let openConfig = NSWorkspace.OpenConfiguration()
        openConfig.createsNewApplicationInstance = false

        NSWorkspace.shared.openApplication(
            at: appURL,
            configuration: openConfig,
            completionHandler: completionHandler
        )
    }
    
    public static func runEnableScript() {
        let enableURL = MacGoScript.enableExtension.scriptURL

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
            }
        } catch {
            os_log(.debug, "%@", error.localizedDescription)
        }
    }

    

    
    public static func showDebugAlert(message: String) {
        let alert = NSAlert()
        alert.messageText = "调试提示"
        alert.informativeText = message
        alert.alertStyle = .informational
        alert.addButton(withTitle: "确定")
        
        // 使用 beginSheetModal 来显示 alert
        if let window = NSApplication.shared.windows.first {
            alert.beginSheetModal(for: window) { response in
                // 这里可以处理用户点击的按钮响应
                if response == .alertFirstButtonReturn {
                    print("用户点击了确定")
                }
            }
        }
    }
    
    public static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
}

extension Bundle {

    public static var appRootURL: URL {
        var components = main.bundleURL.path.split(separator: "/")

        func isMainApp(_ comp: Substring) -> Bool {
            comp.hasSuffix(".app") && !comp.hasPrefix("SwiftyMenuRunner")
        }

        if let index = components.lastIndex(where: isMainApp) {
            components.removeLast((components.count - 1) - index)
            return URL(fileURLWithPath: "/" + components.joined(separator: "/"))
        }

        return Bundle.main.bundleURL
    }

    public static var runnerAppURL: URL {
        appRootURL.appendingPathComponent("Contents/Applications/SwiftyMenuRunner.app")
    }

}

public enum MacGoScript: String {

    case runner = """
        #!/bin/sh
        action="$1"
        shift 1
        "$action" "$@"
        echo "$action\n$@" >/tmp/swiftymenu.log
        """

    /// Workaround for system Finder Sync UI
    /// @seealso https://github.com/aonez/Keka/issues/1464
    /// @seealso https://forums.developer.apple.com/forums/thread/756711?answerId=812519022#812519022

    case enableExtension =

        """
        #!/bin/sh
        pluginkit -e "use" -i com.MacGo.RightClicks.FinderSyncExt
        """

    var scriptURL: URL {
        switch self {
        case .runner:
            dir.appendingPathComponent("runner.sh")
        case .enableExtension:
            dir.appendingPathComponent("enable.sh")
        }
    }

    var dir: URL {
        switch self {
        case .runner:
            RightClickMenuKit.mainScriptsDirectory
                    .deletingLastPathComponent()
                    .appendingPathComponent("com.MacGo.RightClicks.FinderSyncExt")

        case .enableExtension:
            RightClickMenuKit.mainScriptsDirectory
                    .deletingLastPathComponent()
                    .appendingPathComponent("com.MacGo.RightClicks")
        }
    }
}






/*
 列出所有安装的 finder sync
 pluginkit -mAD -p com.apple.FinderSync -vv
 
 
 
 */
