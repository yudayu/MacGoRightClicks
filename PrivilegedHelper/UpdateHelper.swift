import Foundation

/// UpdateHelper - 负责执行应用升级的可执行程序
/// 通过命令行参数接收升级信息，在应用退出后继续执行升级操作

// 使用 @main 属性标记入口点
@main
enum UpdateHelper {
    static func main() {
        let args = CommandLine.arguments
        
        guard args.count >= 5 else {
            print("Usage: UpdateHelper <currentAppPath> <newAppPath> <tempDirectory> <bundleIdentifier>")
            exit(1)
        }
        
        let currentAppPath = args[1]
        let newAppPath = args[2]
        let tempDirectory = args[3]
        let bundleIdentifier = args[4]
        
        let helper = UpdateHelperExecutor(
            currentAppPath: currentAppPath,
            newAppPath: newAppPath,
            tempDirectory: tempDirectory,
            bundleIdentifier: bundleIdentifier
        )
        
        helper.execute()
    }
}

class UpdateHelperExecutor {
    private let currentAppPath: String
    private let newAppPath: String
    private let tempDirectory: String
    private let bundleIdentifier: String
    
    private let fileManager = FileManager.default
    
    init(currentAppPath: String, newAppPath: String, tempDirectory: String, bundleIdentifier: String) {
        self.currentAppPath = currentAppPath
        self.newAppPath = newAppPath
        self.tempDirectory = tempDirectory
        self.bundleIdentifier = bundleIdentifier
    }
    
    func execute() {
        log("开始执行升级任务...")
        
        // 1. 等待应用退出
        waitForAppToExit()
        
        // 2. 安全删除旧应用
        if !safeRemoveOldApp() {
            log("错误: 无法删除旧应用")
            exit(1)
        }
        
        // 3. 复制新应用
        if !copyNewApp() {
            log("错误: 无法复制新应用")
            exit(1)
        }
        
        // 4. 清理临时文件
        cleanup()
        
        // 5. 启动新应用
        launchNewApp()
        
        log("升级任务完成")
        exit(0)
    }
    
    private func waitForAppToExit() {
        log("等待应用进程退出...")
        
        let maxWait = 30
        var waitCount = 0
        
        while waitCount < maxWait {
            // 检查进程是否还在运行
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/bin/bash")
            task.arguments = ["-c", "pgrep -f '\(bundleIdentifier)'"]
            task.standardOutput = Pipe()
            task.standardError = Pipe()
            
            do {
                try task.run()
                task.waitUntilExit()
                
                if task.terminationStatus != 0 {
                    // 进程已退出
                    log("应用进程已退出")
                    break
                }
            } catch {
                log("检查进程状态失败: \(error.localizedDescription)")
            }
            
            Thread.sleep(forTimeInterval: 1.0)
            waitCount += 1
        }
        
        // 额外等待确保文件系统释放
        Thread.sleep(forTimeInterval: 2.0)
    }
    
    private func safeRemoveOldApp() -> Bool {
        log("准备删除旧应用: \(currentAppPath)")
        
        guard fileManager.fileExists(atPath: currentAppPath) else {
            log("旧应用不存在，跳过删除")
            return true
        }
        
        // 禁用 Finder 扩展
        disableFinderExtensions()
        
        // 多次尝试删除
        let maxAttempts = 10
        for attempt in 1...maxAttempts {
            log("尝试删除旧应用 (第 \(attempt)/\(maxAttempts) 次)...")
            
            // 检查文件是否被占用
            if isFileInUse(currentAppPath) {
                log("文件仍被占用，等待释放...")
                terminateProcessesUsingFile(currentAppPath)
                Thread.sleep(forTimeInterval: 2.0)
                continue
            }
            
            // 移除保护标志
            let chflagsTask = Process()
            chflagsTask.executableURL = URL(fileURLWithPath: "/usr/bin/chflags")
            chflagsTask.arguments = ["-R", "nouchg,noschg", currentAppPath]
            try? chflagsTask.run()
            chflagsTask.waitUntilExit()
            
            // 尝试删除
            do {
                try fileManager.removeItem(atPath: currentAppPath)
                
                // 同步文件系统
                let syncTask = Process()
                syncTask.executableURL = URL(fileURLWithPath: "/bin/sync")
                try? syncTask.run()
                syncTask.waitUntilExit()
                
                Thread.sleep(forTimeInterval: 1.0)
                
                // 验证删除是否成功
                if !fileManager.fileExists(atPath: currentAppPath) {
                    log("✓ 成功删除旧应用")
                    return true
                } else {
                    log("警告: 删除操作完成但文件仍存在")
                }
            } catch {
                log("删除操作失败: \(error.localizedDescription)")
            }
            
            Thread.sleep(forTimeInterval: 2.0)
        }
        
        // 最后一次强制删除
        log("执行最后一次强制删除...")
        let chflagsTask = Process()
        chflagsTask.executableURL = URL(fileURLWithPath: "/usr/bin/chflags")
        chflagsTask.arguments = ["-R", "nouchg,noschg", currentAppPath]
        try? chflagsTask.run()
        chflagsTask.waitUntilExit()
        
        do {
            try fileManager.removeItem(atPath: currentAppPath)
            sync()
            Thread.sleep(forTimeInterval: 2.0)
            
            if !fileManager.fileExists(atPath: currentAppPath) {
                log("✓ 强制删除成功")
                return true
            }
        } catch {
            log("强制删除失败: \(error.localizedDescription)")
        }
        
        return false
    }
    
    private func copyNewApp() -> Bool {
        log("复制新应用到目标位置...")
        
        guard fileManager.fileExists(atPath: newAppPath) else {
            log("错误: 新应用文件不存在: \(newAppPath)")
            return false
        }
        
        let parentPath = (currentAppPath as NSString).deletingLastPathComponent
        let targetPath = (parentPath as NSString).appendingPathComponent((newAppPath as NSString).lastPathComponent)
        
        do {
            // 如果目标已存在，先删除
            if fileManager.fileExists(atPath: targetPath) {
                try fileManager.removeItem(atPath: targetPath)
            }
            
            // 复制新应用
            try fileManager.copyItem(atPath: newAppPath, toPath: targetPath)
            
            // 同步文件系统
            sync()
            Thread.sleep(forTimeInterval: 1.0)
            
            // 验证复制是否成功
            if fileManager.fileExists(atPath: targetPath) {
                log("✓ 新应用复制成功")
                return true
            } else {
                log("错误: 复制操作完成但文件不存在")
                return false
            }
        } catch {
            log("复制新应用失败: \(error.localizedDescription)")
            return false
        }
    }
    
    private func cleanup() {
        log("清理临时文件...")
        
        // 清理临时目录
        if fileManager.fileExists(atPath: tempDirectory) {
            try? fileManager.removeItem(atPath: tempDirectory)
        }
        
        log("清理完成")
    }
    
    private func launchNewApp() {
        log("启动新应用...")
        
        let appPath = currentAppPath // 新应用已经复制到相同位置
        
        let openTask = Process()
        openTask.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        openTask.arguments = ["-a", appPath]
        
        do {
            try openTask.run()
            log("✓ 新应用已启动")
        } catch {
            log("启动新应用失败: \(error.localizedDescription)")
        }
    }
    
    private func disableFinderExtensions() {
        log("禁用 Finder 扩展...")
        
        let extensionsPath = (currentAppPath as NSString).appendingPathComponent("Contents/PlugIns")
        guard fileManager.fileExists(atPath: extensionsPath) else {
            return
        }
        
        let pluginkitTask = Process()
        pluginkitTask.executableURL = URL(fileURLWithPath: "/usr/bin/pluginkit")
        
        if let contents = try? fileManager.contentsOfDirectory(atPath: extensionsPath) {
            for item in contents where item.hasSuffix(".appex") {
                let extensionPath = (extensionsPath as NSString).appendingPathComponent(item)
                pluginkitTask.arguments = ["-d", extensionPath]
                try? pluginkitTask.run()
                pluginkitTask.waitUntilExit()
            }
        }
        
        Thread.sleep(forTimeInterval: 1.0)
    }
    
    private func isFileInUse(_ path: String) -> Bool {
        let lsofTask = Process()
        lsofTask.executableURL = URL(fileURLWithPath: "/usr/sbin/lsof")
        lsofTask.arguments = [path]
        lsofTask.standardOutput = Pipe()
        lsofTask.standardError = Pipe()
        
        do {
            try lsofTask.run()
            lsofTask.waitUntilExit()
            return lsofTask.terminationStatus == 0
        } catch {
            return false
        }
    }
    
    private func terminateProcessesUsingFile(_ path: String) {
        let lsofTask = Process()
        let outputPipe = Pipe()
        lsofTask.executableURL = URL(fileURLWithPath: "/usr/sbin/lsof")
        lsofTask.arguments = [path]
        lsofTask.standardOutput = outputPipe
        lsofTask.standardError = Pipe()
        
        do {
            try lsofTask.run()
            lsofTask.waitUntilExit()
            
            if let outputData = try? outputPipe.fileHandleForReading.readDataToEndOfFile(),
               let output = String(data: outputData, encoding: .utf8) {
                let lines = output.components(separatedBy: .newlines)
                for line in lines.dropFirst() { // 跳过标题行
                    let components = line.components(separatedBy: .whitespaces)
                    if components.count > 1, let pidString = components.first, let pid = Int32(pidString) {
                        log("终止占用进程 PID: \(pid)")
                        kill(pid, SIGTERM)
                        Thread.sleep(forTimeInterval: 0.5)
                        kill(pid, SIGKILL)
                    }
                }
            }
        } catch {
            log("检查占用进程失败: \(error.localizedDescription)")
        }
    }
    
    private func sync() {
        let syncTask = Process()
        syncTask.executableURL = URL(fileURLWithPath: "/bin/sync")
        try? syncTask.run()
        syncTask.waitUntilExit()
    }
    
    private func log(_ message: String) {
        let timestamp = DateFormatter().apply {
            $0.dateFormat = "yyyy-MM-dd HH:mm:ss"
        }.string(from: Date())
        
        let logMessage = "\(timestamp) - \(message)\n"
        print(logMessage, terminator: "")
        
        // 同时写入日志文件
        if let logData = logMessage.data(using: .utf8),
           let logFile = FileHandle(forWritingAtPath: "/tmp/rightflow_update.log") {
            logFile.seekToEndOfFile()
            logFile.write(logData)
            logFile.closeFile()
        } else {
            // 如果文件不存在，创建它
            try? logMessage.write(toFile: "/tmp/rightflow_update.log", atomically: true, encoding: .utf8)
        }
    }
}

extension DateFormatter {
    func apply(_ block: (DateFormatter) -> Void) -> DateFormatter {
        block(self)
        return self
    }
}

