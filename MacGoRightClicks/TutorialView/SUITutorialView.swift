//
//  SUITutorialView.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/8/22.
//

import SwiftUI

// 使用教程页面
struct SUITutorialView: View {
    var body: some View {
        ZStack {
            // 圆角矩形内容
            RoundedRectangle(cornerRadius: 20)
                .appFill()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea()
            
            VStack(spacing: 18) {
                HStack(alignment: .top, spacing: 16) {
                    SupportView()
                    TutorialView()
                }
                .padding(.horizontal, 16)
                .padding(.top, -10)
                
                // 二维码区域 - 分为两部分
                HStack(alignment: .top, spacing: 18) {
                    // 左侧：官方技术支持QQ群
                    QQGroupSection()
                    
                    // 右侧：MacGO媒体
                    MediaSection()
                    
                    Spacer()
                }
                .padding(.horizontal, 16)
                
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
                HStack(spacing: 4) {
                    Text("技术支持")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.black)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.black.opacity(0.6))
                        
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
            Image("tutorial_img")
                .resizable()
                .aspectRatio(contentMode: .fit)
            
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 4) {
                    Text("教程")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.black)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.black.opacity(0.6))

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
            // 打开教程链接
            if let url = URL(string: "https://www.macgopro.com/tutorial") {
                NSWorkspace.shared.open(url)
            }
        }
    }
}

// QQ群二维码区域组件
struct QQGroupSection: View {
    @State private var group1Hovered = false
    @State private var group2Hovered = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(NSLocalizedString("官方技术支持QQ群", comment: "Official technical support QQ groups"))
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.primary)
            
            HStack(spacing: 12) {
                // QQ群1
                QRCodeCard(
                    imageName: "QQGroup1", // 需要替换为实际的QQ群1二维码图片名
                    title: NSLocalizedString("MacGO用户1群", comment: "MacGO User Group 1"),
                    isHovered: $group1Hovered
                )
                
                // QQ群2
                QRCodeCard(
                    imageName: "QQGroup2", // 需要替换为实际的QQ群2二维码图片名
                    title: NSLocalizedString("MacGO用户2群", comment: "MacGO User Group 2"),
                    isHovered: $group2Hovered
                )
            }
        }
    }
}

// MacGO媒体二维码区域组件
struct MediaSection: View {
    @State private var douyinHovered = false
    @State private var bilibiliHovered = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(NSLocalizedString("MacGO媒体", comment: "MacGO Media"))
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.primary)
            
            HStack(spacing: 12) {
                // 抖音二维码
                QRCodeCard(
                    imageName: "DouyinQR", // 需要替换为实际的抖音二维码图片名
                    title: NSLocalizedString("抖音官方号", comment: "Douyin Official Account"),
                    isHovered: $douyinHovered
                )
                
                // Bilibili二维码
                QRCodeCard(
                    imageName: "BilibiliQR", // 需要替换为实际的Bilibili二维码图片名
                    title: NSLocalizedString("Bilibili官方账号", comment: "Bilibili Official Account"),
                    isHovered: $bilibiliHovered
                )
            }
        }
    }
}

// 二维码卡片组件
struct QRCodeCard: View {
    let imageName: String
    let title: String
    @Binding var isHovered: Bool
    
    var body: some View {
        VStack(spacing: 8) {
            Image(imageName)
                .resizable()
                .frame(width: 108, height: 108)
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color("InnerBorder"), lineWidth: 1)
                )
            
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.primary)
                .lineLimit(1)
        }
        .scaleEffect(isHovered ? 1.05 : 1.0)
        .animation(.easeInOut(duration: 0.15), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

#Preview {
    SUITutorialView()
}
