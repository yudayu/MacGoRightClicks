import Foundation

class ConfirmationServiceDelegate: NSObject, NSXPCListenerDelegate {
    func listener(_ listener: NSXPCListener, shouldAcceptNewConnection newConnection: NSXPCConnection) -> Bool {
        NSLog("XPC Service: 收到新连接请求")
        
        // 配置接口
        newConnection.exportedInterface = NSXPCInterface(with: ConfirmationProtocol.self)
        
        // 创建并设置服务实例
        let exportedObject = ConfirmationService()
        newConnection.exportedObject = exportedObject
        
        // 设置错误处理
        newConnection.invalidationHandler = {
            NSLog("XPC Service: 连接已失效")
        }
        
        newConnection.interruptionHandler = {
            NSLog("XPC Service: 连接被中断")
        }
        
        // 启动连接
        newConnection.resume()
        
        NSLog("XPC Service: 连接配置完成")
        return true
    }
} 