import Foundation
import Cocoa
import SwiftUI

class UpdateManager: ObservableObject {
    
    static let shared = UpdateManager()
    
    private let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    
    // 更新状态
    enum UpdateStatus {
        case checking
        case available(version: String, downloadURL: URL, remark: String?)
        case notAvailable
        case error(String)
        case downloading(progress: Float)
        case readyToInstall(fileURL: URL)
    }
    
    // 当前状态 - 支持 SwiftUI
    @Published var currentStatus: UpdateStatus = .checking
    
    // 状态变化回调
    var onStatusChanged: ((UpdateStatus) -> Void)?
    
    private var downloadTask: URLSessionDownloadTask?
    private var observation: NSKeyValueObservation?
    
    // 检查更新
    func checkForUpdates() {
        DispatchQueue.main.async {
            self.currentStatus = .checking
            self.onStatusChanged?(.checking)
        }
        
        NetworkService.shared.checkForUpdates(currentVersion: currentVersion) { [weak self] success, info, versionData in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                if success, let versionData = versionData {
                    // 比较版本号
                    if self.compareVersions(self.currentVersion, versionData.appVersion) == .orderedAscending {
                        // 有新版本
                        if let downloadURL = URL(string: versionData.appUrl) {
                            let status = UpdateStatus.available(
                                version: versionData.appVersion,
                                downloadURL: downloadURL,
                                remark: versionData.remark
                            )
                            self.currentStatus = status
                            self.onStatusChanged?(status)
                        } else {
                            let status = UpdateStatus.error("下载链接无效")
                            self.currentStatus = status
                            self.onStatusChanged?(status)
                        }
                    } else {
                        // 已是最新版本
                        let status = UpdateStatus.notAvailable
                        self.currentStatus = status
                        self.onStatusChanged?(status)
                    }
                } else {
                    // 检查失败
                    let status = UpdateStatus.error(info)
                    self.currentStatus = status
                    self.onStatusChanged?(status)
                }
            }
        }
    }
    
    // 下载更新
    func downloadUpdate(from url: URL) {
        let session = URLSession(configuration: .default, delegate: nil, delegateQueue: nil)
        
        downloadTask = session.downloadTask(with: url) { [weak self] (tempURL, response, error) in
            guard let self = self else { return }
            
            self.observation?.invalidate()
            
            if let error = error {
                DispatchQueue.main.async {
                    let status = UpdateStatus.error("下载失败: \(error.localizedDescription)")
                    self.currentStatus = status
                    self.onStatusChanged?(status)
                }
                return
            }
            
            guard let tempURL = tempURL else {
                DispatchQueue.main.async {
                    let status = UpdateStatus.error("下载完成但找不到文件")
                    self.currentStatus = status
                    self.onStatusChanged?(status)
                }
                return
            }
            
            do {
                // 将下载的文件移动到应用程序支持目录
                let fileManager = FileManager.default
                let appSupportURL = try fileManager.url(for: .applicationSupportDirectory, 
                                                       in: .userDomainMask, 
                                                       appropriateFor: nil, 
                                                       create: true)
                
                let bundleID = Bundle.main.bundleIdentifier ?? "com.macgo.rightclicks"
                let appSupportDirURL = appSupportURL.appendingPathComponent(bundleID)
                
                try? fileManager.createDirectory(at: appSupportDirURL, 
                                               withIntermediateDirectories: true)
                
                let destinationURL = appSupportDirURL.appendingPathComponent("Update.zip")
                
                // 如果目标位置已存在文件，先删除
                if fileManager.fileExists(atPath: destinationURL.path) {
                    try fileManager.removeItem(at: destinationURL)
                }
                
                try fileManager.moveItem(at: tempURL, to: destinationURL)
                
                DispatchQueue.main.async {
                    let status = UpdateStatus.readyToInstall(fileURL: destinationURL)
                    self.currentStatus = status
                    self.onStatusChanged?(status)
                }
            } catch {
                DispatchQueue.main.async {
                    let status = UpdateStatus.error("保存更新文件失败: \(error.localizedDescription)")
                    self.currentStatus = status
                    self.onStatusChanged?(status)
                }
            }
        }
        
        observation = downloadTask?.progress.observe(\.fractionCompleted) { [weak self] progress, _ in
            DispatchQueue.main.async {
                let status = UpdateStatus.downloading(progress: Float(progress.fractionCompleted))
                self?.currentStatus = status
                self?.onStatusChanged?(status)
            }
        }
        
        downloadTask?.resume()
    }
    
    // 取消下载
    func cancelDownload() {
        downloadTask?.cancel()
        observation?.invalidate()
    }
    
    // 安装更新
    func installUpdate(from fileURL: URL) {
        do {
            // 创建临时解压目录
            let fileManager = FileManager.default
            let tempDirectory = fileManager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            try fileManager.createDirectory(at: tempDirectory, withIntermediateDirectories: true)
            
            // 解压更新文件
            try self.unzipFile(at: fileURL, to: tempDirectory)
            
            // 查找解压后的应用程序
            let contents = try fileManager.contentsOfDirectory(at: tempDirectory, includingPropertiesForKeys: nil)
            let appFile = contents.first { $0.pathExtension == "app" }
            
            guard let appFile = appFile else {
                onStatusChanged?(.error("更新包中没有找到应用程序"))
                return
            }
            
            // 获取当前应用路径
            guard let currentAppPath = Bundle.main.bundleURL.path.removingPercentEncoding else {
                onStatusChanged?(.error("无法获取当前应用路径"))
                return
            }
            
            // 创建安装脚本
            let scriptPath = tempDirectory.appendingPathComponent("update_script.sh")
            let parentPath = (currentAppPath as NSString).deletingLastPathComponent
            let script = """
            #!/bin/bash
            sleep 2
            rm -rf "\(currentAppPath)"
            cp -R "\(appFile.path)" "\(parentPath)"
            rm -rf "\(tempDirectory.path)"
            open "\(currentAppPath)"
            """
            
            try script.write(to: scriptPath, atomically: true, encoding: .utf8)
            try fileManager.setAttributes([.posixPermissions: 0o755], ofItemAtPath: scriptPath.path)
            
            // 执行脚本
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/bin/env")
            task.arguments = ["bash", scriptPath.path]
            try task.run()
            
            // 退出应用程序以便更新
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                NSApp.terminate(nil)
            }
            
        } catch {
            onStatusChanged?(.error("安装更新失败: \(error.localizedDescription)"))
        }
    }
    
    // 解压文件
    private func unzipFile(at sourceURL: URL, to destinationURL: URL) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
        process.arguments = ["-o", sourceURL.path, "-d", destinationURL.path]
        try process.run()
        process.waitUntilExit()
        
        if process.terminationStatus != 0 {
            throw NSError(domain: "UpdateManagerErrorDomain", 
                         code: Int(process.terminationStatus), 
                         userInfo: [NSLocalizedDescriptionKey: "解压文件失败"])
        }
    }
    
    // 比较版本号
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
} 
