import Foundation
public enum RobloxDomains {
    public static let all: [String] = [
        "roblox.com",
        "rbxcdn.com",
        "rbxinfra.com",
        "rbx.com",
        "roblox.cn",
    ]
    public static func apex(for name: String) -> String {
        for domain in all where name == domain || name.hasSuffix(".\(domain)") {
            return domain
        }
        return name
    }
}