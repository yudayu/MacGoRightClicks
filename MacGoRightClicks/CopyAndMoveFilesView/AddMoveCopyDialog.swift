//
//  AddMoveCopyDialog.swift
//  MacGoRightClicks
//
//  Created by Assistant on 2025/1/15.
//

import SwiftUI
import AppKit

struct AddMoveCopyDialog: View {
    @Binding var isPresented: Bool
    let onFolderAdded: (String, String, Bool) -> Void
    
    @State private var selectedPath: String = ""
    @State private var folderName: String = ""
    @State private var autoSyncToQuickLaunch: Bool = true
    
    var body: some View {
        VStack(spacing: 0) {
            // 标题
            Text("添加文件夹")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.primary)
            
            Divider().padding(.top, 12)
            
            // 输入区域
            VStack(spacing: 16) {
                // 文件夹位置选择区域
                HStack {
                    // 路径显示框
                    HStack {
                        Text(selectedPath.isEmpty ? NSLocalizedString("请选择文件夹位置", comment: "") : selectedPath)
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
                
                // 文件夹名称输入框
                TextField("请输入名称", text: $folderName)
                    .font(.system(size: 13))
                    .foregroundColor(.primary)
                    .padding(.horizontal, 12)
                    .frame(height: 42)
                    .textFieldStyle(PlainTextFieldStyle())
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.secondary.opacity(0.1))
                    )
                
                // 自动同步选项
                HStack {
                    Toggle("自动同步到快速访问", isOn: $autoSyncToQuickLaunch)
                        .toggleStyle(.checkbox)
                        .font(.system(size: 13))
                        .foregroundColor(.primary)
                    
                    Spacer()
                }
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
                    if !selectedPath.isEmpty && !folderName.isEmpty {
                        onFolderAdded(selectedPath, folderName, autoSyncToQuickLaunch)
                        isPresented = false
                    }
                }
                .buttonStyle(ConfirmButtonStyle())
                .disabled(selectedPath.isEmpty || folderName.isEmpty)
            }
        }
        .padding(16)
        .frame(width: 350, height: 290)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .appFill()
                .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
        )
    }
    
    // MARK: - 选择文件夹
    private func selectFolder() {
        let openPanel = NSOpenPanel()
        openPanel.title = "选择文件夹位置"
        openPanel.message = "请选择要添加的文件夹"
        openPanel.canChooseFiles = false
        openPanel.canChooseDirectories = true
        openPanel.canCreateDirectories = true
        openPanel.allowsMultipleSelection = false
        
        // 设置默认位置为用户主目录
        openPanel.directoryURL = FileManager.default.homeDirectoryForCurrentUser
        
        // 使用扩展方法自动保存访问书签
        openPanel.beginWithAutoBookmarkSingle { url in
            if let url = url {
                selectedPath = url.path
                
                // 自动填充文件夹名称
                if folderName.isEmpty {
                    folderName = url.lastPathComponent
                }
            }
        }
    }
}

#Preview {
    AddMoveCopyDialog(isPresented: .constant(true)) { path, name, autoSync in
        print("Selected path: \(path), name: \(name), autoSync: \(autoSync)")
    }
}
