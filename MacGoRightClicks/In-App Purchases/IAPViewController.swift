//
//  IAPViewController.swift
//  MacGo右键
//
//  Created by Yu Dayu on 2025/3/10.
//

import Foundation
import Cocoa
import StoreKit

class IAPViewController: NSViewController {
    
    private var iAPView: IAPView {
        return view as! IAPView
    }
    
    // 子视图控制器
    private var inputViewController: IAPInputViewController?
    private var successViewController: IAPSuccessViewController?
    
    override func loadView() {
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 558, height: 660))
        self.view.wantsLayer = true
        self.view.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // 判断用户是否已购买或订阅
        if IAPHelper.shared.hasPremiumAccess() {
            // 用户已购买或订阅，显示成功视图
            let isLifetimeAccess = IAPHelper.shared.hasLifetimeAccess()
            showSuccessViewController(isLifetimeAccess: isLifetimeAccess)
        } else {
            // 用户未购买，显示输入视图
            showInputViewController()
        }
        
        // 监听购买状态变化通知
        setupNotifications()
    }
    
    // MARK: - 视图控制器管理
    
    /// 显示输入视图控制器
    private func showInputViewController() {
        let inputVC = IAPInputViewController()
        inputVC.purchaseCompletionHandler = { [weak self] success in
            guard let self = self, success else { return }
            
            // 购买成功，切换到成功视图
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                let isLifetimeAccess = IAPHelper.shared.hasLifetimeAccess()
                self.showSuccessViewController(isLifetimeAccess: isLifetimeAccess)
            }
        }
        
        inputViewController = inputVC
        switchToViewController(inputVC)
    }
    
    /// 显示成功视图控制器
    private func showSuccessViewController(isLifetimeAccess: Bool) {
        let successVC = IAPSuccessViewController(isLifetimeAccess: isLifetimeAccess)
        successVC.dismissHandler = { [weak self] in
            self?.dismiss(nil)
        }
        
        successViewController = successVC
        switchToViewController(successVC)
    }
    
    /// 切换子视图控制器
    private func switchToViewController(_ vc: NSViewController) {
        // 移除当前子视图控制器
        if let currentVC = children.first {
            currentVC.view.removeFromSuperview()
            currentVC.removeFromParent()
        }
        
        // 添加新的子视图控制器
        addChild(vc)
        vc.view.frame = view.bounds
        view.addSubview(vc.view)
        
        // 设置自动布局约束
        vc.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            vc.view.topAnchor.constraint(equalTo: view.topAnchor),
            vc.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            vc.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            vc.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }
    
    // MARK: - 通知处理
    
    /// 设置通知监听
    private func setupNotifications() {
        // 监听购买成功通知
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handlePurchaseSucceeded),
            name: .IAPPurchaseSucceeded,
            object: nil
        )
        
        // 监听恢复购买成功通知
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleRestoreSucceeded),
            name: .IAPRestoreSucceeded,
            object: nil
        )
        
        // 监听高级功能解锁通知
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handlePremiumFeaturesUnlocked),
            name: Notification.Name("PremiumFeaturesUnlocked"),
            object: nil
        )
    }
    
    @objc private func handlePurchaseSucceeded(_ notification: Notification) {
        updateViewBasedOnPurchaseStatus()
    }
    
    @objc private func handleRestoreSucceeded() {
        updateViewBasedOnPurchaseStatus()
    }
    
    @objc private func handlePremiumFeaturesUnlocked() {
        updateViewBasedOnPurchaseStatus()
    }
    
    /// 根据购买状态更新视图
    private func updateViewBasedOnPurchaseStatus() {
        if IAPHelper.shared.hasPremiumAccess() {
            // 用户已购买或订阅，显示成功视图
            let isLifetimeAccess = IAPHelper.shared.hasLifetimeAccess()
            showSuccessViewController(isLifetimeAccess: isLifetimeAccess)
        }
    }
}
