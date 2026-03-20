//
//  AuthViewModel.swift
//  AyeTasks
//
//  Created on 2/1/26.
//

import Foundation
import SwiftUI
import Combine

@MainActor
class AuthViewModel: ObservableObject {
    @Published var isAuthenticated = false
    @Published var currentUser: User?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let authRepository = AuthRepository()
    private let keychainService = KeychainService.shared
    private var refreshTimer: Timer?
    
    init() {
        checkAuthStatus()
        setupRefreshTimer()
    }
    
    // MARK: - Authentication Status
    
    func checkAuthStatus() {
        if keychainService.isTokenValid(), let _ = keychainService.getToken() {
            isAuthenticated = true
            // Load user data
            _Concurrency.Task {
                await loadCurrentUser()
            }
        } else {
            isAuthenticated = false
            keychainService.deleteToken()
        }
    }
    
    func loadCurrentUser() async {
        do {
            currentUser = try await authRepository.getCurrentUser()
        } catch {
            print("Error loading current user: \(error.localizedDescription)")
            // If we can't load the user, the token might be invalid
            await logout()
        }
    }
    
    // MARK: - Token Refresh
    
    private func setupRefreshTimer() {
            refreshTimer = Timer.scheduledTimer(withTimeInterval: 86400, repeats: true) { [weak self] _ in
                _Concurrency.Task { @MainActor in
                    await self?.refreshTokenIfNeeded()
                }
            }
        }
    
    func refreshTokenIfNeeded() async {
        guard keychainService.shouldRefreshToken() else { return }
        
        // For now, we'll just check and notify user if token is expiring
        // Backend doesn't have refresh endpoint yet, so user needs to re-login
        if !keychainService.isTokenValid() {
            await logout()
        }
    }
    
    // MARK: - Register
    
    func register(email: String, password: String, fullName: String?) async {
        isLoading = true
        errorMessage = nil
        
        do {
            let response = try await authRepository.register(
                email: email,
                password: password,
                fullName: fullName
            )
            
            // Save token and user
            keychainService.saveToken(
                response.token.accessToken,
                expiresIn: response.token.expiresIn
            )
            currentUser = response.user
            isAuthenticated = true
            
        } catch {
            errorMessage = error.localizedDescription
            print("Error during registration: \(error.localizedDescription)")
        }
        
        isLoading = false
    }
    
    // MARK: - Login
    
    func login(email: String, password: String) async {
        isLoading = true
        errorMessage = nil
        
        do {
            let response = try await authRepository.login(email: email, password: password)
            
            // Save token and user
            keychainService.saveToken(
                response.token.accessToken,
                expiresIn: response.token.expiresIn
            )
            currentUser = response.user
            isAuthenticated = true
            
        } catch {
            errorMessage = error.localizedDescription
            print("Error during login: \(error.localizedDescription)")
        }
        
        isLoading = false
    }
    
    // MARK: - Logout
    
    func logout() async {
        keychainService.deleteToken()
        currentUser = nil
        isAuthenticated = false
    }
    
    deinit {
        refreshTimer?.invalidate()
    }
}

