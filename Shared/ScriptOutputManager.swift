//
//  ScriptOutputManager.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/1/27.
//

import Foundation
import AppKit

/// 脚本输出管理器 - 负责显示脚本执行结果
public class ScriptOutputManager {
    public static let shared = ScriptOutputManager()
    
    private init() {}
    
    /// 显示脚本输出结果
    public func showScriptOutput(scriptName: String, stdout: String, stderr: String) {
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.messageText = "脚本执行结果: \(scriptName)"
            
            var outputText = ""
            if !stdout.isEmpty {
                outputText += "标准输出:\n\(stdout)\n\n"
            }
            if !stderr.isEmpty {
                outputText += "错误输出:\n\(stderr)\n\n"
            }
            if outputText.isEmpty {
                outputText = "脚本执行完成，无输出内容。"
            }
            
            alert.informativeText = outputText
            alert.alertStyle = stderr.isEmpty ? .informational : .warning
            alert.addButton(withTitle: "确定")
            alert.addButton(withTitle: "复制到剪贴板")
            
            let response = alert.runModal()
            if response == .alertSecondButtonReturn {
                // 复制到剪贴板
                let pasteboard = NSPasteboard.general
                pasteboard.clearContents()
                pasteboard.setString(outputText, forType: .string)
            }
        }
    }
    
    /// 显示脚本执行错误
    public func showScriptError(scriptName: String, error: Error) {
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.messageText = "脚本执行失败: \(scriptName)"
            alert.informativeText = error.localizedDescription
            alert.alertStyle = .critical
            alert.addButton(withTitle: "确定")
            alert.runModal()
        }
    }
}
