#!/usr/bin/env swift

import Foundation

// 安装测试脚本到沙盒
let testScriptPath = "/Users/dayu/Local Documents/Coding/right-menu/example_script.sh"
let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
let scriptsDir = documentsPath.appendingPathComponent("Scripts")

// 确保脚本目录存在
if !FileManager.default.fileExists(atPath: scriptsDir.path) {
    try? FileManager.default.createDirectory(at: scriptsDir, withIntermediateDirectories: true, attributes: nil)
}

// 复制脚本文件
let destinationPath = scriptsDir.appendingPathComponent("test_script.sh")
do {
    if FileManager.default.fileExists(atPath: destinationPath.path) {
        try FileManager.default.removeItem(at: destinationPath)
    }
    try FileManager.default.copyItem(atPath: testScriptPath, toPath: destinationPath.path)
    
    // 设置执行权限
    try FileManager.default.setAttributes([
        .posixPermissions: 0o755
    ], ofItemAtPath: destinationPath.path)
    
    print("✅ 测试脚本已安装到: \(destinationPath.path)")
} catch {
    print("❌ 安装测试脚本失败: \(error.localizedDescription)")
}
