//
//  FileAttributesCache.swift
//  MacGoRightClicks
//
//  Created by AI Assistant on 2025/10/16.
//

import Foundation

/// 轻量文件属性缓存：缓存 size / creationDate / modificationDate，
/// 通过内存缓存与后台预热，避免在 SwiftUI 渲染期间触发磁盘 IO。
final class FileAttributesCache {
    struct Attributes: Sendable {
        let size: Int64
        let creationDate: Date
        let modificationDate: Date
    }

    static let shared = FileAttributesCache()

    private final class Box: NSObject {
        let value: Attributes
        init(_ value: Attributes) { self.value = value }
    }

    private let cache = NSCache<NSURL, Box>()
    private let ioQueue = DispatchQueue(label: "file-attributes-cache.io", qos: .utility)

    private init() {
        cache.countLimit = 50_000 // 足以容纳大多数扫描规模
        cache.totalCostLimit = 0 // 使用默认内存策略
    }
    
    /// 创建新的独立缓存实例
    init(independent: Bool) {
        cache.countLimit = 50_000 // 足以容纳大多数扫描规模
        cache.totalCostLimit = 0 // 使用默认内存策略
    }

    // MARK: - Public API

    func attributes(for url: URL) -> Attributes? {
        if let box = cache.object(forKey: url as NSURL) { return box.value }
        return nil
    }

    func size(for url: URL) -> Int64? { attributes(for: url)?.size }
    func creationDate(for url: URL) -> Date? { attributes(for: url)?.creationDate }
    func modificationDate(for url: URL) -> Date? { attributes(for: url)?.modificationDate }

    /// 同步获取大小（若未缓存则读取磁盘并缓存），适合在后台线程使用
    func sizeSync(for url: URL) -> Int64 {
        if let attrs = attributes(for: url) { return attrs.size }
        if let attrs = readAttributes(url) {
            cache.setObject(Box(attrs), forKey: url as NSURL)
            return attrs.size
        }
        return 0
    }

    /// 同步获取创建时间（若未缓存则读取磁盘并缓存），适合在后台线程使用
    func creationDateSync(for url: URL) -> Date {
        if let attrs = attributes(for: url) { return attrs.creationDate }
        if let attrs = readAttributes(url) {
            cache.setObject(Box(attrs), forKey: url as NSURL)
            return attrs.creationDate
        }
        return .distantPast
    }

    /// 异步确保缓存存在：若未缓存则后台读取并写入缓存。
    func ensureAttributesAsync(for url: URL) {
        if cache.object(forKey: url as NSURL) != nil { return }
        ioQueue.async { [weak self] in
            guard let self else { return }
            if self.cache.object(forKey: url as NSURL) != nil { return }
            if let attrs = self.readAttributes(url) {
                self.cache.setObject(Box(attrs), forKey: url as NSURL)
            }
        }
    }

    /// 预热一批 URL 的缓存，完成后回调（回调在主线程）。
    func prefetch(urls: [URL], completion: (() -> Void)? = nil) {
        guard !urls.isEmpty else { completion?(); return }
        // 控制并发，避免过多小 IO 抢占
        let group = DispatchGroup()
        let semaphore = DispatchSemaphore(value: 4)
        for url in urls {
            if cache.object(forKey: url as NSURL) != nil { continue }
            group.enter()
            ioQueue.async { [weak self] in
                defer { group.leave() }
                semaphore.wait()
                defer { semaphore.signal() }
                guard let self else { return }
                if self.cache.object(forKey: url as NSURL) == nil,
                   let attrs = self.readAttributes(url) {
                    self.cache.setObject(Box(attrs), forKey: url as NSURL)
                }
            }
        }
        group.notify(queue: .main) {
            completion?()
        }
    }
    
    /// 清理缓存，释放内存
    func clearCache() {
        cache.removeAllObjects()
    }

    // MARK: - Private

    private func readAttributes(_ url: URL) -> Attributes? {
        guard let dict = try? FileManager.default.attributesOfItem(atPath: url.path) else { return nil }
        let size = (dict[.size] as? NSNumber)?.int64Value ?? 0
        let created = (dict[.creationDate] as? Date) ?? .distantPast
        let modified = (dict[.modificationDate] as? Date) ?? .distantPast
        return Attributes(size: size, creationDate: created, modificationDate: modified)
    }
}
