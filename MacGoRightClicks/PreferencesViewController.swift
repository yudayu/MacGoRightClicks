//
//  PreferencesViewController.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//


import Cocoa

class PreferencesViewController: NSViewController {
    
    private var preferencesView: PreferencesView {
        return view as! PreferencesView
    }
    
    override func loadView() {
        self.view = PreferencesView(frame: NSRect(x: 0, y: 0, width: 558, height: 660))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
    }
} 
