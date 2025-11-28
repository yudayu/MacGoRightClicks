//
//  EnableFinderSyncGuidePanel.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/4/3.
//

import Cocoa
import SwiftUI
import FinderSync

// MARK: - SwiftUI View
struct EnableFinderSyncGuideView: View {
    @StateObject private var viewModel: EnableFinderSyncGuideViewModel
    
    init(onClose: @escaping () -> Void) {
        _viewModel = StateObject(wrappedValue: EnableFinderSyncGuideViewModel(onClose: onClose))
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
                Text(NSLocalizedString("设置Finder扩展", comment: "Set up Finder Extension"))
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(.primary)
                    .padding(.horizontal, 32)
                
                // 描述文本
                Text(viewModel.descriptionText)
                    .font(.system(size: 12))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
                    .lineLimit(nil)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 16)
                    .padding(.horizontal, 32)
                
                // 步骤说明
                Text(viewModel.stepsText)
                    .font(.system(size: 12))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
                    .lineLimit(nil)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 8)
                    .padding(.horizontal, 32)
                
                // 倒计时（条件显示）
                if viewModel.showCountdown {
                    ZStack {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 30, height: 30)
                        
                        Text("\(max(0, viewModel.countdown - 1))")
                            .font(.system(size: 14))
                            .foregroundColor(.black)
                            .frame(width: 30, height: 30)
                            .offset(y: 1)
                    }
                    .padding(.top, 16)
                }
                 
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
                    .disabled(!viewModel.isButtonEnabled)
                }
                .padding(.horizontal, 32)
                .padding(.top, 32)
                .padding(.bottom, 32)
            }
            .padding(.top, 28)
            .padding(.bottom, 0)
        }
        .frame(width: 400)
        .onAppear {
            viewModel.startCountdownIfNeeded()
        }
    }
}

// MARK: - ViewModel
class EnableFinderSyncGuideViewModel: ObservableObject {
    @Published var countdown: Int = 6
    @Published var isButtonEnabled: Bool = true
    @Published var showCountdown: Bool = true
    
    private var countdownTimer: Timer?
    private let onClose: () -> Void
    
    var currentVersion: OperatingSystemVersion {
        ProcessInfo.processInfo.operatingSystemVersion
    }
    
    var descriptionText: String {
        if currentVersion.majorVersion == 15 && currentVersion.minorVersion < 2 {
            return NSLocalizedString("您使用的系统需要命令来启动访达扩展，请按以下步骤操作：", comment: "Instruction text for enabling Finder extension")
        } else {
            return NSLocalizedString("要启用完整功能，请在系统设置中启用 Finder 扩展", comment: "Instruction for enabling Finder extension in system settings")
        }
    }
    
    var stepsText: String {
        if currentVersion.majorVersion == 15 && currentVersion.minorVersion < 2  {
            return NSLocalizedString("1、点下面\"立即设置\"按钮\n2、在自动弹出的终端窗口，按\"Command+V\"粘贴，然后按\"回车键\"就成功打开访达扩展了。", comment: "Steps for enabling Finder extension")
        } else {
            return NSLocalizedString("点击\"立即设置\"\n或打开Macgo右键，\"偏好设置\"→\"访达扩展\"", comment: "Steps for enabling Finder extension in system settings")
        }
    }
    
    init(onClose: @escaping () -> Void) {
        self.onClose = onClose
        
        // 根据系统版本设置初始状态
        if currentVersion.majorVersion == 15 && currentVersion.minorVersion < 2 {
            showCountdown = true
            isButtonEnabled = false
        } else {
            showCountdown = false
            isButtonEnabled = true
        }
    }
    
    func startCountdownIfNeeded() {
        if currentVersion.majorVersion == 15 && currentVersion.minorVersion < 2 {
            startCountdown()
        }
    }
    
    private func startCountdown() {
        countdown = 6
        isButtonEnabled = false
        showCountdown = true
        
        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            
            self.countdown -= 1
            
            // 显示 countdown - 1，与原始实现保持一致
            if self.countdown <= 0 {
                self.countdownTimer?.invalidate()
                self.countdownTimer = nil
                self.showCountdown = false
                self.isButtonEnabled = true
            }
        }
    }
    
    func laterButtonTapped() {
        // 关闭面板，不执行任何操作
        onClose()
    }
    
    func setupButtonTapped() {
        countdownTimer?.invalidate()
        countdownTimer = nil
        
        // 处理设置逻辑
        let currentVersion = ProcessInfo.processInfo.operatingSystemVersion
        
        // 仅在 macOS 15.0-15.1 需要通过命令行设置
        if currentVersion.majorVersion == 15 && currentVersion.minorVersion < 2 {
            // macOS 15.0-15.1，需要命令行启用
            // 复制命令到剪贴板
            let pasteboard = NSPasteboard.general
            pasteboard.clearContents()
            pasteboard.setString("pluginkit -e 'use' -i com.MacGo.RightClicks.FinderSyncExt;killall Finder", forType: .string)
            
            // 打开终端
            let task = Process()
            task.launchPath = "/usr/bin/open"
            task.arguments = ["-a", "Terminal"]
            try? task.run()
        } else {
            // 其他所有版本，打开系统设置
            FIFinderSyncController.showExtensionManagementInterface()
        }
        
        // 关闭面板
        onClose()
    }
    
    deinit {
        countdownTimer?.invalidate()
    }
}

// MARK: - Button Styles
struct LaterButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(width: 164, height: 36)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.gray.opacity(0.6))
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct SetupButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(width: 164, height: 36)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color("AccentColor"))
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

// MARK: - NSPanel Wrapper
class EnableFinderSyncGuidePanel: NSPanel {
    private var hostingView: NSHostingView<EnableFinderSyncGuideView>?
    private static var currentPanel: EnableFinderSyncGuidePanel?
    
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
        EnableFinderSyncGuidePanel.currentPanel = nil
        super.close()
    }
}

// MARK: - NSWindowDelegate
extension EnableFinderSyncGuidePanel: NSWindowDelegate {
    func windowWillClose(_ notification: Notification) {
        // 清除引用（stopModal 已在 onClose 回调中调用）
        EnableFinderSyncGuidePanel.currentPanel = nil
    }
    
    static func show() {
        // 如果已经有 panel 在显示，直接返回
        if currentPanel != nil {
            return
        }
        // 使用一个临时的小尺寸，实际大小会根据内容自动调整
        let panel = EnableFinderSyncGuidePanel(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 100),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        
        // 保存当前 panel 引用
        EnableFinderSyncGuidePanel.currentPanel = panel
        
        // 创建 SwiftUI 视图
        let swiftUIView = EnableFinderSyncGuideView { [weak panel] in
            guard let panel = panel else { return }
            // 先停止 modal，再关闭窗口
            NSApp.stopModal()
            panel.close()
            // 清除引用
            EnableFinderSyncGuidePanel.currentPanel = nil
        }
        
        // 创建 NSHostingView
        let hostingView = NSHostingView(rootView: swiftUIView)
        hostingView.translatesAutoresizingMaskIntoConstraints = false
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
        
        NSApp.runModal(for: panel)
    }
}
