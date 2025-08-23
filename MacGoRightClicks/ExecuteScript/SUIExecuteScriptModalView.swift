//
//  SUIExecuteScriptModalView.swift
//  MacGoRightClicks
//
//   Created by Yu Dayu on 2025/8/22.
//

import SwiftUI

struct SUIExecuteScriptModalView: View {
    var body: some View {
        SUISecondaryPageContainer(title: "执行脚本") {
            Text("这里将显示执行脚本的具体内容")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview {
    SUIExecuteScriptModalView()
        .frame(width: 542, height: 604)
}
