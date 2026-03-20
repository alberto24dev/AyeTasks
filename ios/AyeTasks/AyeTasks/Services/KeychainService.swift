//
//  KeychainService.swift
//  AyeTasks
//
//  Created on 2/1/26.
//

import Foundation
import Security

class KeychainService {
    static let shared = KeychainService()
    
    private let tokenKey = "com.ayetasks.authToken"
    private let tokenExpirationKey = "com.ayetasks.tokenExpiration"
    
    private init() {}
    
    // MARK: - Token Management
    
    func saveToken(_ token: String, expiresIn: Int) {
        // Save token
        guard let tokenData = token.data(using: .utf8) else { return }
        save(key: tokenKey, data: tokenData)
        
        // Calculate and save expiration date (expiresIn is in seconds)
        let expirationDate = Date().addingTimeInterval(TimeInterval(expiresIn))
        if let expirationData = try? JSONEncoder().encode(expirationDate) {
            save(key: tokenExpirationKey, data: expirationData)
        }
    }
    
    func getToken() -> String? {
        guard let data = load(key: tokenKey) else { return nil }
        return String(data: data, encoding: .utf8)
    }
    
    func getTokenExpiration() -> Date? {
        guard let data = load(key: tokenExpirationKey) else { return nil }
        return try? JSONDecoder().decode(Date.self, from: data)
    }
    
    func deleteToken() {
        delete(key: tokenKey)
        delete(key: tokenExpirationKey)
    }
    
    func isTokenValid() -> Bool {
        guard let expirationDate = getTokenExpiration() else { return false }
        return Date() < expirationDate
    }
    
    func shouldRefreshToken() -> Bool {
        guard let expirationDate = getTokenExpiration() else { return false }
        // Refresh if token expires in less than 30 days
        let thirtyDaysFromNow = Date().addingTimeInterval(30 * 24 * 60 * 60)
        return expirationDate < thirtyDaysFromNow
    }
    
    // MARK: - Keychain Operations
    
    private func save(key: String, data: Data) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String: data
        ]
        
        SecItemDelete(query as CFDictionary)
        SecItemAdd(query as CFDictionary, nil)
    }
    
    private func load(key: String) -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        return status == errSecSuccess ? result as? Data : nil
    }
    
    private func delete(key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]
        
        SecItemDelete(query as CFDictionary)
    }
}
