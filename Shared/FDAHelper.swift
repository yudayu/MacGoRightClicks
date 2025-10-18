import Foundation

public enum FDAHelper {
    // 与 AppDelegate 保持一致的路径集合
    private static func candidatePaths() -> [String] {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return [
            "\(home)/Library/Messages/chat.db",
            "\(home)/Library/Messages",
            "\(home)/Library/Mail",
            "\(home)/Library/Calendars",
            "/private/var/db",
            "/System/Volumes/Data/private/var/db"
        ]
    }

    // 触发主 App 进入 FDA 候选
    public static func triggerCandidate() {
        let fm = FileManager.default
        for rawPath in candidatePaths() {
            let path = (rawPath as NSString).expandingTildeInPath
            var isDirectory: ObjCBool = false
            if fm.fileExists(atPath: path, isDirectory: &isDirectory) {
                if isDirectory.boolValue {
                    _ = try? fm.contentsOfDirectory(atPath: path)
                } else {
                    _ = try? fm.attributesOfItem(atPath: path)
                    _ = try? Data(contentsOf: URL(fileURLWithPath: path), options: .mappedIfSafe)
                }
            } else {
                let parent = (path as NSString).deletingLastPathComponent
                _ = try? fm.contentsOfDirectory(atPath: parent)
            }
        }
    }

    // 检测是否已有 FDA 权限
    public static func hasFullDiskAccess() -> Bool {
        let fm = FileManager.default
        for rawPath in candidatePaths() {
            let path = (rawPath as NSString).expandingTildeInPath
            var isDirectory: ObjCBool = false
            if fm.fileExists(atPath: path, isDirectory: &isDirectory) {
                do {
                    if isDirectory.boolValue {
                        _ = try fm.contentsOfDirectory(atPath: path)
                    } else {
                        _ = try fm.attributesOfItem(atPath: path)
                    }
                } catch {
                    if isPermissionDenied(error) { return false }
                }
            } else {
                let parent = (path as NSString).deletingLastPathComponent
                do { _ = try fm.contentsOfDirectory(atPath: parent) } catch {
                    if isPermissionDenied(error) { return false }
                }
            }
        }
        return true
    }

    private static func isPermissionDenied(_ error: Error) -> Bool {
        let nsError = error as NSError
        if nsError.domain == NSCocoaErrorDomain && nsError.code == NSFileReadNoPermissionError { return true }
        let desc = nsError.localizedDescription.lowercased()
        return desc.contains("operation not permitted") || desc.contains("permission")
    }
}
