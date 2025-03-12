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
    
    // MARK: - 属性
    
    private var currentViewController: NSViewController?
    
    // MARK: - 生命周期
    
    override func viewDidLoad() {
        super.viewDidLoad()
        checkPurchaseStatus()
    }
    
    // MARK: - 私有方法
    
    private func checkPurchaseStatus() {
        // 检查是否购买了终身会员
        let hasLifetimeAccess = IAPManager.shared.isPurchased(productIdentifier: IAPProduct.lifetimeAccess.rawValue)
        
        // 检查是否有有效的年度订阅
        let hasSubscription = IAPManager.shared.isPurchased(productIdentifier: IAPProduct.annualSubscription.rawValue)
        
        if hasLifetimeAccess || hasSubscription {
            // 用户已购买或订阅，显示成功视图
            showSuccessViewController(isLifetimeAccess: hasLifetimeAccess)
        } else {
            // 用户未购买，显示输入视图
            showInputViewController()
        }
    }
    
    private func showSuccessViewController(isLifetimeAccess: Bool) {
        // 移除当前视图控制器
        currentViewController?.removeFromParent()
        currentViewController?.view.removeFromSuperview()
        
        // 创建成功视图控制器
        let successVC = IAPSuccessViewController()
        successVC.isLifetimeAccess = isLifetimeAccess
        
        // 添加新的视图控制器
        addChild(successVC)
        view.addSubview(successVC.view)
        
        // 设置约束
        successVC.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            successVC.view.topAnchor.constraint(equalTo: view.topAnchor),
            successVC.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            successVC.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            successVC.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        
        currentViewController = successVC
    }
    
    private func showInputViewController() {
        // 移除当前视图控制器
        currentViewController?.removeFromParent()
        currentViewController?.view.removeFromSuperview()
        
        // 创建输入视图控制器
        let inputVC = IAPInputViewController()
        inputVC.purchaseCompletionHandler = { [weak self] success in
            if success {
                // 重新检查购买状态
                self?.checkPurchaseStatus()
            }
        }
        
        // 添加新的视图控制器
        addChild(inputVC)
        view.addSubview(inputVC.view)
        
        // 设置约束
        inputVC.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            inputVC.view.topAnchor.constraint(equalTo: view.topAnchor),
            inputVC.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            inputVC.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            inputVC.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        
        currentViewController = inputVC
    }
}
