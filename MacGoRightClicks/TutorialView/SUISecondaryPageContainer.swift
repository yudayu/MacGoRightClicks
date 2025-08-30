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
    let threeStateToggleState: ThreeStateSwitchToggleStyle.State?
    let onThreeStateToggle: ((Bool) -> Void)?
    let content: Content
    
    init(title: String, description: String? = nil, icon: Image? = nil, toggleBinding: Binding<Bool>? = nil, threeStateToggleState: ThreeStateSwitchToggleStyle.State? = nil, onThreeStateToggle: ((Bool) -> Void)? = nil, @ViewBuilder content: () -> Content) {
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
                
                // 内容区域（由content自己维护滚动）
                content
                    .padding(.horizontal, 0)
                    .padding(.top, 0)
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

// MARK: - 三态Switch Toggle
struct ThreeStateSwitchToggle: View {
    let state: ThreeStateSwitchToggleStyle.State
    let onToggle: (Bool) -> Void
    
    var body: some View {
        Button(action: {
            // 点击时的行为：
            // unchecked -> checked
            // mixed -> checked  
            // checked -> unchecked
            let newState = (state == .checked) ? false : true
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
    let state: ThreeStateSwitchToggleStyle.State
    
    var body: some View {
        HStack(spacing: 0) {
            // Switch背景
            RoundedRectangle(cornerRadius: 7.5)
                .fill(backgroundColor)
                .frame(width: 30, height: 15)
                .overlay(
                    // Switch滑块
                    Circle()
                        .fill(Color.white)
                        .frame(width: 11, height: 11)
                        .shadow(color: .black.opacity(0.2), radius: 1, x: 0, y: 0.5)
                        .offset(x: sliderOffset)
                        .animation(.easeInOut(duration: 0.2), value: state)
                )
                .overlay(
                    // 混合状态指示器
                    Group {
                        if state == .mixed {
                            RoundedRectangle(cornerRadius: 5.5)
                                .fill(Color.white.opacity(0.3))
                                .frame(width: 26, height: 11)
                        }
                    }
                )
        }
    }
    
    private var backgroundColor: Color {
        switch state {
        case .unchecked:
            return Color.gray.opacity(0.3)
        case .mixed:
            return Color("AccentColor").opacity(0.4)
        case .checked:
            return Color("AccentColor")
        }
    }
    
    private var sliderOffset: CGFloat {
        switch state {
        case .unchecked:
            return -7
        case .mixed:
            return 0
        case .checked:
            return 7
        }
    }
}

// MARK: - 三态Switch状态枚举
enum ThreeStateSwitchToggleStyle {
    enum State {
        case unchecked
        case mixed
        case checked
    }
}

