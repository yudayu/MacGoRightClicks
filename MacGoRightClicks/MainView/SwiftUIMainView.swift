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
            
            // 跌落碰撞动画元素 - 确保"执行脚本"在最上层
            ForEach(fallingElements.sorted { element1, element2 in
                // "执行脚本" (id: 4) 总是最后渲染，确保在最上层
                if element1.id == 4 { return false }
                if element2.id == 4 { return true }
                return element1.id < element2.id
            }) { element in
                FallingElementView(element: element)
            }
            
            Text("环境操作菜单")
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
                            Text("新增功能 - 执行脚本，快去体验吧!")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                        )
                    Spacer()
                }
                .padding(.bottom, 8)
            }
        }
        .frame(width: 218, height: 200)
        .clipped() // 限制内容在边界内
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
            if hovering && !animationStarted {
                startFallingAnimation()
            }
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
    
    private func setupFallingElements() {
        fallingElements = [
            FallingElement(
                id: 1, 
                x: 30, 
                delay: 0.0,
                title: "新建文件",
                icon: "newFile",
                selectedIcon: "newFileSelected",
                selectedBackgroundColor: Color(hex: "E5F7EE")
            ),
            FallingElement(
                id: 2, 
                x: 140, 
                delay: 0.2,
                title: "文件清理",
                icon: "cleanupNoise",
                selectedIcon: "cleanupSelected",
                selectedBackgroundColor: Color(hex: "E6F4FF")
            ),
            FallingElement(
                id: 3, 
                x: 30, 
                delay: 0.4,
                title: "启动应用",
                icon: "switchApps",
                selectedIcon: "switchAppsSelected",
                selectedBackgroundColor: Color(hex: "FFF3F7")
            ),
            FallingElement(
                id: 4, 
                x: 140, 
                delay: 0.6,
                title: "执行脚本",
                icon: "script",
                selectedIcon: "scriptSelected",
                selectedBackgroundColor: Color(hex: "F0FEFE")
            ),
            FallingElement(
                id: 5, 
                x: 30, 
                delay: 0.8,
                title: "快速访问",
                icon: "quickAccess",
                selectedIcon: "quickAccessSelected",
                selectedBackgroundColor: Color(hex: "F3F2EF")
            ),
            FallingElement(
                id: 6, 
                x: 140, 
                delay: 1.0,
                title: "截屏录屏",
                icon: "screenshot",
                selectedIcon: "screenshotSelected",
                selectedBackgroundColor: Color(hex: "E5F7EE")
            )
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
    let selectedIcon: String
    let selectedBackgroundColor: Color
}

// 跌落元素视图
struct FallingElementView: View {
    let element: FallingElement
    
    var body: some View {
        EnvironmentMenuItemView(
            title: element.title,
            icon: Image(element.icon),
            selectedIcon: Image(element.selectedIcon),
            selectedBackgroundColor: element.selectedBackgroundColor,
            isSelected: .constant(true)
        ) {
            // 根据卡片类型发送相应的通知
            handleCardClick(for: element)
        }
        .frame(width: 106, height: 88)
        .scaleEffect(1.5)
        .position(x: element.x, y: element.currentY)
        .rotationEffect(.degrees(element.rotation))
        .animation(.easeIn(duration: 0.4).delay(element.delay), value: element.currentY)
    }
    
    // 处理卡片点击事件
    private func handleCardClick(for element: FallingElement) {
        // 先发送切换到环境操作菜单的通知
        NotificationCenter.default.post(name: .switchToEnvironmentMenu, object: nil)
        
        // 延迟发送二级页面跳转通知，确保一级页面切换完成
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            switch element.title {
            case "新建文件":
                NotificationCenter.default.post(name: .createBlankFileClicked, object: nil)
            case "文件清理":
                NotificationCenter.default.post(name: .duplicateFileCleanupClicked, object: nil)
            case "启动应用":
                NotificationCenter.default.post(name: .launchSwitchAppClicked, object: nil)
            case "执行脚本":
                NotificationCenter.default.post(name: .executeScriptClicked, object: nil)
            case "快速访问":
                NotificationCenter.default.post(name: .accessFolderWebClicked, object: nil)
            case "截屏录屏":
                NotificationCenter.default.post(name: .screenRecordScreenshotClicked, object: nil)
            default:
                break
            }
        }
    }
}

// 原来的 ObjectMenuCardView 已被新的版本替换

struct PreferenceCardView: View {
    @State private var isHovered = false
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color("InnerFrame"))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(isHovered ? Color("AccentColor").opacity(0.16) : Color.clear, lineWidth: 1.0)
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
            // 发送通知触发偏好设置页面显示/隐藏
            NotificationCenter.default.post(name: .preferencesClicked, object: nil)
        }
    }
}

struct TutorialCardView: View {
    @State private var isHovered = false
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color("InnerFrame"))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(isHovered ? Color.hex("0AD265").opacity(0.16) : Color.clear, lineWidth: 1.0)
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
            // 发送通知触发使用教程页面显示/隐藏
            NotificationCenter.default.post(name: .tutorialClicked, object: nil)
        }
    }
}

struct SupportCardView: View {
    @State private var isHovered = false
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color("InnerFrame"))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(isHovered ? Color.hex("0AD265").opacity(0.16) : Color.clear, lineWidth: 1.0)
                )
            Text("好评支持")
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
            // 发送通知触发好评支持页面显示/隐藏
            NotificationCenter.default.post(name: .contactUsClicked, object: nil)
        }
    }
}

struct MoreAppsCardView: View {
    @State private var isHovered = false
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color("InnerFrame"))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(isHovered ? Color("AccentColor").opacity(0.16) : Color.clear, lineWidth: 1.0)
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
            // 发送通知触发更多Apps页面显示/隐藏
            NotificationCenter.default.post(name: .moreAppsClicked, object: nil)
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
            
            EnvironmentMenuCardView(onTap: onEnvironmentMenuTap)
            ObjectMenuCardView(onTap: onObjectMenuTap)
            
            HStack(spacing: 6){
                PreferenceCardView()
                TutorialCardView()
            }
            
            HStack(spacing: 6){
                SupportCardView()
                MoreAppsCardView()
            }
            
        }.padding(.leading, 10)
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


