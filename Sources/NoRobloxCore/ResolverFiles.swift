import Foundation
public enum ResolverFiles {
    public static let directory = "/etc/resolver"
    public static var isBlocking: Bool {
        guard let first = RobloxDomains.all.first else { return false }
        return FileManager.default.fileExists(atPath: "\(directory)/\(first)")
    }
    public static func enable() throws {
        try FileManager.default.createDirectory(atPath: directory, withIntermediateDirectories: true)
        let contents = "nameserver 127.0.0.1\nport \(HelperInfo.responderPort)\n"
        for domain in RobloxDomains.all {
            try contents.write(toFile: "\(directory)/\(domain)", atomically: true, encoding: .utf8)
        }
        flushDNSCache()
    }
    public static func disable() throws {
        for domain in RobloxDomains.all {
            let path = "\(directory)/\(domain)"
            if FileManager.default.fileExists(atPath: path) {
                try FileManager.default.removeItem(atPath: path)
            }
        }
        flushDNSCache()
    }
    private static func flushDNSCache() {
        run("/usr/bin/dscacheutil", ["-flushcache"])
        run("/usr/bin/killall", ["-HUP", "mDNSResponder"])
    }
    private static func run(_ launchPath: String, _ arguments: [String]) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: launchPath)
        process.arguments = arguments
        try? process.run()
        process.waitUntilExit()
    }
}