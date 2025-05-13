//
//  ActiveAppView.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//

import Cocoa

protocol ActivationDelegate: AnyObject {
    func activationDidSucceed()
    func cancelActivationDidSucceed()
    func showErrorAlert(message: String)
}

class ActiveAppViewController: NSViewController, ActivationDelegate {
    private var activationVC: ActivationInputViewController!
    private var successVC: ActivationSuccessViewController!
    
    private var activeAppView: ActiveAppView {
        return view as! ActiveAppView
    }
    
    override func loadView() {
        self.view = ActiveAppView(frame: NSRect(x: 0, y: 0, width: 558, height: 660))
        ActivationManager.shared.checkActivation()
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        activationVC = ActivationInputViewController()
        activationVC.delegate = self
        successVC = ActivationSuccessViewController()
        successVC.delegate = self
        
        let activationState = ActivationManager.shared.currentState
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
        Task {
            let _ = await PurchaseManager.shared.getCurrentStatus()
        }
    }
    
    func cancelActivationDidSucceed(){
        switchToViewController(activationVC)
        Task {
            let _ = await PurchaseManager.shared.getCurrentStatus()
        }
    }
    
    func showErrorAlert(message: String) {
        
        let alert = NSAlert()
        alert.messageText = "激活失败"
        alert.informativeText = message
        alert.alertStyle = .warning
        alert.addButton(withTitle: "确定")
        
        // 在当前窗口上显示警告
        if let window = self.view.window {
            alert.beginSheetModal(for: window) { _ in
//                // 用户点击确定后，将焦点重新放在激活码输入框上
//                self.view.window?.makeFirstResponder(self.activationCodeTextField)
            }
        } else {
            // 如果没有关联窗口，则使用模态显示
            alert.runModal()
        }
    }
}
