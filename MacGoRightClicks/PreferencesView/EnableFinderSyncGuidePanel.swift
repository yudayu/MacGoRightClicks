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
                    .font(.system(size: 18, weight: .regular))
                    .foregroundColor(.primary)
                
                // 描述文本
                Text(viewModel.descriptionText)
                    .font(.system(size: 14))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
                    .lineLimit(nil)
                    .padding(.top, 16)
                
                // 步骤说明
                Text(viewModel.stepsText)
                    .font(.system(size: 14))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
                    .lineLimit(nil)
                    .padding(.top, 16)
                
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
                
                Spacer()
                
                // 设置按钮
                Button(action: {
                    viewModel.setupButtonTapped()
                }) {
                    Text(NSLocalizedString("立即设置", comment: "Set up now button"))
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!viewModel.isButtonEnabled)
            }
            .padding(16)
        }
//        .frame(width: 512, height: 354)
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
            return NSLocalizedString("1. 打开\"系统设置\"\n2. 点击\"隐私与安全性\"\n3. 选择\"扩展\" > \"Finder 扩展\"\n4. 勾选\"MacGO右键\"\n您也可以稍后在设置中手动启用。", comment: "Steps for enabling Finder extension in system settings")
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

// MARK: - NSPanel Wrapper
class EnableFinderSyncGuidePanel: NSPanel {
    private var hostingView: NSHostingView<EnableFinderSyncGuideView>?
    
    override init(contentRect: NSRect, styleMask style: NSWindow.StyleMask, backing backingStoreType: NSWindow.BackingStoreType, defer flag: Bool) {
        super.init(contentRect: contentRect,
                  styleMask: [.borderless],
                  backing: .buffered,
                  defer: true)
        
        self.isMovableByWindowBackground = true
        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = true
        self.level = .floating
    }
    
    static func show() {
        let panel = EnableFinderSyncGuidePanel(
            contentRect: NSRect(x: 0, y: 0, width: 352, height: 280),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        
        // 创建 SwiftUI 视图
        let swiftUIView = EnableFinderSyncGuideView { [weak panel] in
            NSApp.stopModal()
            panel?.close()
        }
        
        // 创建 NSHostingView
        let hostingView = NSHostingView(rootView: swiftUIView)
        hostingView.translatesAutoresizingMaskIntoConstraints = false
        panel.contentView = hostingView
        panel.hostingView = hostingView
        
        // 设置约束
        NSLayoutConstraint.activate([
            hostingView.leadingAnchor.constraint(equalTo: panel.contentView!.leadingAnchor),
            hostingView.trailingAnchor.constraint(equalTo: panel.contentView!.trailingAnchor),
            hostingView.topAnchor.constraint(equalTo: panel.contentView!.topAnchor),
            hostingView.bottomAnchor.constraint(equalTo: panel.contentView!.bottomAnchor)
        ])
        
        // 居中显示
        if let screen = NSScreen.main {
            let screenRect = screen.visibleFrame
            let x = (screenRect.width - panel.frame.width) / 2
            let y = (screenRect.height - panel.frame.height) / 2
            panel.setFrameOrigin(NSPoint(x: x, y: y))
        }
        
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        
        NSApp.runModal(for: panel)
    }
}
