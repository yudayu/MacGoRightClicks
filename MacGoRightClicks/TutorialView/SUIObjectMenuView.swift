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
    let content: () -> AnyView
    
    init(onBackTap: @escaping () -> Void, @ViewBuilder content: @escaping () -> some View) {
        self.onBackTap = onBackTap
        self.content = { AnyView(content()) }
    }
    
    var body: some View {
        SUIBackgroundContainer {
            SUIMenuContent(onBackTap: onBackTap, content: content)
        }
    }
}

// MARK: - 对象操作菜单视图（使用通用容器）
struct SUIObjectMenuView: View {
    let onBackTap: () -> Void
    
    var body: some View {
        SUIMenuContainerView(onBackTap: onBackTap) {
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
                    .multilineTextAlignment(.leading)
                    .lineLimit(nil)
                    .padding(.horizontal, 0)
                    .padding(.top, 5)
                
                // 第一行：右键操作功能 和 快速移动/复制
                HStack(spacing: 6) {
                    ObjectMenuItemView(title: "右键操作功能") {
                        NotificationCenter.default.post(name: .rightClickOperationsClicked, object: nil)
                    }
                    
                    ObjectMenuItemView(title: "快速移动/复制") {
                        NotificationCenter.default.post(name: .quickMoveCopyClicked, object: nil)
                    }
                }
                .padding(.top, 16)
                
                // 第二行：自定义图标
                HStack(spacing: 6) {
                    ObjectMenuItemView(title: "自定义图标") {
                        NotificationCenter.default.post(name: .customIconsClicked, object: nil)
                    }
                    
                    Spacer()
                }
                .padding(.top, 6)
                
                Spacer()
            }
            .padding(.top, 24)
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
struct ObjectMenuItemView: View {
    let title: String
    let action: () -> Void
    
    @State private var isHovered = false
    
    var body: some View {
        Button(action: action) {
            ZStack(alignment: .bottomLeading) {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(nsColor: .quaternaryLabelColor).opacity(isHovered ? 0.15 : 0.08))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.hex("0AD265").opacity(isHovered ? 0.4 : 0), lineWidth: 1)
                    )
                    .frame(width: 106, height: 88)
                
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.leading)
                    .padding(.leading, 8)
                    .padding(.bottom, 8)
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

// MARK: - 右键操作功能弹窗视图
struct SUIRightClickOperationsModalView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("右键操作功能")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.primary)
                
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            
            // 内容区域
            ScrollView {
                VStack(spacing: 12) {
                    Text("这里将显示右键操作功能的具体内容")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
            }
        }
    }
}

// MARK: - 快速移动/复制弹窗视图
struct SUIQuickMoveCopyModalView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("快速移动/复制")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.primary)
                
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            
            // 内容区域
            ScrollView {
                VStack(spacing: 12) {
                    Text("这里将显示快速移动/复制的具体内容")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
            }
        }
    }
}

// MARK: - 自定义图标弹窗视图
struct SUICustomIconsModalView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("自定义图标")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.primary)
                
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            
            // 内容区域
            ScrollView {
                VStack(spacing: 12) {
                    Text("这里将显示自定义图标的具体内容")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
            }
        }
    }
}

// MARK: - 环境操作菜单视图（使用通用容器）
struct SUIEnvironmentMenuView: View {
    let onBackTap: () -> Void
    
    var body: some View {
        SUIMenuContainerView(onBackTap: onBackTap) {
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
                    .multilineTextAlignment(.leading)
                    .lineLimit(nil)
                    .padding(.horizontal, 0)
                    .padding(.top, 5)
                
                // 第一行：新建空白文件 和 重复文件清理
                HStack(spacing: 6) {
                    EnvironmentMenuItemView(title: "新建空白文件") {
                        NotificationCenter.default.post(name: .createBlankFileClicked, object: nil)
                    }
                    
                    EnvironmentMenuItemView(title: "重复文件清理") {
                        NotificationCenter.default.post(name: .duplicateFileCleanupClicked, object: nil)
                    }
                }
                .padding(.top, 16)
                
                // 第二行：启动/切换应用 和 执行脚本
                HStack(spacing: 6) {
                    EnvironmentMenuItemView(title: "启动/切换应用") {
                        NotificationCenter.default.post(name: .launchSwitchAppClicked, object: nil)
                    }
                    
                    EnvironmentMenuItemView(title: "执行脚本") {
                        NotificationCenter.default.post(name: .executeScriptClicked, object: nil)
                    }
                }
                .padding(.top, 6)
                
                // 第三行：访问文件夹/网页 和 录屏/截屏
                HStack(spacing: 6) {
                    EnvironmentMenuItemView(title: "访问文件夹/网页") {
                        NotificationCenter.default.post(name: .accessFolderWebClicked, object: nil)
                    }
                    
                    EnvironmentMenuItemView(title: "录屏/截屏") {
                        NotificationCenter.default.post(name: .screenRecordScreenshotClicked, object: nil)
                    }
                }
                .padding(.top, 6)
                
                Spacer()
            }
            .padding(.top, 24)
        }
    }
}

// MARK: - 环境菜单项视图
struct EnvironmentMenuItemView: View {
    let title: String
    let action: () -> Void
    
    @State private var isHovered = false
    
    var body: some View {
        Button(action: action) {
            ZStack(alignment: .bottomLeading) {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(nsColor: .quaternaryLabelColor).opacity(isHovered ? 0.15 : 0.08))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.hex("0AD265").opacity(isHovered ? 0.4 : 0), lineWidth: 1)
                    )
                    .frame(width: 106, height: 88)
                
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.leading)
                    .padding(.leading, 8)
                    .padding(.bottom, 8)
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
    let content: () -> AnyView
    
    var body: some View {
        // 内容区域
        VStack(alignment: .leading, spacing: 0) {
            // 顶部导航栏：返回按钮 + 三个图标按钮
            SUIMenuNavigationBar(onBackTap: onBackTap)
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
    
    var body: some View {
        HStack(spacing: 10) {
            // 返回按钮
            Circle()
                .fill(Color(nsColor: .quaternaryLabelColor).opacity(0.12))
                .frame(width: 46, height: 46)
                .overlay(
                    Image("back")
                        .resizable()
                        .frame(width: 32, height: 32)
                )
                .onTapGesture {
                    onBackTap()
                }
            
            // 三个图标按钮的导航栏
            HStack(spacing: 0) {
                // 编辑按钮
                Button(action: {
                    // 编辑功能
                }) {
                    Image("edit")
                        .resizable()
                        .frame(width: 20, height: 20)
                        .foregroundColor(.primary)
                }
                .buttonStyle(PlainButtonStyle())
                .frame(width: 54, height: 46)
                
                // 分隔线
                Rectangle()
                    .fill(Color(nsColor: .separatorColor))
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
                    .fill(Color(nsColor: .separatorColor))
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
                    .fill(Color(nsColor: .quaternaryLabelColor).opacity(0.12))
            )
            .frame(width: 162, height: 46)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Previews
#Preview("对象操作菜单") {
    SUIObjectMenuView(onBackTap: {})
}

#Preview("环境操作菜单") {
    SUIEnvironmentMenuView(onBackTap: {})
}

// MARK: - 环境菜单弹窗视图组件
struct SUICreateBlankFileModalView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("新建空白文件")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.primary)
                
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            
            ScrollView {
                VStack(spacing: 12) {
                    Text("这里将显示新建空白文件的具体内容")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
            }
        }
    }
}

struct SUIDuplicateFileCleanupModalView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("重复文件清理")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.primary)
                
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            
            ScrollView {
                VStack(spacing: 12) {
                    Text("这里将显示重复文件清理的具体内容")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
            }
        }
    }
}

struct SUILaunchSwitchAppModalView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("启动/切换应用")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.primary)
                
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            
            ScrollView {
                VStack(spacing: 12) {
                    Text("这里将显示启动/切换应用的具体内容")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
            }
        }
    }
}

struct SUIExecuteScriptModalView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("执行脚本")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.primary)
                
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            
            ScrollView {
                VStack(spacing: 12) {
                    Text("这里将显示执行脚本的具体内容")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
            }
        }
    }
}

struct SUIAccessFolderWebModalView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("访问文件夹/网页")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.primary)
                
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            
            ScrollView {
                VStack(spacing: 12) {
                    Text("这里将显示访问文件夹/网页的具体内容")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
            }
        }
    }
}

struct SUIScreenRecordScreenshotModalView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("录屏/截屏")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.primary)
                
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            
            ScrollView {
                VStack(spacing: 12) {
                    Text("这里将显示录屏/截屏的具体内容")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
            }
        }
    }
}

#Preview("通用菜单容器") {
    SUIMenuContainerView(onBackTap: {}) {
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
