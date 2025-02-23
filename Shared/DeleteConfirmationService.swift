import Cocoa

@objc public protocol DeleteConfirmationProtocol {
    func confirmDeletion(urls: [URL], reply: @escaping (Bool) -> Void)
}

class DeleteConfirmationService: NSObject, DeleteConfirmationProtocol {
    func confirmDeletion(urls: [URL], reply: @escaping (Bool) -> Void) {
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.messageText = "确认删除"
            alert.informativeText = "您确定要永久删除选中的\(urls.count)个项目吗？此操作不可撤销。"
            alert.alertStyle = .warning
            alert.addButton(withTitle: "删除")
            alert.addButton(withTitle: "取消")
            
            let response = alert.runModal()
            reply(response == .alertFirstButtonReturn)
        }
    }
} 
