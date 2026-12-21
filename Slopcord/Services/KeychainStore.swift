import Foundation
import Security
import SlopcordKit

struct SavedCredentials: Codable, Sendable {
    let serverURL: String
    let accessToken: String
    let expiresAt: Int64
    let user: DiscordUser
}

final class KeychainStore: Sendable {
    private static let service = "net.freifick.slopcord"
    private static let account = "session_v1"
    private static let serverKey = "slopcord.serverURL"

    func load() -> SavedCredentials? {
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
        return try? JSONDecoder().decode(SavedCredentials.self, from: data)
    }

    func save(_ credentials: SavedCredentials) {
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
        saveServerURL(credentials.serverURL)
    }

    func clear() {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: Self.service,
            kSecAttrAccount: Self.account,
        ]
        SecItemDelete(query as CFDictionary)
    }

    func lastServerURL() -> String {
        UserDefaults.standard.string(forKey: Self.serverKey) ?? PKCEAuth.defaultServerURL
    }

    func saveServerURL(_ url: String) {
        UserDefaults.standard.set(PKCEAuth.normalizeServerURL(url), forKey: Self.serverKey)
    }
}
