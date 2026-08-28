import Foundation
import ServiceManagement
import NoRobloxCore
enum HelperError: LocalizedError {
    case needsApproval
    case registrationFailed(String)
    case connectionFailed
    case operationFailed(String)
    var errorDescription: String? {
        switch self {
        case .needsApproval:
            return "Allow “no roblox on the go” in System Settings ▸ General ▸ Login Items & Extensions (under “Allow in the Background”), then flip the switch again."
        case .registrationFailed(let m): return "Couldn't register the background helper: \(m)"
        case .connectionFailed: return "Couldn't reach the background helper."
        case .operationFailed(let m): return m
        }
    }
}
@MainActor
final class Helper {
    static let shared = Helper()
    private var service: SMAppService { SMAppService.daemon(plistName: HelperInfo.plistName) }
    private var connection: NSXPCConnection?
    var status: SMAppService.Status { service.status }
    func ensureReady() throws {
        switch service.status {
        case .enabled:
            return
        case .requiresApproval:
            SMAppService.openSystemSettingsLoginItems()
            throw HelperError.needsApproval
        case .notRegistered, .notFound:
            do {
                try service.register()
            } catch {
                SMAppService.openSystemSettingsLoginItems()
                throw HelperError.registrationFailed(error.localizedDescription)
            }
            if service.status != .enabled {
                SMAppService.openSystemSettingsLoginItems()
                throw HelperError.needsApproval
            }
        @unknown default:
            throw HelperError.needsApproval
        }
    }
    func unregister() {
        connection?.invalidate()
        connection = nil
        try? service.unregister()
    }
    private func liveConnection() -> NSXPCConnection {
        if let c = connection { return c }
        let c = NSXPCConnection(machServiceName: HelperInfo.machServiceName, options: .privileged)
        c.remoteObjectInterface = NSXPCInterface(with: HelperProtocol.self)
        c.invalidationHandler = { [weak self] in Task { @MainActor in self?.connection = nil } }
        c.interruptionHandler = { [weak self] in Task { @MainActor in self?.connection = nil } }
        c.resume()
        connection = c
        return c
    }
    private func call(_ body: @escaping (HelperProtocol, CheckedContinuation<Void, Error>) -> Void) async throws {
        let c = liveConnection()
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            guard let proxy = c.remoteObjectProxyWithErrorHandler({ error in
                cont.resume(throwing: HelperError.operationFailed(error.localizedDescription))
            }) as? HelperProtocol else {
                cont.resume(throwing: HelperError.connectionFailed)
                return
            }
            body(proxy, cont)
        }
    }
    func enableBlocking() async throws {
        try ensureReady()
        try await call { proxy, cont in
            proxy.enableBlocking { ok, err in
                ok ? cont.resume() : cont.resume(throwing: HelperError.operationFailed(err ?? "Failed to enable blocking."))
            }
        }
    }
    func disableBlocking() async throws {
        try ensureReady()
        try await call { proxy, cont in
            proxy.disableBlocking { ok, err in
                ok ? cont.resume() : cont.resume(throwing: HelperError.operationFailed(err ?? "Failed to disable blocking."))
            }
        }
    }
    private func callReturning<T>(_ body: @escaping (HelperProtocol, CheckedContinuation<T, Error>) -> Void) async throws -> T {
        let c = liveConnection()
        return try await withCheckedThrowingContinuation { (cont: CheckedContinuation<T, Error>) in
            guard let proxy = c.remoteObjectProxyWithErrorHandler({ error in
                cont.resume(throwing: HelperError.operationFailed(error.localizedDescription))
            }) as? HelperProtocol else {
                cont.resume(throwing: HelperError.connectionFailed)
                return
            }
            body(proxy, cont)
        }
    }
    func getStatus() async throws -> HelperStatus {
        try ensureReady()
        return try await callReturning { proxy, cont in
            proxy.getStatus { isBlocking, policyRaw, trusted, netID, curTrusted, version in
                cont.resume(returning: HelperStatus(
                    isBlocking: isBlocking,
                    policy: AutoBlockPolicy(rawValue: policyRaw) ?? .manual,
                    trusted: trusted,
                    currentNetworkID: netID,
                    currentTrusted: curTrusted,
                    version: version
                ))
            }
        }
    }
    private func shutdownDaemon() async throws {
        try await callReturning { (proxy, cont: CheckedContinuation<Void, Error>) in
            proxy.shutdownForUpdate { cont.resume() }
        }
    }
    func reloadIfStale() async {
        guard service.status == .enabled else { return }
        do {
            let status = try await getStatus()
            guard status.version < HelperInfo.version else { return }
            try? await shutdownDaemon()
            connection?.invalidate()
            connection = nil
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            _ = try? await getStatus()
        } catch {
        }
    }
    func setPolicy(_ policy: AutoBlockPolicy) async throws {
        try ensureReady()
        try await callReturning { (proxy, cont: CheckedContinuation<Void, Error>) in
            proxy.setPolicy(policy.rawValue) { ok in
                ok ? cont.resume() : cont.resume(throwing: HelperError.operationFailed("Failed to set policy."))
            }
        }
    }
    @discardableResult
    func trustCurrentNetwork() async throws -> String? {
        try ensureReady()
        return try await callReturning { (proxy, cont: CheckedContinuation<String?, Error>) in
            proxy.trustCurrentNetwork { ok, netID in
                ok ? cont.resume(returning: netID)
                   : cont.resume(throwing: HelperError.operationFailed("There's no network to trust right now."))
            }
        }
    }
    func removeTrustedNetwork(_ id: String) async throws {
        try ensureReady()
        try await callReturning { (proxy, cont: CheckedContinuation<Void, Error>) in
            proxy.removeTrustedNetwork(id) { ok in
                ok ? cont.resume() : cont.resume(throwing: HelperError.operationFailed("Failed to remove network."))
            }
        }
    }
}
struct HelperStatus {
    var isBlocking: Bool
    var policy: AutoBlockPolicy
    var trusted: [String]
    var currentNetworkID: String?
    var currentTrusted: Bool
    var version: Int
}