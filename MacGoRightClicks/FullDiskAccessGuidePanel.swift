//
//  FullDiskAccessGuidePanel.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/3/22.
//

import SwiftUI
import Cocoa

// MARK: - SwiftUI View
struct FullDiskAccessGuideView: View {
    @StateObject private var viewModel: FullDiskGuideViewModel
    
    init(onClose: @escaping () -> Void, onShowTutorial: @escaping () -> Void) {
        _viewModel = StateObject(wrappedValue: FullDiskGuideViewModel(onClose: onClose, onShowTutorial: onShowTutorial))
    }
    
    var body: some View {
        ZStack {
            // 背景：支持毛玻璃开关（默认不透明 FrameBackColor）
            RoundedRectangle(cornerRadius: 20)
                .appFill()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // 标题
                Text(NSLocalizedString("设置完全磁盘访问权限", comment: "Set Full Disk Access Permission"))
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 28)
                
                // 副标题和步骤说明
                VStack(alignment: .leading, spacing: 0) {
                    // 副标题
                    Text(viewModel.descriptionText)
                        .font(.system(size: 12))
                        .foregroundColor(Color(red: 0.047, green: 0.824, blue: 0.396)) // #0cd265
                        .lineSpacing(6)
                        .fixedSize(horizontal: false, vertical: true)
                    
                    // 步骤说明
                    Text(viewModel.stepsText)
                        .font(.system(size: 12))
                        .foregroundColor(Color(red: 0.047, green: 0.824, blue: 0.396)) // #0cd265
                        .lineSpacing(6)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 0)
                    
                    // 图文步骤演示链接 - 靠右对齐
                    HStack {
                        Spacer()
                        Button(action: {
                            viewModel.showTutorialTapped()
                        }) {
                            Text(NSLocalizedString("图文步骤演示 >>>", comment: "Graphic step demonstration"))
                                .font(.system(size: 12))
                                .foregroundColor(Color(red: 0.286, green: 0.482, blue: 0.867)) // #497bdd
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                    .padding(.top, 16)
                }
                .frame(width: 350, alignment: .leading)
                .padding(.top, 12)
                
                Spacer()
                 
                // 按钮容器
                HStack(spacing: 8) {
                    // 稍后按钮
                    Button(action: {
                        viewModel.laterButtonTapped()
                    }) {
                        Text(NSLocalizedString("稍后", comment: "Later button"))
                            .font(.system(size: 13))
                            .foregroundColor(.white)
                    }
                    .buttonStyle(LaterButtonStyle())
                    
                    // 立即设置按钮
                    Button(action: {
                        viewModel.setupButtonTapped()
                    }) {
                        Text(NSLocalizedString("立即设置", comment: "Set up now button"))
                            .font(.system(size: 13))
                            .foregroundColor(.white)
                    }
                    .buttonStyle(SetupButtonStyle())
                }
                .padding(.horizontal, 32)
                .padding(.top, 32)
                .padding(.bottom, 32)
            }
            .padding(.top, 0)
            .padding(.bottom, 0)
        }
        .frame(width: 400)
    }
}

// MARK: - ViewModel
class FullDiskGuideViewModel: ObservableObject {
    private let onClose: () -> Void
    private let onShowTutorial: () -> Void
    
    var descriptionText: String {
        return NSLocalizedString("由于系统限制，需要您手动开启权限。", comment: "Due to system limitations, you need to manually enable permissions.")
    }
    
    var stepsText: String {
        return NSLocalizedString("    1、在屏幕左上角苹果图标，点击【系统设置】，点击【隐私与安全性】\n    2、在右侧【完全磁盘访问权限】中，点击左下角的加号。在弹窗中找到MacGO右键，点击右下角【打开】\n    3、在系统提示中点击【退出并重新打开】，即可完成设置。", comment: "Steps for enabling full disk access")
    }
    
    init(onClose: @escaping () -> Void, onShowTutorial: @escaping () -> Void) {
        self.onClose = onClose
        self.onShowTutorial = onShowTutorial
    }
    
    func laterButtonTapped() {
        // 关闭面板，不执行任何操作
        onClose()
    }
    
    func setupButtonTapped() {
        // 打开系统设置的完全磁盘访问权限页面
        let osVersion = ProcessInfo.processInfo.operatingSystemVersion
        if osVersion.majorVersion >= 13 {
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
                NSWorkspace.shared.open(url)
            }
        } else {
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy") {
                NSWorkspace.shared.open(url)
            }
        }
        
        // 关闭面板
        onClose()
    }
    
    func showTutorialTapped() {
        // 打开图文步骤演示
        onShowTutorial()
    }
}

// MARK: - NSPanel Wrapper
class FullDiskAccessGuidePanel: NSPanel {
    private var hostingView: NSHostingView<FullDiskAccessGuideView>?
    private static var currentPanel: FullDiskAccessGuidePanel?
    
    override init(contentRect: NSRect, styleMask style: NSWindow.StyleMask, backing backingStoreType: NSWindow.BackingStoreType, defer flag: Bool) {
        super.init(contentRect: contentRect,
                  styleMask: [.borderless],
                  backing: .buffered,
                  defer: true)
        
        self.isMovableByWindowBackground = true
        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = true
        // 使用更高的 window level 确保显示在主窗口上方
        self.level = .popUpMenu
        self.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        
        // 设置窗口关闭时的处理
        self.delegate = self
    }
    
    override func close() {
        // 清除引用
        FullDiskAccessGuidePanel.currentPanel = nil
        super.close()
    }
}

// MARK: - NSWindowDelegate
extension FullDiskAccessGuidePanel: NSWindowDelegate {
    func windowWillClose(_ notification: Notification) {
        // 清除引用（stopModal 已在 onClose 回调中调用）
        FullDiskAccessGuidePanel.currentPanel = nil
    }
    
    static func show() {
        // 如果已经有 panel 在显示，直接返回
        if currentPanel != nil {
            return
        }
        // 使用一个临时的小尺寸，实际大小会根据内容自动调整
        let panel = FullDiskAccessGuidePanel(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 100),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        
        // 保存当前 panel 引用
        FullDiskAccessGuidePanel.currentPanel = panel
        
        // 创建 SwiftUI 视图
        let swiftUIView = FullDiskAccessGuideView(
            onClose: { [weak panel] in
                guard let panel = panel else { return }
                // 先停止 modal，再关闭窗口
                NSApp.stopModal()
                panel.close()
                // 清除引用
                FullDiskAccessGuidePanel.currentPanel = nil
            },
            onShowTutorial: {
                // 打开图文步骤演示
                if let url = URL(string: "https://www.macgopro.com/graphic/tutorial?linkKey=rightflow&id=7") {
                    NSWorkspace.shared.open(url)
                }
            }
        )
        
        // 创建 NSHostingView
        let hostingView = NSHostingView(rootView: swiftUIView)
        hostingView.translatesAutoresizingMaskIntoConstraints = false
        hostingView.wantsLayer = true
        panel.contentView = hostingView
        panel.hostingView = hostingView
        
        // 设置约束 - 让 hostingView 决定窗口大小
        NSLayoutConstraint.activate([
            hostingView.leadingAnchor.constraint(equalTo: panel.contentView!.leadingAnchor),
            hostingView.trailingAnchor.constraint(equalTo: panel.contentView!.trailingAnchor),
            hostingView.topAnchor.constraint(equalTo: panel.contentView!.topAnchor),
            hostingView.bottomAnchor.constraint(equalTo: panel.contentView!.bottomAnchor)
        ])
        
        // 立即设置 panel 的 level 高于主窗口
        if let mainWindow = NSApp.mainWindow ?? NSApp.keyWindow {
            let mainWindowLevel = mainWindow.level.rawValue
            panel.level = NSWindow.Level(rawValue: mainWindowLevel + 1)
        }
        
        // 先完成布局和位置计算，然后再显示
        hostingView.layoutSubtreeIfNeeded()
        let contentSize = hostingView.fittingSize
        let frame = panel.frame
        let newFrame = NSRect(
            x: frame.origin.x,
            y: frame.origin.y,
            width: contentSize.width,
            height: contentSize.height
        )
        panel.setFrame(newFrame, display: false)
        
        // 尝试获取主窗口，如果存在则相对于主窗口居中，否则相对于屏幕居中
        if let mainWindow = NSApp.mainWindow ?? NSApp.keyWindow {
            let mainFrame = mainWindow.frame
            let x = mainFrame.midX - newFrame.width / 2
            let y = mainFrame.midY - newFrame.height / 2
            panel.setFrameOrigin(NSPoint(x: x, y: y))
            // 确保 panel 的 level 高于主窗口
            let mainWindowLevel = mainWindow.level.rawValue
            panel.level = NSWindow.Level(rawValue: mainWindowLevel + 1)
        } else {
            // 如果没有主窗口，则相对于屏幕居中
            if let screen = NSScreen.main {
                let screenRect = screen.visibleFrame
                let x = (screenRect.width - newFrame.width) / 2
                let y = (screenRect.height - newFrame.height) / 2
                panel.setFrameOrigin(NSPoint(x: x, y: y))
            }
        }
        
        // 现在显示 panel 并启动 modal
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        
        // 确保视图完全布局和渲染
        hostingView.needsLayout = true
        hostingView.layout()
        panel.display()
        
        NSApp.runModal(for: panel)
    }
}
