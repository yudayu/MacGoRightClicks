//
//  CustomContentView.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//


import Cocoa
import SwiftUI

class CustomContentView: NSView {

    // 左边的视图
    let mainViewController: MainViewController = {
        let viewController = MainViewController()
        return viewController
    }()
    
    // 当前显示的视图控制器
    private var currentViewController: NSViewController?
    
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }
    
    private func commonInit() {
        self.wantsLayer = true
        self.layer?.backgroundColor = NSColor.clear.cgColor
        
        // 添加 mainViewController 的 view
        addSubview(mainViewController.view)
        
        // 设置 mainViewController 的约束
        mainViewController.view.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            mainViewController.view.leadingAnchor.constraint(equalTo: leadingAnchor),
            mainViewController.view.topAnchor.constraint(equalTo: topAnchor),
            mainViewController.view.widthAnchor.constraint(equalToConstant: 238),
            mainViewController.view.heightAnchor.constraint(equalToConstant: 604),
        ])
        
        setupNotifications()
    }
    
    private func showViewController(_ viewController: NSViewController, width: CGFloat) {
        // 移除当前视图控制器
        if let currentVC = currentViewController {
            currentVC.view.removeFromSuperview()
            currentVC.removeFromParent()
        }
        
        // 更新窗口大小
        if let window = self.window {
            let newWidth = width == 0 ? 238.0 : 238.0 + width + 4.0
            window.setContentSize(NSSize(width: newWidth, height: window.frame.height))
        }
        
        if width == 0 {
            currentViewController = nil
            return
        }
        
        // 添加新的视图控制器
        addSubview(viewController.view)
    
        viewController.view.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            viewController.view.leadingAnchor.constraint(equalTo: mainViewController.view.trailingAnchor, constant: 4),
            viewController.view.topAnchor.constraint(equalTo: self.topAnchor),
            viewController.view.widthAnchor.constraint(equalToConstant: width),
            viewController.view.heightAnchor.constraint(equalToConstant: 604)
        ])
        
        currentViewController = viewController
    }
    
    private func setupNotifications() {
        NotificationCenter.default.addObserver(self,
                                             selector: #selector(handleRightClickSettingClicked),
                                             name: .rightClickSettingClicked,
                                             object: nil)
        
        NotificationCenter.default.addObserver(self,
                                             selector: #selector(handlePreferencesClicked),
                                             name: .preferencesClicked,
                                             object: nil)
        
        NotificationCenter.default.addObserver(self,
                                             selector: #selector(handleTutorialClicked),
                                               name: .tutorialClicked,
                                             object: nil)
        
        NotificationCenter.default.addObserver(self,
                                             selector: #selector(handleMoreAppsClicked),
                                               name: .moreAppsClicked,
                                             object: nil)
        
        NotificationCenter.default.addObserver(self,
                                             selector: #selector(handleContactUsClicked),
                                               name: .contactUsClicked,
                                             object: nil)
        
        NotificationCenter.default.addObserver(self,
                                             selector: #selector(handleActiveAppClicked),
                                               name: .activeAppClicked,
                                             object: nil)
    }
    
    @objc private func handleRightClickSettingClicked() {
        if currentViewController is RightClickSettingViewController {
            showViewController(NSViewController(), width: 0) // 隐藏当前视图
        } else {
            let viewController = RightClickSettingViewController()
            showViewController(viewController, width: 140)
        }
    }
    
    @objc func handlePreferencesClicked() {
        if currentViewController is NSHostingController<RedTestView> {
            showViewController(NSViewController(), width: 0) // 隐藏当前视图
        } else {
            let hostingController = NSHostingController(rootView: RedTestView())
            showViewController(hostingController, width: 542)
        }
    }
    
    @objc private func handleContactUsClicked() {
        if currentViewController is ContactUsViewController {
            showViewController(NSViewController(), width: 0) // 隐藏当前视图
        } else {
            let viewController = ContactUsViewController()
            showViewController(viewController, width: 558)
        }
    }
    
    @objc private func handleMoreAppsClicked() {
        if currentViewController is MoreAppsViewController {
            showViewController(NSViewController(), width: 0) // 隐藏当前视图
        } else {
            let viewController = MoreAppsViewController()
            showViewController(viewController, width: 558)
        }
    }
        
    @objc private func handleTutorialClicked() {
        if currentViewController is TutorialViewController {
            showViewController(NSViewController(), width: 0) // 隐藏当前视图
        } else {
            let viewController = TutorialViewController()
            showViewController(viewController, width: 558)
        }
    }
    
    @objc private func handleActiveAppClicked() {
#if APP_STORE
        if currentViewController is IAPViewController {
            showViewController(NSViewController(), width: 0) // 隐藏当前视图
        } else {
            let viewController = IAPViewController()
            showViewController(viewController, width: 558)
        }
#else
        if currentViewController is ActiveAppViewController {
            showViewController(NSViewController(), width: 0) // 隐藏当前视图
        } else {
            let viewController = ActiveAppViewController()
            showViewController(viewController, width: 558)
        }
#endif
    }
    
    private func showContextMenuSettingsView() {
        let contextMenuSettingsViewController = ContexMenuSettingsViewController() // 创建 ContexMenuSettingsViewController 实例
        let contextMenuSettingsView = contextMenuSettingsViewController.view // 获取其视图
        contextMenuSettingsView.translatesAutoresizingMaskIntoConstraints = false
        
        // 将其添加到 CustomContentView
        if let customContentView = self.superview as? CustomContentView {
            customContentView.addSubview(contextMenuSettingsView) // 添加到 CustomContentView
        }
        
        // 设置 ContextMenuSettingsView 的约束
        NSLayoutConstraint.activate([
            contextMenuSettingsView.leadingAnchor.constraint(equalTo: self.trailingAnchor, constant: 8), // 右侧间距 8pt
            contextMenuSettingsView.topAnchor.constraint(equalTo: self.topAnchor),
            contextMenuSettingsView.bottomAnchor.constraint(equalTo: self.bottomAnchor),
            contextMenuSettingsView.widthAnchor.constraint(equalToConstant: 412) // 设置宽度
        ])
        
        // 修改窗口的 ContentSize
        if let window = self.window {
            let windowSize = window.frame.size
            let newSize = NSSize(width: windowSize.width + 412 + 8, height: windowSize.height) // 计算新的 ContentSize
            window.setContentSize(newSize) // 设置新的 ContentSize
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

// 白色测试视图
struct RedTestView: View {
    var body: some View {
        ZStack {
            // 完全透明的背景
            Color.clear
                .ignoresSafeArea()
            
            // 圆角矩形内容
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea()
        }
    }
}
