//
//  ContexMenuSettingsViewController.swift
//  MacGo右键
//
//  Created by Yu Dayu on 2025/2/14.
//

import Cocoa

class ContexMenuSettingsViewController: NSViewController {
    
    private var contexMenuSettingsView: ContexMenuSettingsView {
        return view as! ContexMenuSettingsView
    }
    
    override func loadView() {
        self.view = ContexMenuSettingsView(frame: NSRect(x: 0, y: 0, width: 252, height: 548))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
    }
}
