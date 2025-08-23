//
//  SUIAccessFolderWebModalView.swift
//  MacGoRightClicks
//
//   Created by Yu Dayu on 2025/8/22.
//

import SwiftUI

struct SUIAccessFolderWebModalView: View {
    var body: some View {
        SUISecondaryPageContainer(title: "访问文件夹/网页") {
            Text("这里将显示访问文件夹/网页的具体内容")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview {
    SUIAccessFolderWebModalView()
        .frame(width: 542, height: 604)
}
