//
//  SUIDuplicateFileCleanupModalView.swift
//  MacGoRightClicks
//
//   Created by Yu Dayu on 2025/8/22.
//

import SwiftUI

struct SUIDuplicateFileCleanupModalView: View {
    var body: some View {
        SUISecondaryPageContainer(title: "重复文件清理") {
            Text("这里将显示重复文件清理的具体内容")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview {
    SUIDuplicateFileCleanupModalView()
        .frame(width: 542, height: 604)
}
