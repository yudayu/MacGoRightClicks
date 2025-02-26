//
//  ContactUsViewController.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//


import Cocoa

class ContactUsViewController: NSViewController {
    
    private var contactUsView: ContactUsView {
        return view as! ContactUsView
    }
    
    override func loadView() {
        self.view = ContactUsView(frame: NSRect(x: 0, y: 0, width: 558, height: 660))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
    }
} 
