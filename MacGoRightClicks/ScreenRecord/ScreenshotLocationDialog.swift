//
//  ScreenshotLocationDialog.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/10/3.
//

import SwiftUI
import AppKit

struct ScreenshotLocationDialog: View {
    @Binding var isPresented: Bool
    let onLocationSelected: (String) -> Void
    
    @State private var selectedPath: String = ""
    
    var body: some View {
        VStack(spacing: 20) {
            // 标题
            Text("添加截图存储位置")
                .font(.headline)
                .foregroundColor(.primary)
            
            // 路径选择区域
            HStack(spacing: 12) {
                // 路径显示框
                HStack {
                    Text(selectedPath.isEmpty ? "请选择截图存储位置" : selectedPath)
                        .font(.system(size: 14))
                        .foregroundColor(selectedPath.isEmpty ? .secondary : .primary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.secondary.opacity(0.1))
                )
                
                // 选择按钮
                Button("选择") {
                    selectFolder()
                }
                .buttonStyle(LocationSelectButtonStyle())
            }
            
            // 底部按钮
            HStack(spacing: 12) {
                Spacer()
                
                Button("取消") {
                    isPresented = false
                }
                .buttonStyle(CancelButtonStyle())
                
                Button("确定") {
                    if !selectedPath.isEmpty {
                        onLocationSelected(selectedPath)
                        isPresented = false
                    }
                }
                .buttonStyle(ConfirmButtonStyle())
                .disabled(selectedPath.isEmpty)
            }
        }
        .padding(24)
        .frame(width: 400)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.regularMaterial)
                .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
        )
    }
    
    // MARK: - 选择文件夹
    private func selectFolder() {
        let openPanel = NSOpenPanel()
        openPanel.title = "选择截图保存位置"
        openPanel.message = "请选择截图保存的文件夹"
        openPanel.canChooseFiles = false
        openPanel.canChooseDirectories = true
        openPanel.canCreateDirectories = true
        openPanel.allowsMultipleSelection = false
        
        // 设置默认位置为桌面
        if let desktopURL = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first {
            openPanel.directoryURL = desktopURL
        }
        
        openPanel.begin { response in
            if response == .OK, let url = openPanel.url {
                selectedPath = url.path
            }
        }
    }
}

// MARK: - 按钮样式
struct LocationSelectButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .medium))
            .foregroundColor(.primary)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.secondary.opacity(0.2))
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct CancelButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .medium))
            .foregroundColor(.primary)
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.secondary.opacity(0.2))
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct ConfirmButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .medium))
            .foregroundColor(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(configuration.isPressed ? Color.accentColor.opacity(0.8) : Color.accentColor)
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

#Preview {
    ScreenshotLocationDialog(isPresented: .constant(true)) { path in
        print("Selected path: \(path)")
    }
}
