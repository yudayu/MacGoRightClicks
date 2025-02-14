//
//  CustomContentView.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//


import Cocoa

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
            mainViewController.view.widthAnchor.constraint(equalToConstant: 172),
            mainViewController.view.heightAnchor.constraint(equalToConstant: 548),
        ])
        
        setupNotifications()
    }
    
    private func showViewController(_ viewController: NSViewController, width: CGFloat) {
        // 移除当前视图控制器
        if let currentVC = currentViewController {
            currentVC.view.removeFromSuperview()
            currentVC.removeFromParent()
        }
        
        // 添加新的视图控制器
        addSubview(viewController.view)
    
        viewController.view.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            viewController.view.leadingAnchor.constraint(equalTo: mainViewController.view.trailingAnchor, constant: 8),
            viewController.view.topAnchor.constraint(equalTo: self.topAnchor),
            viewController.view.widthAnchor.constraint(equalToConstant: width),
            viewController.view.heightAnchor.constraint(equalToConstant: 548)
        ])
        
        currentViewController = viewController
        
        // 更新窗口大小
        if let window = self.window {
            let newWidth = width == 0 ? 172.0 : 172.0 + width + 8.0
            window.setContentSize(NSSize(width: newWidth, height: window.frame.height))
        }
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
                                             selector: #selector(handleActiveAppClicked),
                                               name: .activeAppClicked,
                                             object: nil)
    }
    
    @objc private func handleRightClickSettingClicked() {
        if currentViewController is RightClickSettingViewController {
            showViewController(NSViewController(), width: 0) // 隐藏当前视图
        } else {
            let viewController = RightClickSettingViewController()
            showViewController(viewController, width: 116)
        }
    }
    
    @objc private func handlePreferencesClicked() {
        if currentViewController is PreferencesViewController {
            showViewController(NSViewController(), width: 0) // 隐藏当前视图
        } else {
            let viewController = PreferencesViewController()
            showViewController(viewController, width: 463)
        }
    }
    
    @objc private func handleTutorialClicked() {
        if currentViewController is TutorialViewController {
            showViewController(NSViewController(), width: 0) // 隐藏当前视图
        } else {
            let viewController = TutorialViewController()
            showViewController(viewController, width: 463)
        }
    }
    
    @objc private func handleActiveAppClicked() {
        if currentViewController is ActiveAppViewController {
            showViewController(NSViewController(), width: 0) // 隐藏当前视图
        } else {
            let viewController = ActiveAppViewController()
            showViewController(viewController, width: 463)
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}
