import AppKit

public enum OverlayKind {
    case emoji(String)
    case sfSymbol(String)
}

public struct CustomIconSpec {
    public let themeColor: NSColor
    public let overlay: OverlayKind?
    public let overlayPointSize: CGFloat
    public let overlayOffsetY: CGFloat
    public let canvasSize: NSSize
    
    public init(themeColor: NSColor,
                overlay: OverlayKind?,
                overlayPointSize: CGFloat = 25,
                overlayOffsetY: CGFloat = 8,
                canvasSize: NSSize = NSSize(width: 256, height: 256)) {
        self.themeColor = themeColor
        self.overlay = overlay
        self.overlayPointSize = overlayPointSize
        self.overlayOffsetY = overlayOffsetY
        self.canvasSize = canvasSize
    }
}

public enum CustomIconRenderer {
    /// 渲染最终图标为 NSImage（PNG 可写）
    public static func render(spec: CustomIconSpec) -> NSImage? {
        let size = spec.canvasSize
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(size.width),
            pixelsHigh: Int(size.height),
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else { return nil }

        let image = NSImage(size: size)
        image.addRepresentation(rep)

        NSGraphicsContext.saveGraphicsState()
        guard let ctx = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
        NSGraphicsContext.current = ctx

        // 背景透明
        ctx.cgContext.clear(NSRect(origin: .zero, size: size))

        // 1) 绘制基础文件夹图像（资源名："folderIcon"）
        if let base = NSImage(named: "folderIcon")?.copy() as? NSImage {
            // 计算缩放适配
            let baseTargetRect = fitRect(aspectSize: base.size, into: NSRect(origin: .zero, size: size), inset: 32)
            // 先绘制本体
            base.draw(in: baseTargetRect, from: .zero, operation: .sourceOver, fraction: 1)
            // 再覆盖一层主题色进行着色（近似 colorMultiply）
            spec.themeColor.setFill()
            NSBezierPath(rect: baseTargetRect).fill(using: .sourceAtop)
        }

        // 2) 叠加图标（emoji 或 SF Symbol）
        if let overlay = spec.overlay {
            switch overlay {
            case .emoji(let ch):
                let fontSize = spec.overlayPointSize * (spec.canvasSize.width / 100.0)
                let font = NSFont.systemFont(ofSize: fontSize)
                let attr: [NSAttributedString.Key: Any] = [
                    .font: font
                ]
                let str = NSAttributedString(string: ch, attributes: attr)
                let strSize = str.size()
                let x = (size.width - strSize.width) / 2.0
                let y = (size.height - strSize.height) / 2.0 - spec.overlayOffsetY
                str.draw(in: NSRect(x: x, y: y, width: strSize.width, height: strSize.height))

            case .sfSymbol(let name):
                let pointSize = spec.overlayPointSize * (spec.canvasSize.width / 100.0)
                let config = NSImage.SymbolConfiguration(pointSize: pointSize, weight: .regular)
                if var symbol = NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(config) {
                    symbol = symbol.withTintColor(.black, renderingMode: .alwaysTemplate)
                    let imgSize = symbol.size
                    let x = (size.width - imgSize.width) / 2.0
                    let y = (size.height - imgSize.height) / 2.0 - spec.overlayOffsetY
                    // 以 30% 不透明度绘制
                    symbol.draw(in: NSRect(x: x, y: y, width: imgSize.width, height: imgSize.height), from: .zero, operation: .sourceOver, fraction: 0.3)
                }
            }
        }

        ctx.flushGraphics()
        NSGraphicsContext.current = nil
        NSGraphicsContext.restoreGraphicsState()
        return image
    }

    /// 保存为 PNG 到 App Group 目录，返回写入 URL
    public static func savePNGToAppGroup(image: NSImage, fileName: String? = nil) throws -> URL {
        guard let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.32PM2B225A.MacGo.RightMenu") else {
            throw NSError(domain: "CustomIconRenderer", code: -1, userInfo: [NSLocalizedDescriptionKey: "无法获取App Group目录"])
        }
        let dir = container.appendingPathComponent("CustomIcons", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true, attributes: nil)
        }
        let name = (fileName ?? UUID().uuidString) + ".png"
        let url = dir.appendingPathComponent(name)
        guard let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff), let data = rep.representation(using: .png, properties: [:]) else {
            throw NSError(domain: "CustomIconRenderer", code: -2, userInfo: [NSLocalizedDescriptionKey: "PNG 编码失败"])
        }
        try data.write(to: url)
        return url
    }

    /// 将图像直接应用为某个文件/文件夹的自定义图标（无需生成 .icns）
    public static func applyAsFileIcon(_ image: NSImage, to fileURL: URL) throws {
        let ok = NSWorkspace.shared.setIcon(image, forFile: fileURL.path, options: [])
        if !ok {
            throw NSError(domain: "CustomIconRenderer", code: -3, userInfo: [NSLocalizedDescriptionKey: "设置文件图标失败"])
        }
    }

    // 计算按比例适配到画布的目标矩形，可加内边距 inset
    private static func fitRect(aspectSize: NSSize, into bounds: NSRect, inset: CGFloat) -> NSRect {
        let target = bounds.insetBy(dx: inset, dy: inset)
        let rw = target.width / max(aspectSize.width, 1)
        let rh = target.height / max(aspectSize.height, 1)
        let scale = min(rw, rh)
        let w = aspectSize.width * scale
        let h = aspectSize.height * scale
        let x = target.midX - w/2
        let y = target.midY - h/2
        return NSRect(x: x, y: y, width: w, height: h)
    }
}


