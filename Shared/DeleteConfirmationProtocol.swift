import Foundation

@objc public protocol DeleteConfirmationProtocol {
    func confirmDeletion(urls: [URL], reply: @escaping (Bool) -> Void)
} 