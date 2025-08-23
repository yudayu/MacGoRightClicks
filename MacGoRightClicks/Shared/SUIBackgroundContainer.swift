//
//  SUIBackgroundContainer.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/8/22.
//

import SwiftUI
import AppKit

/// 统一的背景容器组件
/// 提供一致的背景、透明度、毛玻璃效果和圆角
struct SUIBackgroundContainer<Content: View>: View {
    let content: Content
    
    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            // 统一的背景设置
            RoundedRectangle(cornerRadius: 20)
                .fill(.clear)
                .frame(width: 238, height: 604)
                .background(.thickMaterial, in: RoundedRectangle(cornerRadius: 20))
                .ignoresSafeArea()
            
            // 内容区域
            content
        }
        .frame(width: 238, height: 604)
    }
}

#Preview {
    SUIBackgroundContainer {
        VStack {
            Text("示例内容")
                .font(.title)
                .padding()
            Spacer()
        }
    }
}
