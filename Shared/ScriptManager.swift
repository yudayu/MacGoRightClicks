//
//  ScriptManager.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/1/27.
//

import Foundation

/// 脚本管理器 - 负责脚本的存储、权限管理和执行
public class ScriptManager {
    public static let shared = ScriptManager()
    
    private init() {}
    
    // MARK: - 脚本存储目录
    
    /// 脚本存储目录（在App Group共享目录中）
    public var scriptsDirectory: URL {
        guard let appGroupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.32PM2B225A.MacGo.RightMenu") else {
            fatalError("无法获取App Group目录")
        }
        let scriptsDir = appGroupURL.appendingPathComponent("Scripts")
        
        // 确保目录存在
        if !FileManager.default.fileExists(atPath: scriptsDir.path) {
            try? FileManager.default.createDirectory(at: scriptsDir, withIntermediateDirectories: true, attributes: nil)
        }
        
        return scriptsDir
    }
    
    // MARK: - 脚本文件管理
    
    /// 将脚本文件复制到沙盒目录并设置执行权限
    public func installScript(_ item: ExecuteScriptItem) throws {
        let destinationURL = URL(fileURLWithPath: item.sandboxScriptPath)
        
        // 确保目标目录存在
        let destinationDir = destinationURL.deletingLastPathComponent()
        if !FileManager.default.fileExists(atPath: destinationDir.path) {
            try FileManager.default.createDirectory(at: destinationDir, withIntermediateDirectories: true, attributes: nil)
        }
        
        // 优先使用用户自定义脚本；仅当 scriptPath 为空时，回退到应用内置脚本
        let sourceURL: URL
        if !item.scriptPath.isEmpty {
            sourceURL = URL(fileURLWithPath: item.scriptPath)
            logInfo("📁 使用用户指定脚本: \(item.scriptPath)")
        } else if let bundledPath = item.bundledScriptPath {
            sourceURL = URL(fileURLWithPath: bundledPath)
            logInfo("📦 使用应用包内脚本: \(bundledPath)")
        } else {
            throw ScriptError.scriptNotFound("未提供可用的脚本路径")
        }
        
        // 检查源文件是否存在
        guard FileManager.default.fileExists(atPath: sourceURL.path) else {
            throw ScriptError.scriptNotFound(sourceURL.path)
        }
        
        // 复制文件
        if FileManager.default.fileExists(atPath: destinationURL.path) {
            try FileManager.default.removeItem(at: destinationURL)
        }
        try FileManager.default.copyItem(at: sourceURL, to: destinationURL)
        
        // 设置执行权限
        try FileManager.default.setAttributes([
            .posixPermissions: 0o755
        ], ofItemAtPath: destinationURL.path)
        
        logInfo("✅ 脚本安装成功: \(item.name) -> \(destinationURL.path)")
    }
    
    /// 删除脚本文件
    public func uninstallScript(_ item: ExecuteScriptItem) {
        let scriptURL = URL(fileURLWithPath: item.sandboxScriptPath)
        try? FileManager.default.removeItem(at: scriptURL)
        logInfo("🗑️ 脚本删除成功: \(item.name)")
    }
    
    /// 更新脚本文件
    public func updateScript(_ item: ExecuteScriptItem) throws {
        try installScript(item)
    }
    
    // MARK: - 脚本执行
    
    /// 执行脚本
    public func executeScript(_ item: ExecuteScriptItem, targetURL: URL, selectedURLs: [URL]) throws {
        try executeScript(item, targetURL: targetURL, selectedURLs: selectedURLs, outputHandler: nil)
    }
    
    /// 执行脚本（带输出处理）
    public func executeScript(_ item: ExecuteScriptItem, targetURL: URL, selectedURLs: [URL], outputHandler: ((String, String) -> Void)?) throws {
        let scriptPath = item.sandboxScriptPath
        
        // 检查脚本文件是否存在
        guard FileManager.default.fileExists(atPath: scriptPath) else {
            throw ScriptError.scriptNotFound(scriptPath)
        }
        
        // 检查脚本是否可执行，如果不可执行则尝试设置执行权限
        if !FileManager.default.isExecutableFile(atPath: scriptPath) {
            logWarning("⚠️ 脚本文件不可执行，尝试设置执行权限: \(scriptPath)")
            
            // 先尝试清除扩展属性（quarantine 属性可能会阻止执行）
            let xattrProcess = Process()
            xattrProcess.executableURL = URL(fileURLWithPath: "/usr/bin/xattr")
            xattrProcess.arguments = ["-d", "com.apple.quarantine", scriptPath]
            xattrProcess.standardError = Pipe()
            try? xattrProcess.run()
            xattrProcess.waitUntilExit()
            
            // 尝试使用 chmod 命令设置执行权限
            let chmodProcess = Process()
            chmodProcess.executableURL = URL(fileURLWithPath: "/bin/chmod")
            chmodProcess.arguments = ["+x", scriptPath]
            
            let chmodPipe = Pipe()
            chmodProcess.standardError = chmodPipe
            
            do {
                try chmodProcess.run()
                chmodProcess.waitUntilExit()
                
                if chmodProcess.terminationStatus == 0 {
                    logInfo("✅ 成功设置脚本执行权限")
                    
                    // 再次检查是否可执行
                    if !FileManager.default.isExecutableFile(atPath: scriptPath) {
                        // 如果设置权限后仍然不可执行，尝试使用 FileManager 设置权限
                        try FileManager.default.setAttributes([
                            .posixPermissions: 0o755
                        ], ofItemAtPath: scriptPath)
                        
                        logInfo("✅ 使用 FileManager 设置权限完成")
                    }
                } else {
                    let errorData = chmodPipe.fileHandleForReading.readDataToEndOfFile()
                    let errorMessage = String(data: errorData, encoding: .utf8) ?? "未知错误"
                    logWarning("⚠️ chmod 命令执行失败: \(errorMessage)")
                    
                    // 尝试使用 FileManager 设置权限作为备选方案
                    try? FileManager.default.setAttributes([
                        .posixPermissions: 0o755
                    ], ofItemAtPath: scriptPath)
                }
            } catch {
                logWarning("⚠️ 执行 chmod 命令时出错: \(error.localizedDescription)")
                
                // 尝试使用 FileManager 设置权限作为备选方案
                try? FileManager.default.setAttributes([
                    .posixPermissions: 0o755
                ], ofItemAtPath: scriptPath)
            }
            
            // 最终检查：如果仍然不可执行，但文件权限看起来是正确的，我们仍然尝试执行
            // 因为某些情况下 isExecutableFile 可能不准确
            if !FileManager.default.isExecutableFile(atPath: scriptPath) {
                logWarning("⚠️ 文件权限检查仍然失败，但将尝试执行脚本（某些情况下 isExecutableFile 可能不准确）")
            }
        }
        
        // 构建执行命令
        let process = Process()
        let (executable, arguments) = buildCommand(for: item, scriptPath: scriptPath, targetURL: targetURL, selectedURLs: selectedURLs)
        
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        
        // 设置工作目录为目标目录
        process.currentDirectoryURL = targetURL
        
        // 设置环境变量
        var environment = ProcessInfo.processInfo.environment
        environment["TARGET_PATH"] = targetURL.path
        environment["SELECTED_COUNT"] = "\(selectedURLs.count)"
        environment["SELECTED_PATHS"] = selectedURLs.map { $0.path }.joined(separator: "\n")
        process.environment = environment
        
        // 设置输出管道
        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe
        
        logInfo("🚀 执行脚本: \(item.name)")
        logInfo("📁 工作目录: \(targetURL.path)")
        logInfo("📄 脚本路径: \(scriptPath)")
        logInfo("🔧 命令: \(executable) \(arguments.joined(separator: " "))")
        
        do {
            try process.run()
            process.waitUntilExit()
            
            let status = process.terminationStatus
            let stdoutData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
            let stderrData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
            
            let stdout = String(data: stdoutData, encoding: .utf8) ?? ""
            let stderr = String(data: stderrData, encoding: .utf8) ?? ""
            
            logInfo("📊 脚本执行完成: \(item.name)")
            logInfo("📈 退出状态: \(status)")
            
            if !stdout.isEmpty {
                logInfo("📤 标准输出: \(stdout)")
                outputHandler?(stdout, "")
            }
            
            if !stderr.isEmpty {
                logInfo("📥 错误输出: \(stderr)")
                outputHandler?("", stderr)
            }
            
            if status != 0 {
                throw ScriptError.executionFailed(status, stderr)
            }
            
        } catch {
            logError("❌ 脚本执行失败: \(item.name) - \(error.localizedDescription)")
            throw ScriptError.executionError(error)
        }
    }
    
    // MARK: - 私有方法
    
    /// 构建执行命令
    private func buildCommand(for item: ExecuteScriptItem, scriptPath: String, targetURL: URL, selectedURLs: [URL]) -> (String, [String]) {
        var arguments = [scriptPath]
        
        // 如果脚本接受文件参数，则添加选中的文件路径作为参数
        if item.acceptsFileParameter && !selectedURLs.isEmpty {
            // 只传递第一个选中的文件路径作为参数
            arguments.append(selectedURLs[0].path)
        }
        
        switch item.scriptType {
        case .shell:
            return ("/bin/bash", arguments)
        case .python:
            return ("/usr/bin/python3", arguments)
        case .appleScript:
            return ("/usr/bin/osascript", arguments)
        case .javascript:
            return ("/usr/bin/node", arguments)
        }
    }
}

// MARK: - 脚本错误定义

public enum ScriptError: LocalizedError {
    case scriptNotFound(String)
    case scriptNotExecutable(String)
    case executionFailed(Int32, String)
    case executionError(Error)
    
    public var errorDescription: String? {
        switch self {
        case .scriptNotFound(let path):
            return "脚本文件不存在: \(path)"
        case .scriptNotExecutable(let path):
            return "脚本文件不可执行: \(path)"
        case .executionFailed(let status, let error):
            return "脚本执行失败 (退出码: \(status)): \(error)"
        case .executionError(let error):
            return "脚本执行错误: \(error.localizedDescription)"
        }
    }
}
