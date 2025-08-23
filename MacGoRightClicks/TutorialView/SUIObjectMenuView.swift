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
                Text("对象操作菜单内容")
                    .foregroundColor(.secondary)
                Spacer()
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
                Text("环境操作菜单内容")
                    .foregroundColor(.secondary)
                Spacer()
            }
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
