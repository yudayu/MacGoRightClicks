//
//  AccentColorButton.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/5/1.
//


import Cocoa

class AccentColorButton: NSButton {

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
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

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        let cornerRadius: CGFloat = 6.0
        let path = NSBezierPath(roundedRect: bounds, xRadius: cornerRadius, yRadius: cornerRadius)

        var accentColor = NSColor.controlAccentColor
        if !NSApp.isActive {
            accentColor = accentColor.withAlphaComponent(0.4)
        }

        accentColor.setFill()
        path.fill()

        // Draw title
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center

        let attributes: [NSAttributedString.Key: Any] = [
            .foregroundColor: NSColor.white,
            .font: font ?? NSFont.systemFont(ofSize: 14),
            .paragraphStyle: paragraphStyle
        ]

        let titleSize = title.size(withAttributes: attributes)
        let titleRect = NSRect(
            x: (bounds.width - titleSize.width) / 2,
            y: (bounds.height - titleSize.height) / 2,
            width: titleSize.width,
            height: titleSize.height
        )

        title.draw(in: titleRect, withAttributes: attributes)
    }

    @objc private func appFocusChanged() {
        needsDisplay = true
    }
}
