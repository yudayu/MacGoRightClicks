//
//  ActiveAppView.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//

import Cocoa

protocol ActivationDelegate: AnyObject {
    func activationDidSucceed()
}

class ActiveAppViewController: NSViewController, ActivationDelegate {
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
        activationVC.delegate = self
        successVC = ActivationSuccessViewController()
        
        var activationState = ActivationManager.shared.currentState
        activationState = .activeSubscription
        switch activationState {
        case .trial:
            switchToViewController(activationVC)
        case .trialExpired:
            switchToViewController(activationVC)
        case .activeSubscription:
            switchToViewController(successVC)
        case .activeLifetime:
            switchToViewController(successVC)
        case .subscriptionExpired:
            switchToViewController(activationVC)
        }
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
    
    func activationDidSucceed() {
        switchToViewController(successVC)
    }
}
