//
//  SUICreateBlankFileModalView.swift
//  MacGoRightClicks
//
//   Created by Yu Dayu on 2025/8/22.
//

import SwiftUI

struct SUICreateBlankFileModalView: View {
    var body: some View {
        SUISecondaryPageContainer(title: "新建空白文件") {
            Text("这里将显示新建空白文件的具体内容")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview {
    SUICreateBlankFileModalView()
        .frame(width: 542, height: 604)
}
