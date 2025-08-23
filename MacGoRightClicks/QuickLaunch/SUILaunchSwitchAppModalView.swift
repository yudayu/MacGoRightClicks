//
//  SUILaunchSwitchAppModalView.swift
//  MacGoRightClicks
//
//   Created by Yu Dayu on 2025/8/22.
//

import SwiftUI

struct SUILaunchSwitchAppModalView: View {
    var body: some View {
        SUISecondaryPageContainer(title: "启动/切换应用") {
            Text("这里将显示启动/切换应用的具体内容")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview {
    SUILaunchSwitchAppModalView()
        .frame(width: 542, height: 604)
}
