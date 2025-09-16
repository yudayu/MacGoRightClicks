//
//  DuplicateFileCleanupWindow.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/1/15.
//

import Cocoa
import SwiftUI

class DuplicateFileCleanupWindow: NSPanel {
    
    private var urls: [URL] = []
    private var fileType: DuplicateFileCleanupActionType = .allFiles
    
    // MARK: - Initialization
    
    override init(contentRect: NSRect, styleMask style: NSWindow.StyleMask, backing backingStoreType: NSWindow.BackingStoreType, defer flag: Bool) {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 862, height: 604),
                  styleMask: [.borderless],
                  backing: .buffered,
                  defer: false)
        
        self.isMovableByWindowBackground = true
        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = true
        self.level = .floating
        
        // 防止窗口在应用失去焦点时隐藏
        self.hidesOnDeactivate = false
        
        // 窗口不需要设置圆角，由 SwiftUI 处理
        setupSwiftUIContent()
    }
    
    private func setupSwiftUIContent() {
        // 创建 SwiftUI 内容
        let contentView = DuplicateFileCleanupContentView(urls: urls, fileType: fileType)
        let hostingController = NSHostingController(rootView: contentView)
        
        // 设置内容视图控制器
        self.contentViewController = hostingController
        
        // 确保 SwiftUI 视图填充整个窗口
        hostingController.view.translatesAutoresizingMaskIntoConstraints = false
        if let contentView = self.contentView {
            NSLayoutConstraint.activate([
                hostingController.view.topAnchor.constraint(equalTo: contentView.topAnchor),
                hostingController.view.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
                hostingController.view.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
                hostingController.view.bottomAnchor.constraint(equalTo: contentView.bottomAnchor)
            ])
        }
    }
    
    // MARK: - Public Interface
    
    static func show(forURLs urls: [URL], fileType: DuplicateFileCleanupActionType) {
        let window = DuplicateFileCleanupWindow(contentRect: NSRect(x: 0, y: 0, width: 862, height: 604),
                                              styleMask: [.borderless],
                                              backing: .buffered,
                                              defer: false)
        
        window.urls = urls
        window.fileType = fileType
        
        // 重新设置 SwiftUI 内容
        window.setupSwiftUIContent()
        
        if let screen = NSScreen.main {
            let screenRect = screen.visibleFrame
            let x = (screenRect.width - window.frame.width) / 2
            let y = (screenRect.height - window.frame.height) / 2
            window.setFrameOrigin(NSPoint(x: x, y: y))
        }
        
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }
    
    // MARK: - Window Properties
    
    override var canBecomeKey: Bool {
        return true
    }
    
    override var canBecomeMain: Bool {
        return true
    }
}
