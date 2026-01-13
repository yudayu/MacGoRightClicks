import Foundation
import Cocoa
import SwiftUI
import Security
import Compression

class UpdateManager: ObservableObject {
    
    static let shared = UpdateManager()
    
    private let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    
    // 更新状态
    enum UpdateStatus {
        case checking
        case available(version: String, downloadURL: URL, remark: String?)
        case appStoreAvailable(version: String, appStoreURL: URL, releaseNotes: String?) // APP_STORE 版本：有新版本可用，跳转到 App Store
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
    
    // 保存新版本号（从升级协议获取）
    private var newVersion: String?
    
    // 检查更新
    func checkForUpdates() {
        DispatchQueue.main.async {
            self.currentStatus = .checking
            self.onStatusChanged?(.checking)
        }
        
        #if APP_STORE
        // APP_STORE 版本：使用 iTunes Lookup API 检查更新
        checkAppStoreUpdates()
        #else
        // 非 APP_STORE 版本：使用原有服务器接口检查更新
        NetworkService.shared.checkForUpdates(currentVersion: currentVersion) { [weak self] success, info, versionData in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                if success, let versionData = versionData {
                    // 比较版本号
                    if self.compareVersions(self.currentVersion, versionData.appVersion) == .orderedAscending {
                        // 有新版本
                        if let downloadURL = URL(string: versionData.appUrl) {
                            // 保存新版本号
                            self.newVersion = versionData.appVersion
                            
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
        #endif
    }
    
    // 静默检查更新（用于自动升级模式，不显示窗口）
    func checkForUpdatesSilently() {
        // 记录检查时间
        recordUpdateCheckTime()
        
        #if APP_STORE
        // APP_STORE 版本：静默检查，如果发现新版本则显示更新窗口（跳转到 App Store）
        checkAppStoreUpdatesSilently()
        #else
        // 非 APP_STORE 版本：原有逻辑
        NetworkService.shared.checkForUpdates(currentVersion: currentVersion) { [weak self] success, info, versionData in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                // 检查是否启用了自动升级模式
                let updateMode = UserDefaults.standard.integer(forKey: "updateMode")
                guard updateMode == 0 else { return } // 只有自动升级模式才自动下载
                
                if success, let versionData = versionData {
                    // 比较版本号
                    if self.compareVersions(self.currentVersion, versionData.appVersion) == .orderedAscending {
                        // 有新版本，自动下载
                        if let downloadURL = URL(string: versionData.appUrl) {
                            print("自动升级：发现新版本 \(versionData.appVersion)，开始自动下载...")
                            self.downloadUpdate(from: downloadURL)
                        }
                    }
                }
            }
        }
        #endif
    }
    
    #if APP_STORE
    /// APP_STORE 版本：静默检查更新，如果发现新版本则通过通知显示更新窗口
    private func checkAppStoreUpdatesSilently() {
        // 获取 Bundle ID
        guard let bundleID = Bundle.main.bundleIdentifier else {
            return
        }
        
        // 构建 iTunes Lookup API URL
        let lookupURLString = "https://itunes.apple.com/lookup?bundleId=\(bundleID)&country=cn"
        guard let lookupURL = URL(string: lookupURLString) else {
            return
        }
        
        // 发起网络请求
        let task = URLSession.shared.dataTask(with: lookupURL) { [weak self] data, response, error in
            guard let self = self else { return }
            
            if error != nil || data == nil {
                return // 静默失败，不显示错误
            }
            
            // 解析 JSON 响应
            do {
                if let json = try JSONSerialization.jsonObject(with: data!) as? [String: Any],
                   let results = json["results"] as? [[String: Any]],
                   let appInfo = results.first {
                    
                    // 获取 App Store 版本号
                    guard let appStoreVersion = appInfo["version"] as? String else {
                        return
                    }
                    
                    // 获取 App Store URL
                    guard let trackViewUrlString = appInfo["trackViewUrl"] as? String,
                          let appStoreURL = URL(string: trackViewUrlString) else {
                        return
                    }
                    
                    // 获取更新说明
                    let releaseNotes = appInfo["releaseNotes"] as? String
                    
                    // 比较版本号
                    let comparison = self.compareVersions(self.currentVersion, appStoreVersion)
                    
                    DispatchQueue.main.async {
                        if comparison == .orderedAscending {
                            // 有新版本可用，显示更新窗口
                            let status = UpdateStatus.appStoreAvailable(
                                version: appStoreVersion,
                                appStoreURL: appStoreURL,
                                releaseNotes: releaseNotes
                            )
                            self.currentStatus = status
                            self.onStatusChanged?(status)
                            
                            // 通过通知显示更新窗口
                            NotificationCenter.default.post(name: Notification.Name("ShowUpdateWindow"), object: nil)
                        }
                    }
                }
            } catch {
                // 静默失败，不显示错误
                return
            }
        }
        
        task.resume()
    }
    #endif
    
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
                
                // 根据文件扩展名确定文件名（支持 .pkg 和 .zip）
                let fileExtension = url.pathExtension.lowercased()
                let fileName = fileExtension == "pkg" ? "Update.pkg" : "Update.zip"
                let destinationURL = appSupportDirURL.appendingPathComponent(fileName)
                
                // 如果目标位置已存在文件，先删除
                if fileManager.fileExists(atPath: destinationURL.path) {
                    try fileManager.removeItem(at: destinationURL)
                }
                
                try fileManager.moveItem(at: tempURL, to: destinationURL)
                
                DispatchQueue.main.async {
                    let status = UpdateStatus.readyToInstall(fileURL: destinationURL)
                    self.currentStatus = status
                    self.onStatusChanged?(status)
                    
                    // 保存待安装的更新包信息（用于下次启动时提示）
                    self.savePendingUpdate(fileURL: destinationURL)
                    
                    // 如果是自动升级模式，静默下载完成后显示安装提示窗口
                    let updateMode = UserDefaults.standard.integer(forKey: "updateMode")
                    if updateMode == 0 { // 0 = 自动升级
                        // 延迟一小段时间，确保下载完成，然后显示安装提示
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                            // 通过通知显示安装提示窗口
                            NotificationCenter.default.post(name: Notification.Name("ShowUpdateInstallPrompt"), object: destinationURL)
                        }
                    }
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
    
    // 安装更新 - 直接使用 pkg 文件安装
    func installUpdate(from fileURL: URL) {
        print("UpdateManager: installUpdate 被调用，文件: \(fileURL.path)")
        
        // 清除待安装记录（因为即将安装）
        clearPendingUpdate()
        
        let fileManager = FileManager.default
        let fileExtension = fileURL.pathExtension.lowercased()
        
        print("UpdateManager: 文件扩展名: \(fileExtension)")
        
        // 检查文件是否存在
        guard fileManager.fileExists(atPath: fileURL.path) else {
            print("UpdateManager: 错误：文件不存在")
            DispatchQueue.main.async {
                self.onStatusChanged?(.error("更新文件不存在"))
            }
            return
        }
        
        print("UpdateManager: 文件存在，开始处理")
        
        // 如果是 pkg 文件，直接使用 macOS 安装器打开
        if fileExtension == "pkg" {
            print("UpdateManager: 检测到 pkg 文件，直接安装")
            installPKG(fileURL: fileURL)
        } else if fileExtension == "zip" {
            // 如果是 zip 文件，先解压，然后查找并安装其中的 pkg 文件
            print("UpdateManager: 检测到 zip 文件，开始解压")
            extractAndInstallZip(fileURL: fileURL)
        } else {
            print("UpdateManager: 错误：不支持的文件格式")
            DispatchQueue.main.async {
                self.onStatusChanged?(.error("不支持的更新文件格式: \(fileExtension)"))
            }
        }
    }
    
    // 解压 zip 文件并安装其中的 pkg
    private func extractAndInstallZip(fileURL: URL) {
        print("UpdateManager: 开始解压 zip 文件: \(fileURL.path)")
        
        // 在后台线程执行解压操作
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else {
                print("UpdateManager: self 已释放，退出解压")
                return
            }
            
            print("UpdateManager: 在后台线程开始解压")
            
            DispatchQueue.main.async {
                self.onStatusChanged?(.error("正在解压更新包..."))
            }
            
            let fileManager = FileManager.default
        
            // 创建临时解压目录
            let tempDir = fileManager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            print("UpdateManager: 临时解压目录: \(tempDir.path)")
        
            do {
                // 创建临时目录
                try fileManager.createDirectory(at: tempDir, withIntermediateDirectories: true)
                print("UpdateManager: 临时目录创建成功")
            
                // 使用 Process 执行 unzip 命令解压
                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
                process.arguments = ["-q", "-o", fileURL.path, "-d", tempDir.path]
            
                let pipe = Pipe()
                process.standardOutput = pipe
                process.standardError = pipe
            
                print("UpdateManager: 执行 unzip 命令...")
                try process.run()
                process.waitUntilExit()
            
                print("UpdateManager: unzip 命令完成，退出码: \(process.terminationStatus)")
            
                guard process.terminationStatus == 0 else {
                    let errorData = pipe.fileHandleForReading.readDataToEndOfFile()
                    let errorString = String(data: errorData, encoding: .utf8) ?? "未知错误"
                    print("UpdateManager: 解压失败，退出码: \(process.terminationStatus), 错误: \(errorString)")
                    DispatchQueue.main.async {
                        self.onStatusChanged?(.error("解压失败，退出码: \(process.terminationStatus)"))
                    }
                    // 清理临时目录
                    try? fileManager.removeItem(at: tempDir)
                    return
                }
            
                print("UpdateManager: zip 文件解压成功")
            
                // 在解压目录中递归查找 pkg 文件
                var pkgFile: URL?
                var fileCount = 0
                if let enumerator = fileManager.enumerator(at: tempDir, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles]) {
                    for case let fileURL as URL in enumerator {
                        fileCount += 1
                        if fileURL.pathExtension.lowercased() == "pkg" {
                            pkgFile = fileURL
                            print("UpdateManager: 找到 pkg 文件: \(fileURL.path)")
                            break
                        }
                    }
                }
                print("UpdateManager: 扫描了 \(fileCount) 个文件")
            
                guard let foundPkgFile = pkgFile else {
                    print("UpdateManager: 未找到 pkg 文件")
                    DispatchQueue.main.async {
                        self.onStatusChanged?(.error("解压后的文件中未找到 pkg 安装包"))
                    }
                    // 清理临时目录
                    try? fileManager.removeItem(at: tempDir)
                    return
                }
            
                print("UpdateManager: 找到 pkg 文件: \(foundPkgFile.path)")
            
                // 将 pkg 文件移动到应用支持目录（避免临时目录被清理）
                let appSupportURL = try fileManager.url(for: .applicationSupportDirectory,
                                                       in: .userDomainMask,
                                                       appropriateFor: nil,
                                                       create: true)
            
                let bundleID = Bundle.main.bundleIdentifier ?? "com.macgo.rightclicks"
                let appSupportDirURL = appSupportURL.appendingPathComponent(bundleID)
            
                try? fileManager.createDirectory(at: appSupportDirURL, withIntermediateDirectories: true)
            
                let finalPkgURL = appSupportDirURL.appendingPathComponent("Update.pkg")
            
                // 如果目标位置已存在文件，先删除
                if fileManager.fileExists(atPath: finalPkgURL.path) {
                    print("UpdateManager: 删除已存在的 pkg 文件: \(finalPkgURL.path)")
                    try fileManager.removeItem(at: finalPkgURL)
                }
            
                // 移动 pkg 文件到应用支持目录
                print("UpdateManager: 移动 pkg 文件到: \(finalPkgURL.path)")
                try fileManager.moveItem(at: foundPkgFile, to: finalPkgURL)
            
                // 清理临时目录
                try? fileManager.removeItem(at: tempDir)
            
                // 清理原始 zip 文件（可选）
                try? fileManager.removeItem(at: fileURL)
            
                print("UpdateManager: pkg 文件已提取，开始安装: \(finalPkgURL.path)")
            
                // 安装 pkg 文件
                DispatchQueue.main.async {
                    print("UpdateManager: 在主线程调用 installPKG")
                    self.installPKG(fileURL: finalPkgURL)
                }
            
            } catch {
                print("UpdateManager: 解压 zip 文件失败: \(error)")
                print("UpdateManager: 错误详情: \(error.localizedDescription)")
                DispatchQueue.main.async {
                    self.onStatusChanged?(.error("解压失败: \(error.localizedDescription)"))
                }
                // 清理临时目录
                try? fileManager.removeItem(at: tempDir)
            }
        }
    }
    
    // 使用 macOS 安装器打开 pkg 文件
    private func installPKG(fileURL: URL) {
        print("UpdateManager: 开始安装 pkg 文件: \(fileURL.path)")
        
        // 创建标记文件，表示这是从 app 内部发起的升级
        // postinstall.sh 会检查这个文件，如果是内部升级才自动打开应用
        let flagFile = "/tmp/rightflow_internal_upgrade.flag"
        FileManager.default.createFile(atPath: flagFile, contents: nil, attributes: nil)
        print("UpdateManager: 创建升级标记文件: \(flagFile)")
        
        // 使用 NSWorkspace 打开 pkg 文件
        // macOS 会自动使用 Installer.app 打开 pkg 文件
        let workspace = NSWorkspace.shared
        
        // 配置打开选项
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        configuration.hides = false
        
        workspace.open(fileURL, configuration: configuration) { [weak self] (app, error) in
            if let error = error {
                DispatchQueue.main.async {
                    self?.onStatusChanged?(.error("无法打开安装包: \(error.localizedDescription)"))
                }
                print("UpdateManager: 打开 pkg 文件失败: \(error)")
                // 如果打开失败，删除标记文件
                try? FileManager.default.removeItem(atPath: flagFile)
                return
            }
            
            print("UpdateManager: pkg 文件已打开，退出应用程序")
            
            // 直接退出应用程序，不显示提示
            // 退出应用可以让安装过程更顺利（避免文件被占用）
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                print("UpdateManager: 退出应用程序，等待用户完成安装")
                NSApp.terminate(nil)
            }
        }
    }
    
    
    // MARK: - APP_STORE 版本更新检查
    
    /// 使用 iTunes Lookup API 检查 App Store 版本更新
    private func checkAppStoreUpdates() {
        // 获取 Bundle ID
        guard let bundleID = Bundle.main.bundleIdentifier else {
            DispatchQueue.main.async {
                let status = UpdateStatus.error("无法获取应用标识符")
                self.currentStatus = status
                self.onStatusChanged?(status)
            }
            return
        }
        
        // 构建 iTunes Lookup API URL
        // 使用 Bundle ID 查询（也可以使用 App Store ID，但 Bundle ID 更通用）
        let lookupURLString = "https://itunes.apple.com/lookup?bundleId=\(bundleID)&country=cn"
        guard let lookupURL = URL(string: lookupURLString) else {
            DispatchQueue.main.async {
                let status = UpdateStatus.error("无效的查询地址")
                self.currentStatus = status
                self.onStatusChanged?(status)
            }
            return
        }
        
        // 发起网络请求
        let task = URLSession.shared.dataTask(with: lookupURL) { [weak self] data, response, error in
            guard let self = self else { return }
            
            if let error = error {
                DispatchQueue.main.async {
                    let status = UpdateStatus.error("网络错误: \(error.localizedDescription)")
                    self.currentStatus = status
                    self.onStatusChanged?(status)
                }
                return
            }
            
            guard let data = data else {
                DispatchQueue.main.async {
                    let status = UpdateStatus.error("未收到服务器响应")
                    self.currentStatus = status
                    self.onStatusChanged?(status)
                }
                return
            }
            
            // 解析 JSON 响应
            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let results = json["results"] as? [[String: Any]],
                   let appInfo = results.first {
                    
                    // 获取 App Store 版本号
                    guard let appStoreVersion = appInfo["version"] as? String else {
                        DispatchQueue.main.async {
                            let status = UpdateStatus.error("无法获取 App Store 版本信息")
                            self.currentStatus = status
                            self.onStatusChanged?(status)
                        }
                        return
                    }
                    
                    // 获取 App Store URL
                    guard let trackViewUrlString = appInfo["trackViewUrl"] as? String,
                          let appStoreURL = URL(string: trackViewUrlString) else {
                        DispatchQueue.main.async {
                            let status = UpdateStatus.error("无法获取 App Store 链接")
                            self.currentStatus = status
                            self.onStatusChanged?(status)
                        }
                        return
                    }
                    
                    // 获取更新说明（releaseNotes）
                    let releaseNotes = appInfo["releaseNotes"] as? String
                    
                    // 比较版本号
                    let comparison = self.compareVersions(self.currentVersion, appStoreVersion)
                    
                    DispatchQueue.main.async {
                        if comparison == .orderedAscending {
                            // 有新版本可用
                            let status = UpdateStatus.appStoreAvailable(
                                version: appStoreVersion,
                                appStoreURL: appStoreURL,
                                releaseNotes: releaseNotes
                            )
                            self.currentStatus = status
                            self.onStatusChanged?(status)
                        } else {
                            // 已是最新版本
                            let status = UpdateStatus.notAvailable
                            self.currentStatus = status
                            self.onStatusChanged?(status)
                        }
                    }
                } else {
                    // 未找到应用信息（可能应用未上架或 Bundle ID 不匹配）
                    DispatchQueue.main.async {
                        let status = UpdateStatus.error("未在 App Store 找到此应用")
                        self.currentStatus = status
                        self.onStatusChanged?(status)
                    }
                }
            } catch {
                DispatchQueue.main.async {
                    let status = UpdateStatus.error("解析响应数据失败: \(error.localizedDescription)")
                    self.currentStatus = status
                    self.onStatusChanged?(status)
                }
            }
        }
        
        task.resume()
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
    
    // 保存待安装的更新包信息
    private func savePendingUpdate(fileURL: URL) {
        let defaults = UserDefaults.standard
        defaults.set(fileURL.path, forKey: "pendingUpdatePath")
        defaults.synchronize()
    }
    
    // 检查是否有待安装的更新包
    func checkPendingUpdate() -> URL? {
        let defaults = UserDefaults.standard
        guard let updatePath = defaults.string(forKey: "pendingUpdatePath") else {
            return nil
        }
        
        let fileURL = URL(fileURLWithPath: updatePath)
        let fileManager = FileManager.default
        
        // 检查文件是否还存在
        if fileManager.fileExists(atPath: updatePath) {
            return fileURL
        } else {
            // 文件不存在，清除记录
            defaults.removeObject(forKey: "pendingUpdatePath")
            defaults.synchronize()
            return nil
        }
    }
    
    // 清除待安装的更新包信息
    func clearPendingUpdate() {
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: "pendingUpdatePath")
        defaults.synchronize()
    }
    
    // MARK: - 更新检查时间管理
    
    private let lastUpdateCheckTimeKey = "lastUpdateCheckTime"
    private let updateCheckInterval: TimeInterval = 24 * 60 * 60 // 24小时（秒）
    
    /// 记录本次检查更新的时间
    private func recordUpdateCheckTime() {
        let defaults = UserDefaults.standard
        defaults.set(Date(), forKey: lastUpdateCheckTimeKey)
        defaults.synchronize()
        print("UpdateManager: 记录更新检查时间: \(Date())")
    }
    
    /// 获取上次检查更新的时间
    func getLastUpdateCheckTime() -> Date? {
        let defaults = UserDefaults.standard
        return defaults.object(forKey: lastUpdateCheckTimeKey) as? Date
    }
    
    /// 检查是否应该进行更新检查（距离上次检查是否超过24小时）
    func shouldCheckForUpdates() -> Bool {
        guard let lastCheckTime = getLastUpdateCheckTime() else {
            // 从未检查过，应该检查
            print("UpdateManager: 从未检查过更新，应该检查")
            return true
        }
        
        let timeSinceLastCheck = Date().timeIntervalSince(lastCheckTime)
        let shouldCheck = timeSinceLastCheck >= updateCheckInterval
        
        if shouldCheck {
            print("UpdateManager: 距离上次检查已超过24小时（\(Int(timeSinceLastCheck / 3600))小时），应该检查")
        } else {
            let remainingHours = Int((updateCheckInterval - timeSinceLastCheck) / 3600)
            print("UpdateManager: 距离上次检查 \(Int(timeSinceLastCheck / 3600)) 小时，还需等待 \(remainingHours) 小时")
        }
        
        return shouldCheck
    }
    
    /// 静默检查更新（带时间判断）- 用于应用激活时检查
    func checkForUpdatesSilentlyIfNeeded() {
        // 检查是否启用了自动升级模式
        let updateMode = UserDefaults.standard.integer(forKey: "updateMode")
        guard updateMode == 0 else {
            print("UpdateManager: 非自动升级模式，跳过检查")
            return
        }
        
        // 检查是否应该检查更新（超过24小时）
        guard shouldCheckForUpdates() else {
            print("UpdateManager: 距离上次检查未超过24小时，跳过检查")
            return
        }
        
        // 执行静默检查
        checkForUpdatesSilently()
    }
    
    /// 静默检查更新（强制检查，不判断时间）- 用于应用启动时检查
    func checkForUpdatesSilentlyForced() {
        // 检查是否启用了自动升级模式
        let updateMode = UserDefaults.standard.integer(forKey: "updateMode")
        guard updateMode == 0 else {
            print("UpdateManager: 非自动升级模式，跳过检查")
            return
        }
        
        // 执行静默检查
        checkForUpdatesSilently()
    }
    
}
