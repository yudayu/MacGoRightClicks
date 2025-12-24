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
        VStack(spacing: 0) {
            // 标题
            Text("添加截图存储位置")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.primary)

            Divider().padding(.top, 12)
            
            // 路径选择区域
            HStack {
                // 路径显示框
                HStack {
                    Text(selectedPath.isEmpty ? "请选择截图存储位置" : selectedPath)
                        .font(.system(size: 13))
                        .foregroundColor(selectedPath.isEmpty ? .secondary : .primary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .padding(.leading, 12)
                    
                    Spacer()
                    
                    // 选择按钮
                    Button("选择") {
                        selectFolder()
                    }
                    .buttonStyle(LocationSelectButtonStyle())
                    .padding(.trailing, 12)
                }
                .frame(height: 42)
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
                    if !selectedPath.isEmpty {
                        onLocationSelected(selectedPath)
                        isPresented = false
                    }
                }
                .buttonStyle(ConfirmButtonStyle())
                .disabled(selectedPath.isEmpty)
            }
        }
        .padding(16)
        .frame(width: 350, height: 202)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .appFill()
                .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
        )
    }
    
    // MARK: - 选择文件夹
    private func selectFolder() {
        let openPanel = NSOpenPanel()
        openPanel.title = "选择截图保存位置"
        openPanel.message = NSLocalizedString("请选择截图保存的文件夹", comment: "")
        openPanel.canChooseFiles = false
        openPanel.canChooseDirectories = true
        openPanel.canCreateDirectories = true
        openPanel.allowsMultipleSelection = false
        
        // 设置默认位置为桌面
        if let desktopURL = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first {
            openPanel.directoryURL = desktopURL
        }
        
        // 使用扩展方法自动保存访问书签
        openPanel.beginWithAutoBookmarkSingle { url in
            if let url = url {
                selectedPath = url.path
            }
        }
    }
}

// MARK: - 按钮样式
struct LocationSelectButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .medium))
            .foregroundColor(.primary)
            .padding(.horizontal, 16)
            .frame(height: 24)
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
            .font(.system(size: 13))
            .foregroundColor(.primary)
            .padding(.horizontal, 20)
            .frame(height: 30)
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
            .font(.system(size: 13))
            .foregroundColor(.white)
            .padding(.horizontal, 20)
            .frame(height: 30)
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
