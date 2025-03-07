//
//  ActiveAppView.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//

import Cocoa

class ActiveAppViewController: NSViewController {
    
    private var activationVC: ActivationInputViewController!
    private var successVC: ActivationSuccessViewController!
    
    private var activeAppView: ActiveAppView {
        return view as! ActiveAppView
    }
    
    override func loadView() {
        self.view = ActiveAppView(frame: NSRect(x: 0, y: 0, width: 558, height: 660))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        activationVC = ActivationInputViewController()
        successVC = ActivationSuccessViewController()
        switchToViewController(activationVC)
    }
    
    private func switchToViewController(_ vc: NSViewController) {
            // 移除当前子 ViewController
            if let currentVC = children.first {
                currentVC.view.removeFromSuperview()
                currentVC.removeFromParent()
            }
            
            // 添加新的子 ViewController
            addChild(vc)
            vc.view.frame = view.bounds
            view.addSubview(vc.view)
        }
}
