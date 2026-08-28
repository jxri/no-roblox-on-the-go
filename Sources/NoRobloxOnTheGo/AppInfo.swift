import Foundation
enum AppInfo {
    static let displayName = "no roblox on the go"
    static let githubUser = "jxri"
    static let repoName = "no-roblox-on-the-go"
    static var repoURL: URL { URL(string: "https://github.com/\(githubUser)/\(repoName)")! }
    static var issuesURL: URL { repoURL.appendingPathComponent("issues") }
    static var releasesURL: URL { repoURL.appendingPathComponent("releases") }
    static var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }
}