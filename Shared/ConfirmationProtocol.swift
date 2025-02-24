import Foundation

@objc public protocol ConfirmationProtocol {
    func confirmDeletion(urls: [URL], reply: @escaping (Bool) -> Void)
} 
