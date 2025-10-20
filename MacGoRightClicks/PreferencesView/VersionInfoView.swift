//
//  VersionInfoView.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/2/13.
//

import SwiftUI

struct VersionInfoView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                Text("版本信息")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.primary)
                
                Spacer().frame(width: 74)
                Image("logo120")
                        .resizable()
                        .frame(width: 120, height: 120)
                        .offset(y: -8)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            VStack(alignment: .leading){
                HStack(spacing: 8) {
                    Text(Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "MacGo右键")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundColor(.primary)
                    
                    Text(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(.secondary)
                }
                Text("Copyright ©2025 MacGO.All rights reserved.")
                    .font(.system(size: 14))
                .foregroundColor(.secondary)
            }
            .padding(.top, -15)
            .padding(.leading, 164)
            .padding(.bottom, 16)
            Text("前往：MacGO 官网")
                .font(.system(size: 13))
                .foregroundColor(.primary)
                .padding(.leading, 164)
                .padding(.bottom, 8)
            
            HStack(spacing: 8) {
                Text("支持：")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                Spacer()
                Button("联系我们") {
                    if let url = URL(string: "http://www.macgo.cn/contact") {
                        NSWorkspace.shared.open(url).description
                    }
                }
                .buttonStyle(PlainButtonStyle())
                .font(.system(size: 13))
                .foregroundColor(.primary)
                .offset(x: -100)
                Spacer()
            }
            .padding(.leading, 16)
            .padding(.bottom, 8)
            
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("隐私：")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                Spacer()
                VStack(spacing: 8){
                    Button("隐私策略") {
                        if let url = URL(string: "http://www.macgo.cn/contact") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                    .buttonStyle(PlainButtonStyle())
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .offset(x: -100)
                    Button("服务条款") {
                        if let url = URL(string: "http://www.macgo.cn/contact") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                    .buttonStyle(PlainButtonStyle())
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .offset(x: -100)
                }
                Spacer()
            }
            .padding(.leading, 16)
            Spacer()
        }
        .frame(width: 510, height: 390)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color("InnerFrame"))
        )
    }
}

#Preview {
    VersionInfoView()
}
