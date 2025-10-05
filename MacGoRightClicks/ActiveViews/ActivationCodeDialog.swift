//
//  ActivationCodeDialog.swift
//  MacGoRightClicks
//
//  Created by Assistant on 2025/1/15.
//

import SwiftUI
import AppKit

struct ActivationCodeDialog: View {
    @Binding var isPresented: Bool
    let onActivationCodeSubmitted: (String, String) -> Void
    
    @State private var email: String = ""
    @State private var activationCode: String = ""
    
    var body: some View {
        ZStack(alignment: .topTrailing) {
            VStack(spacing: 0) {
                // 标题
                Text("请输入激活码激活软件")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.primary)
                    .padding(.top, 10)
            
            
            // 输入区域
            VStack(spacing: 16) {
                // 授权邮箱输入框
                TextField("授权邮箱", text: $email)
                    .font(.system(size: 14))
                    .foregroundColor(.primary)
                    .padding(.horizontal, 12)
                    .frame(height: 44)
                    .textFieldStyle(PlainTextFieldStyle())
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.secondary.opacity(0.1))
                    )
                
                // 激活码输入框
                TextField("激活码", text: $activationCode)
                    .font(.system(size: 14))
                    .foregroundColor(.primary)
                    .padding(.horizontal, 12)
                    .frame(height: 44)
                    .textFieldStyle(PlainTextFieldStyle())
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.secondary.opacity(0.1))
                    )
            }
            .padding(.top,48)
            .padding(.horizontal, 32)
            
            // 确定按钮
            Button("确定") {
                if !email.isEmpty && !activationCode.isEmpty {
                    onActivationCodeSubmitted(email, activationCode)
                    isPresented = false
                }
            }
            .font(.system(size: 13))
            .buttonStyle(ActivationConfirmButtonStyle())
            .disabled(email.isEmpty || activationCode.isEmpty)
            .padding(.horizontal, 32)
            .padding(.top, 32)
            
            // 购买链接信息
            VStack(alignment: .leading, spacing: 4) {
                HStack() {
                Text("没有激活码?请点击下方链接前往购买")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.leading)
                    Spacer()
                }
                
                HStack() {
                Button(action: {
                    // 打开购买链接
                    if let url = URL(string: "https://www.macgopro.com/rightflow/buy") {
                        NSWorkspace.shared.open(url)
                    }
                }) {
                    Text(AttributedString("前往购买激活码", attributes: AttributeContainer([
                        .font: NSFont.systemFont(ofSize: 14),
                        .foregroundColor: NSColor.controlTextColor,
                        .underlineStyle: NSUnderlineStyle.single.rawValue,
                        .baselineOffset: 2.0
                    ])))
                }
                .buttonStyle(PlainButtonStyle())
                Spacer()
                }
            }
            .padding(.horizontal, 32)
            .padding(.top, 40)
            }
            .frame(width: 400, height: 432)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(.regularMaterial)
                    .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
            )
            
            // 关闭按钮 - 绝对定位在右上角
            Button(action: {
                isPresented = false
            }) {
                Image(systemName: "xmark.circle")
                    .font(.system(size: 20))
                    .foregroundColor(.secondary)
            }
            .buttonStyle(PlainButtonStyle())
            .padding(.top, 10)
            .padding(.trailing, 10)
        }
    }
}

// MARK: - 激活确认按钮样式
struct ActivationConfirmButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13))
            .foregroundColor(.white)
            .frame(height: 32)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(configuration.isPressed ? Color(red: 0.2, green: 0.7, blue: 0.2) : Color(red: 0.2, green: 0.8, blue: 0.2))
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

#Preview("深色模式") {
    ActivationCodeDialog(isPresented: .constant(true)) { email, code in
        print("Email: \(email), Code: \(code)")
    }
    .preferredColorScheme(.dark)
}

#Preview("浅色模式") {
    ActivationCodeDialog(isPresented: .constant(true)) { email, code in
        print("Email: \(email), Code: \(code)")
    }
    .preferredColorScheme(.light)
}
