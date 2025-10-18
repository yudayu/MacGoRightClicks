import Foundation
import ServiceManagement
import Security

public enum HelperInstaller {
    public static let helperLabel = "com.MacGo.RightClicks.Helper"

    @discardableResult
    public static func installIfNeeded() throws -> Bool {
        var authRef: AuthorizationRef?
        let flags: AuthorizationFlags = [.interactionAllowed, .extendRights, .preAuthorize]
        let status = AuthorizationCreate(nil, nil, flags, &authRef)
        guard status == errAuthorizationSuccess, let auth = authRef else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }

        var cfError: Unmanaged<CFError>?
        let ok = SMJobBless(kSMDomainSystemLaunchd, helperLabel as CFString, auth, &cfError)
        if !ok {
            if let error = cfError?.takeRetainedValue() {
                throw error
            }
            throw NSError(domain: "SMJobBless", code: -1)
        }
        return ok
    }
}
