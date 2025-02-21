//
//  QuickAccessFoldersViewController.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//


import Cocoa

class QuickAccessFoldersViewController: NSViewController {
    
    private var quickAccessFoldersView: QuickAccessFoldersView {
        return view as! QuickAccessFoldersView
    }
    
    override func loadView() {
        self.view = QuickAccessFoldersView(frame: NSRect(x: 0, y: 0, width: 558, height: 660))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
    }
} 
