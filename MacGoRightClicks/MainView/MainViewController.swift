//
//  MainViewController.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/14.
//

import Cocoa
import OSLog
import ServiceManagement
import Darwin
import SwiftUI

class MainViewController: NSViewController {
    
    // 移除所有UI相关的属性，保持简洁
    // 现在只是一个空白的红色视图
    
    override func loadView() {
        // 使用 SwiftUI 构建视图，并通过 NSHostingController 托管在 AppKit 中
        let hosting = NSHostingController(rootView: SwiftUIMainView())
        self.view = hosting.view
        self.view.frame = NSRect(x: 0, y: 0, width: 238.0, height: 604.0)
        addChild(hosting)
    }
    
    override func viewDidAppear() {
        //做界面，暂时屏蔽
       // AppDelegate().showFinderSyncUnresponsiveAlert()
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        

        
        // 延迟执行Finder同步检查 //做界面，暂时屏蔽
//        DispatchQueue.main.asyncAfter(deadline: .now() + 20.0) {
//            if let appDelegate = NSApplication.shared.delegate as? AppDelegate {
//                appDelegate.echoFinderSync()
//            }
//        }
    }
    

    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

