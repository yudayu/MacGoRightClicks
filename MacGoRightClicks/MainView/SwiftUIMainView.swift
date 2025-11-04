//
//  SwiftUIMainView.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/8/22.
//


import SwiftUI
import AppKit



// 为避免与现有 AppKit 的 MainView 重名，这里命名为 SwiftUIMainView
struct SwiftUIMainView: View {
    @State private var currentView: ViewType = .main
    @State private var isTransitioning = false
    
    private var appDisplayName: String {
        if let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String {
            return name
        }
        if let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String {
            return name
        }
        return ""
    }
    
    var body: some View {
        // 视图内容 - 使用条件渲染实现导航
        Group {
            // 主视图 - 只在 main 状态时显示
            if currentView == .main {
                SUIBackgroundContainer {
                    MainContentView(appDisplayName: appDisplayName, 
                                  onObjectMenuTap: {
                                      guard !isTransitioning else { return }
                                      isTransitioning = true
                                      
                                      // 先处理二级页面隐藏和窗口大小调整
                                      NotificationCenter.default.post(name: .mainViewChanged, object: nil)
                                      
                                      // 立即开始主视图动画
                                      withAnimation(.spring(response: 0.35, dampingFraction: 0.8, blendDuration: 0)) {
                                          currentView = .objectMenu
                                      }
                                      
                                      // 动画完成后重置过渡状态
                                      DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                                          isTransitioning = false
                                      }
                                  },
                                  onEnvironmentMenuTap: {
                                      guard !isTransitioning else { return }
                                      isTransitioning = true
                                      
                                      // 先处理二级页面隐藏和窗口大小调整
                                      NotificationCenter.default.post(name: .mainViewChanged, object: nil)
                                      
                                      // 立即开始主视图动画
                                      withAnimation(.spring(response: 0.35, dampingFraction: 0.8, blendDuration: 0)) {
                                          currentView = .environmentMenu
                                      }
                                      
                                      // 动画完成后重置过渡状态
                                      DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                                          isTransitioning = false
                                      }
                                  })
                }
                .transition(.asymmetric(
                    insertion: .move(edge: .leading).combined(with: .opacity),
                    removal: .move(edge: .leading).combined(with: .opacity)
                ))
            }
            
            // 对象操作菜单视图 - 只在 objectMenu 状态时显示
            if currentView == .objectMenu {
                SUIObjectMenuView(onBackTap: {
                    // 先处理二级页面隐藏和窗口大小调整（回退操作使用更快的动画）
                    NotificationCenter.default.post(name: .mainViewChangedBack, object: nil)
                    
                    // 立即开始主视图动画
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8, blendDuration: 0)) {
                        currentView = .main
                    }
                }, onEditTap: {
                    // 切换到环境操作菜单
                    guard !isTransitioning else { return }
                    isTransitioning = true
                    
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8, blendDuration: 0)) {
                        currentView = .environmentMenu
                    }
                    
                    // 动画完成后重置过渡状态
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                        isTransitioning = false
                    }
                })
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .move(edge: .trailing).combined(with: .opacity)
                ))
            }
            
            // 环境操作菜单视图 - 只在 environmentMenu 状态时显示
            if currentView == .environmentMenu {
                SUIEnvironmentMenuView(onBackTap: {
                    // 先处理二级页面隐藏和窗口大小调整（回退操作使用更快的动画）
                    NotificationCenter.default.post(name: .mainViewChangedBack, object: nil)
                    
                    // 立即开始主视图动画
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8, blendDuration: 0)) {
                        currentView = .main
                    }
                }, onEditTap: {
                    // 切换到对象操作菜单
                    guard !isTransitioning else { return }
                    isTransitioning = true
                    
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8, blendDuration: 0)) {
                        currentView = .objectMenu
                    }
                    
                    // 动画完成后重置过渡状态
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                        isTransitioning = false
                    }
                })
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .move(edge: .trailing).combined(with: .opacity)
                ))
            }
        }
        .onChange(of: currentView) { newValue in
            // 主视图变化时的处理逻辑（如果需要的话）
        }
        .onReceive(NotificationCenter.default.publisher(for: .switchToObjectMenu)) { _ in
            // 切换到对象操作菜单
            guard !isTransitioning else { return }
            isTransitioning = true
            
            // 先处理二级页面隐藏和窗口大小调整
            NotificationCenter.default.post(name: .mainViewChanged, object: nil)
            
            // 立即开始主视图动画
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8, blendDuration: 0)) {
                currentView = .objectMenu
            }
            
            // 动画完成后重置过渡状态
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                isTransitioning = false
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .switchToEnvironmentMenu)) { _ in
            // 切换到环境操作菜单
            guard !isTransitioning else { return }
            isTransitioning = true
            
            // 先处理二级页面隐藏和窗口大小调整
            NotificationCenter.default.post(name: .mainViewChanged, object: nil)
            
            // 立即开始主视图动画
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8, blendDuration: 0)) {
                currentView = .environmentMenu
            }
            
            // 动画完成后重置过渡状态
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                isTransitioning = false
            }
        }
    }
}

// Components

struct EnvironmentMenuCardView: View {
    @State private var isHovered = false
    @State private var animationStarted = false
    let onTap: () -> Void
    
    // 动画元素数据
    @State private var fallingElements: [FallingElement] = []
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color("InnerFrame"))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(isHovered ? Color("AccentColor").opacity(0.16) : Color.clear, lineWidth: 2)
                )
            
            // 跌落碰撞动画元素
            ForEach(fallingElements) { element in
                FallingElementView(element: element)
            }
            
            Text(NSLocalizedString("环境操作菜单", comment: "Environment Operation Menu"))
                .font(
                    Font.system(size: 16)
                        .weight(.semibold)
                )
                .foregroundColor(.primary)
                .padding(.top, 10)
                .padding(.leading, 12)
            
            // 底部 Banner
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    RoundedRectangle(cornerRadius: 17)
                        .fill(.ultraThinMaterial)
                        .frame(width: 210, height: 34)
                        .overlay(
                            Text(NSLocalizedString("新建文件-灵感无界，文件随心而生", comment: "New File - Unlimited Inspiration, Files Born at Will"))
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                        )
                        .onTapGesture {
                            // 点击 banner 跳转到脚本执行页面
                            handleBannerClick()
                        }
                    Spacer()
                }
                .padding(.bottom, 8)
            }
        }
        .frame(width: 218, height: 200)
        .clipShape(RoundedRectangle(cornerRadius: 16)) // 使用圆角矩形裁剪
        .overlay(alignment: .topTrailing) {
            Image("enter")
                .resizable()
                .frame(width: 32, height: 32)
                .padding(.top, 2)
                .padding(.trailing, 2)
        }
        .scaleEffect(isHovered ? 1.02 : 1.0)
        .animation(.easeInOut(duration: 0.2), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
        .onTapGesture {
            onTap()
        }
        .onAppear {
            setupFallingElements()
            // 程序启动时自动显示动画
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                startFallingAnimation()
            }
        }
    }
    
    // 处理 banner 点击事件
    private func handleBannerClick() {
        // 先发送切换到环境操作菜单的通知
        NotificationCenter.default.post(name: .switchToEnvironmentMenu, object: nil)
        
        // 延迟发送新建文件页面跳转通知，确保一级页面切换完成
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            NotificationCenter.default.post(name: .createBlankFileClicked, object: nil)
        }
    }
    
    private func setupFallingElements() {
        fallingElements = [
             FallingElement(
                id: 3, 
                x: 50, 
                delay: 0.4,
                title: NSLocalizedString("启动应用", comment: "Launch App"),
                icon: "FallingSwitchApps",
                functionType: .launchApp
            ),
            FallingElement(
                id: 5, 
                x: 120, 
                delay: 0.8,
                title: NSLocalizedString("快速访问", comment: "Quick Access"),
                icon: "FallingQuickAccess",
                functionType: .quickAccess
            ),
            FallingElement(
                id: 6, 
                x: 30, 
                delay: 1.0,
                title: NSLocalizedString("截屏录屏", comment: "Screenshot & Screen Record"),
                icon: "FallingScreenshot",
                functionType: .screenshot
            ),
            FallingElement(
                id: 4, 
                x: 130, 
                delay: 0.6,
                title: NSLocalizedString("执行脚本", comment: "Execute Script"),
                icon: "FallingScript",
                functionType: .executeScript
            ),
            FallingElement(
                id: 2, 
                x: 30, 
                delay: 0.2,
                title: NSLocalizedString("文件清理", comment: "File Cleanup"),
                icon: "FallingCleanupNoise",
                functionType: .fileCleanup
            ),
            FallingElement(
                id: 1, 
                x: 140, 
                delay: 0.0,
                title: NSLocalizedString("新建文件", comment: "New File"),
                icon: "FallingNewFile",
                functionType: .newFile
            ),
        ]
    }
    
    private func startFallingAnimation() {
        animationStarted = true
        
        // 重置所有元素位置和旋转角度
        for i in fallingElements.indices {
            fallingElements[i].currentY = -60 // 从卡片顶部开始，不超出边界
            fallingElements[i].bounceCount = 0
            // 为每个元素设置固定的随机旋转角度：-30° 到 30°
            fallingElements[i].rotation = Double.random(in: -30...30)
        }
        
        // 开始跌落动画 - 快速重力加速度
        withAnimation(.spring(response: 0.2, dampingFraction: 0.7, blendDuration: 0)) {
            for i in fallingElements.indices {
                fallingElements[i].currentY = 80 // 跌落到底部，确保在卡片内
                // 保持初始旋转角度不变
            }
        }
        
        // 第一次弹跳 - 强弹簧效果
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            withAnimation(.spring(response: 0.12, dampingFraction: 0.4, blendDuration: 0)) {
                for i in fallingElements.indices {
                    let bounceHeight = 100 + Double(i % 3) * 6 // 弹跳高度在卡片内
                    fallingElements[i].currentY = bounceHeight
                    fallingElements[i].bounceCount += 1
                    // 保持初始旋转角度不变
                }
            }
        }
        
        // 第二次弹跳 - 更强的弹簧效果
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            withAnimation(.spring(response: 0.08, dampingFraction: 0.5, blendDuration: 0)) {
                for i in fallingElements.indices {
                    let bounceHeight = 105 + Double(i % 2) * 4 // 更小的弹跳差异
                    fallingElements[i].currentY = bounceHeight
                    fallingElements[i].bounceCount += 1
                    // 保持初始旋转角度不变
                }
            }
        }
        
        // 最终稳定 - 弹簧归位
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) {
            withAnimation(.spring(response: 0.15, dampingFraction: 0.8, blendDuration: 0)) {
                for i in fallingElements.indices {
                    let finalY = 110 + Double(i % 3) * 12 // 最终两列布局，确保在卡片内
                    fallingElements[i].currentY = finalY
                    // 保持初始旋转角度不变，不归零
                }
            }
        }
        
        // 重置动画状态
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            animationStarted = false
        }
    }
}

// 跌落元素数据模型
struct FallingElement: Identifiable {
    let id: Int
    let x: Double
    let delay: Double
    var currentY: Double = -60
    var bounceCount: Int = 0
    var rotation: Double = 0
    
    // 环境菜单项数据
    let title: String
    let icon: String
    let functionType: FallingElementFunctionType // 添加功能类型标识
}

// 跌落元素功能类型枚举
enum FallingElementFunctionType: String, CaseIterable {
    case newFile = "newFile"
    case fileCleanup = "fileCleanup"
    case launchApp = "launchApp"
    case executeScript = "executeScript"
    case quickAccess = "quickAccess"
    case screenshot = "screenshot"
}

// 跌落元素视图 - 专门设计的动画卡片
struct FallingElementView: View {
    let element: FallingElement
    
    var body: some View {
        ZStack {
            // 使用 icon 作为背景
            Image(element.icon)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: 172, height: 140)
                .clipped()
                .cornerRadius(16)
            
            // 文字叠加在背景之上
            VStack {
                HStack {
                    Text(element.title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.black)
                        .multilineTextAlignment(.leading)
                        .padding(.top, 78) // 上边距78
                        .padding(.leading, 10) // 左边距10
                    Spacer()
                }
                Spacer()
            }
                
        }
        .frame(width: 172, height: 140)
        .position(x: element.x, y: element.currentY)
        .rotationEffect(.degrees(element.rotation))
        .animation(.easeIn(duration: 0.4).delay(element.delay), value: element.currentY)
        .onTapGesture {
            print("🎯 FallingElement 被点击: \(element.title) (功能类型: \(element.functionType.rawValue))")
            // 根据卡片类型发送相应的通知
            handleCardClick(for: element)
        }
    }
    
    // 处理卡片点击事件
    private func handleCardClick(for element: FallingElement) {
        print("🚀 开始处理 FallingElement 点击: \(element.functionType.rawValue)")
        
        // 先发送切换到环境操作菜单的通知
        NotificationCenter.default.post(name: .switchToEnvironmentMenu, object: nil)
        print("📡 已发送切换到环境操作菜单的通知")
        
        // 延迟发送二级页面跳转通知，确保一级页面切换完成
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            print("⏰ 延迟发送二级页面跳转通知")
            switch element.functionType {
            case .newFile:
                print("📄 发送新建文件通知")
                NotificationCenter.default.post(name: .createBlankFileClicked, object: nil)
            case .fileCleanup:
                print("🧹 发送文件清理通知")
                NotificationCenter.default.post(name: .duplicateFileCleanupClicked, object: nil)
            case .launchApp:
                print("🚀 发送启动应用通知")
                NotificationCenter.default.post(name: .launchSwitchAppClicked, object: nil)
            case .executeScript:
                print("📜 发送执行脚本通知")
                NotificationCenter.default.post(name: .executeScriptClicked, object: nil)
            case .quickAccess:
                print("⚡ 发送快速访问通知")
                NotificationCenter.default.post(name: .accessFolderWebClicked, object: nil)
            case .screenshot:
                print("📸 发送截屏录屏通知")
                NotificationCenter.default.post(name: .screenRecordScreenshotClicked, object: nil)
            }
        }
    }
}

// 原来的 ObjectMenuCardView 已被新的版本替换

struct PreferenceCardView: View {
    @State private var isHovered = false
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 16)
                .fill(isSelected ? Color("CardSelected") : (isHovered ? Color("hover") : Color("CardBackColor")))
                .animation(.easeInOut(duration: 0.15), value: isHovered)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(isHovered ? Color(.separatorColor) : Color(.separatorColor), lineWidth: 1.0)
                        .animation(.easeInOut(duration: 0.15), value: isHovered)
                )
            Text("偏好设置")
                .font(
                    Font.system(size: 13)
                        .weight(.semibold)
                )
                .foregroundColor(.primary)
                .padding(.top, 48)
                .padding(.leading, 8)
        }
        .frame(width: 106, height: 74)
        .overlay(alignment: .topLeading) {
            Image("setting")
                .resizable()
                .frame(width: 20, height: 20)
                .padding(.top, 8)
                .padding(.leading, 8)
        }
        .scaleEffect(isHovered ? 1.05 : 1.0)
        .animation(.easeInOut(duration: 0.15), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
        .onTapGesture {
            onTap()
        }
    }
}

struct TutorialCardView: View {
    @State private var isHovered = false
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 16)
                .fill(isSelected ? Color("CardSelected") : (isHovered ? Color("hover") : Color("CardBackColor")))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(isHovered ? Color(.separatorColor) : Color(.separatorColor), lineWidth: 1.0)
                )
            Text("使用教程")
                .font(
                    Font.system(size: 13)
                        .weight(.semibold)
                )
                .foregroundColor(.primary)
                .padding(.top, 48)
                .padding(.leading, 8)
        }
        .frame(width: 106, height: 74)
        .overlay(alignment: .topLeading) {
            Image("tutorial")
                .resizable()
                .frame(width: 20, height: 20)
                .padding(.top, 8)
                .padding(.leading, 8)
        }
        .scaleEffect(isHovered ? 1.05 : 1.0)
        .animation(.easeInOut(duration: 0.15), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
        .onTapGesture {
            onTap()
        }
    }
}

struct SupportCardView: View {
    @State private var isHovered = false
    
    private var cardTitle: String {
        #if STANDALONE
        return NSLocalizedString("反馈/建议", comment: "Feedback/Suggestions")
        #else
        return NSLocalizedString("好评支持", comment: "Rate Us / Support")
        #endif
    }
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 16)
                .fill(isHovered ? Color("hover") : Color("CardBackColor"))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(isHovered ? Color(.separatorColor) : Color(.separatorColor), lineWidth: 1.0)
                )
            Text(cardTitle)
                .font(
                    Font.system(size: 13)
                        .weight(.semibold)
                )
                .foregroundColor(.primary)
                .padding(.top, 48)
                .padding(.leading, 8)
        }
        .frame(width: 106, height: 74)
        .overlay(alignment: .topLeading) {
            Image("support")
                .resizable()
                .frame(width: 20, height: 20)
                .padding(.top, 8)
                .padding(.leading, 8)
        }
        .scaleEffect(isHovered ? 1.05 : 1.0)
        .animation(.easeInOut(duration: 0.15), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
        .onTapGesture {
            #if STANDALONE
            // 独立版本：打开反馈/建议链接
            if let url = URL(string: "https://macgopro.com/help") {
                NSWorkspace.shared.open(url)
            }
            #else
            // App Store版本：发送通知触发好评支持页面显示/隐藏
            NotificationCenter.default.post(name: .contactUsClicked, object: nil)
            #endif
        }
    }
}

struct MoreAppsCardView: View {
    @State private var isHovered = false
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 16)
                .fill(isSelected ? Color("CardSelected") : (isHovered ? Color("hover") : Color("CardBackColor")))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(isHovered ? Color(.separatorColor) : Color(.separatorColor), lineWidth: 1.0)
                )
            Text("更多Apps")
                .font(
                    Font.system( size: 13)
                        .weight(.semibold)
                )
                .foregroundColor(.primary)
                .padding(.top, 48)
                .padding(.leading, 8)
        }
        .frame(width: 106, height: 74)
        .overlay(alignment: .topLeading) {
            Image("apps")
                .resizable()
                .frame(width: 20, height: 20)
                .padding(.top, 8)
                .padding(.leading, 8)
        }
        .scaleEffect(isHovered ? 1.05 : 1.0)
        .animation(.easeInOut(duration: 0.15), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
        .onTapGesture {
            onTap()
        }
    }
}

#Preview {
    SwiftUIMainView()
}

// MARK: - 视图类型枚举
enum ViewType {
    case main
    case objectMenu
    case environmentMenu
    case openWith
}

// MARK: - 主内容视图
struct MainContentView: View {
    let appDisplayName: String
    let onObjectMenuTap: () -> Void
    let onEnvironmentMenuTap: () -> Void
    
    @State private var selectedCard: String? = nil // 当前选中的卡片，nil表示没有选中
    
    var body: some View {
        VStack(alignment:.leading, spacing: 6){
            HStack(spacing: 4) {
                Image("logo40")
                    .resizable()
                    .frame(width: 40, height: 40)
                Text(appDisplayName)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.primary)
            }
            .padding(.top, 20)
            .padding(.bottom, 14)
            
            EnvironmentMenuCardView(onTap: {
                // 先执行原有的环境菜单切换操作
                onEnvironmentMenuTap()
                
                // 延迟发送新建空白文件的通知，确保一级页面切换完成
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                    NotificationCenter.default.post(name: .createBlankFileClicked, object: nil)
                }
            })
            ObjectMenuCardView(onTap: {
                // 先执行原有的对象菜单切换操作
                onObjectMenuTap()
                
                // 延迟发送右键操作功能的通知，确保一级页面切换完成
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                    NotificationCenter.default.post(name: .rightClickOperationsClicked, object: nil)
                }
            })
            
            HStack(spacing: 6){
                PreferenceCardView(isSelected: selectedCard == "preferences", onTap: {
                    print("🎯 偏好设置按钮被点击，当前 selectedCard: \(selectedCard ?? "nil")")
                    if selectedCard == "preferences" {
                        print("🔄 关闭偏好设置页面")
                        // 发送通知让 CustomContentView 处理隐藏逻辑
                        // selectedCard 将在收到 pageClosed 通知时更新
                        NotificationCenter.default.post(name: .preferencesClicked, object: nil)
                    } else {
                        print("🔄 打开偏好设置页面")
                        selectedCard = "preferences"
                        // 显示偏好设置页面
                        NotificationCenter.default.post(name: .preferencesClicked, object: nil)
                    }
                })
                TutorialCardView(isSelected: selectedCard == "tutorial", onTap: {
                    print("🎯 教程按钮被点击，当前 selectedCard: \(selectedCard ?? "nil")")
                    if selectedCard == "tutorial" {
                        print("🔄 关闭教程页面")
                        // 发送通知让 CustomContentView 处理隐藏逻辑
                        // selectedCard 将在收到 pageClosed 通知时更新
                        NotificationCenter.default.post(name: .tutorialClicked, object: "close")
                    } else {
                        print("🔄 打开教程页面")
                        selectedCard = "tutorial"
                        // 显示使用教程页面，传递操作类型
                        NotificationCenter.default.post(name: .tutorialClicked, object: "open")
                    }
                })
            }
            
            HStack(spacing: 6){
                SupportCardView()
                MoreAppsCardView(isSelected: selectedCard == "moreApps", onTap: {
                    print("🎯 更多Apps按钮被点击，当前 selectedCard: \(selectedCard ?? "nil")")
                    if selectedCard == "moreApps" {
                        print("🔄 关闭更多Apps页面")
                        // 发送通知让 CustomContentView 处理隐藏逻辑
                        // selectedCard 将在收到 pageClosed 通知时更新
                        NotificationCenter.default.post(name: .moreAppsClicked, object: nil)
                    } else {
                        print("🔄 打开更多Apps页面")
                        selectedCard = "moreApps"
                        // 显示更多Apps页面
                        NotificationCenter.default.post(name: .moreAppsClicked, object: nil)
                    }
                })
            }
            
        }
        .padding(.leading, 10)
        .onReceive(NotificationCenter.default.publisher(for: .pageClosed)) { notification in
            if let pageType = notification.object as? String {
                print("📡 收到 pageClosed 通知，页面类型：\(pageType)")
                // 只有当关闭的页面是当前选中的卡片时，才更新 selectedCard
                if (pageType == "preferences" && selectedCard == "preferences") ||
                   (pageType == "moreApps" && selectedCard == "moreApps") ||
                   (pageType == "tutorial" && selectedCard == "tutorial") {
                    print("🔄 更新 selectedCard 为 nil")
                    selectedCard = nil
                }
            }
        }
    }
}

// MARK: - 修改后的 ObjectMenuCardView
struct ObjectMenuCardView: View {
    @State private var isHovered = false
    let onTap: () -> Void
    
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color("ObjCardColor"))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(isHovered ? Color("AccentColor").opacity(0.16) : Color.clear, lineWidth: 2)
                )
            
            // 左上角文本
            VStack {
                HStack {
                    Text("对象操作菜单")
                        .foregroundColor(.black)
                        .font(.system(size: 16, weight: .semibold))
                        .padding(.top, 10)
                        .padding(.leading, 12)
                    Spacer()
                }
                Spacer()
            }
            
            // 左下角添加 draw 图片
            VStack {
                Spacer()
                HStack {
                    Image("draw")
                        .resizable()
                        .frame(width: 60, height: 60)
                        .padding(.leading, 12)
                        .padding(.bottom, 12)
                    Spacer()
                }
            }
        }
        .frame(width: 218, height: 132)
        .overlay(alignment: .topTrailing) {
            Image("enter")
                .resizable()
                .frame(width: 32, height: 32)
                .padding(.top, 2)
                .padding(.trailing, 2)
        }
        .scaleEffect(isHovered ? 1.02 : 1.0)
        .animation(.easeInOut(duration: 0.2), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
        .onTapGesture {
            onTap()
        }
    }
}


