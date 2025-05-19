//
//  ImageCacheManager.swift
//  MacGoRightClicks
//
//  Created by Yu Dayu on 2025/5/19.
//


import AppKit

class ImageCacheManager {
    static let shared = ImageCacheManager()
    private let cache = NSCache<NSString, NSImage>()
    private let fileManager = FileManager.default

    private init() {}

    /// 获取图片（优先本地缓存，否则下载）
    func loadImage(from urlString: String, completion: @escaping (NSImage?) -> Void) {
        if let cached = cache.object(forKey: urlString as NSString) {
            completion(cached)
            return
        }
        // 本地磁盘缓存路径
        let cacheURL = localCacheURL(for: urlString)
        if fileManager.fileExists(atPath: cacheURL.path),
           let image = NSImage(contentsOf: cacheURL) {
            cache.setObject(image, forKey: urlString as NSString)
            completion(image)
            return
        }
        // 下载图片
        guard let url = URL(string: urlString) else {
            completion(nil)
            return
        }
        let task = URLSession.shared.dataTask(with: url) { data, response, error in
            if let error = error {
                print("图片下载错误: \(error)")
            }
            if let httpResponse = response as? HTTPURLResponse {
                print("图片下载响应: \(httpResponse.statusCode), url: \(url)")
            }
            var image: NSImage? = nil
            if let data = data, let img = NSImage(data: data) {
                image = img
                self.cache.setObject(img, forKey: urlString as NSString)
                try? data.write(to: cacheURL)
            }
            DispatchQueue.main.async {
                completion(image)
            }
        }
        task.resume()
    }

    /// 本地缓存路径
    private func localCacheURL(for urlString: String) -> URL {
        let caches = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first!
        let fileName = urlString.md5() + ".img"
        return caches.appendingPathComponent("MacGoImageCache").appendingPathComponent(fileName)
    }
}

// 字符串MD5扩展
import CommonCrypto
extension String {
    func md5() -> String {
        let str = self.cString(using: .utf8)!
        let strLen = CC_LONG(self.lengthOfBytes(using: .utf8))
        let digestLen = Int(CC_MD5_DIGEST_LENGTH)
        let result = UnsafeMutablePointer<UInt8>.allocate(capacity: digestLen)
        CC_MD5(str, strLen, result)
        let hash = NSMutableString()
        for i in 0..<digestLen {
            hash.appendFormat("%02x", result[i])
        }
        result.deallocate()
        return String(format: hash as String)
    }
}