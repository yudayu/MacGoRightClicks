//
//  ContexMenuSettingsView.swift
//  MacGoContextMenu
//
//  Created by Yu Dayu on 2025/2/14.
//

import Cocoa

class ContexMenuSettingsView: NSView {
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
        
        // 设置渐变背景
        let gradientLayer = CAGradientLayer()
        gradientLayer.frame = bounds
        gradientLayer.cornerRadius = 8
        gradientLayer.colors = [
            NSColor(red: 0.858, green: 0.897, blue: 0.946, alpha: 1).cgColor,
            NSColor(red: 0.964, green: 0.938, blue: 0.926, alpha: 1).cgColor
        ]
        gradientLayer.locations = [0, 1]
        gradientLayer.startPoint = CGPoint(x: -0.33, y: 0.97)
        gradientLayer.endPoint = CGPoint(x: 1.31, y: 0)
        self.layer?.addSublayer(gradientLayer)
    }
}


