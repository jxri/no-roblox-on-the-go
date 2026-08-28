import Foundation
import Network
import NoRobloxCore
final class Enforcer {
    static let shared = Enforcer()
    private let queue = DispatchQueue(label: "com.norobloxonthego.enforcer")
    private let monitor = NWPathMonitor()
    private var config = HelperConfigStore.load()
    private var currentNetworkID: String?
    func start() {
        monitor.pathUpdateHandler = { [weak self] _ in
            self?.queue.asyncAfter(deadline: .now() + 1.5) { self?.refreshAndEvaluate() }
        }
        monitor.start(queue: queue)
        queue.async { [weak self] in self?.refreshAndEvaluate() }
    }
    private func refreshAndEvaluate() {
        currentNetworkID = NetworkInfo.currentNetworkID()
        evaluate()
    }
    private func evaluate() {
        let trustedNow = currentNetworkID.map { config.trusted.contains($0) } ?? false
        switch config.policy {
        case .manual:
            return
        case .always:
            apply(block: true)
        case .untrusted:
            apply(block: !trustedNow)
        }
    }
    private func apply(block: Bool) {
        if block, !ResolverFiles.isBlocking {
            try? ResolverFiles.enable()
        } else if !block, ResolverFiles.isBlocking {
            try? ResolverFiles.disable()
        }
    }
    func enable(reply: @escaping (Bool, String?) -> Void) {
        queue.async {
            do { try ResolverFiles.enable(); reply(true, nil) }
            catch { reply(false, error.localizedDescription) }
        }
    }
    func disable(reply: @escaping (Bool, String?) -> Void) {
        queue.async {
            do { try ResolverFiles.disable(); reply(true, nil) }
            catch { reply(false, error.localizedDescription) }
        }
    }
    func status(reply: @escaping (Bool, String, [String], String?, Bool, Int) -> Void) {
        queue.async {
            let trustedNow = self.currentNetworkID.map { self.config.trusted.contains($0) } ?? false
            reply(ResolverFiles.isBlocking,
                  self.config.policyRaw,
                  self.config.trusted,
                  self.currentNetworkID,
                  trustedNow,
                  HelperInfo.version)
        }
    }
    func setPolicy(_ raw: String, reply: @escaping (Bool) -> Void) {
        queue.async {
            self.config.policyRaw = raw
            HelperConfigStore.save(self.config)
            self.evaluate()
            reply(true)
        }
    }
    func trustCurrent(reply: @escaping (Bool, String?) -> Void) {
        queue.async {
            let net = NetworkInfo.currentNetworkID()
            self.currentNetworkID = net
            guard let net else { reply(false, nil); return }
            if !self.config.trusted.contains(net) {
                self.config.trusted.append(net)
            }
            HelperConfigStore.save(self.config)
            self.evaluate()
            reply(true, net)
        }
    }
    func removeTrusted(_ id: String, reply: @escaping (Bool) -> Void) {
        queue.async {
            self.config.trusted.removeAll { $0 == id }
            HelperConfigStore.save(self.config)
            self.evaluate()
            reply(true)
        }
    }
}
final class HelperService: NSObject, HelperProtocol {
    func enableBlocking(withReply reply: @escaping (Bool, String?) -> Void) {
        Enforcer.shared.enable(reply: reply)
    }
    func disableBlocking(withReply reply: @escaping (Bool, String?) -> Void) {
        Enforcer.shared.disable(reply: reply)
    }
    func getStatus(withReply reply: @escaping (Bool, String, [String], String?, Bool, Int) -> Void) {
        Enforcer.shared.status(reply: reply)
    }
    func setPolicy(_ policyRaw: String, withReply reply: @escaping (Bool) -> Void) {
        Enforcer.shared.setPolicy(policyRaw, reply: reply)
    }
    func trustCurrentNetwork(withReply reply: @escaping (Bool, String?) -> Void) {
        Enforcer.shared.trustCurrent(reply: reply)
    }
    func removeTrustedNetwork(_ networkID: String, withReply reply: @escaping (Bool) -> Void) {
        Enforcer.shared.removeTrusted(networkID, reply: reply)
    }
    func shutdownForUpdate(withReply reply: @escaping () -> Void) {
        reply()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { exit(0) }
    }
}
final class ListenerDelegate: NSObject, NSXPCListenerDelegate {
    func listener(_ listener: NSXPCListener, shouldAcceptNewConnection connection: NSXPCConnection) -> Bool {
        // Only accept XPC from our own Developer ID-signed app.
        let requirement = "anchor apple generic and certificate leaf[subject.OU] = \"\(HelperInfo.teamID)\""
        connection.setCodeSigningRequirement(requirement)
        connection.exportedInterface = NSXPCInterface(with: HelperProtocol.self)
        connection.exportedObject = HelperService()
        connection.resume()
        return true
    }
}
Enforcer.shared.start()
let delegate = ListenerDelegate()
let listener = NSXPCListener(machServiceName: HelperInfo.machServiceName)
listener.delegate = delegate
listener.resume()
RunLoop.main.run()