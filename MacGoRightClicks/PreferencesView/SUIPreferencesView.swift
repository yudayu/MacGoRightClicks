//
//  SUIPreferencesView.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/8/22.
//

import SwiftUI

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
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
                }
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
    
}

#Preview {
    SUIPreferencesView()
}

