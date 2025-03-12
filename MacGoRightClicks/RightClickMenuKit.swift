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
        script: SwiftyMenuScript,
        completionHandler: @escaping (Bool) -> Void
    ) {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = false
        panel.canChooseFiles = false
        panel.directoryURL = script.dir
        panel.begin { response in
            guard
                response == .OK,
                let url = panel.url,
                script.dir.path.hasPrefix(url.path)
            else {
                completionHandler(false)
                return
            }

            // Create the subfolder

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
                    completionHandler(true)
                } else {
                    completionHandler(false)
                }
            } else {
                completionHandler(true)
            }
        }
    }
    
    public static func checkIfFinderSyncInstalled() -> Bool {
#if APP_STORE
        let bundleID = "com.MacGo.RightClicks.MacGoFinderSync"
#else
        let bundleID = "com.MacGo.RightClicks.Standalone.MacGoFinderSync"
#endif
        
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/pluginkit")
        task.arguments = ["-m"]  // 列出所有已安装的扩展

        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = pipe

        var result = false

        // 读取命令输出
        pipe.fileHandleForReading.readabilityHandler = { fileHandle in
            let output = fileHandle.readDataToEndOfFile()
            if let outputString = String(data: output, encoding: .utf8) {
                // 检查是否有指定的 Bundle ID
                if outputString.contains(bundleID) {
                    result = true
                }
            }
        }

        do {
            try task.run()
            task.waitUntilExit()  // 等待命令执行完成
        } catch {
            print("执行命令时发生错误: \(error)")
        }

        return result
    }

    public static func checkExtensionEnabled() -> Bool {
        return FIFinderSyncController.isExtensionEnabled
    }

    public static func showExtensionPreferences() {
        FIFinderSyncController.showExtensionManagementInterface()
    }

    public static func checkScriptInstallation(script: SwiftyMenuScript) -> Bool {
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
    
    public static func runShellScript(command: String) {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/zsh")  // 或者你可以使用 /bin/bash
        task.arguments = ["-c", command]  // -c 允许你执行传入的命令

        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = pipe

        // 捕获命令输出
        pipe.fileHandleForReading.readabilityHandler = { fileHandle in
            let output = fileHandle.readDataToEndOfFile()
            if let outputString = String(data: output, encoding: .utf8) {
//                print(outputString)  // 输出命令执行结果
//                os_log(.info, "%@ output %@", command, outputString)
            }
        }

        do {
            try task.run()
            task.waitUntilExit()  // 等待命令执行完成
        } catch {
            os_log(.info, "执行命令时发生错误: \(error)")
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

public enum SwiftyMenuScript: String {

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
#if APP_STORE
    case enableExtension =

        """
        #!/bin/sh
        pluginkit -e "use" -i com.MacGo.RightClicks.MacGoFinderSync
        """
#else
    case enableExtension =
        """
        #!/bin/sh
        pluginkit -e "use" -i com.MacGo.RightClicks.MacGoFinderSync
        """
#endif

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
                    .appendingPathComponent("com.MacGo.RightClicks.MacGoFinderSync")

        case .enableExtension:
            RightClickMenuKit.mainScriptsDirectory
                    .deletingLastPathComponent()
                    .appendingPathComponent("com.MacGo.RightClicks")
        }
    }
}
