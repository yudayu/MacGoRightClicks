//
//  TutorialViewController.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//


import Cocoa

class TutorialViewController: NSViewController {
    
    private var tutorialView: TutorialView {
        return view as! TutorialView
    }
    
    override func loadView() {
        self.view = TutorialView(frame: NSRect(x: 0, y: 0, width: 558, height: 660))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
    }
} 
