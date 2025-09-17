import AppKit

/// 从指定 bundle identifier 获取清晰图标并保存为 PNG
/// - Parameters:
///   - bundleIdentifier: 应用的 Bundle Identifier
///   - url: 目标 PNG 写入路径（沙盒内）
///   - targetSize: 目标尺寸，默认 64x64
func saveAppIcon(bundleIdentifier: String, to url: URL, targetSize: NSSize = NSSize(width: 64, height: 64)) {
    guard let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) else {
        print("找不到应用：\\(bundleIdentifier)")
        return
    }

    let icon = NSWorkspace.shared.icon(forFile: appURL.path)

    // 设置目标大小
    icon.size = targetSize

    // 渲染到新的 bitmap
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: Int(targetSize.width),
        pixelsHigh: Int(targetSize.height),
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )

    NSGraphicsContext.saveGraphicsState()
    if let rep = rep, let context = NSGraphicsContext(bitmapImageRep: rep) {
        NSGraphicsContext.current = context
        icon.draw(
            in: NSRect(origin: .zero, size: targetSize),
            from: .zero,
            operation: .copy,
            fraction: 1.0
        )
        context.flushGraphics()
        NSGraphicsContext.current = nil
    }
    NSGraphicsContext.restoreGraphicsState()

    if let data = rep?.representation(using: .png, properties: [:]) {
        try? data.write(to: url)
    }
}



