import Foundation
import Security
import SlopcordKit

struct WatchSavedCredentials: Codable, Sendable {
    let serverURL: String
    let accessToken: String
    let expiresAt: Int64
    let user: DiscordUser
}

final class WatchKeychainStore: Sendable {
    private static let service = "net.freifick.slopcord.watch"
    private static let account = "session_v1"

    func load() -> WatchSavedCredentials? {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: Self.service,
            kSecAttrAccount: Self.account,
            kSecReturnData: true,
            kSecMatchLimit: kSecMatchLimitOne,
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else {
            return nil
        }
        return try? JSONDecoder().decode(WatchSavedCredentials.self, from: data)
    }

    func save(_ credentials: WatchSavedCredentials) {
        guard let data = try? JSONEncoder().encode(credentials) else {
            return
        }
        clear()
        let attrs: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: Self.service,
            kSecAttrAccount: Self.account,
            kSecValueData: data,
            kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        SecItemAdd(attrs as CFDictionary, nil)
    }

    func clear() {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: Self.service,
            kSecAttrAccount: Self.account,
        ]
        SecItemDelete(query as CFDictionary)
    }
}
