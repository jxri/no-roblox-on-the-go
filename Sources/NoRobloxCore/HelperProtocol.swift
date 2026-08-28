import Foundation
public enum HelperInfo {
    public static let machServiceName = "com.norobloxonthego.helper"
    public static let plistName = "com.norobloxonthego.helper.plist"
    public static let teamID = "WL744SCQ4U"
    public static let responderPort: UInt16 = 5335
    public static let version = 3
}
@objc public protocol HelperProtocol {
    func enableBlocking(withReply reply: @escaping (_ ok: Bool, _ error: String?) -> Void)
    func disableBlocking(withReply reply: @escaping (_ ok: Bool, _ error: String?) -> Void)
    func getStatus(withReply reply: @escaping (
        _ isBlocking: Bool,
        _ policyRaw: String,
        _ trusted: [String],
        _ currentNetworkID: String?,
        _ currentTrusted: Bool,
        _ version: Int
    ) -> Void)
    func setPolicy(_ policyRaw: String, withReply reply: @escaping (_ ok: Bool) -> Void)
    func trustCurrentNetwork(withReply reply: @escaping (_ ok: Bool, _ networkID: String?) -> Void)
    func removeTrustedNetwork(_ networkID: String, withReply reply: @escaping (_ ok: Bool) -> Void)
    func shutdownForUpdate(withReply reply: @escaping () -> Void)
}