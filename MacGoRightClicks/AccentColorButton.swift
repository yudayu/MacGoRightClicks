//
//  AccentColorButton.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/5/1.
//


import Cocoa

class AccentColorButton: NSButton {

    private var isHovering = false
    private var isPressing = false
    private var trackingArea: NSTrackingArea?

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

        let cornerRadius: CGFloat = 6.0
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

        // Title
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center

        let textColor: NSColor = isEnabled ? .white : .lightGray

        let attributes: [NSAttributedString.Key: Any] = [
            .foregroundColor: textColor,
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
