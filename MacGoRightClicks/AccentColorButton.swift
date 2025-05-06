//
//  AccentColorButton.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/5/1.
//


import Cocoa

class AccentColorButton: NSButton {
    var imageTextSpacing: CGFloat = 3.0
    var padding: NSEdgeInsets = NSEdgeInsets(top: 0, left: 6, bottom: 0, right: 6)

    private var isHovering = false
    private var isPressing = false
    private var trackingArea: NSTrackingArea?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        self.cell = NoDefaultDrawingButtonCell()
        isBordered = false
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        self.cell = NoDefaultDrawingButtonCell()
        isBordered = false
        setup()
    }
    
    // 更新按钮尺寸以适应内边距
    override var intrinsicContentSize: NSSize {
           var size = super.intrinsicContentSize
           size.width += padding.left + padding.right
           size.height += padding.top + padding.bottom
           return size
    }

    private func setup() {
        isBordered = false
        wantsLayer = true
        focusRingType = .none
        setButtonType(.momentaryChange)
        font = NSFont.systemFont(ofSize: 14, weight: .medium)

        NotificationCenter.default.addObserver(self,
                                               selector: #selector(appFocusChanged),
                                               name: NSApplication.didBecomeActiveNotification,
                                               object: nil)
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(appFocusChanged),
                                               name: NSApplication.didResignActiveNotification,
                                               object: nil)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let oldArea = trackingArea {
            removeTrackingArea(oldArea)
        }

        let options: NSTrackingArea.Options = [.mouseEnteredAndExited, .activeInActiveApp, .inVisibleRect]
        trackingArea = NSTrackingArea(rect: bounds,
                                      options: options,
                                      owner: self,
                                      userInfo: nil)
        addTrackingArea(trackingArea!)
    }

    override func mouseEntered(with event: NSEvent) {
        isHovering = true
        needsDisplay = true
    }

    override func mouseExited(with event: NSEvent) {
        isHovering = false
        needsDisplay = true
    }

    override func mouseDown(with event: NSEvent) {
        isPressing = true
        needsDisplay = true
        super.mouseDown(with: event)
        isPressing = false
        needsDisplay = true
    }

    override var isEnabled: Bool {
        didSet {
            needsDisplay = true
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        let cornerRadius: CGFloat = 4.0
        let path = NSBezierPath(roundedRect: bounds, xRadius: cornerRadius, yRadius: cornerRadius)

        var baseColor = isEnabled ? NSColor.controlAccentColor : NSColor.gray
        if !NSApp.isActive {
            baseColor = baseColor.withAlphaComponent(0.4)
        }

        if isPressing {
            baseColor = baseColor.shadow(withLevel: 0.3) ?? baseColor
        } else if isHovering {
            baseColor = baseColor.highlight(withLevel: 0.2) ?? baseColor
        }

        baseColor.setFill()
        path.fill()

        let textColor: NSColor = isEnabled ? .white : .lightGray
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .left

        let font = self.font ?? NSFont.systemFont(ofSize: 14)
        let titleAttributes: [NSAttributedString.Key: Any] = [
            .foregroundColor: textColor,
            .font: font,
            .paragraphStyle: paragraphStyle
        ]

        let titleSize = title.size(withAttributes: titleAttributes)
        let imageSize = image?.size ?? .zero
//        let spacing: CGFloat = imageTextSpacing

        let totalContentWidth = titleSize.width + (image != nil ? (imageTextSpacing + imageSize.width) : 0)
        var contentOriginX = (bounds.width - totalContentWidth) / 2
        let centerY = bounds.height / 2

        if let image = image {
            let imageY = centerY - imageSize.height / 2
            var imageX: CGFloat = contentOriginX
            if imagePosition == .imageRight {
                imageX += titleSize.width + imageTextSpacing
            }
            image.draw(in: NSRect(x: imageX, y: imageY, width: imageSize.width, height: imageSize.height),
                       from: .zero,
                       operation: .sourceOver,
                       fraction: isEnabled ? 1.0 : 0.4,
                       respectFlipped: true,
                       hints: nil)
        }

        let titleX: CGFloat = imagePosition == .imageLeft
            ? (contentOriginX + (image != nil ? imageSize.width + imageTextSpacing : 0))
            : contentOriginX
        let titleY = centerY - titleSize.height / 2
        title.draw(in: NSRect(x: titleX, y: titleY, width: titleSize.width, height: titleSize.height),
                   withAttributes: titleAttributes)
    }

    @objc private func appFocusChanged() {
        needsDisplay = true
    }
}

class NoDefaultDrawingButtonCell: NSButtonCell {
    override func drawBezel(withFrame frame: NSRect, in controlView: NSView) {
        // 不绘制系统默认外观
    }

    override func drawInterior(withFrame frame: NSRect, in controlView: NSView) {
        // 不绘制系统图标和文字
    }
}

class InnerFrame: NSView {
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
        self.layer?.cornerRadius = 10.0
        updateAppearance()
    }
    
    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        updateAppearance()
    }
    
    private func updateAppearance() {
        guard let layer = self.layer else { return }
        
        // 使用自定义的resolvedColor函数获取当前外观下的颜色
        let color = self.resolvedColor(named: "InnerFrame")
        
        layer.backgroundColor = color.cgColor
        
        layer.masksToBounds = false
        layer.shadowColor = NSColor.black.withAlphaComponent(0.15).cgColor
        layer.shadowOffset = NSSize(width: 0, height: -10)
        layer.shadowRadius = 10
        layer.shadowOpacity = 1.0
    }
    
    // 自定义函数：根据当前外观模式从Assets中获取正确的颜色
    private func resolvedColor(named colorName: String) -> NSColor {
        // 判断当前外观模式
        let isDarkMode = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        
        // 设置当前上下文的外观，确保以正确的外观获取颜色
        //let originalAppearance = NSAppearance.current
        
        if isDarkMode {
            // 深色模式
            NSAppearance.current = NSAppearance(named: .darkAqua)
            if let darkColor = NSColor(named: colorName) {
                // 恢复原始外观
                //NSAppearance.current = originalAppearance
                return darkColor
            }
        } else {
            // 浅色模式
            NSAppearance.current = NSAppearance(named: .aqua)
            if let lightColor = NSColor(named: colorName) {
                // 恢复原始外观
                //NSAppearance.current = originalAppearance
                return lightColor
            }
        }
        
        // 恢复原始外观
        //NSAppearance.current = originalAppearance
        
        // 回退方案：如果无法获取指定颜色，返回默认颜色
        return isDarkMode ? NSColor(calibratedWhite: 0.2, alpha: 1.0) : NSColor(calibratedWhite: 0.95, alpha: 1.0)
    }
}
