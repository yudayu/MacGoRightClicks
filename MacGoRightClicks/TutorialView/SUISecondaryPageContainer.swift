//
//  SUISecondaryPageContainer.swift
//  MacGoRightClicks
//
//   Created by Yu Dayu on 2025/8/22.
//

import SwiftUI

// MARK: - 统一的二级页面容器
struct SUISecondaryPageContainer<Content: View>: View {
    let title: String
    let content: Content
    
    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }
    
    var body: some View {
        ZStack {
            // 圆角矩形内容
            RoundedRectangle(cornerRadius: 20)
                .fill(.clear)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.thickMaterial, in: RoundedRectangle(cornerRadius: 20))
                .ignoresSafeArea()
            
            // 内容区域
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text(title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.primary)
                    
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                
                // 可滚动内容区域
                ScrollView {
                    VStack(spacing: 12) {
                        content
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

// MARK: - Preview
#Preview("统一二级页面容器") {
    SUISecondaryPageContainer(title: "示例标题") {
        VStack(alignment: .leading, spacing: 12) {
            Text("这是一个示例内容")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            Text("用于展示统一的二级页面容器样式")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    .frame(width: 542, height: 604)
}

