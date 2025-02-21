//
//  NewFileViewController.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//


import Cocoa

class NewFileViewController: NSViewController {
    
    private var newFileView: NewFileView {
        return view as! NewFileView
    }
    
    override func loadView() {
        self.view = NewFileView(frame: NSRect(x: 0, y: 0, width: 558, height: 660))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
    }
} 
