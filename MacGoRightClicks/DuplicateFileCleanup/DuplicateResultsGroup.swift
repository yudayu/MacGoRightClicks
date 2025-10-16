//
//  DuplicateResultsGroup.swift
//  MacGoRightClicks
//
//  Created by AI Assistant on 2025/10/16.
//

import Foundation

/// 结果列表的分组视图模型（可跨 View 共享）
struct DuplicateResultsGroup {
    let id: String
    let title: String
    let files: [URL]
    let firstSize: Int64
    let firstCreated: Date
}
