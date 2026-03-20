//
//  AuthRepository.swift
//  AyeTasks
//
//  Created on 2/1/26.
//

import Foundation

class AuthRepository {
    private let networkService = NetworkService.shared
    
    func register(email: String, password: String, fullName: String?) async throws -> AuthResponse {
        let body = RegisterRequest(email: email, password: password, fullName: fullName)
        return try await networkService.request(
            endpoint: "/v1/auth/register",
            method: .post,
            body: body,
            requiresAuth: false
        )
    }
    
    func login(email: String, password: String) async throws -> AuthResponse {
        let body = LoginRequest(email: email, password: password)
        return try await networkService.request(
            endpoint: "/v1/auth/login",
            method: .post,
            body: body,
            requiresAuth: false
        )
    }
    
    func getCurrentUser() async throws -> User {
        return try await networkService.request(
            endpoint: "/v1/auth/me",
            method: .get,
            requiresAuth: true
        )
    }
}

// MARK: - Request Models

struct RegisterRequest: Encodable {
    let email: String
    let password: String
    let fullName: String?
}

struct LoginRequest: Encodable {
    let email: String
    let password: String
}

// MARK: - Response Models

struct AuthResponse: Decodable {
    let user: User
    let token: TokenResponse
}

struct TokenResponse: Decodable {
    let accessToken: String
    let tokenType: String
    let expiresIn: Int
}
