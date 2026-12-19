import Foundation
import NetworkExtension

// MARK: - Tiểu bang Mỹ

struct USState: Identifiable, Hashable {
    let code: String          // CA, NY...
    let name: String          // California
    let city: String          // Los Angeles
    let keywords: [String]    // để tự nhận diện config theo tên/endpoint
    /// Windscribe Free: chọn được một số thành phố Mỹ trong Config Generator (danh sách có thể đổi theo thời gian).
    let windscribeFree: Bool
    /// PrivadoVPN Free: chọn được 4 thành phố Mỹ trong app của hãng (không đảm bảo xuất được config WireGuard).
    let privadoFree: Bool
    var id: String { code }
    var label: String { "\(city), \(name)" }
    var availabilityText: String {
        var parts: [String] = []
        if windscribeFree { parts.append("Windscribe Free: chọn được thành phố này") }
        if privadoFree { parts.append("Privado Free: có trong app hãng") }
        parts.append("Proton Free: không chọn tiểu bang, hãng tự cấp server")
        return parts.joined(separator: " • ")
    }
}

enum USStates {
    static let all: [USState] = [
        .init(code: "CA", name: "California", city: "Los Angeles",
              keywords: ["los angeles", "losangeles", "california", "-lax", "lax.", "us-west", "uswest"],
              windscribeFree: true, privadoFree: true),
        .init(code: "NY", name: "New York", city: "New York",
              keywords: ["new york", "newyork", "-nyc", "nyc.", "us-east", "useast"],
              windscribeFree: true, privadoFree: true),
        .init(code: "TX", name: "Texas", city: "Dallas",
              keywords: ["dallas", "texas", "-dal", "dal.", "houston"],
              windscribeFree: true, privadoFree: true),
        .init(code: "IL", name: "Illinois", city: "Chicago",
              keywords: ["chicago", "illinois", "-ord", "ord.", "us-central", "uscentral"],
              windscribeFree: true, privadoFree: true),
        .init(code: "FL", name: "Florida", city: "Miami",
              keywords: ["miami", "florida", "-mia", "mia."],
              windscribeFree: true, privadoFree: false),
        .init(code: "WA", name: "Washington", city: "Seattle",
              keywords: ["seattle", "washington", "-sea", "sea."],
              windscribeFree: true, privadoFree: false),
        .init(code: "GA", name: "Georgia", city: "Atlanta",
              keywords: ["atlanta", "georgia", "-atl", "atl."],
              windscribeFree: true, privadoFree: false),
        .init(code: "VA", name: "Virginia", city: "Ashburn",
              keywords: ["virginia", "ashburn", "-iad", "iad."],
              windscribeFree: false, privadoFree: false),
        .init(code: "AZ", name: "Arizona", city: "Phoenix",
              keywords: ["phoenix", "arizona", "-phx", "phx."],
              windscribeFree: false, privadoFree: false),
        .init(code: "CO", name: "Colorado", city: "Denver",
              keywords: ["denver", "colorado", "-den", "den."],
              windscribeFree: false, privadoFree: false),
        .init(code: "OR", name: "Oregon", city: "Portland",
              keywords: ["portland", "oregon", "-pdx", "pdx."],
              windscribeFree: false, privadoFree: false),
        .init(code: "NJ", name: "New Jersey", city: "Newark",
              keywords: ["newark", "new jersey", "-ewr", "ewr."],
              windscribeFree: false, privadoFree: false),
    ]
    static func byCode(_ code: String) -> USState? { all.first { $0.code == code } }
}

// MARK: - Config WireGuard

struct VPNConfig: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var raw: String
    var privateKey: String = ""
    var address: String = ""
    var dns: String = ""
    var publicKey: String = ""
    var endpoint: String = ""
    var allowedIPs: String = ""
    var keepalive: String = ""
    /// Tiểu bang người dùng gắn thẻ, vd "CA". Rỗng = chưa gắn.
    var stateCode: String = ""
    /// "Windscribe" / "Proton" / "Khác"
    var provider: String = "Khác"

    var maskedPrivateKey: String {
        privateKey.isEmpty ? "—" : String(privateKey.prefix(4)) + "••••••••" + String(privateKey.suffix(4))
    }
    var countryGuess: String {
        let e = endpoint.lowercased()
        if e.contains("us") || e.contains("usa") || e.contains("windscribe") || e.contains("proton") {
            return "🇺🇸 Mỹ (dự đoán từ endpoint)"
        }
        return "Chưa rõ quốc gia"
    }
    var taggedState: USState? { USStates.byCode(stateCode) }

    /// Config có khớp tiểu bang không: ưu tiên thẻ người dùng gắn, sau đó đoán theo tên/endpoint.
    func matches(_ state: USState) -> Bool {
        if !stateCode.isEmpty { return stateCode == state.code }
        let haystack = (name + " " + endpoint).lowercased()
        return state.keywords.contains { haystack.contains($0) }
    }

    static func parse(name: String, raw: String, stateCode: String = "", provider: String = "Khác") -> VPNConfig {
        var c = VPNConfig(name: name.isEmpty ? "Config WireGuard" : name, raw: raw)
        c.stateCode = stateCode
        c.provider = provider
        for line in raw.split(separator: "\n") {
            let parts = line.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            guard parts.count == 2 else { continue }
            switch parts[0].lowercased() {
            case "privatekey": c.privateKey = parts[1]
            case "address": c.address = parts[1]
            case "dns": c.dns = parts[1]
            case "publickey": c.publicKey = parts[1]
            case "endpoint": c.endpoint = parts[1]
            case "allowedips": c.allowedIPs = parts[1]
            case "persistentkeepalive": c.keepalive = parts[1]
            default: break
            }
        }
        if c.name == "Config WireGuard", !c.endpoint.isEmpty { c.name = c.endpoint }
        if c.provider == "Khác" {
            let e = c.endpoint.lowercased()
            if e.contains("windscribe") { c.provider = "Windscribe" }
            else if e.contains("proton") { c.provider = "Proton" }
        }
        // Tự gắn thẻ tiểu bang nếu đoán được từ tên/endpoint
        if c.stateCode.isEmpty, let guessed = USStates.all.first(where: { c.matches($0) }) {
            c.stateCode = guessed.code
        }
        return c
    }

    // Decode tương thích config cũ (chưa có stateCode/provider)
    enum CodingKeys: String, CodingKey {
        case id, name, raw, privateKey, address, dns, publicKey, endpoint, allowedIPs, keepalive, stateCode, provider
    }
    init(id: UUID = UUID(), name: String, raw: String) {
        self.id = id; self.name = name; self.raw = raw
    }
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id); try c.encode(name, forKey: .name); try c.encode(raw, forKey: .raw)
        try c.encode(privateKey, forKey: .privateKey); try c.encode(address, forKey: .address)
        try c.encode(dns, forKey: .dns); try c.encode(publicKey, forKey: .publicKey)
        try c.encode(endpoint, forKey: .endpoint); try c.encode(allowedIPs, forKey: .allowedIPs)
        try c.encode(keepalive, forKey: .keepalive); try c.encode(stateCode, forKey: .stateCode)
        try c.encode(provider, forKey: .provider)
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? "Config WireGuard"
        raw = try c.decodeIfPresent(String.self, forKey: .raw) ?? ""
        privateKey = try c.decodeIfPresent(String.self, forKey: .privateKey) ?? ""
        address = try c.decodeIfPresent(String.self, forKey: .address) ?? ""
        dns = try c.decodeIfPresent(String.self, forKey: .dns) ?? ""
        publicKey = try c.decodeIfPresent(String.self, forKey: .publicKey) ?? ""
        endpoint = try c.decodeIfPresent(String.self, forKey: .endpoint) ?? ""
        allowedIPs = try c.decodeIfPresent(String.self, forKey: .allowedIPs) ?? ""
        keepalive = try c.decodeIfPresent(String.self, forKey: .keepalive) ?? ""
        stateCode = try c.decodeIfPresent(String.self, forKey: .stateCode) ?? ""
        provider = try c.decodeIfPresent(String.self, forKey: .provider) ?? "Khác"
    }
}

// MARK: - Kết nối VPN qua NetworkExtension

/// Điều khiển tunnel thật. Cần entitlement NetworkExtension + App Group + ký Apple Developer.
/// Bản unsigned / chưa có entitlement: iOS sẽ trả lỗi, app hiển thị rõ thay vì giả vờ đã kết nối.
final class VPNConnectionManager: ObservableObject {
    @Published var statusText: String = "Chưa kết nối"
    @Published var isConnected: Bool = false
    @Published var isBusy: Bool = false
    private var manager: NETunnelProviderManager?
    private var observer: NSObjectProtocol?

    /// Bundle ID của Packet Tunnel extension. Đổi theo target thật khi ký app.
    static let tunnelBundleID = "com.hoang.vpnmyfree.PacketTunnel"

    func connect(config: VPNConfig, state: USState?) async {
        isBusy = true
        defer { isBusy = false }
        do {
            // Ghi config .conf gốc vào App Group để PacketTunnel (WireGuardKit) đọc.
            // VPN Gate/OpenVPN config sẽ bị extension báo lỗi rõ ràng, không giả vờ kết nối.
            let shared = UserDefaults(suiteName: "group.com.hoang.vpnmyfree")
            shared?.set(config.raw, forKey: "signvpn.activeWireGuardConfig")
            shared?.set(state?.label ?? config.name, forKey: "signvpn.activeConfigName")
            let managers = try await NETunnelProviderManager.loadAllFromPreferences()
            let mgr = managers.first ?? NETunnelProviderManager()
            let proto = NETunnelProviderProtocol()
            proto.providerBundleIdentifier = Self.tunnelBundleID
            proto.serverAddress = config.endpoint.split(separator: ":").first.map(String.init) ?? config.endpoint
            // Chỉ truyền ID config; extension đọc config gốc từ Keychain/App Group dùng chung,
            // không nhét PrivateKey vào providerConfiguration.
            proto.providerConfiguration = [
                "configID": config.id.uuidString,
                "stateCode": state?.code ?? config.stateCode,
                "provider": config.provider,
            ]
            mgr.protocolConfiguration = proto
            mgr.localizedDescription = "SignVPN — \(state?.label ?? config.name)"
            mgr.isEnabled = true
            try await mgr.saveToPreferences()
            try await mgr.loadFromPreferences()
            manager = mgr
            observe(mgr)
            try mgr.connection.startVPNTunnel()
            statusText = "Đang kết nối \(state?.label ?? config.name)…"
        } catch {
            isConnected = false
            statusText = "Chưa kết nối được: \(friendlyError(error))"
        }
    }

    func disconnect() {
        manager?.connection.stopVPNTunnel()
        isConnected = false
        statusText = "Đã ngắt kết nối"
    }

    private func observe(_ mgr: NETunnelProviderManager) {
        if let observer { NotificationCenter.default.removeObserver(observer) }
        observer = NotificationCenter.default.addObserver(
            forName: .NEVPNStatusDidChange, object: mgr.connection, queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            DispatchQueue.main.async {
                switch mgr.connection.status {
                case .connected:
                    self.isConnected = true; self.statusText = "Đã kết nối VPN ✅"
                case .connecting, .reasserting:
                    self.statusText = "Đang kết nối…"
                case .disconnecting:
                    self.statusText = "Đang ngắt…"
                case .disconnected, .invalid:
                    self.isConnected = false
                    if self.statusText.hasPrefix("Đang kết nối") {
                        self.statusText = "Kết nối thất bại. Kiểm tra entitlement/ký app và config còn hạn không."
                    }
                @unknown default:
                    break
                }
            }
        }
    }

    private func friendlyError(_ error: Error) -> String {
        let ns = error as NSError
        if ns.domain == NEVPNErrorDomain {
            switch NEVPNError.Code(rawValue: ns.code) {
            case .configurationInvalid, .configurationDisabled:
                return "cấu hình VPN chưa hợp lệ. Bản IPA chưa ký/thiếu NetworkExtension entitlement thì iOS không cho bật tunnel."
            case .connectionFailed:
                return "không nối được tới server. Config có thể hết hạn hoặc server đang bận."
            default:
                break
            }
        }
        return error.localizedDescription + " (thường do thiếu NetworkExtension entitlement hoặc chưa ký bằng Apple Developer account)"
    }
}
