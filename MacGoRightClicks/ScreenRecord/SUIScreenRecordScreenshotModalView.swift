//
//  SUIScreenRecordScreenshotModalView.swift
//  MacGoRightClicks
//
//   Created by Yu Dayu on 2025/8/22.
//

import SwiftUI

struct SUIScreenRecordScreenshotModalView: View {
    var body: some View {
        SUISecondaryPageContainer(title: "录屏/截屏") {
            Text("这里将显示录屏/截屏的具体内容")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview {
    SUIScreenRecordScreenshotModalView()
        .frame(width: 542, height: 604)
}
