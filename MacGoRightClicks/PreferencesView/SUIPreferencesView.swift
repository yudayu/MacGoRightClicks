//
//  SUIPreferencesView.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/8/22.
//

import SwiftUI
import AppKit
import CoreGraphics

// MARK: - OverlayScrollView 实现（强制使用 overlay 滚动条样式）
struct OverlayScrollView<Content: View>: View {
    let axes: Axis.Set
    @ViewBuilder let content: () -> Content
    
    init(_ axes: Axis.Set = .vertical, @ViewBuilder content: @escaping () -> Content) {
        self.axes = axes
        self.content = content
    }
    
    var body: some View {
        Representable(axes: axes, content: content)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
    
     private struct Representable<Content: View>: NSViewRepresentable {
         let axes: Axis.Set
         @ViewBuilder let content: () -> Content
        
         func makeNSView(context: Context) -> NSScrollView {
             let scrollView = NSScrollView()
             scrollView.drawsBackground = false
             
             // 强制 overlay 样式
             scrollView.scrollerStyle = .overlay
             scrollView.autohidesScrollers = true
             scrollView.hasVerticalScroller = axes.contains(.vertical)
             scrollView.hasHorizontalScroller = axes.contains(.horizontal)
             scrollView.verticalScrollElasticity = .automatic
             scrollView.horizontalScrollElasticity = .automatic
             scrollView.translatesAutoresizingMaskIntoConstraints = false
             
             // 去掉滚动条背景
             scrollView.backgroundColor = NSColor.clear
             scrollView.borderType = .noBorder
            
             let hosting = NSHostingView(rootView: content())
             hosting.translatesAutoresizingMaskIntoConstraints = false
             hosting.wantsLayer = true
             hosting.layer?.masksToBounds = false
            
             let doc = NSView()
             doc.translatesAutoresizingMaskIntoConstraints = false
             doc.addSubview(hosting)
            
             // 约束：内容撑满文档视图宽度，避免因滚动条占位导致外部视图被撑宽
             NSLayoutConstraint.activate([
                 hosting.leadingAnchor.constraint(equalTo: doc.leadingAnchor),
                 hosting.trailingAnchor.constraint(equalTo: doc.trailingAnchor),
                 hosting.topAnchor.constraint(equalTo: doc.topAnchor),
                 hosting.bottomAnchor.constraint(equalTo: doc.bottomAnchor),
                 hosting.widthAnchor.constraint(equalTo: doc.widthAnchor)
             ])
            
             scrollView.documentView = doc
             
             // 确保滚动条样式在创建后立即设置
             DispatchQueue.main.async {
                 scrollView.scrollerStyle = .overlay
                 scrollView.autohidesScrollers = true
             }
             
             // 延迟设置滚动位置，确保内容完全加载后再滚动到顶部
             DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                 scrollView.contentView.scroll(to: NSPoint(x: 0, y: 0))
                 scrollView.contentView.scroll(to: NSPoint(x: 0, y: 0))
             }
             
             // 多次尝试滚动到顶部，确保生效
             DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                 scrollView.contentView.scroll(to: NSPoint(x: 0, y: 0))
                 scrollView.contentView.scroll(to: NSPoint(x: 0, y: 0))
             }
             
             DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                 scrollView.contentView.scroll(to: NSPoint(x: 0, y: 0))
                 scrollView.contentView.scroll(to: NSPoint(x: 0, y: 0))
             }
             
             // 监听系统滚动条样式变化，强制保持 overlay 样式
             NotificationCenter.default.addObserver(
                 forName: NSScroller.preferredScrollerStyleDidChangeNotification,
                 object: nil,
                 queue: .main
             ) { _ in
                 scrollView.scrollerStyle = .overlay
                 scrollView.autohidesScrollers = true
             }
             
             return scrollView
         }
        
         func updateNSView(_ nsView: NSScrollView, context: Context) {
             nsView.hasVerticalScroller = axes.contains(.vertical)
             nsView.hasHorizontalScroller = axes.contains(.horizontal)
             nsView.scrollerStyle = .overlay
             nsView.autohidesScrollers = true
             
             // 保持滚动条背景透明
             nsView.backgroundColor = NSColor.clear
             nsView.borderType = .noBorder
             nsView.drawsBackground = false
             
             // 强制保持 overlay 样式，防止系统设置覆盖
             DispatchQueue.main.async {
                 nsView.scrollerStyle = .overlay
                 nsView.autohidesScrollers = true
             }
             
             // 延迟设置滚动位置，确保内容完全加载后再滚动到顶部
             DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                 nsView.contentView.scroll(to: NSPoint(x: 0, y: 0))
                 nsView.contentView.scroll(to: NSPoint(x: 0, y: 0))
             }
             
             // 多次尝试滚动到顶部，确保生效
             DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                 nsView.contentView.scroll(to: NSPoint(x: 0, y: 0))
                 nsView.contentView.scroll(to: NSPoint(x: 0, y: 0))
             }
             
             DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                 nsView.contentView.scroll(to: NSPoint(x: 0, y: 0))
                 nsView.contentView.scroll(to: NSPoint(x: 0, y: 0))
             }
            
             if let doc = nsView.documentView, let hosting = doc.subviews.first as? NSHostingView<Content> {
                 hosting.rootView = content()
             }
         }
     }
}

// MARK: - 动态尾部填充（恢复“始终显示滚动条”时的旧处理，仅在 legacy 模式下生效）
private struct DynamicTrailingPaddingModifier: ViewModifier {
    @State private var trailingPadding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(.trailing, trailingPadding)
            .onAppear(perform: updatePadding)
            .onReceive(NotificationCenter.default.publisher(for: NSScroller.preferredScrollerStyleDidChangeNotification)) { _ in
                updatePadding()
            }
    }

    private func updatePadding() {
        // legacy（始终显示滚动条）时，使用轻微负值抵消外部撑宽；其余模式正常内边距
        if NSScroller.preferredScrollerStyle == .legacy {
            trailingPadding = -1
        } else {
            trailingPadding = 16
        }
    }
}

private extension View {
    func dynamicTrailingPadding() -> some View { modifier(DynamicTrailingPaddingModifier()) }
}

// 为系统“总是显示滚动条/自动显示”模式保留滚动条占位，避免撑宽父视图
private struct ReserveLegacyScrollerSpace: ViewModifier {
    @State private var trailingReserve: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .padding(.trailing, trailingReserve)
            .onAppear(perform: updateReserve)
            .onReceive(NotificationCenter.default.publisher(for: NSScroller.preferredScrollerStyleDidChangeNotification)) { _ in
                updateReserve()
            }
    }

    private func updateReserve() {
        let style = NSScroller.preferredScrollerStyle
        if style == .legacy {
            trailingReserve = NSScroller.scrollerWidth(for: .regular, scrollerStyle: .legacy)
        } else {
            trailingReserve = 0
        }
    }
}

extension View {
    func reserveLegacyScrollerSpace() -> some View {
        modifier(ReserveLegacyScrollerSpace())
    }
}

struct SUIPreferencesView: View {
    @State private var lockedScrollWidth: CGFloat? = nil
    
    var body: some View {
        ZStack {
            // 背景：支持毛玻璃开关（默认不透明 FrameBackColor）
            RoundedRectangle(cornerRadius: 20)
                .appFill()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    Group {
                        Color.clear
                    }
                )
                .ignoresSafeArea()
            
            // 内容区域
            VStack(alignment: .leading, spacing: 0) {
                // 可滚动内容区域：
                // - 自动/滚动时：按正常滚动行为
                // - 始终显示：锁定滚动区域宽度，防止滚动条出现时改变外层布局
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 0) {
                            // 添加顶部空白，让标题可以上移
                            Spacer()
                                .frame(height: 20)
                            
                            // 标题区域，现在也在ScrollView中
                            HStack {
                                Text("偏好设置")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(.primary)
                                
                                Spacer()
                            }
                            .padding(.horizontal, 16)
                            .padding(.top, -12)
                            .id("title")
                            
                            // 设置内容
                            VStack(spacing: 12) {
                                GeneralSettingsView()
                                    .id("general")
                                
                                // 只在非 App Store 版本显示 CloudSettingsView
                                #if !APP_STORE
                                CloudSettingsView()
                                    .id("cloud")
                                #endif
                                
                                VersionInfoView()
                                    .id("version")

                                Spacer()
                                    .frame(height: 16)
                            }
                            .padding(.leading, 16)
                            .padding(.top, 16)
                            .dynamicTrailingPadding()
                        }
                    }
                    .onAppear {
                        // 滚动到标题位置，现在标题上方有空白，会显示在合适位置
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                proxy.scrollTo("title", anchor: .top)
                            }
                        }
                    }
                }
                .frame(width: lockedScrollWidth, alignment: .topLeading)
                .background(
                    GeometryReader { proxy in
                        // 仅在 legacy 模式且尚未锁定时记录一次初始宽度
                        Color.clear
                            .onAppear {
                                if lockedScrollWidth == nil {
                                    lockedScrollWidth = proxy.size.width
                                }
                            }
                            .onChange(of: proxy.size.width) { newWidth in
                                // 允许窗口尺寸变化引起的显著宽度变化；忽略滚动条导致的小幅变动
                                if let current = lockedScrollWidth {
                                    if abs(newWidth - current) > 20 { // 阈值：>20pt 视为外部布局变更
                                        lockedScrollWidth = newWidth
                                    }
                                } else {
                                    lockedScrollWidth = newWidth
                                }
                            }
                    }
                )
                // .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        // 不再依赖系统滚动条样式，始终锁定滚动区域基线宽度，避免由于滚动条显示造成的宽度抖动
        .onAppear {
//            #if APP_STORE
//            openFinderAndShowInfo()
//            #endif
        }
    }
    
    #if APP_STORE
    /// 打开 Finder 窗口并模拟 Command+I 按键
    private func openFinderAndShowInfo() {
        // 获取用户主目录作为默认路径
        let homeURL = FileManager.default.homeDirectoryForCurrentUser
        
        // 打开 Finder 窗口并选中主目录，同时将 Finder 调到前台
        NSWorkspace.shared.activateFileViewerSelecting([homeURL])
        
        // 等待一小段时间确保 Finder 已经激活并准备好接收键盘事件
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            // 模拟按下 Command + I 快捷键来打开 Get Info 窗口
            simulateCommandI()
        }
        
        print("✅ 已打开 Finder 窗口并准备显示 Get Info")
    }
    
    /// 模拟按下 Command + I 快捷键
    /// - Note: 使用 CGEvent 创建并发送键盘事件
    private func simulateCommandI() {
        // Command 键的 keyCode 是 55 (kVK_Command)
        // I 键的 keyCode 是 34 (kVK_ANSI_I)
        let commandKeyCode: CGKeyCode = 55
        let iKeyCode: CGKeyCode = 34
        
        // 创建 Command 键按下事件
        guard let commandDown = CGEvent(keyboardEventSource: nil, virtualKey: commandKeyCode, keyDown: true) else {
            print("❌ 无法创建 Command 键按下事件")
            return
        }
        
        // 创建 I 键按下事件（带 Command 修饰键）
        guard let iKeyDown = CGEvent(keyboardEventSource: nil, virtualKey: iKeyCode, keyDown: true) else {
            print("❌ 无法创建 I 键按下事件")
            return
        }
        iKeyDown.flags = .maskCommand
        
        // 创建 I 键释放事件（带 Command 修饰键）
        guard let iKeyUp = CGEvent(keyboardEventSource: nil, virtualKey: iKeyCode, keyDown: false) else {
            print("❌ 无法创建 I 键释放事件")
            return
        }
        iKeyUp.flags = .maskCommand
        
        // 创建 Command 键释放事件
        guard let commandUp = CGEvent(keyboardEventSource: nil, virtualKey: commandKeyCode, keyDown: false) else {
            print("❌ 无法创建 Command 键释放事件")
            return
        }
        
        // 发送按键事件序列
        commandDown.post(tap: .cghidEventTap)
        iKeyDown.post(tap: .cghidEventTap)
        iKeyUp.post(tap: .cghidEventTap)
        commandUp.post(tap: .cghidEventTap)
        
        print("⌨️ 已模拟按下 Command + I")
    }
    #endif
    
}

#Preview {
    SUIPreferencesView()
}

