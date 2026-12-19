import NetworkExtension
// Khung Packet Tunnel dùng WireGuardKit.
// Cần: thêm Swift Package https://github.com/WireGuard/wireguard-apple (WireGuardKit),
// bật NetworkExtension entitlement (packet-tunnel-provider) + App Group, ký bằng Apple Developer account.
// Chưa có dependency/entitlement thì target này KHÔNG biên dịch/chạy tunnel được — đây là khung sẵn để gắn.
// import WireGuardKit
class PacketTunnelProvider: NEPacketTunnelProvider {
    override func startTunnel(options: [String: NSObject]?, completionHandler: @escaping (Error?) -> Void) {
        // TODO khi có WireGuardKit: đọc config từ App Group/Keychain, tạo TunnelConfiguration,
        // WireGuardAdapter(with: self).start(tunnelConfiguration:) { error in completionHandler(error) }
        completionHandler(NSError(domain: "SignVPN", code: -1, userInfo: [NSLocalizedDescriptionKey: "Chưa gắn WireGuardKit/entitlement"]))
    }
    override func stopTunnel(with reason: NEProviderStopReason, completionHandler: @escaping () -> Void) { completionHandler() }
}
