//
//  QuicklyLaunchAppViewController.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//


import Cocoa

class QuicklyLaunchAppViewController: NSViewController {
    
    private var quicklyLaunchAppView: QuicklyLaunchAppView {
        return view as! QuicklyLaunchAppView
    }
    
    override func loadView() {
        self.view = QuicklyLaunchAppView(frame: NSRect(x: 0, y: 0, width: 558, height: 660))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
    }
} 
