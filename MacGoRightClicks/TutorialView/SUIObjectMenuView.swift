//
//  SUIObjectMenuView.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/8/22.
//

import SwiftUI
import AppKit

struct SUIObjectMenuView: View {
    let onBackTap: () -> Void
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            // 圆角矩形内容区域
            RoundedRectangle(cornerRadius: 20)
                .fill(.clear)
                .frame(width: 238, height: 604)
                .background(.thickMaterial, in: RoundedRectangle(cornerRadius: 20))
                .ignoresSafeArea()
            
                        // 内容区域
            VStack(alignment: .leading, spacing: 0) {
                // 顶部导航栏 - 返回按钮和三个图标按钮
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
                            // 设置功能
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
                            // 教程功能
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
                    
                    Spacer()
                }
                .padding(.top, 38)
                
                // 这里将添加对象操作菜单的其他内容
            }
            .padding(.leading, 10)
            .padding(.trailing, 10)
        }
        .frame(width: 238, height: 604)
    }
}

#Preview {
    SUIObjectMenuView(onBackTap: {})
}
