//
//  CustomContentView.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//


import Cocoa

class CustomContentView: NSView {

    // 左边的视图
    private let mainView: MainView = {
        let view = MainView(frame: NSRect(x: 0, y: 0, width: 172, height: 548))
        return view
    }()

    // 右侧设置视图
    private let rightClickSettingView: RightClickSettingView = {
        let view = RightClickSettingView(frame: .zero)
        return view
    }()
    
    private let preferencesView: PreferencesView = {
        let view = PreferencesView(frame: .zero)
        return view
    }()
    
    private let tutorialView: TutorialView = {
        let view = TutorialView(frame: .zero)
        return view
    }()
    
    private let activeAppView: ActiveAppView = {
        let view = ActiveAppView(frame: .zero)
        return view
    }()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupViews()
        setupLayout()
        setupNotifications()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupViews()
        setupLayout()
        setupNotifications()
    }

    private func setupViews() {
        self.wantsLayer = true
        self.layer?.backgroundColor = NSColor.clear.cgColor
        
        addSubview(mainView)
        addSubview(rightClickSettingView)
        addSubview(preferencesView)
        addSubview(tutorialView)
        addSubview(activeAppView)
    }
    
    private func setupLayout() {
        rightClickSettingView.translatesAutoresizingMaskIntoConstraints = false
        preferencesView.translatesAutoresizingMaskIntoConstraints = false
        tutorialView.translatesAutoresizingMaskIntoConstraints = false
        activeAppView.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            rightClickSettingView.leadingAnchor.constraint(equalTo: mainView.trailingAnchor, constant: 8),
            rightClickSettingView.topAnchor.constraint(equalTo: mainView.topAnchor),
            rightClickSettingView.widthAnchor.constraint(equalToConstant: 116),
            rightClickSettingView.heightAnchor.constraint(equalToConstant: 548),
            
            preferencesView.leadingAnchor.constraint(equalTo: mainView.trailingAnchor, constant: 8),
            preferencesView.topAnchor.constraint(equalTo: mainView.topAnchor),
            preferencesView.widthAnchor.constraint(equalToConstant: 463),
            preferencesView.heightAnchor.constraint(equalToConstant: 548),
            
            tutorialView.leadingAnchor.constraint(equalTo: mainView.trailingAnchor, constant: 8),
            tutorialView.topAnchor.constraint(equalTo: mainView.topAnchor),
            tutorialView.widthAnchor.constraint(equalToConstant: 463),
            tutorialView.heightAnchor.constraint(equalToConstant: 548),
            
            activeAppView.leadingAnchor.constraint(equalTo: mainView.trailingAnchor, constant: 8),
            activeAppView.topAnchor.constraint(equalTo: mainView.topAnchor),
            activeAppView.widthAnchor.constraint(equalToConstant: 463),
            activeAppView.heightAnchor.constraint(equalToConstant: 548),
        ])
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
    
    private func toggleViewVisibility(currentView: NSView, otherViews: [NSView]) {
        // 隐藏其他视图
        for view in otherViews {
            if !view.isHidden {
                view.isHidden = true
                view.layer?.isHidden = true
            }
        }
        
        // 切换当前视图的显示状态
        currentView.isHidden = !currentView.isHidden
        currentView.layer?.isHidden = currentView.isHidden
    }

    @objc private func handleRightClickSettingClicked() {
        toggleViewVisibility(currentView: rightClickSettingView, otherViews: [preferencesView, tutorialView, activeAppView])
        
        // 更新窗口大小
        if let window = self.window {
            let newWidth = rightClickSettingView.isHidden ? 172.0 : 172.0 + 116.0 + 8.0 // 172是左侧视图的宽度，116是右侧视图的宽度，8是间距
            window.setContentSize(NSSize(width: newWidth, height: window.frame.height))
        }
    }
    
    @objc private func handlePreferencesClicked() {
        toggleViewVisibility(currentView: preferencesView, otherViews: [rightClickSettingView, tutorialView, activeAppView])
        
        // 更新窗口大小
        if let window = self.window {
            let newWidth = preferencesView.isHidden ? 172.0 : 172.0 + 463.0 + 8.0 // 172是左侧视图的宽度，116是右侧视图的宽度，8是间距
            window.setContentSize(NSSize(width: newWidth, height: window.frame.height))
        }
    }
    
    @objc private func handleTutorialClicked() {
        toggleViewVisibility(currentView: tutorialView, otherViews: [rightClickSettingView, preferencesView, activeAppView])
        
        // 更新窗口大小
        if let window = self.window {
            let newWidth = tutorialView.isHidden ? 172.0 : 172.0 + 463.0 + 8.0 // 172是左侧视图的宽度，116是右侧视图的宽度，8是间距
            window.setContentSize(NSSize(width: newWidth, height: window.frame.height))
        }
    }
    
    @objc private func handleActiveAppClicked() {
        toggleViewVisibility(currentView: activeAppView, otherViews: [rightClickSettingView, preferencesView, tutorialView])
        
        // 更新窗口大小
        if let window = self.window {
            let newWidth = activeAppView.isHidden ? 172.0 : 172.0 + 463.0 + 8.0 // 172是左侧视图的宽度，116是右侧视图的宽度，8是间距
            window.setContentSize(NSSize(width: newWidth, height: window.frame.height))
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}
