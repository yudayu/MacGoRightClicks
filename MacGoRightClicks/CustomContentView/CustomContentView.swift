//
//  CustomContentView.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//


import Cocoa
import SwiftUI
import StoreKit // 导入 StoreKit 框架
import FinderSync

class CustomContentView: NSView {

    // 左边的视图
    let mainViewController: MainViewController = {
        let viewController = MainViewController()
        return viewController
    }()
    
    // 当前显示的视图控制器
    private var currentViewController: NSViewController?
    
    // 是否正在过渡中
    private var isTransitioning = false
    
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
        
        setupNotifications()
        
        // 延迟添加 mainViewController 的 view，避免在初始化时触发视图加载导致递归锁定
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            // 添加 mainViewController 的 view
            self.addSubview(self.mainViewController.view)
            
            // 设置 mainViewController 的约束
            self.mainViewController.view.translatesAutoresizingMaskIntoConstraints = false
            
            NSLayoutConstraint.activate([
                self.mainViewController.view.leadingAnchor.constraint(equalTo: self.leadingAnchor),
                self.mainViewController.view.topAnchor.constraint(equalTo: self.topAnchor),
                self.mainViewController.view.widthAnchor.constraint(equalToConstant: 238),
                self.mainViewController.view.heightAnchor.constraint(equalToConstant: 604),
            ])
        }
    }
    
    private func showViewController(_ viewController: NSViewController, width: CGFloat) {
        // 移除当前视图控制器
        if let currentVC = currentViewController {
            // 获取页面类型，用于发送 pageClosed 通知
            var pageType: String?
            if let hostingController = currentVC as? NSHostingController<SimpleAnimatedView> {
                pageType = hostingController.rootView.pageType
            }
            
            // 所有 SwiftUI 页面都使用统一的隐藏动画
            NotificationCenter.default.post(name: .hideSecondaryView, object: nil)
            // 等待动画完成后再移除
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                currentVC.view.removeFromSuperview()
                currentVC.removeFromParent()
                // 动画完成后再设置为 nil
                self.currentViewController = nil
                
                // 页面关闭完成后，发送 pageClosed 通知
                if let pageType = pageType {
                    print("页面关闭完成，发送 pageClosed 通知，页面类型：\(pageType)")
                    NotificationCenter.default.post(name: .pageClosed, object: pageType)
                }
            }
        }
        
        // 更新窗口大小
        if let window = self.window {
            let newWidth = width == 0 ? 238.0 : 238.0 + width + 4.0
            window.animator().setContentSize(NSSize(width: newWidth, height: window.frame.height))
        }
        
        if width == 0 {
            // 不立即设置为 nil，等待动画完成后再设置
            return
        }
        
        // 添加新的视图控制器
        addSubview(viewController.view)
        viewController.view.translatesAutoresizingMaskIntoConstraints = false
        
        // 检查是否是使用 SimpleAnimatedView 的 SwiftUI 视图控制器
        let isSimpleAnimatedView = viewController is NSHostingController<SimpleAnimatedView>
        
        // 只有非 SimpleAnimatedView 的视图控制器才设置 alpha 动画
        if !isSimpleAnimatedView {
            // 设置初始状态（用于动画）
            viewController.view.alphaValue = 0.0
        }
        
        NSLayoutConstraint.activate([
            viewController.view.leadingAnchor.constraint(equalTo: mainViewController.view.trailingAnchor, constant: 4),
            viewController.view.topAnchor.constraint(equalTo: self.topAnchor),
            viewController.view.widthAnchor.constraint(equalToConstant: width),
            viewController.view.heightAnchor.constraint(equalToConstant: 604)
        ])
        
        // 将二级页面放到主界面后面
        viewController.view.layer?.zPosition = -1
        
        // 只有非 SimpleAnimatedView 的视图控制器才执行 alpha 动画
        if !isSimpleAnimatedView {
            // 简单的显示动画
            viewController.view.animator().alphaValue = 1.0
        }
        
        currentViewController = viewController
        
        // 页面展开完成后，发送 pageOpened 通知
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            if let hostingController = viewController as? NSHostingController<SimpleAnimatedView> {
                let pageType = hostingController.rootView.pageType
                print("页面展开完成，发送 pageOpened 通知，页面类型：\(pageType)")
                NotificationCenter.default.post(name: .pageOpened, object: pageType)
            }
        }
    }
    
    private func setupNotifications() {
        // 监听主视图变化通知
        NotificationCenter.default.addObserver(self,
                                             selector: #selector(handleMainViewChangedForward),
                                             name: .mainViewChanged,
                                             object: nil)
        NotificationCenter.default.addObserver(self,
                                             selector: #selector(handleMainViewChangedBack),
                                             name: .mainViewChangedBack,
                                             object: nil)
        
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
        
        // 对象菜单的三个功能通知
        NotificationCenter.default.addObserver(self,
                                             selector: #selector(handleRightClickOperationsClicked),
                                               name: .rightClickOperationsClicked,
                                             object: nil)
        
        NotificationCenter.default.addObserver(self,
                                             selector: #selector(handleQuickMoveCopyClicked),
                                               name: .quickMoveCopyClicked,
                                             object: nil)
        
        NotificationCenter.default.addObserver(self,
                                             selector: #selector(handleCustomIconsClicked),
                                               name: .customIconsClicked,
                                             object: nil)
        
        NotificationCenter.default.addObserver(self,
                                             selector: #selector(handleOpenWithClicked),
                                               name: .openWithClicked,
                                             object: nil)
        
        // 环境菜单的六个功能通知
        NotificationCenter.default.addObserver(self,
                                             selector: #selector(handleCreateBlankFileClicked),
                                               name: .createBlankFileClicked,
                                             object: nil)
        
        NotificationCenter.default.addObserver(self,
                                             selector: #selector(handleDuplicateFileCleanupClicked),
                                               name: .duplicateFileCleanupClicked,
                                             object: nil)
        
        NotificationCenter.default.addObserver(self,
                                             selector: #selector(handleLaunchSwitchAppClicked),
                                               name: .launchSwitchAppClicked,
                                             object: nil)
        
        NotificationCenter.default.addObserver(self,
                                             selector: #selector(handleExecuteScriptClicked),
                                               name: .executeScriptClicked,
                                             object: nil)
        
        NotificationCenter.default.addObserver(self,
                                             selector: #selector(handleAccessFolderWebClicked),
                                               name: .accessFolderWebClicked,
                                             object: nil)
        
        NotificationCenter.default.addObserver(self,
                                             selector: #selector(handleScreenRecordScreenshotClicked),
                                               name: .screenRecordScreenshotClicked,
                                             object: nil)
    }
    
    @objc private func handleMainViewChangedForward() {
        handleMainViewChanged(isBackToMain: false)
    }
    
    @objc private func handleMainViewChangedBack() {
        handleMainViewChanged(isBackToMain: true)
    }
    
    private func handleMainViewChanged(isBackToMain: Bool) {
        // 设置过渡状态，防止在动画过程中触发二级页面
        isTransitioning = true
        
        // 如果当前有二级页面显示，立即移除它（不使用动画，避免与新页面动画冲突）
        if let currentVC = currentViewController {
            // 获取页面类型，用于发送 pageClosed 通知
            var pageType: String?
            if let hostingController = currentVC as? NSHostingController<SimpleAnimatedView> {
                pageType = hostingController.rootView.pageType
            }
            
            // 立即移除视图，不使用动画
            currentVC.view.removeFromSuperview()
            currentVC.removeFromParent()
            currentViewController = nil
            
            // 立即重置窗口大小（不使用动画）
            if let window = self.window {
                window.setContentSize(NSSize(width: 238.0, height: window.frame.height))
            }
            
            // 发送 pageClosed 通知
            if let pageType = pageType {
                print("🔄 主视图切换：立即关闭页面类型：\(pageType)")
                NotificationCenter.default.post(name: .pageClosed, object: pageType)
            }
            
            // 重置过渡状态
            // 对于切换到新菜单的情况，稍微延迟一下以允许新页面展开
            if isBackToMain {
                // 回退到主视图，立即重置状态
                self.isTransitioning = false
            } else {
                // 切换到新菜单，稍微延迟以允许新二级页面展开
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    self.isTransitioning = false
                }
            }
        } else {
            // 如果没有二级页面，立即重置过渡状态
            self.isTransitioning = false
        }
    }
    
    @objc private func handleRightClickSettingClicked() {
//        if currentViewController is RightClickSettingViewController {
//            showViewController(NSViewController(), width: 0) // 隐藏当前视图
//        } else {
//            let viewController = RightClickSettingViewController()
//            showViewController(viewController, width: 140)
//        }
    }
    
    @objc func handlePreferencesClicked() {
        print("📡 CustomContentView 收到 preferencesClicked 通知，currentViewController: \(String(describing: currentViewController))")
        showPreferencesView()
    }
    
    // 公共方法：显示设置页面
    func showPreferencesView() {
        print("🏃 showPreferencesView 被调用，currentViewController: \(String(describing: currentViewController))")
        
        // 检查当前是否显示的是设置页面
        if let hostingController = currentViewController as? NSHostingController<SimpleAnimatedView> {
            print("🏃 当前有页面显示，pageType: \(hostingController.rootView.pageType)")
            if hostingController.rootView.pageType == "preferences" {
                print("🏃 当前显示的是设置页面，准备隐藏")
                // 发送隐藏通知，让动画执行
                NotificationCenter.default.post(name: .hideSecondaryView, object: nil)
                // 等待动画完成后再移除视图
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    // 检查 currentViewController 是否仍然是同一个（防止在动画期间被其他操作修改）
                    if let currentVC = self.currentViewController as? NSHostingController<SimpleAnimatedView>,
                       currentVC.rootView.pageType == "preferences" {
                        currentVC.view.removeFromSuperview()
                        currentVC.removeFromParent()
                        self.currentViewController = nil
                        print("✅ currentViewController 已正确清理")
                        
                        // 发送页面关闭通知，让 MainContentView 更新状态
                        NotificationCenter.default.post(name: .pageClosed, object: "preferences")
                    } else {
                        print("⚠️ currentViewController 在动画期间已被修改，跳过清理")
                    }
                    // 重置窗口大小
                    if let window = self.window {
                        window.animator().setContentSize(NSSize(width: 238.0, height: window.frame.height))
                    }
                }
                return
            } else {
                print("🏃 当前显示的是其他页面，先关闭它")
                // 如果当前有页面显示，先立即移除（不等待动画）
                hostingController.view.removeFromSuperview()
                hostingController.removeFromParent()
                currentViewController = nil
            }
        } else {
            print("🏃 当前没有页面显示")
        }
        
        // 先显示偏好设置页面
        print("🏃 显示设置页面")
        let hostingController = NSHostingController(rootView: SimpleAnimatedView(width: 542, pageType: "preferences") {
            SUIPreferencesView()
        })
        showViewController(hostingController, width: 542)
        
        // 同时检查 Finder 扩展是否已激活，如果未激活则显示引导面板
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            if !RightClickMenuKit.checkExtensionEnabled() {
                // 显示引导面板（覆盖在偏好设置页面上）
                EnableFinderSyncGuidePanel.show()
            }
        }
    }
    
    @objc private func handleContactUsClicked() {
        // 显示 App Store 评价弹窗
        showAppStoreReview()
    }
    
    private func showAppStoreReview() {
        // 检查是否支持显示评价弹窗
        if #available(macOS 10.14, *) {
            // 使用系统原生的评价弹窗
            SKStoreReviewController.requestReview()
        } else {
            // 对于不支持的系统版本，直接打开 App Store 页面
            openAppStorePage()
        }
    }
    
    private func openAppStorePage() {
        // 打开 App Store 页面，让用户手动评价
        if let url = URL(string: "https://apps.apple.com/app/id6743070094") {
            NSWorkspace.shared.open(url)
        }
    }
    
    @objc private func handleMoreAppsClicked() {
        print("📡 CustomContentView 收到 moreAppsClicked 通知，currentViewController: \(String(describing: currentViewController))")
        
        // 检查当前是否显示的是更多应用页面
        if let hostingController = currentViewController as? NSHostingController<SimpleAnimatedView> {
            print("🏃 类型转换成功，pageType: \(hostingController.rootView.pageType)")
            if hostingController.rootView.pageType == "moreApps" {
                print("🏃 当前显示的是更多应用页面，准备隐藏")
                // 发送隐藏通知，让动画执行
                NotificationCenter.default.post(name: .hideSecondaryView, object: nil)
                // 等待动画完成后再移除视图
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    // 检查 currentViewController 是否仍然是同一个（防止在动画期间被其他操作修改）
                    if let currentVC = self.currentViewController as? NSHostingController<SimpleAnimatedView>,
                       currentVC.rootView.pageType == "moreApps" {
                        currentVC.view.removeFromSuperview()
                        currentVC.removeFromParent()
                        self.currentViewController = nil
                        print("✅ currentViewController 已正确清理")
                        
                        // 发送页面关闭通知，让 MainContentView 更新状态
                        NotificationCenter.default.post(name: .pageClosed, object: "moreApps")
                    } else {
                        print("⚠️ currentViewController 在动画期间已被修改，跳过清理")
                    }
                    // 重置窗口大小
                    if let window = self.window {
                        window.animator().setContentSize(NSSize(width: 238.0, height: window.frame.height))
                    }
                }
                return
            }
        }
        
        print("🏃 显示更多应用页面")
        // 如果当前有页面显示，先立即移除（不等待动画）
        if let currentVC = currentViewController {
            currentVC.view.removeFromSuperview()
            currentVC.removeFromParent()
            currentViewController = nil
        }
        
        // 显示更多应用页面
        let hostingController = NSHostingController(rootView: SimpleAnimatedView(width: 542, pageType: "moreApps") {
            SUIMoreAppsView()
        })
        showViewController(hostingController, width: 542)
    }
        
    @objc private func handleTutorialClicked(notification: Notification) {
        let action = notification.object as? String
        print("📡 CustomContentView 收到 tutorialClicked 通知，action: \(action ?? "nil")，currentViewController: \(String(describing: currentViewController))")
        
        // 如果是打开操作，直接打开页面
        if action == "open" {
            print("🏃 执行打开教程页面操作")
            // 如果当前有页面显示，先立即移除（不等待动画）
            if let currentVC = currentViewController {
                currentVC.view.removeFromSuperview()
                currentVC.removeFromParent()
                currentViewController = nil
            }
            
            // 显示教程页面
            let hostingController = NSHostingController(rootView: SimpleAnimatedView(width: 542, pageType: "tutorial") {
                SUITutorialView()
            })
            showViewController(hostingController, width: 542)
            return
        }
        
        // 检查当前是否显示的是教程页面
        if let hostingController = currentViewController as? NSHostingController<SimpleAnimatedView> {
            print("🏃 类型转换成功，pageType: \(hostingController.rootView.pageType)")
            if hostingController.rootView.pageType == "tutorial" {
                print("🏃 当前显示的是教程页面，准备隐藏")
                // 发送隐藏通知，让动画执行
                NotificationCenter.default.post(name: .hideSecondaryView, object: nil)
                // 等待动画完成后再移除视图
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    // 检查 currentViewController 是否仍然是同一个（防止在动画期间被其他操作修改）
                    if let currentVC = self.currentViewController as? NSHostingController<SimpleAnimatedView>,
                       currentVC.rootView.pageType == "tutorial" {
                        currentVC.view.removeFromSuperview()
                        currentVC.removeFromParent()
                        self.currentViewController = nil
                        print("✅ currentViewController 已正确清理")
                        
                        // 发送页面关闭通知，让 MainContentView 更新状态
                        NotificationCenter.default.post(name: .pageClosed, object: "tutorial")
                    } else {
                        print("⚠️ currentViewController 在动画期间已被修改，跳过清理")
                    }
                    // 重置窗口大小
                    if let window = self.window {
                        window.animator().setContentSize(NSSize(width: 238.0, height: window.frame.height))
                    }
                }
                return
            }
        }
        
        print("🏃 显示教程页面")
        // 如果当前有页面显示，先立即移除（不等待动画）
        if let currentVC = currentViewController {
            currentVC.view.removeFromSuperview()
            currentVC.removeFromParent()
            currentViewController = nil
        }
        
        // 显示教程页面
        let hostingController = NSHostingController(rootView: SimpleAnimatedView(width: 542, pageType: "tutorial") {
            SUITutorialView()
        })
        showViewController(hostingController, width: 542)
    }
    
    @objc private func handleActiveAppClicked() {
//#if APP_STORE
//        if currentViewController is IAPViewController {
//            showViewController(NSViewController(), width: 0) // 隐藏当前视图
//        } else {
//            let viewController = IAPViewController()
//            showViewController(viewController, width: 558)
//        }
//#else
//        if currentViewController is ActiveAppViewController {
//            showViewController(NSViewController(), width: 0) // 隐藏当前视图
//        } else {
//            let viewController = ActiveAppViewController()
//            showViewController(viewController, width: 558)
//        }
//#endif
    }
    
    // MARK: - 对象菜单功能处理方法
    @objc private func handleRightClickOperationsClicked() {
        showRightClickOperationsView()
    }
    
    // 公共方法：显示右键操作功能页面
    func showRightClickOperationsView() {
        print("🏃 显示右键操作功能页面")
        
        // 检查当前是否显示的是右键操作功能页面
        if let hostingController = currentViewController as? NSHostingController<SimpleAnimatedView> {
            if hostingController.rootView.pageType == "rightClickOperations" {
                print("🏃 当前显示的是右键操作功能页面，准备隐藏")
                NotificationCenter.default.post(name: .hideSecondaryView, object: nil)
                // 发送页面关闭通知
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    NotificationCenter.default.post(name: .pageClosed, object: "rightClickOperations")
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    if let currentVC = self.currentViewController {
                        currentVC.view.removeFromSuperview()
                        currentVC.removeFromParent()
                        self.currentViewController = nil
                    }
                    if let window = self.window {
                        window.animator().setContentSize(NSSize(width: 238.0, height: window.frame.height))
                    }
                }
                return
            }
        }
        
        // 显示右键操作功能页面（与其他按钮保持一致，直接显示）
        if let currentVC = currentViewController {
            currentVC.view.removeFromSuperview()
            currentVC.removeFromParent()
            currentViewController = nil
        }
        
        let hostingController = NSHostingController(rootView: SimpleAnimatedView(width: 542, pageType: "rightClickOperations") {
            SUIRightClickOperationsModalView()
        })
        showViewController(hostingController, width: 542)
    }
    
    @objc private func handleQuickMoveCopyClicked() {
        print("🏃 handleQuickMoveCopyClicked")
        
        // 检查当前是否显示的是快速移动/复制页面
        if let hostingController = currentViewController as? NSHostingController<SimpleAnimatedView> {
            if hostingController.rootView.pageType == "quickMoveCopy" {
                print("🏃 当前显示的是快速移动/复制页面，准备隐藏")
                NotificationCenter.default.post(name: .hideSecondaryView, object: nil)
                // 发送页面关闭通知
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    NotificationCenter.default.post(name: .pageClosed, object: "quickMoveCopy")
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    if let currentVC = self.currentViewController {
                        currentVC.view.removeFromSuperview()
                        currentVC.removeFromParent()
                        self.currentViewController = nil
                    }
                    if let window = self.window {
                        window.animator().setContentSize(NSSize(width: 238.0, height: window.frame.height))
                    }
                }
                return
            }
        }
        
        // 显示快速移动/复制页面
        if let currentVC = currentViewController {
            currentVC.view.removeFromSuperview()
            currentVC.removeFromParent()
            currentViewController = nil
        }
        
        let hostingController = NSHostingController(rootView: SimpleAnimatedView(width: 542, pageType: "quickMoveCopy") {
            SUIQuickMoveCopyModalView()
        })
        showViewController(hostingController, width: 542)
    }
    
    @objc private func handleCustomIconsClicked() {
        print("🏃 handleCustomIconsClicked")
        
        // 检查当前是否显示的是自定义图标页面
        if let hostingController = currentViewController as? NSHostingController<SimpleAnimatedView> {
            if hostingController.rootView.pageType == "customIcons" {
                print("🏃 当前显示的是自定义图标页面，准备隐藏")
                NotificationCenter.default.post(name: .hideSecondaryView, object: nil)
                // 发送页面关闭通知
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    NotificationCenter.default.post(name: .pageClosed, object: "customIcons")
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    if let currentVC = self.currentViewController {
                        currentVC.view.removeFromSuperview()
                        currentVC.removeFromParent()
                        self.currentViewController = nil
                    }
                    if let window = self.window {
                        window.animator().setContentSize(NSSize(width: 238.0, height: window.frame.height))
                    }
                }
                return
            }
        }
        
        // 显示自定义图标页面
        if let currentVC = currentViewController {
            currentVC.view.removeFromSuperview()
            currentVC.removeFromParent()
            currentViewController = nil
        }
        
        let hostingController = NSHostingController(rootView: SimpleAnimatedView(width: 542, pageType: "customIcons") {
            SUICustomIconsModalView()
        })
        showViewController(hostingController, width: 542)
    }
    
    // MARK: - 环境菜单功能处理方法
    @objc private func handleCreateBlankFileClicked() {
        print("🏃 handleCreateBlankFileClicked")
        
        if let hostingController = currentViewController as? NSHostingController<SimpleAnimatedView> {
            if hostingController.rootView.pageType == "createBlankFile" {
                print("🏃 当前显示的是新建空白文件页面，准备隐藏")
                NotificationCenter.default.post(name: .hideSecondaryView, object: nil)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    if let currentVC = self.currentViewController {
                        currentVC.view.removeFromSuperview()
                        currentVC.removeFromParent()
                        self.currentViewController = nil
                    }
                    if let window = self.window {
                        window.animator().setContentSize(NSSize(width: 238.0, height: window.frame.height))
                    }
                    
                    // 页面关闭完成后，发送 pageClosed 通知
                    print("页面关闭完成，发送 pageClosed 通知，页面类型：createBlankFile")
                    NotificationCenter.default.post(name: .pageClosed, object: "createBlankFile")
                }
                return
            }
        }
        
        if let currentVC = currentViewController {
            currentVC.view.removeFromSuperview()
            currentVC.removeFromParent()
            currentViewController = nil
        }
        
        let hostingController = NSHostingController(rootView: SimpleAnimatedView(width: 542, pageType: "createBlankFile") {
            SUICreateBlankFileModalView()
        })
        showViewController(hostingController, width: 542)
    }
    
    @objc private func handleDuplicateFileCleanupClicked() {
        // 如果正在过渡中，忽略此通知
        if isTransitioning {
            return
        }
        
        if let hostingController = currentViewController as? NSHostingController<SimpleAnimatedView> {
            if hostingController.rootView.pageType == "duplicateFileCleanup" {
                print("🏃 当前显示的是重复文件清理页面，准备隐藏")
                NotificationCenter.default.post(name: .hideSecondaryView, object: nil)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    if let currentVC = self.currentViewController {
                        currentVC.view.removeFromSuperview()
                        currentVC.removeFromParent()
                        self.currentViewController = nil
                    }
                    if let window = self.window {
                        window.animator().setContentSize(NSSize(width: 238.0, height: window.frame.height))
                    }
                    
                    // 页面关闭完成后，发送 pageClosed 通知
                    print("页面关闭完成，发送 pageClosed 通知，页面类型：duplicateFileCleanup")
                    NotificationCenter.default.post(name: .pageClosed, object: "duplicateFileCleanup")
                }
                return
            }
        }
        
        if let currentVC = currentViewController {
            currentVC.view.removeFromSuperview()
            currentVC.removeFromParent()
            currentViewController = nil
        }
        
        let hostingController = NSHostingController(rootView: SimpleAnimatedView(width: 542, pageType: "duplicateFileCleanup") {
            SUIDuplicateFileCleanupModalView()
        })
        showViewController(hostingController, width: 542)
    }
    
    @objc private func handleLaunchSwitchAppClicked() {
        print("🏃 handleLaunchSwitchAppClicked")
        
        if let hostingController = currentViewController as? NSHostingController<SimpleAnimatedView> {
            if hostingController.rootView.pageType == "launchSwitchApp" {
                print("🏃 当前显示的是启动/切换应用页面，准备隐藏")
                NotificationCenter.default.post(name: .hideSecondaryView, object: nil)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    if let currentVC = self.currentViewController {
                        currentVC.view.removeFromSuperview()
                        currentVC.removeFromParent()
                        self.currentViewController = nil
                    }
                    if let window = self.window {
                        window.animator().setContentSize(NSSize(width: 238.0, height: window.frame.height))
                    }
                    
                    // 页面关闭完成后，发送 pageClosed 通知
                    print("页面关闭完成，发送 pageClosed 通知，页面类型：launchSwitchApp")
                    NotificationCenter.default.post(name: .pageClosed, object: "launchSwitchApp")
                }
                return
            }
        }
        
        if let currentVC = currentViewController {
            currentVC.view.removeFromSuperview()
            currentVC.removeFromParent()
            currentViewController = nil
        }
        
        let hostingController = NSHostingController(rootView: SimpleAnimatedView(width: 542, pageType: "launchSwitchApp") {
            SUILaunchSwitchAppModalView()
        })
        showViewController(hostingController, width: 542)
    }
    
    @objc private func handleExecuteScriptClicked() {
        print("🏃 handleExecuteScriptClicked")
        
        if let hostingController = currentViewController as? NSHostingController<SimpleAnimatedView> {
            if hostingController.rootView.pageType == "executeScript" {
                print("🏃 当前显示的是执行脚本页面，准备隐藏")
                NotificationCenter.default.post(name: .hideSecondaryView, object: nil)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    if let currentVC = self.currentViewController {
                        currentVC.view.removeFromSuperview()
                        currentVC.removeFromParent()
                        self.currentViewController = nil
                    }
                    if let window = self.window {
                        window.animator().setContentSize(NSSize(width: 238.0, height: window.frame.height))
                    }
                    
                    // 页面关闭完成后，发送 pageClosed 通知
                    print("页面关闭完成，发送 pageClosed 通知，页面类型：executeScript")
                    NotificationCenter.default.post(name: .pageClosed, object: "executeScript")
                }
                return
            }
        }
        
        if let currentVC = currentViewController {
            currentVC.view.removeFromSuperview()
            currentVC.removeFromParent()
            currentViewController = nil
        }
        
        let hostingController = NSHostingController(rootView: SimpleAnimatedView(width: 542, pageType: "executeScript") {
            SUIExecuteScriptModalView()
        })
        showViewController(hostingController, width: 542)
    }
    
    @objc private func handleAccessFolderWebClicked() {
        print("🏃 handleAccessFolderWebClicked")
        
        if let hostingController = currentViewController as? NSHostingController<SimpleAnimatedView> {
            if hostingController.rootView.pageType == "accessFolderWeb" {
                print("🏃 当前显示的是访问文件夹/网页页面，准备隐藏")
                NotificationCenter.default.post(name: .hideSecondaryView, object: nil)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    if let currentVC = self.currentViewController {
                        currentVC.view.removeFromSuperview()
                        currentVC.removeFromParent()
                        self.currentViewController = nil
                    }
                    if let window = self.window {
                        window.animator().setContentSize(NSSize(width: 238.0, height: window.frame.height))
                    }
                    
                    // 页面关闭完成后，发送 pageClosed 通知
                    print("页面关闭完成，发送 pageClosed 通知，页面类型：accessFolderWeb")
                    NotificationCenter.default.post(name: .pageClosed, object: "accessFolderWeb")
                }
                return
            }
        }
        
        if let currentVC = currentViewController {
            currentVC.view.removeFromSuperview()
            currentVC.removeFromParent()
            currentViewController = nil
        }
        
        let hostingController = NSHostingController(rootView: SimpleAnimatedView(width: 542, pageType: "accessFolderWeb") {
            SUIAccessFolderWebModalView()
        })
        showViewController(hostingController, width: 542)
    }
    
    @objc private func handleScreenRecordScreenshotClicked() {
        print("🏃 handleScreenRecordScreenshotClicked")
        
        if let hostingController = currentViewController as? NSHostingController<SimpleAnimatedView> {
            if hostingController.rootView.pageType == "screenRecordScreenshot" {
                print("🏃 当前显示的是录屏/截屏页面，准备隐藏")
                NotificationCenter.default.post(name: .hideSecondaryView, object: nil)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    if let currentVC = self.currentViewController {
                        currentVC.view.removeFromSuperview()
                        currentVC.removeFromParent()
                        self.currentViewController = nil
                    }
                    if let window = self.window {
                        window.animator().setContentSize(NSSize(width: 238.0, height: window.frame.height))
                    }
                    
                    // 页面关闭完成后，发送 pageClosed 通知
                    print("页面关闭完成，发送 pageClosed 通知，页面类型：screenRecordScreenshot")
                    NotificationCenter.default.post(name: .pageClosed, object: "screenRecordScreenshot")
                }
                return
            }
        }
        
        if let currentVC = currentViewController {
            currentVC.view.removeFromSuperview()
            currentVC.removeFromParent()
            currentViewController = nil
        }
        
        let hostingController = NSHostingController(rootView: SimpleAnimatedView(width: 542, pageType: "screenRecordScreenshot") {
            SUIScreenRecordScreenshotModalView()
        })
        showViewController(hostingController, width: 542)
    }
    
    @objc private func handleOpenWithClicked() {
        print("🏃 handleOpenWithClicked")
        
        // 检查当前是否显示的是打开方式页面
        if let hostingController = currentViewController as? NSHostingController<SimpleAnimatedView> {
            if hostingController.rootView.pageType == "openWith" {
                print("🏃 当前显示的是打开方式页面，准备隐藏")
                NotificationCenter.default.post(name: .hideSecondaryView, object: nil)
                // 发送页面关闭通知
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    NotificationCenter.default.post(name: .pageClosed, object: "openWith")
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    if let currentVC = self.currentViewController {
                        currentVC.view.removeFromSuperview()
                        currentVC.removeFromParent()
                        self.currentViewController = nil
                    }
                    if let window = self.window {
                        window.animator().setContentSize(NSSize(width: 238.0, height: window.frame.height))
                    }
                }
                return
            }
        }
        
        if let currentVC = currentViewController {
            currentVC.view.removeFromSuperview()
            currentVC.removeFromParent()
            currentViewController = nil
        }
        
        let hostingController = NSHostingController(rootView: SimpleAnimatedView(width: 542, pageType: "openWith") {
            SUIOpenWithModalView(onBackTap: {})
        })
        showViewController(hostingController, width: 542)
    }
    
    private func showContextMenuSettingsView() {
//        let contextMenuSettingsViewController = ContexMenuSettingsViewController() // 创建 ContexMenuSettingsViewController 实例
//        let contextMenuSettingsView = contextMenuSettingsViewController.view // 获取其视图
//        contextMenuSettingsView.translatesAutoresizingMaskIntoConstraints = false
//        
//        // 将其添加到 CustomContentView
//        if let customContentView = self.superview as? CustomContentView {
//            customContentView.addSubview(contextMenuSettingsView) // 添加到 CustomContentView
//        }
//        
//        // 设置 ContextMenuSettingsView 的约束
//        NSLayoutConstraint.activate([
//            contextMenuSettingsView.leadingAnchor.constraint(equalTo: self.trailingAnchor, constant: 8), // 右侧间距 8pt
//            contextMenuSettingsView.topAnchor.constraint(equalTo: self.topAnchor),
//            contextMenuSettingsView.bottomAnchor.constraint(equalTo: self.bottomAnchor),
//            contextMenuSettingsView.widthAnchor.constraint(equalToConstant: 412) // 设置宽度
//        ])
//        
//        // 修改窗口的 ContentSize
//        if let window = self.window {
//            let windowSize = window.frame.size
//            let newSize = NSSize(width: windowSize.width + 412 + 8, height: windowSize.height) // 计算新的 ContentSize
//            window.setContentSize(newSize) // 设置新的 ContentSize
//        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

// 简单的二级页面容器（带简单动画）
struct SimpleAnimatedView: View {
    let content: AnyView
    let width: CGFloat
    let pageType: String  // 页面类型标识符
    @State private var isVisible = false
    
    init<Content: View>(width: CGFloat, pageType: String, @ViewBuilder content: () -> Content) {
        self.width = width
        self.pageType = pageType
        self.content = AnyView(content())
    }
    
    var body: some View {
        ZStack {
            // 完全透明的背景
            Color.clear
                .ignoresSafeArea()
            
            // 圆角矩形内容
            RoundedRectangle(cornerRadius: 20)
                .fill(.clear)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
                .ignoresSafeArea()
            
            // 显示传入的内容
            content
        }
        .opacity(isVisible ? 1.0 : 0.0)
        .offset(x: isVisible ? 0 : -width)
        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: isVisible)
        .onAppear {
            DispatchQueue.main.async {
                isVisible = true
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .hideSecondaryView)) { _ in
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                isVisible = false
            }
        }
    }
}


