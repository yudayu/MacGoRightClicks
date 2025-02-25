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
            showConfirmDialog(forURLs: urls)
        },
        .calculateMD5: { urls in
            NSLog("MD5计算功能：\(urls)")
            // TODO: 实现MD5计算功能
        },
        .airDrop: { urls in
            NSLog("AirDrop功能：\(urls)")
            // TODO: 实现AirDrop功能
        }
    ]
    
    static func handleCommand(_ command: MainAppCommand, forURLs urls: [URL]) {
        commandHandlers[command]?(urls)
    }
    
    private static func showConfirmDialog(forURLs urls: [URL]) {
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
                        try FileManager.default.removeItem(at: url)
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
