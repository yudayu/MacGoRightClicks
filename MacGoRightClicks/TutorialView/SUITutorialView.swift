//
//  SUITutorialView.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/8/22.
//

import SwiftUI

// 使用教程页面
struct SUITutorialView: View {
    @State private var douyinHovered = false
    @State private var bilibiliHovered = false
    
    var body: some View {
        ZStack {
            // 圆角矩形内容
            RoundedRectangle(cornerRadius: 20)
                .appFill()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea()
            
            VStack(){
                HStack(alignment: .top, spacing: 16) {
                    SupportView()
                    TutorialView()
                }
                .padding(.horizontal, 16)
                .padding(.top, -10)
                
                // 二维码区域
                HStack(spacing: 18) {
                    // 抖音二维码
                    VStack() {
                        Image("WeChat") // 请确保有对应的图片资源
                            .resizable()
                            .frame(width: 108, height: 108)
                            .cornerRadius(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color("InnerBorder"), lineWidth: 1)
                            )
                        
                        Text("抖音官方号")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.primary)
                    }
                    .scaleEffect(douyinHovered ? 1.05 : 1.0)
                    .animation(.easeInOut(duration: 0.15), value: douyinHovered)
                    .onHover { hovering in
                        douyinHovered = hovering
                    }
                    
                    // BiliBili二维码
                    VStack() {
                        Image("WeChat") // 请确保有对应的图片资源
                            .resizable()
                            .frame(width: 108, height: 108)
                            .cornerRadius(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color("InnerBorder"), lineWidth: 1)
                            )
                        
                        Text("BiliBili官方账号")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.primary)
                    }
                    .scaleEffect(bilibiliHovered ? 1.05 : 1.0)
                    .animation(.easeInOut(duration: 0.15), value: bilibiliHovered)
                    .onHover { hovering in
                        bilibiliHovered = hovering
                    }
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.top, 18)
                
                Spacer()
                
            }
            
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// 技术支持视图组件
struct SupportView: View {
    @State private var isHovered = false
    
    var body: some View {
        ZStack {
            Image("support_img")
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                    
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("技术支持")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.black)
                    Spacer()
                }
                .padding(.top, 16)
                .padding(.horizontal, 16)
                
                Spacer()
            }
        }
        .frame(width: 247, height: 230)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .appFill()
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.hex("0AD265").opacity(isHovered ? 0.6 : 0.3), lineWidth: isHovered ? 1.5 : 1.0)
        )
        .cornerRadius(16)
        .scaleEffect(isHovered ? 1.02 : 1.0)
        .animation(.easeInOut(duration: 0.2), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
        .onTapGesture {
            // 打开技术支持链接
            if let url = URL(string: "https://macgopro.com/help") {
                NSWorkspace.shared.open(url)
            }
        }
    }
}

// 教程视图组件
struct TutorialView: View {
    @State private var isHovered = false
    
    var body: some View {
        ZStack {
            Spacer()
            Image("tutorial_img")
                .resizable()
                .aspectRatio(contentMode: .fit)
            
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("教程")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.black)
                    Spacer()
                }
                .padding(.top, 16)
                .padding(.horizontal, 16)
                
                Spacer()
            }
        }
        .frame(width: 247, height: 230)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .appFill()
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.hex("0AD265").opacity(isHovered ? 0.6 : 0.3), lineWidth: isHovered ? 1.5 : 1.0)
        )
        .cornerRadius(16)
        .scaleEffect(isHovered ? 1.02 : 1.0)
        .animation(.easeInOut(duration: 0.2), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
        .onTapGesture {
            // 打开技术支持链接
            if let url = URL(string: "https://www.macgopro.com/tutorial") {
                NSWorkspace.shared.open(url)
            }
        }
    }
}

// 教程章节组件
struct TutorialSection: View {
    let title: String
    let icon: String
    let description: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.green)
                .font(.title3)
                .frame(width: 24)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Text(description)
                    .font(.body)
                    .foregroundColor(.secondary)
                    .lineLimit(nil)
            }
        }
        .padding(.vertical, 8)
    }
}

#Preview {
    SUITutorialView()
}
