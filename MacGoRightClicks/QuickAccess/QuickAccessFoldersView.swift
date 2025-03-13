//
//  QuickAccessFoldersView.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/13.
//

import Cocoa

class QuickAccessFoldersView: NSView {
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
        
        // 设置圆角
        self.layer?.cornerRadius = 8
        
        // 设置渐变背景
        let gradientLayer = CAGradientLayer()
        gradientLayer.frame = CGRect(x: 0, y: 0, width: 558, height: 660)
        gradientLayer.cornerRadius = 8  // 渐变层也需要圆角
        gradientLayer.colors = [
            NSColor(red: 0.858, green: 0.897, blue: 0.946, alpha: 1).cgColor,
            NSColor(red: 0.946, green: 0.938, blue: 0.926, alpha: 1).cgColor,
        ]
        gradientLayer.locations = [0, 1]
        gradientLayer.startPoint = CGPoint(x: 1.31, y: 0.03)
        gradientLayer.endPoint = CGPoint(x: -0.33, y: 1.0)
        self.layer?.addSublayer(gradientLayer)
    }
}

