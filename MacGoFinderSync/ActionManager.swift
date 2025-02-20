//
//  ActionManager.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/2/20.
//

import Cocoa
import FinderSync


class ActionManager {
    static let shared = ActionManager()
    
    private var actionHandlers: [MenuItemActionType: ActionHandler] = [:]
    
    private init() {
        registerDefaultHandlers()
    }
    
    private func registerDefaultHandlers() {
        // 注册所有处理器
        actionHandlers[.sendToDesktop] = { urls in
            // 实现发送到桌面的逻辑
        }
        
        actionHandlers[.airdrop] = { urls in
            // 实现隔空投送的逻辑
        }
        
        actionHandlers[.fileInfo] = { urls in
            // 实现显示文件信息的逻辑
        }
        
        actionHandlers[.copyName] = { urls in
            // 实现复制文件名的逻辑
            let names = urls.map { $0.lastPathComponent }
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(names.joined(separator: "\n"), forType: .string)
        }
        
        actionHandlers[.cut] = { [weak self] urls in
            guard let self = self else { return }
            // 根据下拉选项决定是否隐藏文件
            let shouldHide = self.getDropdownSelection(for: .cut) == 1
            // 实现剪切逻辑
        }
        
        // 注册更多处理器...
    }
    
    func handle(actionType: MenuItemActionType, urls: [URL]) {
        if let handler = actionHandlers[actionType] {
            handler(urls)
        }
    }
    
    private func getDropdownSelection(for actionType: MenuItemActionType) -> Int {
        // 从 UserDefaults 获取下拉选项的选择
        return 0
    }
}
