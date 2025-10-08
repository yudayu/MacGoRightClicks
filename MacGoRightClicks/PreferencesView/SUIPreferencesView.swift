//
//  SUIPreferencesView.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/8/22.
//

import SwiftUI
import AppKit

// 检测滚动条显示模式的扩展
extension View {
    func dynamicTrailingPadding() -> some View {
        self.modifier(DynamicTrailingPaddingModifier())
    }
}

struct DynamicTrailingPaddingModifier: ViewModifier {
    @State private var isAlwaysShowScrollers = false
    @State private var scrollerWidth: CGFloat = 1
    
    func body(content: Content) -> some View {
        content
            .padding(.trailing, isAlwaysShowScrollers ? -1 : 16)
            .onAppear {
                checkScrollerStyle()
            }
    }
    
    private func checkScrollerStyle() {
        // 检查系统偏好设置中的滚动条显示模式
        // 通过 UserDefaults 检查系统设置
        let scrollerStyle = UserDefaults.standard.string(forKey: "AppleScrollerPagingBehavior")
        
        // 检查系统偏好设置中的滚动条显示设置
        let showScrollBars = UserDefaults.standard.string(forKey: "AppleShowScrollBars")
        
        // 如果系统设置为总是显示滚动条，则 isAlwaysShowScrollers 为 true
        // "Always" 表示总是显示，"WhenScrolling" 表示滚动时显示，"Automatic" 表示自动
        isAlwaysShowScrollers = (showScrollBars == "Always")
        
        // 也可以通过检查 NSScroller 的默认样式来判断
        DispatchQueue.main.async {
            // 如果无法从 UserDefaults 获取设置，则使用默认的 overlay 模式
            if showScrollBars == nil {
                self.isAlwaysShowScrollers = false
            }
        }
    }
}

struct SUIPreferencesView: View {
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
                    Text("偏好设置")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.primary)
                    
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                
                // 可滚动内容区域
                ScrollView {
                    VStack(spacing: 12) {
                        GeneralSettingsView()
                        CloudSettingsView()
                        VersionInfoView()
                    }
                    .padding(.leading, 16)
                    .dynamicTrailingPadding()
                    .padding(.top, 16)
                }
                // .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
    
}

#Preview {
    SUIPreferencesView()
}

