//
//  UpdateWindowController.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/1/15.
//

import SwiftUI
import AppKit

// MARK: - 更新窗口控制器
class UpdateWindowController: NSWindowController, NSWindowDelegate {
    private let onClose: () -> Void
    
    override func windowDidLoad() {
        super.windowDidLoad()
        // 确保窗口可以获得焦点
        window?.makeKeyAndOrderFront(nil)
    }
    
    init(onClose: @escaping () -> Void) {
        self.onClose = onClose
        
        // 创建窗口
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 358),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        
        // 设置窗口属性
        window.isReleasedWhenClosed = true
        window.center()
        window.setFrameAutosaveName("UpdateWindow")
        window.isMovableByWindowBackground = true
        
        // 设置窗口背景和边框
        window.backgroundColor = NSColor.clear
        window.isOpaque = false
        window.hasShadow = true
        
        // 设置标题栏透明
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.standardWindowButton(.closeButton)?.isHidden = true  // 显示关闭按钮
        window.standardWindowButton(.miniaturizeButton)?.isHidden = true
        window.standardWindowButton(.zoomButton)?.isHidden = true
        
        super.init(window: window)
        
        // 设置窗口属性
        window.hidesOnDeactivate = false
        window.delegate = self
        
        // 设置内容视图
        let contentView = UpdateDialogView(
            onClose: onClose
        )
        
        let hostingView = NSHostingView(rootView: contentView)
        hostingView.wantsLayer = true
        hostingView.layer?.cornerRadius = 12
        hostingView.layer?.masksToBounds = true
        
        window.contentView = hostingView
        
        // 确保窗口完全无边框
        window.contentView?.wantsLayer = true
        window.contentView?.layer?.cornerRadius = 12
        window.contentView?.layer?.masksToBounds = true
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func showWindow() {
        window?.makeKeyAndOrderFront(nil)
        window?.makeFirstResponder(window?.contentView)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    // MARK: - NSWindowDelegate
    func windowWillClose(_ notification: Notification) {
        // 窗口即将关闭时调用回调
        print("窗口即将关闭，调用 onClose 回调")
        onClose()
    }
    
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        print("窗口请求关闭")
        onClose()
        return true
    }
}

// MARK: - 更新对话框视图
struct UpdateDialogView: View {
    let onClose: () -> Void
    @State private var windowController: UpdateWindowController?
    
    @StateObject private var updateManager = UpdateManager.shared
    @State private var downloadURL: URL?
    @State private var updateFileURL: URL?
    @State private var updateRemark: String?
    @State private var newVersion: String = ""
    
    var body: some View {
        Group {
            switch updateManager.currentStatus {
            case .checking:
                UpdateCheckingView(onClose: onClose)
            case .available(let version, let url, let remark):
                UpdateAvailableView(
                    version: version,
                    downloadURL: url,
                    remark: remark,
                    onDownload: { url in
                        updateManager.downloadUpdate(from: url)
                    },
                    onSkip: {
                        onClose()
                    }
                )
            case .notAvailable:
                UpdateNotAvailableView(
                    onClose: onClose
                )
            case .error(let message):
                UpdateErrorView(
                    message: message,
                    onRetry: {
                        updateManager.checkForUpdates()
                    },
                    onClose: onClose
                )
            case .downloading(let progress):
                UpdateDownloadingView(
                    progress: progress,
                    onCancel: {
                        updateManager.cancelDownload()
                        onClose()
                    }
                )
            case .readyToInstall(let fileURL):
                UpdateReadyToInstallView(
                    fileURL: fileURL,
                    onInstall: { url in
                        updateManager.installUpdate(from: url)
                    },
                    onClose: onClose
                )
            }
        }
        .overlay(
            // 关闭按钮 - 统一放在这一层
            Button(action: {
                print("SwiftUI: 关闭按钮被点击")
                // 直接关闭当前窗口
                NSApp.keyWindow?.close()
                onClose()
            }) {
                Image(systemName: "xmark.circle")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(Color(.separatorColor))
            }
            .buttonStyle(PlainButtonStyle())
            .padding(.top, 10)
            .padding(.trailing, 10),
            alignment: .topTrailing
        )
        .onAppear {
            updateManager.checkForUpdates()
        }
    }
}

// MARK: - 检查更新界面
struct UpdateCheckingView: View {
    let onClose: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            // 更新图标
            Image("updateLogo")
                .padding(.top, 40)
            
            // 主标题
            Text("软件更新")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.primary)
                .padding(.top, 20)
            
            // 状态标签
            Text("正在检查更新...")
                .font(.system(size: 14, weight: .regular))
                .foregroundColor(.secondary)
                .padding(.top, 8)
                .overlay(
                    // 进度条 - 使用 overlay 避免影响布局
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle())
                        .scaleEffect(0.8)
                        .offset(y: 30),
                    alignment: .center
                )
            
            Spacer()
            
            // 取消按钮
            Button("取消") {
                print("SwiftUI: 取消按钮被点击")
                // 直接关闭当前窗口
                NSApp.keyWindow?.close()
                onClose()
            }
            .buttonStyle(UpdateCancelButtonStyle())
            .padding(.horizontal, 32)
            .padding(.bottom, 40)
        }
        .frame(width: 400, height: 358)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color("FrameBackColor"))
                .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
        )
    }
}

// MARK: - 发现新版本界面
struct UpdateAvailableView: View {
    let version: String
    let downloadURL: URL
    let remark: String?
    let onDownload: (URL) -> Void
    let onSkip: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            // 更新图标
            Image("updateLogo")
                .padding(.top, 40)
            
            // 主标题
            Text("发现RightFlow新版本")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.primary)
                .padding(.top, 20)
            
            // 版本信息
            Text("新版本: \(version)")
                .font(.system(size: 14, weight: .regular))
                .foregroundColor(.secondary)
                .padding(.top, 8)
            
            // 更新说明
            if let remark = remark, !remark.isEmpty {
                Text(remark)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 8)
                    .padding(.horizontal, 32)
            }
            
            Spacer()
            
            // 按钮区域
            HStack(spacing: 8) {
                // 跳过该版本按钮
                Button("跳过该版本") {
                    print("SwiftUI: 跳过该版本按钮被点击")
                    // 直接关闭当前窗口
                    NSApp.keyWindow?.close()
                    onSkip()
                }
                .buttonStyle(UpdateSkipButtonStyle())
                .frame(maxWidth: .infinity)
                
                // 立即更新按钮
                Button("立即更新") {
                    onDownload(downloadURL)
                }
                .buttonStyle(UpdateConfirmButtonStyle())
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 40)
        }
        .frame(width: 400, height: 358)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color("FrameBackColor"))
                .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
        )
    }
}

// MARK: - 无更新界面
struct UpdateNotAvailableView: View {
    let onClose: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            // 更新图标
            Image("updateLogo")
                .padding(.top, 40)
            
            // 主标题
            Text("软件更新")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.primary)
                .padding(.top, 20)
            
            // 状态标签
            Text("您的应用已是最新版本")
                .font(.system(size: 14, weight: .regular))
                .foregroundColor(.secondary)
                .padding(.top, 8)
            
            Spacer()
            
            // 关闭按钮
            Button("关闭") {
                print("SwiftUI: 关闭按钮被点击")
                // 直接关闭当前窗口
                NSApp.keyWindow?.close()
                onClose()
            }
            .buttonStyle(UpdateConfirmButtonStyle())
            .padding(.horizontal, 32)
            .padding(.bottom, 40)
        }
        .frame(width: 400, height: 358)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color("FrameBackColor"))
                .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
        )
    }
}

// MARK: - 错误界面
struct UpdateErrorView: View {
    let message: String
    let onRetry: () -> Void
    let onClose: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            // 更新图标
            Image("updateLogo")
                .padding(.top, 40)
            
            // 主标题
            Text("软件更新")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.primary)
                .padding(.top, 20)
            
            // 错误信息
            Text("错误: \(message)")
                .font(.system(size: 14, weight: .regular))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.top, 8)
                .padding(.horizontal, 32)
            
            Spacer()
            
            // 按钮区域
            HStack(spacing: 8) {
                // 重试按钮
                Button("重试") {
                    onRetry()
                }
                .buttonStyle(UpdateConfirmButtonStyle())
                .frame(maxWidth: .infinity)
                
                // 取消按钮
                Button("取消") {
                    print("SwiftUI: 错误界面取消按钮被点击")
                    // 直接关闭当前窗口
                    NSApp.keyWindow?.close()
                    onClose()
                }
                .buttonStyle(UpdateCancelButtonStyle())
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 40)
        }
        .frame(width: 400, height: 358)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color("FrameBackColor"))
                .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
        )
    }
}

// MARK: - 下载中界面
struct UpdateDownloadingView: View {
    let progress: Float
    let onCancel: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            // 更新图标
            Image("updateLogo")
                .padding(.top, 40)
            
            // 主标题
            Text("软件更新")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.primary)
                .padding(.top, 20)
            
            // 下载进度
            let percentage = Int(progress * 100)
            Text("正在下载更新... \(percentage)%")
                .font(.system(size: 14, weight: .regular))
                .foregroundColor(.secondary)
                .padding(.top, 8)
            
            // 进度条
            ProgressView(value: progress)
                .progressViewStyle(LinearProgressViewStyle())
                .padding(.horizontal, 32)
                .padding(.top, 20)
            
            Spacer()
            
            // 取消按钮
            Button("取消") {
                print("SwiftUI: 下载界面取消按钮被点击")
                // 直接关闭当前窗口
                NSApp.keyWindow?.close()
                onCancel()
            }
            .buttonStyle(UpdateCancelButtonStyle())
            .padding(.horizontal, 32)
            .padding(.bottom, 40)
        }
        .frame(width: 400, height: 358)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .appFill()
                .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
        )
    }
}

// MARK: - 准备安装界面
struct UpdateReadyToInstallView: View {
    let fileURL: URL
    let onInstall: (URL) -> Void
    let onClose: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            // 更新图标
            Image("updateLogo")
                .padding(.top, 40)
            
            // 主标题
            Text("软件更新")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.primary)
                .padding(.top, 20)
            
            // 状态标签
            Text("更新已下载，准备安装")
                .font(.system(size: 14, weight: .regular))
                .foregroundColor(.secondary)
                .padding(.top, 8)
            
            Spacer()
            
            // 按钮区域
            HStack(spacing: 8) {
                // 立即安装按钮
                Button("立即安装") {
                    onInstall(fileURL)
                }
                .buttonStyle(UpdateConfirmButtonStyle())
                .frame(maxWidth: .infinity)
                
                // 取消按钮
                Button("取消") {
                    print("SwiftUI: 安装界面取消按钮被点击")
                    // 直接关闭当前窗口
                    NSApp.keyWindow?.close()
                    onClose()
                }
                .buttonStyle(UpdateCancelButtonStyle())
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 40)
        }
        .frame(width: 400, height: 358)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .appFill()
                .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
        )
    }
}

// MARK: - 跳过按钮样式
struct UpdateSkipButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .medium))
            .foregroundColor(.primary)
            .frame(height: 32)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.secondary.opacity(0.1))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

// MARK: - 取消按钮样式
struct UpdateCancelButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .medium))
            .foregroundColor(.primary)
            .frame(height: 32)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.secondary.opacity(0.1))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

// MARK: - 确认按钮样式
struct UpdateConfirmButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .medium))
            .foregroundColor(.white)
            .frame(height: 32)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(configuration.isPressed ? Color.green.opacity(0.8) : Color.green)
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}
