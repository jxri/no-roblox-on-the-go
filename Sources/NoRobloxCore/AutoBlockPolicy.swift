import Foundation
public enum AutoBlockPolicy: String, CaseIterable, Identifiable, Sendable {
    case manual
    case untrusted
    case always
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .manual: return "Manual only"
        case .untrusted: return "Block on untrusted networks"
        case .always: return "Always block"
        }
    }
    public var detail: String {
        switch self {
        case .manual: return "You turn blocking on and off yourself from the menu bar."
        case .untrusted: return "Automatically block on any network you haven't marked as trusted; allow on your trusted networks."
        case .always: return "Keep Roblox blocked on every network, all the time."
        }
    }
}