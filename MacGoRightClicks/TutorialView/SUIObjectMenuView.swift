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
            
            // 内容区域 - 暂时为空，等待后续添加元素
            VStack(alignment: .leading, spacing: 0) {
                // 这里将添加对象操作菜单的具体内容
            }
            .padding(.leading, 10)
            
            // 返回按钮
            Circle()
                .fill(Color(nsColor: .quaternaryLabelColor).opacity(0.12))
                .frame(width: 46, height: 46)
                .overlay(
                    Image("back")
                        .resizable()
                        .frame(width: 32, height: 32)
                )
                .position(x: 33, y: 38 + 23)
                .onTapGesture {
                    onBackTap()
                }
        }
        .frame(width: 238, height: 604)
    }
}

#Preview {
    SUIObjectMenuView(onBackTap: {})
}
