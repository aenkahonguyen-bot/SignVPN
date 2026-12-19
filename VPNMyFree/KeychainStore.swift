import Foundation
import Security
enum KeychainStore {
    private static let service = "com.hoang.vpnmyfree.configs"
    static func save(_ configs: [VPNConfig]) {
        guard let data = try? JSONEncoder().encode(configs) else { return }
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: "all"]
        SecItemDelete(q as CFDictionary)
        var add = q; add[kSecValueData as String] = data; add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(add as CFDictionary, nil)
    }
    static func load() -> [VPNConfig] {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: "all", kSecReturnData as String: true]
        var item: CFTypeRef?; guard SecItemCopyMatching(q as CFDictionary, &item) == errSecSuccess, let data = item as? Data,
              let configs = try? JSONDecoder().decode([VPNConfig].self, from: data) else { return [] }
        return configs
    }
}
