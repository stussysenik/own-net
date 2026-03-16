import Foundation
import Security

// MARK: - Keychain Service
// Adapted from KeychainBridge.swift — removed Capacitor dependency.
// Provides token storage shared between main app and Share Extension
// via the App Group keychain access group.

actor KeychainService {
    static let shared = KeychainService()

    // MARK: - Configuration
    // Must match ShareViewController exactly for cross-target sharing

    private let service = "com.ownnet.app.auth"
    private let account = "supabase_token"
    private let accessGroup = "group.com.ownnet.app"

    private init() {}

    // MARK: - Token Operations

    /// Store auth token in shared Keychain
    func setToken(_ token: String) throws {
        guard let data = token.data(using: .utf8) else {
            throw KeychainError.encodingFailed
        }

        // Delete existing token first
        let deleteQuery = baseQuery()
        SecItemDelete(deleteQuery as CFDictionary)

        // Add new token with after-first-unlock accessibility
        var addQuery = baseQuery()
        addQuery[kSecValueData as String] = data
        addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock

        let status = SecItemAdd(addQuery as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw KeychainError.unhandledError(status: status)
        }
    }

    /// Retrieve auth token from shared Keychain
    func getToken() -> String? {
        var query = baseQuery()
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess,
              let data = result as? Data,
              let token = String(data: data, encoding: .utf8) else {
            return nil
        }

        return token
    }

    /// Remove auth token from shared Keychain
    func clearToken() {
        let query = baseQuery()
        SecItemDelete(query as CFDictionary)
    }

    // MARK: - Helpers

    private func baseQuery() -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrAccessGroup as String: accessGroup,
        ]
    }
}

// MARK: - Errors

enum KeychainError: LocalizedError {
    case encodingFailed
    case unhandledError(status: OSStatus)

    var errorDescription: String? {
        switch self {
        case .encodingFailed: "Failed to encode token data"
        case .unhandledError(let status): "Keychain error (status: \(status))"
        }
    }
}
