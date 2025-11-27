//
//  LogManager.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/1/27.
//

import Foundation
import os.log

/// 日志管理器 - 负责将日志写入文件
public class LogManager {
    public static let shared = LogManager()
    
    private let fileManager = FileManager.default
    private let logQueue = DispatchQueue(label: "com.macgo.rightclicks.log", qos: .utility)
    
    // 日志文件路径
    private var logFileURL: URL {
        // 优先使用 App Group 共享容器，如果不可用则使用 Documents 目录
        if let groupURL = fileManager.containerURL(forSecurityApplicationGroupIdentifier: "group.32PM2B225A.MacGo.RightMenu") {
            return groupURL.appendingPathComponent("Logs").appendingPathComponent("MacGoRightClicks.log")
        } else {
            // 降级到 Documents 目录（仅主应用可用）
            let documentsPath = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
            return documentsPath.appendingPathComponent("MacGoRightClicks.log")
        }
    }
    
    private init() {
        // 将日志文件初始化移出 init，避免递归调用
    }
    
    // 公开初始化方法
    public func initialize() {
        setupLogFile()
    }
    
    // MARK: - 日志文件设置
    
    private func setupLogFile() {
        let logURL = logFileURL
        let logDir = logURL.deletingLastPathComponent()
        
        // 确保日志目录存在
        if !fileManager.fileExists(atPath: logDir.path) {
            do {
                try fileManager.createDirectory(at: logDir, withIntermediateDirectories: true, attributes: nil)
                print("📁 创建日志目录: \(logDir.path)")
            } catch {
                print("❌ 创建日志目录失败: \(error.localizedDescription)")
            }
        }
        
        // 如果日志文件不存在，创建它
        if !fileManager.fileExists(atPath: logURL.path) {
            let success = fileManager.createFile(atPath: logURL.path, contents: nil, attributes: nil)
            if success {
//                print("📝 创建日志文件: \(logURL.path)")
            } else {
                print("❌ 创建日志文件失败: \(logURL.path)")
            }
        }
        
        // 如果日志文件过大（>10MB），清空它
        if let attributes = try? fileManager.attributesOfItem(atPath: logURL.path),
           let fileSize = attributes[.size] as? Int64,
           fileSize > 10 * 1024 * 1024 {
            do {
                try "".write(to: logURL, atomically: true, encoding: .utf8)
                print("🧹 日志文件过大，已清空: \(logURL.path)")
            } catch {
                print("❌ 清空日志文件失败: \(error.localizedDescription)")
            }
        }
    }
    
    // MARK: - 日志写入
    
    /// 写入日志到文件
    public func log(_ message: String, level: LogLevel = .info, file: String = #file, function: String = #function, line: Int = #line) {
        // 确保先初始化日志文件，使用 once 机制或 lazy var 更好，但为了修复递归，我们先简单检查
        // 注意：这里不再调用 setupLogFile，因为它会打日志从而死循环。
        // setupLogFile 应该在 App 启动时显式调用一次。
        
        let timestamp = DateFormatter.logFormatter.string(from: Date())
        let fileName = URL(fileURLWithPath: file).lastPathComponent
        let logMessage = "[\(timestamp)] [\(level.rawValue)] [\(fileName):\(line)] \(function): \(message)\n"
        
        logQueue.async { [weak self] in
            guard let self = self else { return }
            
            // 写入文件
            if let data = logMessage.data(using: .utf8) {
                if let fileHandle = try? FileHandle(forWritingTo: self.logFileURL) {
                    fileHandle.seekToEndOfFile()
                    fileHandle.write(data)
                    fileHandle.closeFile()
                } else {
                    // 如果文件句柄打开失败，尝试直接写入
                    try? logMessage.write(to: self.logFileURL, atomically: true, encoding: .utf8)
                }
            }
            
            // 同时输出到控制台
            print(logMessage.trimmingCharacters(in: .whitespacesAndNewlines))
        }
    }
    
    /// 获取日志文件路径
    public func getLogFileURL() -> URL {
        return logFileURL
    }
    
    /// 获取当前日志存储位置信息
    public func getLogStorageInfo() -> String {
        if fileManager.containerURL(forSecurityApplicationGroupIdentifier: "group.32PM2B225A.MacGo.RightMenu") != nil {
            return "App Group 共享容器: \(logFileURL.path)"
        } else {
            return "Documents 目录: \(logFileURL.path)"
        }
    }
    
    /// 清空日志文件
    public func clearLog() {
        logQueue.async { [weak self] in
            guard let self = self else { return }
            try? "".write(to: self.logFileURL, atomically: true, encoding: .utf8)
        }
    }
}

// MARK: - 日志级别

public enum LogLevel: String {
    case debug = "DEBUG"
    case info = "INFO"
    case warning = "WARNING"
    case error = "ERROR"
}

// MARK: - 日期格式化器扩展

extension DateFormatter {
    static let logFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
        return formatter
    }()
}

// MARK: - 便捷日志方法

public func logDebug(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
    LogManager.shared.log(message, level: .debug, file: file, function: function, line: line)
}

public func logInfo(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
    LogManager.shared.log(message, level: .info, file: file, function: function, line: line)
}

public func logWarning(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
    LogManager.shared.log(message, level: .warning, file: file, function: function, line: line)
}

public func logError(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
    LogManager.shared.log(message, level: .error, file: file, function: function, line: line)
}
