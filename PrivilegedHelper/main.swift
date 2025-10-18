import Foundation

private func triggerFullDiskAccessCandidate() {
    let candidatePaths: [String] = [
        "/Library/Application Support/com.apple.TCC/TCC.db",
        "/private/var/db/locationd/clients.plist",
        "/private/var/db/ConfigurationProfiles/EffectiveUserSettings.plist"
    ]

    for path in candidatePaths {
        _ = try? FileManager.default.attributesOfItem(atPath: path)
        _ = try? FileManager.default.contentsOfDirectory(atPath: (path as NSString).deletingLastPathComponent)
    }
}

@_cdecl("main")
public func main() -> Int32 {
    // 尝试访问受 TCC(FDA) 保护的系统路径，以便将 Helper 加入候选列表
    triggerFullDiskAccessCandidate()
    // 保持 Helper 常驻运行，后续可改为 XPC 实现
    RunLoop.current.run()
    return 0
}
