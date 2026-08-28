import Foundation
import SwiftUI
import NoRobloxCore
@MainActor
final class AppModel: ObservableObject {
    static let shared = AppModel()
    @Published private(set) var isBlocking: Bool
    @Published private(set) var isBusy = false
    @Published var errorMessage: String?
    @Published private(set) var sessionBlocked = 0
    @Published private(set) var lastBlocked: String?
    let sessionStart = Date()
    @Published private(set) var totalBlocked: Int
    @Published private(set) var topDomain: (domain: String, count: Int)?
    @Published private(set) var trackingSince: Date?
    private let resolver = DNSResolver(port: HelperInfo.responderPort)
    init() {
        isBlocking = ResolverFiles.isBlocking
        let stats = StatsStore.shared.data
        totalBlocked = stats.totalBlocked
        trackingSince = stats.firstSeen
        topDomain = StatsStore.shared.topDomain
        resolver.onBlocked = { [weak self] name in
            guard let self else { return }
            StatsStore.shared.recordBlocked(name: name)
            self.sessionBlocked += 1
            self.lastBlocked = name
            self.totalBlocked = StatsStore.shared.data.totalBlocked
            self.topDomain = StatsStore.shared.topDomain
            if self.trackingSince == nil { self.trackingSince = StatsStore.shared.data.firstSeen }
        }
        if isBlocking {
            resolver.start()
        }
        Task { await Helper.shared.reloadIfStale() }
    }
    func toggle() {
        Task { await setBlocking(!isBlocking) }
    }
    func resetStats() {
        StatsStore.shared.reset()
        sessionBlocked = 0
        lastBlocked = nil
        totalBlocked = 0
        topDomain = nil
        trackingSince = nil
    }
    func flush() {
        StatsStore.shared.save()
    }
    private func setBlocking(_ shouldBlock: Bool) async {
        guard !isBusy else { return }
        isBusy = true
        errorMessage = nil
        defer { isBusy = false }
        do {
            if shouldBlock {
                try await Helper.shared.enableBlocking()
                resolver.start()
                isBlocking = true
            } else {
                try await Helper.shared.disableBlocking()
                resolver.stop()
                isBlocking = false
            }
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            isBlocking = ResolverFiles.isBlocking
        }
    }
}