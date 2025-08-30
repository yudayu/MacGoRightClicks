//
//  SUIMoreAppsView.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/8/22.
//

import SwiftUI
import AppKit

// 更多应用页面
struct SUIMoreAppsView: View {
    @State private var appsInfo: [LinkAppInfo] = []
    @State private var isLoading = true
    
    var body: some View {
        ZStack {
            // 圆角矩形内容
            RoundedRectangle(cornerRadius: 20)
                .fill(.clear)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.thickMaterial, in: RoundedRectangle(cornerRadius: 20))
                .ignoresSafeArea()
            
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("更多推荐Apps")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.primary)
                    
                    Spacer()
                }
                .padding(.top, -12)
                .padding(.horizontal, 16)
                
                
                // 应用列表区域
                if isLoading {
                    VStack {
                        Spacer()
                        ProgressView()
                            .scaleEffect(0.8)
                        Spacer()
                    }
                } else if appsInfo.isEmpty {
                    VStack {
                        Spacer()
                        Text("暂无应用推荐")
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                } else {
                    ScrollView {
                        VStack(spacing: 12) {
                            ForEach(Array(appsInfo.enumerated()), id: \.offset) { index, appInfo in
                                AppCardView(appInfo: appInfo)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 16)
                        .padding(.bottom, 8)
                    }
                }
                
                Spacer()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            loadApps()
        }
    }
    
    private func loadApps() {
        isLoading = true
        NetworkService.shared.fetchLinkList(forceRefresh: true) { result in
            DispatchQueue.main.async {
                isLoading = false
                switch result {
                case .success(let apps):
                    self.appsInfo = apps
                case .failure(let error):
                    print("获取外链应用失败: \(error)")
                    self.appsInfo = []
                }
            }
        }
    }
}

// MARK: - 应用卡片视图
struct AppCardView: View {
    let appInfo: LinkAppInfo
    @State private var appIcon: NSImage?
    @State private var isHovered = false
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // 左侧应用图标
            ZStack {
                if let icon = appIcon {
                    Image(nsImage: icon)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 48, height: 48)
                        .cornerRadius(16)
                } else {
                    // 占位图标
                    RoundedRectangle(cornerRadius: 24)
                        .fill(Color.blue)
                        .frame(width: 48, height: 48)
                        .overlay(
                            Text(getAppNameInitial())
                                .font(.system(size: 18, weight: .medium))
                                .foregroundColor(.white)
                        )
                }
            }
            .frame(width: 48, height: 48)
            .offset(y: -7)
            
            // 右侧应用信息
            VStack(alignment: .leading, spacing: 4) {
                // 应用标题
                Text(getAppName())
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                // 应用描述
                Text(getAppDescription())
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .lineLimit(nil)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .offset(y: -7)
            //.padding(.top, 8)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(height: 94)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.regularMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(isHovered ? Color("InnerFrame") : Color.clear)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color("InnerBorder"), lineWidth: 1.0)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(isHovered ? Color.blue.opacity(0.16) : Color.clear, lineWidth: 1.0)
                )
        )
        .scaleEffect(isHovered ? 1.02 : 1.0)
        .animation(.easeInOut(duration: 0.15), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
        .onTapGesture {
            openAppStore()
        }
        .onAppear {
            loadAppIcon()
        }
    }
    
    private func getAppName() -> String {
        let langCode = getCurrentLanguageCode()
        if let nameLan = appInfo.appNameLan, let name = nameLan[langCode] {
            return name
        }
        return appInfo.appName
    }
    
    private func getAppDescription() -> String {
        let langCode = getCurrentLanguageCode()
        if let titleLan = appInfo.titleLan, let description = titleLan[langCode] {
            return description
        }
        return appInfo.title
    }
    
    private func getAppNameInitial() -> String {
        let name = getAppName()
        return String(name.prefix(1)).lowercased()
    }
    
    private func getCurrentLanguageCode() -> String {
        let langMap: [String: String] = [
            "zh": "zh",
            "en": "en",
            "ko": "kor", "kor": "kor",
            "fr": "fra", "fra": "fra",
            "th": "th",
            "ar": "ara", "ara": "ara",
            "pt": "pt",
            "de": "de",
            "el": "el",
            "nl": "nl",
            "bg": "bul", "bul": "bul",
            "et": "est", "est": "est",
            "fi": "fin", "fin": "fin",
            "cs": "cs",
            "sl": "slo", "slo": "slo",
            "sv": "swe", "swe": "swe",
            "zh-Hant": "cht", "zh_TW": "cht", "cht": "cht",
            "vi": "vie", "vie": "vie",
            "ja": "jp", "jp": "jp",
            "es": "spa", "spa": "spa",
            "ru": "ru",
            "it": "it",
            "pl": "pl",
            "da": "dan", "dan": "dan",
            "ro": "rom", "rom": "rom",
            "hu": "hu"
        ]
        
        let originalLangCode: String
        if let sharedDefaults = UserDefaults(suiteName: "group.32PM2B225A.MacGo.RightMenu"),
           let userLanguage = sharedDefaults.string(forKey: "selectedLanguage"), !userLanguage.isEmpty {
            originalLangCode = userLanguage
        } else if let preferred = Locale.preferredLanguages.first {
            originalLangCode = preferred.components(separatedBy: CharacterSet(charactersIn: "-_ ")).first ?? preferred
        } else {
            originalLangCode = "en"
        }
        
        let mainLang = originalLangCode.components(separatedBy: CharacterSet(charactersIn: "-_")).first ?? originalLangCode
        return langMap[originalLangCode] ?? langMap[mainLang] ?? "en"
    }
    
    private func loadAppIcon() {
        ImageCacheManager.shared.loadImage(from: appInfo.logo) { image in
            DispatchQueue.main.async {
                self.appIcon = image
            }
        }
    }
    
    private func openAppStore() {
        if let appStoreURL = appInfo.appstoreUrl, let url = URL(string: appStoreURL) {
            NSWorkspace.shared.open(url)
        } else if let appURL = URL(string: appInfo.appUrl) {
            NSWorkspace.shared.open(appURL)
        }
    }
}

#Preview {
    SUIMoreAppsView()
        .frame(width: 542, height: 604)
}
