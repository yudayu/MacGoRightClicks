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
            // 圆角矩形内容区域
            RoundedRectangle(cornerRadius: 20)
                .fill(.clear)
                .frame(width: 238, height: 604)
                .background(.thickMaterial, in: RoundedRectangle(cornerRadius: 20))
                .ignoresSafeArea()
            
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
                ObjectMenuCardView()
                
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

struct ObjectMenuCardView: View {
    @State private var isHovered = false
    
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
            // 发送通知触发对象操作菜单页面显示/隐藏
            NotificationCenter.default.post(name: .rightClickSettingClicked, object: nil)
        }
    }
}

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


