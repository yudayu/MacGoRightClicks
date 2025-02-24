//
//  main.swift
//  ConfirmationService
//
//  Created by Yu Dayu on 2025/2/24.
//

import Foundation

NSLog("XPC Service: 启动")

// 创建服务代理
let delegate = ConfirmationServiceDelegate()

// 创建监听器
let listener = NSXPCListener.service()
listener.delegate = delegate

// 开始监听
NSLog("XPC Service: 开始监听连接请求")
listener.resume()

// 运行主循环
RunLoop.current.run()

/*

 To use this service from an app or other process, use XPCSession to establish a connection to the service.
 
    do {
        session = try XPCSession(xpcService: "dayu.ConfirmationService")
    } catch {
        print("Failed to connect to listener, error: \(error)")
    }

 Once you have a connection to the service, create a Codable request and send it to the service.

    do {
        let request = CalculationRequest(firstNumber: 23, secondNumber: 19)
        let reply = try session.sendSync(request)
        let response = try reply.decode(as: CalculationResponse.self)

        DispatchQueue.main.async {
            print("Received response with result: \(response.result)")
        }
    } catch {
        print("Failed to send message or decode reply: \(error.localizedDescription)")
    }

 When you're done using the connection, cancel it by doing the following:
 
    session.cancel(reason: "Done with calculation")

 */
