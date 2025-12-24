//
//  NSOpenPanel+AutoBookmark.swift
//  MacGoRightClicks
//
//  Created by Assistant on 2025.
//

import AppKit
import OSLog

extension NSOpenPanel {
    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.MacGo.RightClicks", category: "NSOpenPanel+AutoBookmark")
    
    /// 自动保存访问书签的辅助方法
    private func saveBookmarksForURLs(_ urls: [URL]) {
        for url in urls {
            // 如果是文件，保存其所在目录的书签；如果是目录，直接保存
            let folderURL = url.hasDirectoryPath ? url : url.deletingLastPathComponent()
            
            Self.logger.error("🧩 📁 NSOpenPanel 用户选择了: \(url.path)")
            Self.logger.error("🧩 📂 准备保存访问书签的目录: \(folderURL.path)")
            
            // 保存访问书签
            do {
                Self.logger.error("🧩 💾 开始保存访问书签: \(folderURL.path)")
                try AuthorizationManager.shared.saveAccess(for: folderURL)
                Self.logger.error("🧩 ✅ 成功保存访问书签: \(folderURL.path)")
            } catch {
                Self.logger.error("🧩 ❌ 保存访问书签失败: \(folderURL.path), 错误: \(error.localizedDescription)")
                // 即使保存失败，也继续处理，因为 OpenPanel 已经授权了访问
            }
        }
    }
    
    /// 显示 OpenPanel 并自动保存访问书签
    /// - Parameters:
    ///   - window: 父窗口（可选，用于 sheet 显示）
    ///   - completion: 完成回调，返回选择的 URL 数组
    func beginWithAutoBookmark(parentWindow: NSWindow? = nil, completion: @escaping ([URL]) -> Void) {
        let handler: (NSApplication.ModalResponse) -> Void = { [weak self] response in
            guard let self = self else { return }
            
            if response == .OK {
                let selectedURLs = self.urls
                self.saveBookmarksForURLs(selectedURLs)
                completion(selectedURLs)
            } else {
                completion([])
            }
        }
        
        if let parentWindow = parentWindow {
            // 使用 sheet 形式显示
            self.beginSheetModal(for: parentWindow, completionHandler: handler)
        } else {
            // 使用普通形式显示
            self.begin(completionHandler: handler)
        }
    }
    
    /// 显示 OpenPanel 并自动保存访问书签（单个文件/文件夹版本）
    /// - Parameters:
    ///   - window: 父窗口（可选，用于 sheet 显示）
    ///   - completion: 完成回调，返回选择的 URL（如果取消则为 nil）
    func beginWithAutoBookmarkSingle(parentWindow: NSWindow? = nil, completion: @escaping (URL?) -> Void) {
        beginWithAutoBookmark(parentWindow: parentWindow) { urls in
            completion(urls.first)
        }
    }
    
    /// 使用 runModal() 显示 OpenPanel 并自动保存访问书签
    /// - Returns: 选择的 URL 数组
    func runModalWithAutoBookmark() -> [URL] {
        let response = self.runModal()
        if response == .OK {
            let selectedURLs = self.urls
            saveBookmarksForURLs(selectedURLs)
            return selectedURLs
        }
        return []
    }
    
    /// 使用 runModal() 显示 OpenPanel 并自动保存访问书签（单个文件/文件夹版本）
    /// - Returns: 选择的 URL（如果取消则为 nil）
    func runModalWithAutoBookmarkSingle() -> URL? {
        return runModalWithAutoBookmark().first
    }
}

