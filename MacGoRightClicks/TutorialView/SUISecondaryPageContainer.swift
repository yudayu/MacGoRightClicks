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
    let threeStateToggleState: ThreeStateToggleState?
    let onThreeStateToggle: ((Bool) -> Void)?
    let content: Content
    
    init(title: String, description: String? = nil, icon: Image? = nil, toggleBinding: Binding<Bool>? = nil, threeStateToggleState: ThreeStateToggleState? = nil, onThreeStateToggle: ((Bool) -> Void)? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.description = description
        self.icon = icon
        self.toggleBinding = toggleBinding
        self.threeStateToggleState = threeStateToggleState
        self.onThreeStateToggle = onThreeStateToggle
        self.content = content()
    }
    
    var body: some View {
        ZStack {
            // 圆角矩形内容（支持统一不透明背景色）
            RoundedRectangle(cornerRadius: 20)
                .appFill()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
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
                            
                            if let threeStateToggleState = threeStateToggleState, let onThreeStateToggle = onThreeStateToggle {
                                // 三态Switch Toggle
                                ThreeStateSwitchToggle(
                                    state: threeStateToggleState,
                                    onToggle: onThreeStateToggle
                                )
                            } else if let toggleBinding = toggleBinding {
                                // 普通Switch Toggle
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
                                .padding(.top, 3)
                                .padding(.trailing, 80)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, -10)
                    
                }
                
                // 内容区域（由content自己维护滚动）
                content
                    .padding(.horizontal, 0)
                    .padding(.top, 9)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(alignment: .topTrailing) {
                // Icon positioned at top-right corner
                if let icon = icon {
                    icon
                        .frame(width: 96, height: 60)
                        .padding(.top, -22)
                        .padding(.trailing, 8)
                }
            }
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

// MARK: - 三态Switch Toggle
struct ThreeStateSwitchToggle: View {
    let state: ThreeStateToggleState
    let onToggle: (Bool) -> Void
    
    var body: some View {
        Button(action: {
            // 点击时的行为：
            // off -> on
            // mixed -> on  
            // on -> off
            let newState = (state == .on) ? false : true
            onToggle(newState)
        }) {
            // 直接使用自定义的Switch视图
            CustomSwitchView(state: state)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - 自定义Switch视图
struct CustomSwitchView: View {
    let state: ThreeStateToggleState
    
    var body: some View {
        HStack(spacing: 0) {
            // Switch背景
            RoundedRectangle(cornerRadius: 9)
                .fill(backgroundColor)
                .frame(width: 36, height: 18)
                .overlay(
                    // Switch滑块
                    Circle()
                        .fill(Color.white)
                        .frame(width: 14, height: 14)
                        .shadow(color: .black.opacity(0.2), radius: 1, x: 0, y: 0.5)
                        .offset(x: sliderOffset)
                        .animation(.easeInOut(duration: 0.2), value: state)
                )
                .overlay(
                    // 混合状态指示器
                    Group {
                        if state == .mixed {
                            RoundedRectangle(cornerRadius: 9)
                                .fill(Color.white.opacity(0.3))
                                .frame(width: 36, height: 18)
                        }
                    }
                )
        }
    }
    
    private var backgroundColor: Color {
        switch state {
        case .off:
            return Color.gray.opacity(0.3)
        case .mixed:
            return Color("AccentColor").opacity(0.4)
        case .on:
            return Color("AccentColor")
        }
    }
    
    private var sliderOffset: CGFloat {
        switch state {
        case .off:
            return -7
        case .mixed:
            return 0
        case .on:
            return 7
        }
    }
}

