//
//  RightClickSettingView.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//

import Cocoa

class RightClickSettingView: NSView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupView()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
    }
    
    private func setupView() {
        self.wantsLayer = true
        self.layer?.cornerRadius = 10
        self.layer?.backgroundColor = NSColor(red: 0.965, green: 0.965, blue: 0.965, alpha: 0.84).cgColor
        
        // 创建 NSVisualEffectView
        let visualEffectView = NSVisualEffectView(frame: self.bounds)
        visualEffectView.wantsLayer = true

        // 设置模糊效果
        visualEffectView.blendingMode = .behindWindow  // 设定模糊效果类型
        visualEffectView.material = .titlebar     // 选择适当的材质效果，例如 .light, .dark, .titlebar, .fullScreenUI 等
        visualEffectView.state = .followsWindowActiveState              // 激活毛玻璃效果（可用 .inactive，或 .active）

        // 添加到当前视图
        self.addSubview(visualEffectView)

        // 设置毛玻璃视图层级，确保它在最上层
        self.layer?.insertSublayer(visualEffectView.layer!, at: 0)
        
        // 添加frame变化通知
        NotificationCenter.default.addObserver(self, selector: #selector(viewFrameChanged), name: NSView.frameDidChangeNotification, object: self)
    }
    
    @objc private func viewFrameChanged() {
        // 更新渐变层尺寸
        if let gradientLayer = self.layer?.sublayers?.first as? CAGradientLayer {
            gradientLayer.frame = self.bounds
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}
