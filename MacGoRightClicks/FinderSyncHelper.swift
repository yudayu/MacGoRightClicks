//
//  FinderSyncHelper.swift
//  MacGo右键
//
//  Created by Yu Dayu on 2025/2/25.
//

import Foundation
import Cocoa

class FinderSyncHelper {
    
    private static let commandHandlers: [MainAppCommand: ([URL]) -> Void] = [
        .confirmDelete: { urls in
            confirmDelete(forURLs: urls)
        },
        .calculateMD5: { urls in
            NSLog("MD5计算功能：\(urls)")
            // TODO: 实现MD5计算功能
        },
        .airDrop: { urls in
            airDrop(forURLs: urls)
        }
    ]
    
    static func handleCommand(_ command: MainAppCommand, forURLs urls: [URL]) {
        commandHandlers[command]?(urls)
    }
    
    private static func airDrop(forURLs urls: [URL]) {
        
        
        DispatchQueue.main.async {
            // 获取 AirDrop 分享服务
            guard let airDropService = NSSharingService(named: .sendViaAirDrop) else {
                print("AirDrop 服务不可用")
                return
            }
            
            // 设置委托（可选，用于处理回调）
            //airDropService.delegate = self
            
            // 执行分享
            airDropService.perform(withItems: urls)
        }
        return
    }
    
    // 添加 FilePromiseProvider 类
    private class FilePromiseProvider: NSObject, NSFilePromiseProviderDelegate {
        let url: URL
        
        init(url: URL) {
            self.url = url
            super.init()
        }
        
        func filePromiseProvider(_ filePromiseProvider: NSFilePromiseProvider, fileNameForType fileType: String) -> String {
            return url.lastPathComponent
        }
        
        func filePromiseProvider(_ filePromiseProvider: NSFilePromiseProvider, writePromiseTo url: URL, completionHandler: @escaping (Error?) -> Void) {
            do {
                try FileManager.default.copyItem(at: self.url, to: url)
                completionHandler(nil)
            } catch {
                completionHandler(error)
            }
        }
    }
    
    private static func confirmDelete(forURLs urls: [URL]) {
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.messageText = "确认删除"
            
            // 根据文件数量显示不同的提示
            let fileCount = urls.count
            alert.informativeText = fileCount > 1 ? 
                "确定要删除这 \(fileCount) 个项目吗？" :
                "确定要删除\(urls[0].lastPathComponent)吗？"
            
            alert.alertStyle = .warning
            alert.addButton(withTitle: "删除")
            alert.addButton(withTitle: "取消")
            
            NSApp.activate(ignoringOtherApps: true)
            
            let response = alert.runModal()
            
            if response == .alertFirstButtonReturn {
                do {
                    // 遍历所有文件进行删除
                    for url in urls {
                        let task = Process()
                        task.executableURL = URL(fileURLWithPath: "/bin/rm")
                        task.arguments = ["-rf", url.path]
                        
                        let pipe = Pipe()
                        task.standardError = pipe
                        
                        try task.run()
                        task.waitUntilExit()
                        
                        if task.terminationStatus != 0 {
                            let data = pipe.fileHandleForReading.readDataToEndOfFile()
                            if let error = String(data: data, encoding: .utf8) {
                                throw NSError(domain: "DeleteError",
                                            code: 1,
                                            userInfo: [NSLocalizedDescriptionKey: "删除失败：\(error)"])
                            }
                        }
                    }
                } catch {
                    NSLog("删除失败：\(error.localizedDescription)")
                    
                    // 显示错误提示
                    let errorAlert = NSAlert()
                    errorAlert.messageText = "删除失败"
                    errorAlert.informativeText = error.localizedDescription
                    errorAlert.alertStyle = .critical
                    errorAlert.runModal()
                }
            }
        }
    }
    
}
