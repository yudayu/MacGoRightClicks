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
        
        // 设置渐变背景 - 使用bounds而不是固定尺寸
//        let gradientLayer = CAGradientLayer()
//        gradientLayer.frame = self.bounds
//        gradientLayer.cornerRadius = 8
//        gradientLayer.colors = [
//            NSColor(red: 0.858, green: 0.897, blue: 0.946, alpha: 1).cgColor,
//            NSColor(red: 0.964, green: 0.938, blue: 0.926, alpha: 1).cgColor
//        ]
//        gradientLayer.locations = [0, 1]
//        gradientLayer.startPoint = CGPoint(x: -0.33, y: 0.03)
//        gradientLayer.endPoint = CGPoint(x: 1.31, y: 1.0)
//        self.layer?.addSublayer(gradientLayer)
        
        self.layer?.backgroundColor = NSColor(red: 0.965, green: 0.965, blue: 0.965, alpha: 0.84).cgColor
        
        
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
