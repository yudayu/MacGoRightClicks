//
//  VersionInfoView.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/2/13.
//

import SwiftUI

struct VersionInfoView: View {
    var body: some View {
        VStack(spacing: 16) {
            // 标题
            Text("版本信息")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            // 应用图标和名称
            HStack(spacing: 16) {
                Image("logo120")
                    .resizable()
                    .frame(width: 80, height: 80)
                
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? NSLocalizedString("MacGo右键", comment: "App Display Name"))
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundColor(.primary)
                        
                        Text(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.secondary)
                    }
                    
                    Text("Copyright ©2025 MacGO.All rights reserved.")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            
            // 链接和按钮
            VStack(spacing: 12) {
                HStack(spacing: 16) {
                    Button(NSLocalizedString("关于我们", comment: "About Us button text")) {
                        if let url = URL(string: "https://www.macgopro.com/") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                    .buttonStyle(PlainButtonStyle())
                    .font(.system(size: 13))
                    .foregroundColor(.primary)
                    
                    Button("联系我们") {
                        if let url = URL(string: "https://www.macgopro.com/userSuport") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                    .buttonStyle(PlainButtonStyle())
                    .font(.system(size: 13))
                    .foregroundColor(.primary)
                }
                .frame(maxWidth: .infinity)
                
                HStack(spacing: 16) {
                    Button("隐私政策") {
                        if let url = URL(string: "https://www.macgopro.com/protocol?key=privacy_policy") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                    .buttonStyle(PlainButtonStyle())
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    
                    Button("服务条款") {
                        if let url = URL(string: "https://www.macgopro.com/protocol?key=license_agreement") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                    .buttonStyle(PlainButtonStyle())
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
            
            Spacer()
        }
        .padding(16)
        .frame(width: 510, height: 214)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color("InnerFrame"))
        )
    }
}

#Preview {
    VersionInfoView()
}
