import Foundation
import Network
/// Loopback DNS responder that answers NXDOMAIN to everything it receives. The
/// `/etc/resolver` files only route the blocked Roblox domains here.
final class DNSResolver {
    private let port: NWEndpoint.Port
    private let queue = DispatchQueue(label: "com.norobloxonthego.dns")
    private var listener: NWListener?
    var onBlocked: ((String) -> Void)?
    init(port: UInt16 = 5335) {
        self.port = NWEndpoint.Port(rawValue: port)!
    }
    var isRunning: Bool { listener != nil }
    func start() {
        guard listener == nil else { return }
        let params = NWParameters.udp
        params.allowLocalEndpointReuse = true
        params.requiredLocalEndpoint = NWEndpoint.hostPort(host: "127.0.0.1", port: port)
        do {
            let listener = try NWListener(using: params)
            listener.newConnectionHandler = { [weak self] connection in
                self?.handle(connection)
            }
            listener.stateUpdateHandler = { state in
                if case .failed(let error) = state {
                    NSLog("DNSResolver listener failed: \(error)")
                }
            }
            listener.start(queue: queue)
            self.listener = listener
        } catch {
            NSLog("DNSResolver failed to start: \(error)")
        }
    }
    func stop() {
        listener?.cancel()
        listener = nil
    }
    private func handle(_ connection: NWConnection) {
        connection.start(queue: queue)
        connection.receiveMessage { [weak self] data, _, _, _ in
            guard let self, let data, data.count >= 12 else {
                connection.cancel()
                return
            }
            let response = Self.makeNXDomain(from: data)
            if let name = Self.parseQName(data) {
                DispatchQueue.main.async { self.onBlocked?(name) }
            }
            connection.send(content: response, completion: .contentProcessed { _ in
                connection.cancel()
            })
        }
    }
    private static func makeNXDomain(from query: Data) -> Data {
        var bytes = [UInt8](query)
        let recursionDesired = bytes[2] & 0x01
        bytes[2] = 0x80 | recursionDesired
        bytes[3] = 0x80 | 0x03
        bytes[6] = 0; bytes[7] = 0
        bytes[8] = 0; bytes[9] = 0
        bytes[10] = 0; bytes[11] = 0
        return Data(bytes)
    }
    private static func parseQName(_ data: Data) -> String? {
        let bytes = [UInt8](data)
        var idx = 12
        var labels: [String] = []
        while idx < bytes.count {
            let len = Int(bytes[idx]); idx += 1
            if len == 0 { break }
            if len & 0xC0 == 0xC0 { break }
            guard idx + len <= bytes.count else { return nil }
            if let label = String(bytes: bytes[idx..<idx + len], encoding: .utf8) {
                labels.append(label)
            }
            idx += len
        }
        return labels.isEmpty ? nil : labels.joined(separator: ".")
    }
}