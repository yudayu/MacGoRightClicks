//
//  AddWebDialog.swift
//  MacGoRightClicks
//
//  Created by Assistant on 2025/1/15.
//

import SwiftUI
import AppKit

struct AddWebDialog: View {
    @Binding var isPresented: Bool
    let onWebAdded: (String, String) -> Void
    
    @State private var urlText: String = ""
    @State private var nameText: String = ""
    
    var body: some View {
        VStack(spacing: 0) {
            // 标题
            Text("添加网页")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.primary)
            
            Divider().padding(.top, 12)
            
            // 输入区域
            VStack(spacing: 16) {
                // URL 输入框
                TextField("请输入链接", text: $urlText)
                    .font(.system(size: 13))
                    .foregroundColor(.primary)
                    .padding(.horizontal, 12)
                    .frame(height: 42)
                    .textFieldStyle(PlainTextFieldStyle())
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.secondary.opacity(0.1))
                    )
                
                // 名称输入框
                TextField("请输入名称", text: $nameText)
                    .font(.system(size: 13))
                    .foregroundColor(.primary)
                    .padding(.horizontal, 12)
                    .frame(height: 42)
                    .textFieldStyle(PlainTextFieldStyle())
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.secondary.opacity(0.1))
                    )
            }
            .padding(.top, 24)
            
            Spacer()
            
            // 底部按钮
            HStack(spacing: 8) {
                Spacer()
                
                Button("取消") {
                    isPresented = false
                }
                .buttonStyle(CancelButtonStyle())
                
                Button("确定") {
                    if !urlText.isEmpty && !nameText.isEmpty {
                        onWebAdded(urlText, nameText)
                        isPresented = false
                    }
                }
                .buttonStyle(ConfirmButtonStyle())
                .disabled(urlText.isEmpty || nameText.isEmpty)
            }
        }
        .padding(16)
        .frame(width: 350, height: 260)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.regularMaterial)
                .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
        )
    }
}

#Preview {
    AddWebDialog(isPresented: .constant(true)) { url, name in
        print("Selected url: \(url), name: \(name)")
    }
}

