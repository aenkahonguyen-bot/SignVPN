import NetworkExtension
import WireGuardKit
import os.log

/// Engine VPN thật: WireGuardKit (wireguard-go) chạy trong Packet Tunnel extension.
/// Chỉ chạy được khi app + extension được ký bằng Apple Developer account có
/// NetworkExtension entitlement (packet-tunnel-provider) + App Group.
/// IPA unsigned: iOS chặn bật tunnel, code này chỉ đảm bảo biên dịch được.
class PacketTunnelProvider: NEPacketTunnelProvider {
    private lazy var adapter = WireGuardAdapter(with: self) { _, message in
        os_log("SignVPN WireGuard: %{public}@", message)
    }
    static let appGroup = "group.com.hoang.vpnmyfree"
    static let configKey = "signvpn.activeWireGuardConfig"
    static let nameKey = "signvpn.activeConfigName"

    override func startTunnel(options: [String: NSObject]?,
                              completionHandler: @escaping (Error?) -> Void) {
        // Config .conf gốc do app chính ghi vào App Group trước khi gọi startVPNTunnel.
        // Không truyền PrivateKey qua providerConfiguration.
        let defaults = UserDefaults(suiteName: Self.appGroup)
        guard let raw = defaults?.string(forKey: Self.configKey), !raw.isEmpty else {
            completionHandler(NSError(domain: "SignVPN", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Chưa có config WireGuard trong App Group. Mở SignVPN, chạm tiểu bang để nạp config trước."]))
            return
        }
        let name = defaults?.string(forKey: Self.nameKey) ?? "SignVPN"
        let tunnelConfiguration: TunnelConfiguration
        do {
            tunnelConfiguration = try Self.parseWgQuick(raw, name: name)
        } catch {
            completionHandler(NSError(domain: "SignVPN", code: 2, userInfo: [
                NSLocalizedDescriptionKey: "Config không phải WireGuard .conf hợp lệ: \(error.localizedDescription)"]))
            return
        }
        adapter.start(tunnelConfiguration: tunnelConfiguration) { error in
            completionHandler(error)
        }
    }

    override func stopTunnel(with reason: NEProviderStopReason,
                             completionHandler: @escaping () -> Void) {
        adapter.stop { _ in completionHandler() }
    }

    override func handleAppMessage(_ messageData: Data,
                                   completionHandler: ((Data?) -> Void)?) {
        adapter.getRuntimeConfiguration { settings in
            completionHandler?(settings?.data(using: .utf8))
        }
    }
}

extension PacketTunnelProvider {
    // Parser wg-quick tối giản bằng type của WireGuardKit
    // (init(fromWgQuickConfig:) nằm ở target Shared của wireguard-apple, không thuộc product WireGuardKit).
    static func parseWgQuick(_ raw: String, name: String) throws -> TunnelConfiguration {
        var section = ""
        var iface: [String: String] = [:]
        var peers: [[String: String]] = []
        for line in raw.split(separator: "\n") {
            let s = line.trimmingCharacters(in: .whitespaces)
            if s.isEmpty || s.hasPrefix("#") { continue }
            if s == "[Interface]" { section = "i"; continue }
            if s == "[Peer]" { section = "p"; peers.append([:]); continue }
            let parts = s.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            guard parts.count == 2 else { continue }
            if section == "i" { iface[parts[0].lowercased()] = parts[1] }
            else if section == "p", !peers.isEmpty { peers[peers.count - 1][parts[0].lowercased()] = parts[1] }
        }
        guard let pk = iface["privatekey"], let privateKey = PrivateKey(base64Key: pk) else {
            throw NSError(domain: "SignVPN", code: 3, userInfo: [NSLocalizedDescriptionKey: "Thiếu PrivateKey hợp lệ"])
        }
        var interface = InterfaceConfiguration(privateKey: privateKey)
        interface.addresses = (iface["address"] ?? "").split(separator: ",")
            .compactMap { IPAddressRange(from: $0.trimmingCharacters(in: .whitespaces)) }
        interface.dns = (iface["dns"] ?? "").split(separator: ",")
            .compactMap { DNSServer(from: $0.trimmingCharacters(in: .whitespaces)) }
        if let mtu = iface["mtu"], let v = UInt16(mtu) { interface.mtu = v }
        var peerConfigs: [PeerConfiguration] = []
        for dict in peers {
            guard let pub = dict["publickey"], let publicKey = PublicKey(base64Key: pub) else { continue }
            var peer = PeerConfiguration(publicKey: publicKey)
            if let ep = dict["endpoint"] { peer.endpoint = Endpoint(from: ep) }
            peer.allowedIPs = (dict["allowedips"] ?? "0.0.0.0/0").split(separator: ",")
                .compactMap { IPAddressRange(from: $0.trimmingCharacters(in: .whitespaces)) }
            if let ka = dict["persistentkeepalive"], let v = UInt16(ka) { peer.persistentKeepAlive = v }
            if let psk = dict["presharedkey"] { peer.preSharedKey = PreSharedKey(base64Key: psk) }
            peerConfigs.append(peer)
        }
        guard !peerConfigs.isEmpty else {
            throw NSError(domain: "SignVPN", code: 4, userInfo: [NSLocalizedDescriptionKey: "Thiếu [Peer] PublicKey hợp lệ"])
        }
        return TunnelConfiguration(name: name, interface: interface, peers: peerConfigs)
    }
}
