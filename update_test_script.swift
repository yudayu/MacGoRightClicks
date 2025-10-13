#!/usr/bin/env swift

import Foundation

// 更新测试脚本路径为应用包内路径
let appGroup = "group.32PM2B225A.MacGo.RightMenu"
if let sharedDefaults = UserDefaults(suiteName: appGroup) {
    // 启用执行脚本功能
    sharedDefaults.set(true, forKey: "com.macgo.rightclicks.executeScriptsEnable")
    
    // 添加测试脚本（使用应用包内路径）
    let testScript = ExecuteScriptItem(
        name: "文件信息统计",
        scriptPath: "", // 空路径，将使用bundledScriptPath
        scriptType: .shell,
        isEnabled: true,
        isShowInMainMenu: false,
        acceptsFileParameter: false
    )
    
    let scripts = [testScript]
    if let data = try? JSONEncoder().encode(scripts) {
        sharedDefaults.set(data, forKey: "com.macgo.rightclicks.executeScripts")
        print("✅ 执行脚本功能已启用")
        print("✅ 测试脚本已更新为应用包内路径")
    } else {
        print("❌ 更新测试脚本失败")
    }
} else {
    print("❌ 无法访问共享UserDefaults")
}

// 定义必要的结构体
struct ExecuteScriptItem: Codable, Equatable {
    let id: UUID
    var isEnabled: Bool
    var name: String
    let scriptPath: String
    let scriptType: ScriptType
    var isShowInMainMenu: Bool
    var acceptsFileParameter: Bool
    
    init(name: String, scriptPath: String, scriptType: ScriptType, isEnabled: Bool = true, isShowInMainMenu: Bool = false, acceptsFileParameter: Bool = false) {
        self.id = UUID()
        self.name = name
        self.scriptPath = scriptPath
        self.scriptType = scriptType
        self.isEnabled = isEnabled
        self.isShowInMainMenu = isShowInMainMenu
        self.acceptsFileParameter = acceptsFileParameter
    }
}

enum ScriptType: String, Codable, CaseIterable {
    case shell = "shell"
    case python = "python"
    case appleScript = "applescript"
    case javascript = "javascript"
}

