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
        
        // 创建 NSVisualEffectView
        let visualEffectView = NSVisualEffectView(frame: self.bounds)
        visualEffectView.autoresizingMask = [.width, .height]  // 保证自动调整大小
        
        // 设置模糊效果
        visualEffectView.blendingMode = .behindWindow  // 改为 withinWindow 以增强模糊效果
        visualEffectView.material = .hudWindow  // 使用 hudWindow 材质提供更明显的模糊效果
        visualEffectView.state = .active  // 激活毛玻璃效果
        visualEffectView.wantsLayer = true  // 确保有图层支持
        visualEffectView.alphaValue = 0.9
        
        // 将 NSVisualEffectView 添加到当前视图中
        self.addSubview(visualEffectView, positioned: .below, relativeTo: nil)
        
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
