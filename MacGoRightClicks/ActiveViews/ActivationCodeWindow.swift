//
//  ActivationCodeWindow.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/1/15.
//

import SwiftUI
import AppKit

// MARK: - 激活成功信息
struct ActivationSuccessInfo {
    let email: String
    let expirationDate: String
    let isLifetime: Bool
}

// MARK: - 激活码窗口控制器
class ActivationCodeWindowController: NSWindowController {
    private let onActivationCodeSubmitted: (String, String) -> Void
    
    override func windowDidLoad() {
        super.windowDidLoad()
        // 确保窗口可以获得焦点
        window?.makeKeyAndOrderFront(nil)
    }
    
    init(onActivationCodeSubmitted: @escaping (String, String) -> Void) {
        self.onActivationCodeSubmitted = onActivationCodeSubmitted
        
        // 创建无标题栏窗口
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 432),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        
        // 设置窗口属性
        window.isReleasedWhenClosed = false
        window.center()
        window.setFrameAutosaveName("ActivationCodeWindow")
        window.isMovableByWindowBackground = true
        
        // 设置窗口背景和边框
        window.backgroundColor = NSColor.clear
        window.isOpaque = false
        window.hasShadow = true
        
        // 设置标题栏透明
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.standardWindowButton(.closeButton)?.isHidden = true
        window.standardWindowButton(.miniaturizeButton)?.isHidden = true
        window.standardWindowButton(.zoomButton)?.isHidden = true
        
        // 设置窗口属性
        window.hidesOnDeactivate = false
        
        super.init(window: window)
        
        // 设置内容视图
        let contentView = ActivationCodeDialogView(
            onActivationCodeSubmitted: onActivationCodeSubmitted,
            onClose: { [weak self] in
                self?.close()
            }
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
}

// MARK: - 激活码输入界面
struct ActivationInputView: View {
    @Binding var email: String
    @Binding var activationCode: String
    @Binding var isActivating: Bool
    let onActivationSubmit: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            // 标题
            Text("请输入激活码激活软件")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.primary)
                .padding(.top, 60)
            
            // 输入区域
            VStack(spacing: 16) {
                // 授权邮箱输入框
                TextField("授权邮箱", text: $email)
                    .font(.system(size: 14))
                    .foregroundColor(.primary)
                    .padding(.horizontal, 12)
                    .frame(height: 44)
                    .textFieldStyle(PlainTextFieldStyle())
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.secondary.opacity(0.1))
                    )
                
                // 激活码输入框
                TextField("激活码", text: $activationCode)
                    .font(.system(size: 14))
                    .foregroundColor(.primary)
                    .padding(.horizontal, 12)
                    .frame(height: 44)
                    .textFieldStyle(PlainTextFieldStyle())
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.secondary.opacity(0.1))
                    )
            }
            .padding(.top, 48)
            .padding(.horizontal, 32)
            
            // 确定按钮
            Button(isActivating ? "激活中…" : "确定") {
                if !email.isEmpty && !activationCode.isEmpty {
                    onActivationSubmit()
                }
            }
            .font(.system(size: 13))
            .buttonStyle(ActivationConfirmButtonStyle())
            .disabled(email.isEmpty || activationCode.isEmpty || isActivating)
            .padding(.horizontal, 32)
            .padding(.top, 32)
            
            // 购买链接信息
            VStack(alignment: .leading, spacing: 4) {
                HStack() {
                    Text("没有激活码? 请点击下方链接前往购买")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.leading)
                    Spacer()
                }
                
                HStack() {
                    Button(action: {
                        // 打开购买链接
                        if let url = URL(string: "https://www.macgopro.com/rightflow/buy") {
                            NSWorkspace.shared.open(url)
                        }
                    }) {
                        Text(AttributedString(NSLocalizedString("前往购买激活码", comment: "Go to buy activation code"), attributes: AttributeContainer([
                            .font: NSFont.systemFont(ofSize: 14),
                            .foregroundColor: NSColor.controlTextColor,
                            .underlineStyle: NSUnderlineStyle.single.rawValue,
                            .baselineOffset: 2.0
                        ])))
                    }
                    .buttonStyle(PlainButtonStyle())
                    Spacer()
                }
            }
            .padding(.horizontal, 32)
            .padding(.top, 40)
        }
        .frame(width: 400, height: 432)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .appFill()
                .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
        )
    }
}

// MARK: - 取消激活确认界面
struct ActivationCancelConfirmView: View {
    let onCancel: () -> Void
    let onConfirm: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            // 大图标
            Image("activationCancel")
                .padding(.top, 40)
            
            // 主标题
            Text("取消激活")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.primary)
                .padding(.top, 24)
                .multilineTextAlignment(.center)
            
            // 说明文字
            Text("解除当前设备后,您可以在新的设备上或重新在此设备上输入激活码进行激活绑定")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 16)
                .padding(.horizontal, 32)
            
            Spacer()
            
            // 按钮区域
            HStack(spacing: 8) {
                // 取消按钮
                Button("取消") {
                    onCancel()
                }
                .buttonStyle(ActivationCancelButtonStyle())
                .frame(maxWidth: .infinity)
                
                // 确定按钮
                Button("确定") {
                    onConfirm()
                }
                .buttonStyle(ActivationConfirmButtonStyle())
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 40)
        }
        .frame(width: 400, height: 432)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .appFill()
                .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
        )
    }
}

// MARK: - 激活失败界面
struct ActivationFailedView: View {
    let message: String
    let onConfirm: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            // 大图标
            Image("activationFault")
                .padding(.top, 40)
            
            // 主标题
            Text("激活失败")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.primary)
                .padding(.top, 24)
                .multilineTextAlignment(.center)
            
            // 失败理由
            Text(message)
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)
                .padding(.horizontal, 32)
            
            Spacer()
            
            // 确定按钮
            Button("确定") {
                onConfirm()
            }
            .buttonStyle(ActivationConfirmButtonStyle())
            .padding(.horizontal, 32)
            .padding(.bottom, 40)
        }
        .frame(width: 400, height: 432)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .appFill()
                .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
        )
    }
}

// MARK: - 激活码对话框视图
struct ActivationCodeDialogView: View {
    let onActivationCodeSubmitted: (String, String) -> Void
    let onClose: () -> Void
    
    @State private var email: String = ""
    @State private var activationCode: String = ""
    @State private var showSuccessView = false
    @State private var showCancelConfirmView = false
    @State private var showFailedView = false
    @State private var failureMessage: String = ""
    @State private var activationInfo: ActivationSuccessInfo?
    @State private var isActivating = false
    @State private var showActivationInfoView = false
    
    var body: some View {
        Group {
            if showCancelConfirmView {
                // 取消激活确认界面
                ActivationCancelConfirmView(
                    onCancel: {
                        showCancelConfirmView = false
                    },
                    onConfirm: {
                        handleCancelActivationConfirm()
                    }
                )
            } else if showFailedView {
                // 激活失败界面
                ActivationFailedView(
                    message: failureMessage,
                    onConfirm: {
                        showFailedView = false
                    }
                )
            } else if showSuccessView, let info = activationInfo {
                // 根据激活类型显示不同的成功界面
                if info.isLifetime {
                    // 终身版本激活成功界面
                    ActivationLifetimeSuccessView(
                        activationInfo: info,
                        onCancelActivation: {
                            showCancelConfirmView = true
                        }
                    )
                } else {
                    // 时间限制版本激活成功界面
                    ActivationSuccessView(
                        activationInfo: info,
                        onCancelActivation: {
                            showCancelConfirmView = true
                        }
                    )
                }
            } else if showActivationInfoView {
                // 显示已激活用户的信息，使用现有的成功界面
                if let activationInfo = getCurrentActivationInfo() {
                    if activationInfo.isLifetime {
                        // 终身版本激活成功界面
                        ActivationLifetimeSuccessView(
                            activationInfo: activationInfo,
                            onCancelActivation: {
                                showCancelConfirmView = true
                            }
                        )
                    } else {
                        // 时间限制版本激活成功界面
                        ActivationSuccessView(
                            activationInfo: activationInfo,
                            onCancelActivation: {
                                showCancelConfirmView = true
                            }
                        )
                    }
                }
            } else {
                // 激活码输入界面
                ActivationInputView(
                    email: $email,
                    activationCode: $activationCode,
                    isActivating: $isActivating,
                    onActivationSubmit: handleActivationSubmit
                )
            }
        }
        .overlay(
            // 关闭按钮 - 统一放在这一层
            Button(action: {
                onClose()
            }) {
                Image(systemName: "xmark.circle")
                    .font(.system(size: 20))
                    .foregroundColor(.secondary)
            }
            .buttonStyle(PlainButtonStyle())
            .padding(.top, 10)
            .padding(.trailing, 10),
            alignment: .topTrailing
        )
        .onAppear {
            checkCurrentActivationStatus()
        }
    }
    
    // MARK: - 检查当前激活状态
    private func checkCurrentActivationStatus() {
        let activationState = ActivationManager.shared.currentState
        
        // 如果用户已经激活，显示激活信息
        if activationState == .activeLifetime || activationState == .activeSubscription {
            showActivationInfoView = true
        }
    }
    
    // MARK: - 获取当前激活信息
    private func getCurrentActivationInfo() -> ActivationSuccessInfo? {
        guard let activationInfo = ActivationManager.shared.getActivationInfo() else {
            return nil
        }
        
        let activationState = ActivationManager.shared.currentState
        let isLifetime = activationState == .activeLifetime
        
        let expireTime: String
        if isLifetime {
            expireTime = "永久有效"
        } else if let expirationDate = activationInfo.expirationDate {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy年MM月dd日"
            expireTime = formatter.string(from: expirationDate)
        } else {
            expireTime = "未知"
        }
        
        return ActivationSuccessInfo(
            email: activationInfo.email,
            expirationDate: expireTime,
            isLifetime: isLifetime
        )
    }
    
    // MARK: - 处理激活提交
    private func handleActivationSubmit() {
        guard !isActivating else { return }
        
        isActivating = true
        
        // 调用网络服务进行激活
        NetworkService.shared.activateProduct(code: activationCode, email: email) { success, message in
            DispatchQueue.main.async {
                isActivating = false
                
                if success {
                    // 激活成功，获取激活信息并显示成功界面
                    let activationState = ActivationManager.shared.currentState
                    let isLifetime = activationState == .activeLifetime
                    
                    let expireTime: String
                    if isLifetime {
                        expireTime = "永久有效"
                    } else if let expirationDate = ActivationManager.shared.getExpirationDate() {
                        let formatter = DateFormatter()
                        formatter.dateFormat = "yyyy年MM月dd日"
                        expireTime = formatter.string(from: expirationDate)
                    } else {
                        expireTime = "未知"
                    }
                    
                    let successInfo = ActivationSuccessInfo(
                        email: email,
                        expirationDate: expireTime,
                        isLifetime: isLifetime
                    )
                    
                    activationInfo = successInfo
                    showSuccessView = true
                } else {
                    // 激活失败，显示失败界面
                    failureMessage = message
                    showFailedView = true
                }
            }
        }
    }
    
    // MARK: - 显示错误提示
    private func showAlert(title: String, message: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.alertStyle = .warning
        alert.addButton(withTitle: "确定")
        alert.runModal()
    }
    
    // MARK: - 处理取消激活
    private func handleCancelActivation() {
        // 显示取消激活确认界面
        showCancelConfirmView = true
    }
    
    // MARK: - 处理取消激活确认
    private func handleCancelActivationConfirm() {
        // 获取本地存储的激活码
        guard let currentCode = ActivationManager.shared.getActivationCode() else {
            showAlert(title: "错误", message: "未找到激活码，无法取消激活")
            return
        }
        
        // 调用取消激活的网络请求
        NetworkService.shared.cancelActivation(code: currentCode) { success, message in
            DispatchQueue.main.async {
                if success {
                    // 取消激活成功，关闭对话框
                    onClose()
                } else {
                    // 取消激活失败，显示错误提示
                    showAlert(title: "取消激活失败", message: message)
                }
            }
        }
    }
}

// MARK: - 终身版本激活成功界面
struct ActivationLifetimeSuccessView: View {
    let activationInfo: ActivationSuccessInfo
    let onCancelActivation: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            // 大图标
            Image("activationLife")
                .padding(.top, 40)
            
            // 主标题
            Text("您已经激活该软件终身使用权 \n 无需再次激活")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.primary)
                .padding(.top, 24)
                .multilineTextAlignment(.center)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
            
            // 授权邮箱信息
            VStack(alignment: .center, spacing: 4) {
                Text("授权邮箱")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                
                Text(activationInfo.email)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.primary)
            }
            .padding(.top, 24)
            .padding(.horizontal, 32)
            
            Spacer()
            
            // 设备更换说明
            VStack(alignment: .leading, spacing: 4) {
                HStack() {
                    Text("如果需要更换设备请点击取消激活后,输入新的激活码")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.leading)
                    Spacer()
                }
                
                HStack() {
                    Button(action: {
                        onCancelActivation()
                    }) {
                        Text(AttributedString("取消激活", attributes: AttributeContainer([
                            .font: NSFont.systemFont(ofSize: 14),
                            .foregroundColor: NSColor.controlTextColor,
                            .underlineStyle: NSUnderlineStyle.single.rawValue,
                            .baselineOffset: 4.0
                        ])))
                    }
                    .buttonStyle(PlainButtonStyle())
                    Spacer()
                }
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 40)
        }
        .frame(width: 400, height: 432)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .appFill()
                .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
        )
    }
}

// MARK: - 激活成功界面（时间限制版本）
struct ActivationSuccessView: View {
    let activationInfo: ActivationSuccessInfo
    let onCancelActivation: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            // 大图标
            Image("activationOneYear")
                .padding(.top, -15)
            
            // 标题
            Text("您已激活软件")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.primary)
                .padding(.top, 24)
            
            // 激活信息
            HStack(spacing: 20) {
                // 授权邮箱
                VStack(alignment: .center, spacing: 4) {
                    Text("授权邮箱")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                    
                    Text(activationInfo.email)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.primary)
                }
                
                // 到期时间
                VStack(alignment: .center, spacing: 8) {
                    Text("到期时间")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                    
                    Text(activationInfo.expirationDate)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.primary)
                }
            }
            .padding(.top, 32)
            .padding(.horizontal, 32)
            
            
            // 设备更换说明
            VStack(alignment: .leading, spacing: 4) {
                HStack() {
                    Text("如果需要更换设备请点击取消激活后,输入新的激活码")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.leading)
                    Spacer()
                }
                
                HStack() {
                    Button(action: {
                        onCancelActivation()
                    }) {
                        Text(AttributedString("取消激活", attributes: AttributeContainer([
                            .font: NSFont.systemFont(ofSize: 14),
                            .foregroundColor: NSColor.controlTextColor,
                            .underlineStyle: NSUnderlineStyle.single.rawValue,
                            .baselineOffset: 4.0
                        ])))
                    }
                    .buttonStyle(PlainButtonStyle())
                    Spacer()
                }
            }
            .padding(.horizontal, 32)
            .padding(.top, 40)
        }
        .frame(width: 400, height: 432)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .appFill()
                .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
        )
    }
}

// MARK: - 次要按钮样式
struct ActivationCancelButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13))
            .foregroundColor(.white)
            .frame(height: 32)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.gray.opacity(0.6))
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

// MARK: - 激活确认按钮样式
struct ActivationConfirmButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13))
            .foregroundColor(.white)
            .frame(height: 32)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(configuration.isPressed ? Color(red: 0.2, green: 0.7, blue: 0.2) : Color(red: 0.2, green: 0.8, blue: 0.2))
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}
