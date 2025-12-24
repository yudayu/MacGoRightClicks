//
//  AddFileTemplateDialog.swift
//  MacGoRightClicks
//
//  Created by Assistant on 2025/1/15.
//

import SwiftUI
import AppKit

struct AddFileTemplateDialog: View {
    @Binding var isPresented: Bool
    let onTemplateAdded: (String, String) -> Void
    
    @State private var selectedTemplatePath: String = ""
    @State private var templateName: String = ""
    
    var body: some View {
        VStack(spacing: 0) {
            // 标题
            Text("添加文件模版")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.primary)
            
            Divider().padding(.top, 12)
            
            // 输入区域
            VStack(spacing: 16) {
                // 文件模板选择区域
                HStack {
                    // 路径显示框
                    HStack {
                        Text(selectedTemplatePath.isEmpty ?  NSLocalizedString("请选择文件模版", comment: "Choose Tamplate") : selectedTemplatePath)
                            .font(.system(size: 13))
                            .foregroundColor(selectedTemplatePath.isEmpty ? .secondary : .primary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .padding(.leading, 12)
                        
                        Spacer()
                        
                        // 选择按钮
                        Button("选择") {
                            selectTemplate()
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
                
                // 模板名称输入框
                TextField("请输入名称", text: $templateName)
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
                    if !selectedTemplatePath.isEmpty && !templateName.isEmpty {
                        onTemplateAdded(selectedTemplatePath, templateName)
                        isPresented = false
                    }
                }
                .buttonStyle(ConfirmButtonStyle())
                .disabled(selectedTemplatePath.isEmpty || templateName.isEmpty)
            }
        }
        .padding(16)
        .frame(width: 350, height: 260)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .appFill()
                .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
        )
    }
    
    // MARK: - 选择文件模板
    private func selectTemplate() {
        let openPanel = NSOpenPanel()
        openPanel.title = "选择文件模板"
        openPanel.message = "请选择要添加的文件模板"
        openPanel.canChooseFiles = true
        openPanel.canChooseDirectories = false
        openPanel.allowsMultipleSelection = false
        
        // 不设置文件类型限制，允许用户选择任何文件作为模板
        
        // 设置默认目录为用户主目录
        openPanel.directoryURL = FileManager.default.homeDirectoryForCurrentUser
        
        // 使用扩展方法自动保存访问书签
        openPanel.beginWithAutoBookmarkSingle { url in
            if let url = url {
                selectedTemplatePath = url.path
                // 自动填充模板名称
                if templateName.isEmpty {
                    templateName = url.deletingPathExtension().lastPathComponent
                }
            }
        }
    }
}

#Preview {
    AddFileTemplateDialog(isPresented: .constant(true)) { path, name in
        print("Selected template path: \(path), name: \(name)")
    }
}
