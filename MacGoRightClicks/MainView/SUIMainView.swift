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
        ZStack(alignment: .topLeading) {
            // 圆角矩形内容区域 - 只在主视图时显示背景
            if currentView == .main {
                RoundedRectangle(cornerRadius: 20)
                    .fill(.clear)
                    .frame(width: 238, height: 604)
                    .background(.thickMaterial, in: RoundedRectangle(cornerRadius: 20))
                    .ignoresSafeArea()
            }
            
            // 视图内容 - 使用 ZStack 实现同时动画
            ZStack {
                // 主视图 - 只在 main 状态时显示
                if currentView == .main {
                    MainContentView(appDisplayName: appDisplayName, onObjectMenuTap: {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8, blendDuration: 0)) {
                            currentView = .objectMenu
                        }
                    })
                    .transition(.asymmetric(
                        insertion: .move(edge: .leading).combined(with: .opacity),
                        removal: .move(edge: .leading).combined(with: .opacity)
                    ))
                }
                
                // 对象操作菜单视图 - 只在 objectMenu 状态时显示
                if currentView == .objectMenu {
                    SUIObjectMenuView(onBackTap: {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8, blendDuration: 0)) {
                            currentView = .main
                        }
                    })
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .move(edge: .trailing).combined(with: .opacity)
                    ))
                }
            }
        }
        .frame(width: 238, height: 604)
    }
}

// Components

struct EnvironmentMenuCardView: View {
    @State private var isHovered = false
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(nsColor: .quaternaryLabelColor).opacity(isHovered ? 0.2 : 0.12))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.hex("0AD265").opacity(isHovered ? 0.8 : 0), lineWidth: 2)
                )
            Text("环境操作菜单")
                .font(
                    Font.system(size: 16)
                        .weight(.semibold)
                )
                .foregroundColor(.primary)
                .padding(.top, 10)
                .padding(.leading, 12)
        }
        .frame(width: 218, height: 200)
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
            // 发送通知触发环境操作菜单页面显示/隐藏
            NotificationCenter.default.post(name: .rightClickSettingClicked, object: nil)
        }
    }
}

// 原来的 ObjectMenuCardView 已被新的版本替换

struct PreferenceCardView: View {
    @State private var isHovered = false
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.hex("0AD265").opacity(isHovered ? 0.6 : 0.3), lineWidth: isHovered ? 1.0 : 0.5)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(nsColor: .quaternaryLabelColor).opacity(isHovered ? 0.08 : 0))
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
                .stroke(Color.hex("0AD265").opacity(isHovered ? 0.6 : 0.3), lineWidth: isHovered ? 1.0 : 0.5)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(nsColor: .quaternaryLabelColor).opacity(isHovered ? 0.08 : 0))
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
                .stroke(Color.hex("0AD265").opacity(isHovered ? 0.6 : 0.3), lineWidth: isHovered ? 1.0 : 0.5)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(nsColor: .quaternaryLabelColor).opacity(isHovered ? 0.08 : 0))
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
                .stroke(Color.hex("0AD265").opacity(isHovered ? 0.6 : 0.3), lineWidth: isHovered ? 1.0 : 0.5)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(nsColor: .quaternaryLabelColor).opacity(isHovered ? 0.08 : 0))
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
}

// MARK: - 主内容视图
struct MainContentView: View {
    let appDisplayName: String
    let onObjectMenuTap: () -> Void
    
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
            
            EnvironmentMenuCardView()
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
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(nsColor: .quaternaryLabelColor).opacity(isHovered ? 0.2 : 0.12))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.hex("0AD265").opacity(isHovered ? 0.8 : 0), lineWidth: 2)
                )
            Text("对象操作菜单")
                .foregroundColor(.primary)
                .padding(.top, 10)
                .padding(.leading, 12)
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


