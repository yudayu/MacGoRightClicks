//
//  DeleteConfirmationDialog.swift
//  MacGoRightClicks
//
//  Created by Assistant on 2024.
//

import SwiftUI

struct DeleteConfirmationDialog: View {
    let title: String
    let onCancel: () -> Void
    let onConfirm: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            // 标题区域
            Text(title)
                .font(.system(size: 17))
                .foregroundColor(.primary)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.vertical, 20)
            
            // 水平分隔线
            Rectangle()
                .fill(Color.primary.opacity(0.1))
                .frame(height: 1)
            
            // 按钮区域
            HStack(spacing: 0) {
                // 取消按钮
                Button(action: onCancel) {
                    Text("取消")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .buttonStyle(.plain)
                
                // 垂直分隔线
                Rectangle()
                    .fill(Color.primary.opacity(0.1))
                    .frame(width: 1)
                
                // 确认按钮
                Button(action: onConfirm) {
                    Text("确定")
                        .font(.system(size: 14))
                        .foregroundColor(Color("AccentColor"))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .buttonStyle(.plain)
            }
            .frame(height: 44)
        }
        .frame(width: 270, height: 112)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.regularMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.primary.opacity(0.1), lineWidth: 1)
        )
    }
}

#Preview {
    ZStack {
        Color.black.opacity(0.3)
            .ignoresSafeArea()
        
        DeleteConfirmationDialog(
            title: "删除脚本?",
            onCancel: { print("取消") },
            onConfirm: { print("确定") }
        )
    }
}
