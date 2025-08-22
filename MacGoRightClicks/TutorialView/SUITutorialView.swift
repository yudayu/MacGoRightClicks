//
//  SUITutorialView.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/8/22.
//

import SwiftUI

// 使用教程页面
struct SUITutorialView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // 标题
            HStack {
                Image(systemName: "book.fill")
                    .foregroundColor(.blue)
                    .font(.title2)
                Text("使用教程")
                    .font(.title)
                    .fontWeight(.bold)
            }
            .padding(.top, 20)
            .padding(.leading, 20)
            
            // 教程内容
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    TutorialSection(
                        title: "基本操作",
                        icon: "hand.tap",
                        description: "右键点击文件或文件夹即可使用MacGo右键菜单"
                    )
                    
                    TutorialSection(
                        title: "环境操作菜单",
                        icon: "folder.fill",
                        description: "快速访问常用文件夹和系统功能"
                    )
                    
                    TutorialSection(
                        title: "对象操作菜单",
                        icon: "doc.fill",
                        description: "对选中的文件进行复制、移动、删除等操作"
                    )
                    
                    TutorialSection(
                        title: "新建文件",
                        icon: "plus.rectangle.fill",
                        description: "快速创建各种类型的文件"
                    )
                    
                    TutorialSection(
                        title: "快速启动",
                        icon: "rocket.fill",
                        description: "一键启动常用应用程序"
                    )
                }
                .padding(.horizontal, 20)
            }
            
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// 教程章节组件
struct TutorialSection: View {
    let title: String
    let icon: String
    let description: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.green)
                .font(.title3)
                .frame(width: 24)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Text(description)
                    .font(.body)
                    .foregroundColor(.secondary)
                    .lineLimit(nil)
            }
        }
        .padding(.vertical, 8)
    }
}

#Preview {
    SUITutorialView()
}
