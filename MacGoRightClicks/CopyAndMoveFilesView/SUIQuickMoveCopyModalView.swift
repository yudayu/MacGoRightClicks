//
//  SUIQuickMoveCopyModalView.swift
//  MacGoRightClicks
//
//  Created by Assistant on 2024.
//

import SwiftUI

struct SUIQuickMoveCopyModalView: View {
    var body: some View {
        SUISecondaryPageContainer(title: "快速移动/复制") {
            Text("这里将显示快速移动/复制的具体内容")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview {
    SUIQuickMoveCopyModalView()
        .frame(width: 542, height: 604)
}
