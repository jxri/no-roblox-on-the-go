import Foundation
public struct HelperConfig: Codable, Sendable {
    public var policyRaw: String
    public var trusted: [String]
    public init(policyRaw: String = AutoBlockPolicy.manual.rawValue, trusted: [String] = []) {
        self.policyRaw = policyRaw
        self.trusted = trusted
    }
    public var policy: AutoBlockPolicy { AutoBlockPolicy(rawValue: policyRaw) ?? .manual }
}
public enum HelperConfigStore {
    public static let directory = "/Library/Application Support/no roblox on the go"
    public static var path: String { "\(directory)/config.json" }
    public static func load() -> HelperConfig {
        guard let data = FileManager.default.contents(atPath: path),
              let config = try? JSONDecoder().decode(HelperConfig.self, from: data) else {
            return HelperConfig()
        }
        return config
    }
    public static func save(_ config: HelperConfig) {
        try? FileManager.default.createDirectory(atPath: directory, withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(config) {
            try? data.write(to: URL(fileURLWithPath: path))
        }
    }
}