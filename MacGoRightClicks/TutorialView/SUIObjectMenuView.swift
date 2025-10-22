//
//  SUIObjectMenuView.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/8/22.
//

import SwiftUI
import AppKit

// MARK: - 通用菜单容器视图
struct SUIMenuContainerView: View {
    let onBackTap: () -> Void
    let currentViewType: ViewType
    let onEditTap: () -> Void
    let content: () -> AnyView
    
    init(onBackTap: @escaping () -> Void, 
         currentViewType: ViewType, 
         onEditTap: @escaping () -> Void,
         @ViewBuilder content: @escaping () -> some View) {
        self.onBackTap = onBackTap
        self.currentViewType = currentViewType
        self.onEditTap = onEditTap
        self.content = { AnyView(content()) }
    }
    
    var body: some View {
        SUIBackgroundContainer {
            SUIMenuContent(onBackTap: onBackTap, 
                          currentViewType: currentViewType, 
                          onEditTap: onEditTap, 
                          content: content)
        }
    }
}

// MARK: - 对象操作菜单视图（使用通用容器）
struct SUIObjectMenuView: View {
    let onBackTap: () -> Void
    let onEditTap: () -> Void
    
    @State private var rightClickOperationsSelected = false
    @State private var quickMoveCopySelected = false
    @State private var customIconsSelected = false
    @State private var openWithSelected = false
    @State private var isTransitioning = false
    
    var body: some View {
        SUIMenuContainerView(onBackTap: onBackTap, 
                           currentViewType: .objectMenu, 
                           onEditTap: {
                               // 先处理二级页面隐藏和窗口大小调整
                               NotificationCenter.default.post(name: .mainViewChanged, object: nil)
                               
                               // 然后调用原始的 onEditTap
                               onEditTap()
                           }) {
            // 这里将添加对象操作菜单的具体内容
            VStack {
                Text("对象操作菜单")
                    .font(
                        Font.system(size: 18, weight: .semibold)
                    )
                    .foregroundColor(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 0)
                
                Text("为Mac系统提供可灵活定制的右键菜单，扩展文件、文件夹等对象的实用操作功能")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .multilineTextAlignment(.leading)
                    .lineLimit(nil)
                    .padding(.horizontal, 0)
                    .padding(.top, 5)
                
                VStack(spacing: 6) {
                    // 第一行：右键操作功能 和 快速移动/复制
                    HStack(spacing: 6) {
                        EnvironmentMenuItemView(
                            title: NSLocalizedString("右键操作功能", comment: "Right Click Operations"),
                            icon: Image("rightMenu"),
                            selectedIcon: Image("rightMenuSelected"),
                            selectedBackgroundColor: Color(hex: "E5F7EE"),
                            isSelected: $rightClickOperationsSelected
                        ) {
                            NotificationCenter.default.post(name: .rightClickOperationsClicked, object: nil)
                        }
                        
                        EnvironmentMenuItemView(
                            title: NSLocalizedString("快速移动/复制", comment: "Quick Move/Copy"),
                            icon: Image("quickMove"),
                            selectedIcon: Image("quickMoveSelected"),
                            selectedBackgroundColor: Color(hex: "E6F4FF"),
                            isSelected: $quickMoveCopySelected
                        ) {
                            NotificationCenter.default.post(name: .quickMoveCopyClicked, object: nil)
                        }
                    }
                    
                    // 第二行：自定义图标
                    HStack(spacing: 6) {
                        EnvironmentMenuItemView(
                            title: NSLocalizedString("自定义图标", comment: "Custom Icons"),
                            icon: Image("customIcons"),
                            selectedIcon: Image("customIconsSelected"),
                            selectedBackgroundColor: Color(hex: "F0FEFE"),
                            isSelected: $customIconsSelected
                        ) {
                            NotificationCenter.default.post(name: .customIconsClicked, object: nil)
                        }
                        
                        EnvironmentMenuItemView(
                            title: NSLocalizedString("打开方式", comment: "Open With"),
                            icon: Image("openWith"),
                            selectedIcon: Image("openWithSelected"),
                            selectedBackgroundColor: Color(hex: "FFF3F7"),
                            isSelected: $openWithSelected
                        ) {
                            NotificationCenter.default.post(name: .openWithClicked, object: nil)
                        }
                    }
                }
                .padding(.top, 16)
                
                Spacer()
            }
            .padding(.top, 24)
        }
        // 监听页面状态通知，控制按钮选中状态
        .onReceive(NotificationCenter.default.publisher(for: .pageOpened)) { notification in
            if let pageType = notification.object as? String {
                print("收到 pageOpened 通知，页面类型：\(pageType)")
                
                // 先取消所有按钮的选中态
                rightClickOperationsSelected = false
                quickMoveCopySelected = false
                customIconsSelected = false
                openWithSelected = false
                
                // 然后设置当前页面对应按钮的选中态
                switch pageType {
                case "rightClickOperations":
                    rightClickOperationsSelected = true
                case "quickMoveCopy":
                    quickMoveCopySelected = true
                case "customIcons":
                    customIconsSelected = true
                case "openWith":
                    openWithSelected = true
                default:
                    break
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .pageClosed)) { notification in
            if let pageType = notification.object as? String {
                print("收到 pageClosed 通知，页面类型：\(pageType)")
                switch pageType {
                case "rightClickOperations":
                    rightClickOperationsSelected = false
                case "quickMoveCopy":
                    quickMoveCopySelected = false
                case "customIcons":
                    customIconsSelected = false
                case "openWith":
                    openWithSelected = false
                default:
                    break
                }
            }
        }
    }
}

// MARK: - 通用弹窗容器
struct ModalView<Content: View>: View {
    @Binding var isVisible: Bool
    let content: Content
    @State private var showContent = false
    
    init(isVisible: Binding<Bool>, @ViewBuilder content: () -> Content) {
        self._isVisible = isVisible
        self.content = content()
    }
    
    var body: some View {
        ZStack {
            // 完全透明的背景
            Color.clear
                .ignoresSafeArea()
            
            // 圆角矩形内容
            RoundedRectangle(cornerRadius: 20)
                .fill(.clear)
                .frame(width: 542, height: 604)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
            
            // 显示传入的内容
            content
                .frame(width: 542, height: 604)
        }
        .opacity(showContent ? 1.0 : 0.0)
        .offset(x: showContent ? 0 : -542)
        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: showContent)
        .onAppear {
            DispatchQueue.main.async {
                showContent = true
            }
        }
        .onChange(of: isVisible) { newValue in
            if !newValue {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                    showContent = false
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    // 动画完成后隐藏弹窗
                }
            }
        }
    }
}

// MARK: - 对象菜单项视图
//struct ObjectMenuItemView: View {
//    let title: String
//    let action: () -> Void
//    
//    @State private var isHovered = false
//    
//    var body: some View {
//        Button(action: action) {
//            ZStack(alignment: .bottomLeading) {
//                RoundedRectangle(cornerRadius: 16)
//                    .fill(.regularMaterial)
//                    .overlay(
//                        RoundedRectangle(cornerRadius: 16)
//                            .fill(isHovered ? Color("InnerFrame") : Color.clear)
//                    )
//                    .overlay(
//                        RoundedRectangle(cornerRadius: 16)
//                            .stroke(Color("InnerBorder"), lineWidth: 1.0)
//                    )
//                    .overlay(
//                        RoundedRectangle(cornerRadius: 16)
//                            .stroke(isHovered ? Color("AccentColor").opacity(0.16) : Color.clear, lineWidth: 1.0)
//                    )
//                    .frame(width: 106, height: 88)
//                
//                Text(title)
//                    .font(.system(size: 13, weight: .medium))
//                    .foregroundColor(.primary)
//                    .multilineTextAlignment(.leading)
//                    .padding(.leading, 8)
//                    .padding(.bottom, 8)
//            }
//        }
//        .buttonStyle(PlainButtonStyle())
//        .scaleEffect(isHovered ? 1.02 : 1.0)
//        .animation(.easeInOut(duration: 0.15), value: isHovered)
//        .onHover { hovering in
//            isHovered = hovering
//        }
//    }
//}



// MARK: - 环境操作菜单视图（使用通用容器）
struct SUIEnvironmentMenuView: View {
    let onBackTap: () -> Void
    let onEditTap: () -> Void
    
    @State private var newFileSelected = false
    @State private var cleanupSelected = false
    @State private var switchAppsSelected = false
    @State private var scriptSelected = false
    @State private var accessFolderSelected = false
    @State private var screenshotSelected = false
    @State private var isTransitioning = false
    
    var body: some View {
        SUIMenuContainerView(onBackTap: onBackTap, 
                           currentViewType: .environmentMenu, 
                           onEditTap: {
                               // 先处理二级页面隐藏和窗口大小调整
                               NotificationCenter.default.post(name: .mainViewChanged, object: nil)
                               
                               // 然后调用原始的 onEditTap
                               onEditTap()
                           }) {
            // 这里将添加环境操作菜单的具体内容
            VStack {
                Text("环境操作菜单")
                    .font(
                        Font.system(size: 18, weight: .semibold)
                    )
                    .foregroundColor(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 0)
                
                Text("在桌面或文件夹空白处右键，即可唤出环境操作菜单，便捷进行常用管理与功能操作")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .multilineTextAlignment(.leading)
                    .lineLimit(nil)
                    .padding(.leading, 0)
                    .padding(.top, 1)
                
                VStack(spacing: 6) {
                    // 第一行：新建空白文件 和 重复文件清理
                    HStack(spacing: 6) {
                        EnvironmentMenuItemView(
                            title: NSLocalizedString("新建空白文件", comment: "Create Blank File"),
                            icon: Image("newFile"),
                            selectedIcon: Image("newFileSelected"),
                            selectedBackgroundColor: Color(hex: "E5F7EE"),
                            isSelected: $newFileSelected
                        ) {
                            // 发送通知触发页面展开
                            NotificationCenter.default.post(name: .createBlankFileClicked, object: nil)
                        }
                        
                        EnvironmentMenuItemView(
                            title: NSLocalizedString("重复文件清理", comment: "Duplicate File Cleanup"),
                            icon: Image("cleanupNoise"),
                            selectedIcon: Image("cleanupSelected"),
                            selectedBackgroundColor: Color(hex: "E6F4FF"),
                            isSelected: $cleanupSelected
                        ) {
                            // 如果正在过渡中，忽略点击
                            if isTransitioning {
                                return
                            }
                            // 发送通知触发页面展开
                            NotificationCenter.default.post(name: .duplicateFileCleanupClicked, object: nil)
                        }
                    }
                    
                    // 第二行：启动/切换应用 和 执行脚本
                    HStack(spacing: 6) {
                        EnvironmentMenuItemView(
                            title: NSLocalizedString("启动/切换应用", comment: "Launch/Switch App"), 
                            icon: Image("switchApps"),
                            selectedIcon: Image("switchAppsSelected"),
                            selectedBackgroundColor: Color(hex: "FFF3F7"),
                            isSelected: $switchAppsSelected
                        ) {
                            // 发送通知触发页面展开
                            NotificationCenter.default.post(name: .launchSwitchAppClicked, object: nil)
                        }
                        
                        EnvironmentMenuItemView(
                            title: NSLocalizedString("执行脚本", comment: "Execute Script"), 
                            icon: Image("script"),
                            selectedIcon: Image("scriptSelected"),
                            selectedBackgroundColor: Color(hex: "F0FEFE"),
                            isSelected: $scriptSelected
                        ) {
                            // 发送通知触发页面展开
                            NotificationCenter.default.post(name: .executeScriptClicked, object: nil)
                        }
                    }
                    
                    // 第三行：访问文件夹/网页 和 录屏/截屏
                    HStack(spacing: 6) {
                        EnvironmentMenuItemView(
                            title: NSLocalizedString("访问文件夹/网页", comment: "Access Folder/Web"), 
                            icon: Image("quickAccess"),
                            selectedIcon: Image("quickAccessSelected"),
                            selectedBackgroundColor: Color(hex: "F3F2EF"),
                            isSelected: $accessFolderSelected
                        ) {
                            // 发送通知触发页面展开
                            NotificationCenter.default.post(name: .accessFolderWebClicked, object: nil)
                        }
                        
                        EnvironmentMenuItemView(
                            title: NSLocalizedString("录屏/截屏", comment: "Screen Record/Screenshot"), 
                            icon: Image("screenshot"),
                            selectedIcon: Image("screenshotSelected"),
                            selectedBackgroundColor: Color(hex: "E5F7EE"),
                            isSelected: $screenshotSelected
                        ) {
                            // 发送通知触发页面展开
                            NotificationCenter.default.post(name: .screenRecordScreenshotClicked, object: nil)
                        }
                    }
                }
                .padding(.top, 16)
                
                Spacer()
            }
            .padding(.top, 24)
        }
        // 监听页面状态通知，控制按钮选中状态
        .onReceive(NotificationCenter.default.publisher(for: .pageOpened)) { notification in
            if let pageType = notification.object as? String {
                print("收到 pageOpened 通知，页面类型：\(pageType)")
                
                // 先取消所有按钮的选中态
                newFileSelected = false
                cleanupSelected = false
                switchAppsSelected = false
                scriptSelected = false
                accessFolderSelected = false
                screenshotSelected = false
                
                // 然后设置当前页面对应按钮的选中态
                switch pageType {
                case "createBlankFile":
                    newFileSelected = true
                case "duplicateFileCleanup":
                    cleanupSelected = true
                case "launchSwitchApp":
                    switchAppsSelected = true
                case "executeScript":
                    scriptSelected = true
                case "accessFolderWeb":
                    accessFolderSelected = true
                case "screenRecordScreenshot":
                    screenshotSelected = true
                default:
                    break
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .pageClosed)) { notification in
            if let pageType = notification.object as? String {
                print("收到 pageClosed 通知，页面类型：\(pageType)")
                switch pageType {
                case "createBlankFile":
                    newFileSelected = false
                case "duplicateFileCleanup":
                    cleanupSelected = false
                case "launchSwitchApp":
                    switchAppsSelected = false
                case "executeScript":
                    scriptSelected = false
                case "accessFolderWeb":
                    accessFolderSelected = false
                case "screenRecordScreenshot":
                    screenshotSelected = false
                default:
                    break
                }
            }
        }
    }
}

// MARK: - 环境菜单项视图
struct EnvironmentMenuItemView: View {
    let title: String
    let icon: Image?
    let selectedIcon: Image?
    let selectedBackgroundColor: Color?
    let action: () -> Void
    @Binding var isSelected: Bool
    
    init(title: String, icon: Image? = nil, selectedIcon: Image? = nil, selectedBackgroundColor: Color? = nil, isSelected: Binding<Bool>, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.selectedIcon = selectedIcon
        self.selectedBackgroundColor = selectedBackgroundColor
        self._isSelected = isSelected
        self.action = action
    }
    
    @State private var isHovered = false
    
    private var backgroundRectangle: some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(backgroundFill)
            .animation(.easeInOut(duration: 0.15), value: isHovered)
            .overlay(overlayStroke)
            .frame(width: 106, height: 88)
    }
    
    private var backgroundFill: some ShapeStyle {
        if isSelected {
            return AnyShapeStyle(selectedBackgroundColor ?? Color("AccentColor"))
        } else {
            return AnyShapeStyle(isHovered ? Color("hover") : Color("CardBackColor"))
        }
    }
    
    private var overlayStroke: some View {
        RoundedRectangle(cornerRadius: 16)
            .stroke(isHovered ? Color(.separatorColor) : Color(.separatorColor), lineWidth: 1.0)
    }
    
    private var iconOverlay: some View {
        Group {
            if isSelected, let selectedIcon = selectedIcon {
                // 选中态图标 - 完全按原始尺寸显示，只指定位置
                selectedIcon
                    .foregroundColor(.black)
                    .padding(.leading, 8)
                    .padding(.top, 8)
                    .allowsHitTesting(false)
            } else if let icon = icon {
                // 普通图标 - 完全按原始尺寸显示，只指定位置
                icon
                    .foregroundColor(.primary)
                    .padding(.leading, 8)
                    .padding(.top, 8)
                    .allowsHitTesting(false)
            }
        }
    }
    
    private var titleText: some View {
        Text(title)
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(isSelected ? .black : .primary)
            .multilineTextAlignment(.leading)
            .padding(.leading, 8)
            .padding(.bottom, 8)
    }
    
    var body: some View {
        Button(action: action) {
            ZStack(alignment: .bottomLeading) {
                backgroundRectangle
                    .overlay(alignment: .topLeading) {
                        iconOverlay
                    }
                
                titleText
            }
        }
        .buttonStyle(PlainButtonStyle())
        .scaleEffect(isHovered ? 1.02 : 1.0)
        .animation(.easeInOut(duration: 0.15), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

// MARK: - 通用菜单内容组件
struct SUIMenuContent: View {
    let onBackTap: () -> Void
    let currentViewType: ViewType
    let onEditTap: () -> Void
    let content: () -> AnyView
    
    var body: some View {
        // 内容区域
        VStack(alignment: .leading, spacing: 0) {
            // 顶部导航栏：返回按钮 + 三个图标按钮
            SUIMenuNavigationBar(onBackTap: onBackTap, 
                               currentViewType: currentViewType, 
                               onEditTap: onEditTap)
                .padding(.top, 25)
                .padding(.leading, 10)
            
            // 菜单具体内容
            content()
                .padding(.leading, 10)
                .padding(.trailing, 10)
        }
    }
}

// MARK: - 菜单导航栏组件
struct SUIMenuNavigationBar: View {
    let onBackTap: () -> Void
    let currentViewType: ViewType
    let onEditTap: () -> Void
    
    var body: some View {
        HStack(spacing: 10) {
            // 返回按钮
            Circle()
                .fill(Color("BackBtnFrameColor"))
                .overlay(
                    Circle()
                        .stroke(Color("InnerBorder"), lineWidth: 1.0)
                )
                .frame(width: 46, height: 46)
                .overlay(
                    Image("back")
                        .resizable()
                        .frame(width: 20, height: 20)
                )
                .onTapGesture {
                    onBackTap()
                }
            
            // 三个图标按钮的导航栏
            HStack(spacing: 0) {
                // 编辑按钮 - 根据当前视图类型显示不同图标
                Button(action: {
                    onEditTap()
                }) {
                    Image(currentViewType == .objectMenu ? "edit" : "objMenu")
                        .resizable()
                        .frame(width: 20, height: 20)
                        .foregroundColor(.primary)
                }
                .buttonStyle(PlainButtonStyle())
                .frame(width: 54, height: 46)
                
                // 分隔线
                Rectangle()
                    .fill(Color("InnerBorder"))
                    .frame(width: 1, height: 18)
                
                // 设置按钮
                Button(action: {
                    // 发送通知触发偏好设置页面显示/隐藏
                    NotificationCenter.default.post(name: .preferencesClicked, object: nil)
                }) {
                    Image("setting")
                        .resizable()
                        .frame(width: 20, height: 20)
                        .foregroundColor(.primary)
                }
                .buttonStyle(PlainButtonStyle())
                .frame(width: 54, height: 46)
                
                // 分隔线
                Rectangle()
                    .fill(Color("InnerBorder"))
                    .frame(width: 1, height: 18)
                
                // 教程按钮
                Button(action: {
                    // 发送通知触发使用教程页面显示/隐藏
                    NotificationCenter.default.post(name: .tutorialClicked, object: nil)
                }) {
                    Image("tutorial")
                        .resizable()
                        .frame(width: 20, height: 20)
                        .foregroundColor(.primary)
                }
                .buttonStyle(PlainButtonStyle())
                .frame(width: 54, height: 46)
            }
            .background(
                RoundedRectangle(cornerRadius: 23)
                    .fill(Color("FrameBackColor"))
                    .overlay(
                        RoundedRectangle(cornerRadius: 23)
                            .stroke(Color("InnerBorder"), lineWidth: 1.0)
                    )
            )
            .frame(width: 162, height: 46)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Previews
#Preview("对象操作菜单") {
    SUIObjectMenuView(onBackTap: {}, onEditTap: {})
}

#Preview("环境操作菜单") {
    SUIEnvironmentMenuView(onBackTap: {}, onEditTap: {})
}





#Preview("通用菜单容器") {
    SUIMenuContainerView(onBackTap: {}, currentViewType: .objectMenu, onEditTap: {}) {
        VStack(alignment: .leading, spacing: 16) {
            Text("自定义菜单内容")
                .font(.headline)
                .foregroundColor(.primary)
            
            Text("这是一个使用通用容器的示例菜单")
                .foregroundColor(.secondary)
            
            Spacer()
        }
    }
}
