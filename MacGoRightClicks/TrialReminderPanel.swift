//
//  TrialReminderPanel.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/3/22.
//

import SwiftUI
import Cocoa

// MARK: - SwiftUI View
struct TrialReminderView: View {
    @State private var remainingTime: TimeInterval = 0
    @State private var timer: Timer?
    let onContinue: () -> Void
    let onActivate: () -> Void
    let onPurchase: () -> Void
    
    // 计算试用期是否已过
    private var isTrialExpired: Bool {
        return remainingTime <= 0
    }
    
    // 判断是否为App Store版本
    private var isAppStoreVersion: Bool {
#if APP_STORE
        return true
#else
        return false
#endif
    }
    
    var body: some View {
        VStack(spacing: 0) {
                
                // 顶部区域：图标和文字
                HStack(alignment: .top, spacing: 15) {
                    // 应用图标
                    Image(nsImage: NSImage(named: "AppIcon") ?? NSImage())
                        .resizable()
                        .frame(width: 120, height: 120)
                        .offset(x: -8)
                    
                    VStack(alignment: .leading) {
                        // 主标题
                        Text("感谢您下载并使用RightFlow")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.primary)
                            .padding(.top, 12)
                            
                        
                        // 副标题
                        Text("成为Pro用户可使用全部功能")
                            .font(.system(size: 12))
                            .foregroundColor(.accentColor)
                            .padding(.top, 4)

                          Spacer().frame(height: 28)  
                    
                    // 中间区域：倒计时
                        Text("您的使用时长还剩:")
                            .font(.system(size: 13))
                            .foregroundColor(.primary)
                       
                        Spacer().frame(height: 14)      
                        
                        // 大号倒计时显示
                        Text(formatRemainingTime(remainingTime))
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundColor(.primary)
                            .multilineTextAlignment(.center)
                    }
                   
                    Spacer()
                }

                Spacer()
                
                // 底部按钮区域
                HStack() {
                    // 继续/关闭按钮 - 根据试用期状态显示不同按钮
                        Button(action: onContinue) {
                            Text("继续")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.primary)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .background(Color.secondary.opacity(0.2))
                                .cornerRadius(8)
                        }
                        .buttonStyle(PlainButtonStyle())
                        .frame(width: 124, height: 32)
                        .contentShape(Rectangle())

                    Spacer()
                    
                    // 激活软件按钮（主要按钮）- 只在非App Store版本显示
                    if !isAppStoreVersion {
                        Button(action: onActivate) {
                            Text("激活软件")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .background(Color.accentColor)
                                .cornerRadius(8)
                        }
                        .buttonStyle(PlainButtonStyle())
                        .frame(width: 124, height: 32)
                        .contentShape(Rectangle())
                    }
                    
                    // 前往购买按钮
                    Button(action: onPurchase) {
                        Text("前往购买")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.primary)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PlainButtonStyle())
                    .frame(width: 124, height: 32)
                    .background(Color.clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.primary, lineWidth: 1)
                    )
                    .contentShape(Rectangle())
                    .padding(.leading, 8)
                }
                
                
            }
            .padding(.horizontal, 32)
            .padding(.top, 28)
            .padding(.bottom, 40)
            .frame(width: 590, height: 290)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .appFill()
                    .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
            )
            .overlay(
                // 关闭按钮 - 使用overlay定位在右上角
                Button(action: {
                    onContinue()
                    
                }) {
                    Image(systemName: "xmark.circle")
                        .font(.system(size: 20))
                        .foregroundColor(.secondary)
                        .frame(width: 30, height: 30)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
                .padding(.top, 10)
                .padding(.trailing, 10),
                alignment: .topTrailing
            )
        .onAppear {
            updateRemainingTime()
            startTimer()
            // 监听购买状态变化，动态更新显示
            setupStatusObserver()
        }
        .onDisappear {
            stopTimer()
            removeStatusObserver()
        }
        .onReceive(NotificationCenter.default.publisher(for: PurchaseManager.purchaseStatusDidChange)) { _ in
            // 当购买状态变化时，更新剩余时间
            updateRemainingTime()
        }
        .onReceive(NotificationCenter.default.publisher(for: ActivationManager.activationStateDidChangeNotification)) { _ in
            // 当激活状态变化时，更新剩余时间
            updateRemainingTime()
        }
    }
    
    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            updateRemainingTime()
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
    
    private func updateRemainingTime() {
        // 如果服务器已标记试用期已过，直接设置为0
        if ActivationManager.shared.isTrialExpiredByServer() {
            remainingTime = 0
            return
        }
        
        // 优先使用服务器返回的试用期结束时间
        if let trialEndDate = ActivationManager.shared.getTrialEndDate() {
            let now = Date()
            remainingTime = trialEndDate.timeIntervalSince(now)
            if remainingTime < 0 {
                remainingTime = 0
            }
            return
        }
        
        // 如果没有服务器数据，使用本地计算的试用期
        let trialPeriod: TimeInterval = TimeInterval(ActivationManager.shared.trialDays * 24 * 60 * 60)
        
        guard let firstLaunchDate = ActivationManager.shared.getFirstLaunchDate() else {
            remainingTime = 0
            return
        }
        
        let now = Date()
        let trialEndDate = firstLaunchDate.addingTimeInterval(trialPeriod)
        remainingTime = trialEndDate.timeIntervalSince(now)
        
        if remainingTime < 0 {
            remainingTime = 0
        }
    }
    
    private func formatRemainingTime(_ timeInterval: TimeInterval) -> String {
        if timeInterval <= 0 {
            return NSLocalizedString("试用期已过", comment: "Trial expired")
        }
        
        let days = Int(timeInterval / (24 * 60 * 60))
        let hours = Int((timeInterval.truncatingRemainder(dividingBy: 24 * 60 * 60)) / (60 * 60))
        let minutes = Int((timeInterval.truncatingRemainder(dividingBy: 60 * 60)) / 60)
        
        return String(
            format: NSLocalizedString("%ld天 : %ld小时 : %ld分", comment: "remaining time: days, hours, minutes"),
            days, hours, minutes
        )
    }
    
    private func setupStatusObserver() {
        // 使用 onReceive 已经处理了通知监听，这里可以留空或用于其他初始化
    }
    
    private func removeStatusObserver() {
        // 使用 onReceive 自动管理生命周期，这里可以留空
    }
}

// MARK: - NSPanel Wrapper
class TrialReminderPanel: NSPanel {
    private var completion: (() -> Void)?
    private var hostingController: NSHostingController<TrialReminderView>?
    
    override init(contentRect: NSRect, styleMask style: NSWindow.StyleMask, backing backingStoreType: NSWindow.BackingStoreType, defer flag: Bool) {
        super.init(contentRect: contentRect, styleMask: [.borderless], backing: .buffered, defer: true)
        
        self.isMovableByWindowBackground = true
        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = true
        self.level = .floating
        self.ignoresMouseEvents = false
        
        setupSwiftUI()
    }
    
    private func setupSwiftUI() {
        let trialView = TrialReminderView(
            onContinue: { [weak self] in
                self?.handleContinue()
            },
            onActivate: { [weak self] in
                self?.handleActivate()
            },
            onPurchase: { [weak self] in
                self?.handlePurchase()
            }
        )
        
        hostingController = NSHostingController(rootView: trialView)
        hostingController?.view.wantsLayer = true
        hostingController?.view.layer?.cornerRadius = 16
        hostingController?.view.layer?.masksToBounds = true
        
        self.contentView = hostingController?.view
    }
        
    static func show(completion: @escaping () -> Void) {
        let panel = TrialReminderPanel(
            contentRect: NSRect(x: 0, y: 0, width: 590, height: 290),
                                       styleMask: [.borderless],
                                       backing: .buffered,
            defer: false
        )
        
        panel.completion = completion
        
        // 设置窗口位置
        if let screen = NSScreen.main {
            let screenRect = screen.visibleFrame
            let x = 60.0
            let y = screenRect.height - panel.frame.height - 60.0
            panel.setFrameOrigin(NSPoint(x: x, y: y))
        }
        
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        NSApp.runModal(for: panel)
    }
    
    private func handleContinue() {
        NSApp.stopModal()
        self.close()
        if let completion = completion {
            completion()
        }
    }
    
    private func handleActivate() {
        // 先停止 modal 并关闭 panel
        NSApp.stopModal()
        self.close()
        
        // 调用 completion，通知 AppDelegate panel 已关闭
        // 这样 AppDelegate 可以检查是否需要等待 IAP Window 关闭
        if let completion = completion {
            completion()
        }
        
        // 等待 panel 完全关闭后再发送通知，确保新窗口可以正常显示
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
#if APP_STORE
            NotificationCenter.default.post(name: .showIAPPurchaseView, object: nil)
#else
            NotificationCenter.default.post(name: .showActiveView, object: nil)
#endif
        }
    }
    
    private func handlePurchase() {
        // 先停止 modal 并关闭 panel
        NSApp.stopModal()
        self.close()
        
        // 调用 completion，通知 AppDelegate panel 已关闭
        // 这样 AppDelegate 可以检查是否需要等待 IAP Window 关闭
        if let completion = completion {
            completion()
        }
        
        // 等待 panel 完全关闭后再发送通知，确保 IAPPurchaseWindow 可以正常显示
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
#if APP_STORE
            NotificationCenter.default.post(name: .showIAPPurchaseView, object: nil)
#else
            if let url = URL(string: "https://www.macgopro.com/rightflow/buy") {
                NSWorkspace.shared.open(url)
            }
#endif
        }
    }
}
