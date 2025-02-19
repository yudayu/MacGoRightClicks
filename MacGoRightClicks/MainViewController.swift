//
//  MainViewController.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/14.
//

import Cocoa

class MainViewController: NSViewController {
    
    private var mainView: MainView {
        return view as! MainView
    }
    
    override func loadView() {
        self.view = MainView(frame: NSRect(x: 0, y: 0, width: 206.0, height: 660.0))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
    }
    
    deinit {
        // 清理工作（如果需要）
    }
} 
