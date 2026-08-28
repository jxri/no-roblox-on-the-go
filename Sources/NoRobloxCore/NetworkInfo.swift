import Foundation
/// Identifies the current network by its default gateway's MAC address, which
/// needs no permission (reading the Wi-Fi SSID would require Location access).
public enum NetworkInfo {
    public static func currentNetworkID() -> String? {
        guard let gateway = defaultGatewayIP() else { return nil }
        return gatewayMAC(for: gateway)
    }
    public static func shortLabel(for networkID: String) -> String {
        let parts = networkID.split(separator: ":")
        guard parts.count >= 3 else { return networkID }
        return parts.suffix(3).joined(separator: ":")
    }
    static func defaultGatewayIP() -> String? {
        let out = shell("/sbin/route", ["-n", "get", "default"])
        for line in out.split(separator: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("gateway:") {
                let ip = trimmed
                    .replacingOccurrences(of: "gateway:", with: "")
                    .trimmingCharacters(in: .whitespaces)
                return ip.contains(".") || ip.contains("::") ? ip : nil
            }
        }
        return nil
    }
    static func gatewayMAC(for ip: String) -> String? {
        _ = shell("/sbin/ping", ["-c", "1", "-t", "1", ip])
        let out = shell("/usr/sbin/arp", ["-n", ip])
        guard let atRange = out.range(of: " at ") else { return nil }
        let after = out[atRange.upperBound...]
        guard let token = after.split(separator: " ").first else { return nil }
        let mac = String(token)
        guard mac.contains(":"), !mac.contains("incomplete") else { return nil }
        return normalizeMAC(mac)
    }
    static func normalizeMAC(_ mac: String) -> String {
        mac.split(separator: ":")
            .map { octet -> String in
                let s = octet.lowercased()
                return s.count == 1 ? "0\(s)" : String(s)
            }
            .joined(separator: ":")
    }
    private static func shell(_ launchPath: String, _ arguments: [String]) -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: launchPath)
        process.arguments = arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        do {
            try process.run()
        } catch {
            return ""
        }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return String(data: data, encoding: .utf8) ?? ""
    }
}