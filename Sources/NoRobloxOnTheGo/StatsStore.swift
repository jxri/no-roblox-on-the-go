import Foundation
import NoRobloxCore
final class StatsStore {
    static let shared = StatsStore()
    struct Data: Codable {
        var totalBlocked: Int = 0
        var domainCounts: [String: Int] = [:]
        var firstSeen: Date?
        var lastBlockedName: String?
        var lastBlockedAt: Date?
    }
    private(set) var data: Data
    private let key = "stats.v1"
    private let defaults = UserDefaults.standard
    private var pendingSave: DispatchWorkItem?
    private init() {
        if let raw = defaults.data(forKey: key),
           let decoded = try? JSONDecoder().decode(Data.self, from: raw) {
            data = decoded
        } else {
            data = Data()
        }
    }
    func recordBlocked(name: String) {
        let now = Date()
        if data.firstSeen == nil { data.firstSeen = now }
        data.totalBlocked += 1
        data.domainCounts[apex(for: name), default: 0] += 1
        data.lastBlockedName = name
        data.lastBlockedAt = now
        scheduleSave()
    }
    var topDomain: (domain: String, count: Int)? {
        data.domainCounts.max { $0.value < $1.value }.map { ($0.key, $0.value) }
    }
    func reset() {
        data = Data()
        pendingSave?.cancel()
        save()
    }
    private func apex(for name: String) -> String {
        for domain in RobloxDomains.all where name == domain || name.hasSuffix(".\(domain)") {
            return domain
        }
        return name
    }
    private func scheduleSave() {
        pendingSave?.cancel()
        let item = DispatchWorkItem { [weak self] in self?.save() }
        pendingSave = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: item)
    }
    func save() {
        if let raw = try? JSONEncoder().encode(data) {
            defaults.set(raw, forKey: key)
        }
    }
}