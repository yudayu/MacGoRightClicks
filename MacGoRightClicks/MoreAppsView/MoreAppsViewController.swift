//
//  MoreAppsViewController.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//


import Cocoa

class MoreAppsViewController: NSViewController {
    
    private var moreAppsView: MoreAppsView {
        return view as! MoreAppsView
    }
    
    override func loadView() {
        self.view = MoreAppsView(frame: NSRect(x: 0, y: 0, width: 558, height: 660))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
    }
} 
