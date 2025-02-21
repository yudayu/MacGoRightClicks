//
//  CopyAndMoveFilesViewController.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//


import Cocoa

class CopyAndMoveFilesViewController: NSViewController {
    
    private var copyAndMoveFilesView: CopyAndMoveFilesView {
        return view as! CopyAndMoveFilesView
    }
    
    override func loadView() {
        self.view = CopyAndMoveFilesView(frame: NSRect(x: 0, y: 0, width: 558, height: 660))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
    }
} 
