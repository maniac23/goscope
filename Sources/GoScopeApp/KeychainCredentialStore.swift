import Foundation
import GoScopeCore
import Security

enum CredentialStoreError: Error {
    case keychain(OSStatus)
}

/// File-based generic-password item. This is the form that works without a paid
/// Developer ID entitlement (ADR 0003); the value is never logged or persisted elsewhere.
final class KeychainCredentialStore: CredentialStore {
    private let service: String
    private let account: String

    init(
        service: String = AppIdentity.keychainService,
        account: String = AppIdentity.keychainAccount
    ) {
        self.service = service
        self.account = account
    }

    private var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }

    func readKey() throws -> String? {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound {
            return nil
        }
        guard status == errSecSuccess else {
            throw CredentialStoreError.keychain(status)
        }
        guard
            let data = result as? Data,
            let key = String(data: data, encoding: .utf8)
        else {
            throw CredentialStoreError.keychain(errSecDecode)
        }
        return key
    }

    func saveKey(_ key: String) throws {
        SecItemDelete(baseQuery as CFDictionary)

        var addQuery = baseQuery
        addQuery[kSecValueData as String] = Data(key.utf8)
        addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly

        var status = SecItemAdd(addQuery as CFDictionary, nil)
        if status == errSecParam {
            // The file-based keychain on some macOS versions ignores or rejects the
            // accessibility attribute; the item is still device-local.
            addQuery.removeValue(forKey: kSecAttrAccessible as String)
            status = SecItemAdd(addQuery as CFDictionary, nil)
        }
        guard status == errSecSuccess else {
            throw CredentialStoreError.keychain(status)
        }
    }

    func deleteKey() throws {
        let status = SecItemDelete(baseQuery as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw CredentialStoreError.keychain(status)
        }
    }
}
