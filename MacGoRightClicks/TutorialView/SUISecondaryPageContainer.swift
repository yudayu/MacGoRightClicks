//
//  SUISecondaryPageContainer.swift
//  MacGoRightClicks
//
//   Created by Yu Dayu on 2025/8/22.
//

import SwiftUI

// MARK: - Title Width Preference Key
struct TitleWidthPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

// MARK: - 统一的二级页面容器
struct SUISecondaryPageContainer<Content: View>: View {
    let title: String
    let description: String?
    let icon: Image?
    let toggleBinding: Binding<Bool>?
    let content: Content
    
    init(title: String, description: String? = nil, icon: Image? = nil, toggleBinding: Binding<Bool>? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.description = description
        self.icon = icon
        self.toggleBinding = toggleBinding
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
                // Header area with icon overlay
                ZStack(alignment: .topTrailing) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .center, spacing: 11) {
                            Text(title)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.primary)
                                .background(
                                    GeometryReader { geometry in
                                        Color.clear
                                            .preference(key: TitleWidthPreferenceKey.self, value: geometry.size.width)
                                    }
                                )
                            
                            if let toggleBinding = toggleBinding {
                                Toggle("", isOn: toggleBinding)
                                    .toggleStyle(SwitchToggleStyle())
                                    .labelsHidden()
                            }
                            
                            Spacer()
                        }
                        
                        if let description = description {
                            Text(description)
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.leading)
                                .lineLimit(nil)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, -12)
                    
                    // Icon positioned at top-right corner
                    if let icon = icon {
                        icon
                            .foregroundColor(.primary)
                            .padding(.top, -12)
                            .padding(.trailing, 16)
                    }
                }
                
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
    SUISecondaryPageContainer(
        title: "示例标题", 
        description: "这是一个可选的说明文字，用于描述页面的功能或用途",
        icon: Image(systemName: "gear"),
        toggleBinding: .constant(true)
    ) {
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

